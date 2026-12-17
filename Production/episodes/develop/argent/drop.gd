extends Node3D
# The hand, the card, and the opening it leaves all share scene transforms.
const FIT=preload("res://actors/hands.gd")
const EMULSION=preload("res://episodes/develop/argent/unfold.gdshader")
var sleeve
var fingers
var paper
var art=ShaderMaterial.new()
var time:=.0
var launch:=Transform3D.IDENTITY
var latched:=false
var span:=1.
func mount(g):
	g.root.add_child(self)
	time=4.
	visible=false
	sleeve=Node3D.new()
	add_child(sleeve)
	fingers=FIT.install(sleeve,"support")
	paper=MeshInstance3D.new()
	var card=QuadMesh.new()
	card.size=Vector2(1.,.6071)
	card.subdivide_width=28
	card.subdivide_depth=16
	paper.mesh=card
	paper.layers=1<<19
	paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(paper)
	art.shader=EMULSION
	paper.material_override=art

func load_sheet(g,path:Node3D,im:Texture2D,wide:float):
	global_transform=path.global_transform
	span=wide
	time=.0
	latched=false
	visible=true
	art.set_shader_parameter("paper",im)
	update_sheet(g,.0)

func update_sheet(g,dt:float):
	time+=dt
	var h=smoothstep(.0,.231,time)
	var let_go=smoothstep(.226,.511,time)
	var raised=Vector3(.092,-.104,-.272)
	var at=Vector3(.131,-.246,-.192).lerp(raised,h)+Vector3(.071,-.188,.023)*let_go
	var rot=Basis.from_euler(Vector3(.046+.267*h,.083,-.161*h+.036))
	sleeve.global_transform=g.cam.global_transform*Transform3D(rot.scaled(Vector3.ONE*.629),at)
	if fingers and fingers.get_blend_shape_count()>0:fingers.set_blend_shape_value(0,.479-.278*let_go)
	sleeve.visible=let_go<.98
	if not latched:
		var corner=sleeve.global_transform*Vector3(.0,.061,-.023)
		var b=g.cam.global_basis*Basis.from_euler(Vector3(-.361+.283*h,.167,-.121*h))
		launch=Transform3D(b,corner)
		if time>=.221:latched=true
	var flight=smoothstep(.217,.746,time)
	var ink=smoothstep(.817,1.237,time)
	var src=launch.origin
	var aim=to_global(Vector3(.0,1.079,.128))
	var dst=to_global(Vector3(.0,.179,-.023))
	var point=src.bezier_interpolate(src+g.cam.global_basis*Vector3(-.24,.227,-.71),aim+Vector3.UP*.663,aim,flight).lerp(dst,ink)
	var angle=global_basis*Basis.from_euler(Vector3(-1.51*ink,.0,.073*sin(flight*PI)))
	var r=launch.basis.slerp(angle,flight)
	var k=lerpf(.123,2.548*span,flight*flight)
	paper.global_transform=Transform3D(r.scaled(Vector3.ONE*k),point)
	art.set_shader_parameter("unroll",flight)
	art.set_shader_parameter("wet",ink)
	art.set_shader_parameter("visible_sheet",smoothstep(.0,.123,time))
	if time>=1.251:hide()
