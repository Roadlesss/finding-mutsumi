extends "res://episodes/rail/atelier.gd"
const FX=preload("res://episodes/orbit/comet.gd")
var coast=preload("coast.gd").new()
var chart=preload("res://wording.gd")
const VOID="080f2a"
const NIGHT_BLUE="19254a"
const STEEL="344765"
const CHERRY="a03350"
const BRONZE="a0583a"
const SAND="d99153"
const TEAL="236982"
const AZURE="5ed5de"
const GLOW="ffce72"
const HOT="ff594c"
const BLUSH="ff879b"
const VELVET="332353"
const RIM="b3dcff"
const INK_DARK="101830"
var section:=1
var mem:Dictionary={}
var nyamu:Node3D
var oncees:={}
var steady:=false
var banner:Control
var gild=preload("keepsake.gd").new()
var font:SystemFont
var hud_line:=""
var hint_fade:=0.
var instruction:=""
var navigator=preload("navigator.gd").new()
var readout:=""
var glow_pulse:=0.
var hud_note:=""
var ions=FX.new()
var safe:=false
var grounded:=false
var air:=0.
var stride_v:=Vector3.ZERO

func soft(parent:Node3D,center:Vector3,size:Vector2):
	var plane:=PlaneMesh.new()
	plane.size=size
	var s:MeshInstance3D=mesh(parent,plane,center,Vector3.ONE,VOID)
	var material:=ShaderMaterial.new()
	material.shader=preload("res://episodes/orbit/floor_shadow.gdshader")
	s.material_override=material
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func motion(n:Node3D,verb:String,secs:=.9,to:=Vector3.INF):
	if is_instance_valid(n):host.perform(n,verb,secs,to)
func speak(id:String,person:String,words:String,dur:=2.1):
	if oncees.has(id):return
	oncees[id]=true
	host.say(person,words,dur)
func filament(parent:Node3D,a:Vector3,b:Vector3,r:float,col:String,power:=0.)->Node3D:
	var m:=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=maxf(.002,a.distance_to(b))
	m.radial_segments=12
	m.rings=1
	var rod:=mesh(parent,m,(a+b)*.5,Vector3.ONE,col,power)
	if a.distance_squared_to(b)>.00001:rod.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
	return rod
func _set_hud():
	hud=CanvasLayer.new()
	hud.layer=12
	add_child(hud)
	banner=Control.new()
	hud.add_child(banner)
	banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	hud.add_child(gild)
	hud.move_child(gild,0)
	gild.assemble(self)
	banner.draw.connect(_draw_hud)
func _text(t:String,p:Vector2,fs:int,c:Color):
	if t=="":return
	var h:=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	var pt:=p-Vector2(h.x*.5,-fs*.35)
	banner.draw_string_outline(font,pt,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,6,Color(.025,.042,.116,c.a*.9))
	banner.draw_string(font,pt,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func spark(p:Vector3,c:=GLOW,n:=10,scale:=1.):
	ions.particles(p,c,n,scale)
func burst(p:Vector3,c:=MILK,size:=1.,vertical:=false):
	ions.nova(p,c,size,vertical)
func _decay_hint(dt:float):
	hint_fade=move_toward(hint_fade,0. if hud_line.is_empty() else 1.,dt*5.)
func star(parent:Node3D,p:Vector3,r:float,c:String,e:=.32,depth:=.16,points:=5)->Node3D:
	var n:=group(parent,p)
	var path:=PackedVector2Array()
	for j in points*2:
		var a:=PI*.5+j*PI/points
		path.append(Vector2(cos(a),sin(a))*r*(.49 if j%2 else 1.))
	prism(n,path,depth,c,e)
	return n
func prism(parent:Node3D,outline:PackedVector2Array,depth:float,c:String,e:=.0)->MeshInstance3D:
	var ids:=Geometry2D.triangulate_polygon(outline)
	var m:=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		for i in range(0,ids.size(),3):
			for j in [0,1,2] if side<0. else [0,2,1]:
				var p:=outline[ids[i+j]]
				m.add_vertex(V(p.x,p.y,side*depth*.5))
	var f:=Vector3.BACK*depth*.5
	for i in outline.size():
		var a:=V(outline[i].x,outline[i].y,0)
		var v:=outline[(i+1)%outline.size()]
		var k:=V(v.x,v.y,0)
		for p in [a+f,k+f,k-f,a+f,k-f,a-f]:m.add_vertex(p)
	m.generate_normals()
	var shape=mesh(parent,m.commit(),Vector3.ZERO,Vector3.ONE,c,e)
	var skin=shape.material_override.duplicate()
	skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	shape.material_override=skin
	return shape
func cable(parent:Node3D,a:Vector3,z:Vector3,sag:float,r:float,c:=INK):
	var w:=group(parent)
	var prev:=a
	for k in range(1,13):
		var q:=k/12.
		var p:=a.lerp(z,q)-Vector3.UP*4.*q*(1.-q)*sag
		filament(w,prev,p,r*.513,c,.192)
		prev=p
	return w

func truss(parent:Node3D,start:Vector3,end:Vector3,w:float,c:=STEEL):
	return filament(parent,start,end,w*.53,c)
func machine_lamp(n:Node3D,p:Vector3,r:float,c:=GLOW):
	return oval(n,p,Vector3.ONE*r*1.76,c,1.49)
func _draw_hud():
	var r:=banner.size
	if cue_t>0:_text(cue,r*Vector2(.5,.155),23,Color(GLOW,clampf(cue_t*3.,0,1)))

	if hud_note!="":_text(hud_note,r*Vector2(.5,.103),19,Color(MINT))
	if glow_pulse>.01:banner.draw_rect(Rect2(Vector2.ZERO,r),Color(1.,.8,.51,glow_pulse*.24))
func _sunrise(n:Node3D)->ShaderMaterial:
	var sky:=SphereMesh.new()
	sky.radius=241.
	sky.height=482.
	sky.radial_segments=72
	sky.rings=40
	var cover:=mesh(n,sky,Vector3.ZERO,Vector3.ONE,MILK)
	var m:=ShaderMaterial.new()
	m.shader=preload("dawn.gdshader")
	cover.material_override=m
	cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
func _channel(n:Node3D,p:Vector3)->ShaderMaterial:
	var water:=PlaneMesh.new()
	water.size=Vector2(388.,341.)
	water.subdivide_width=197
	water.subdivide_depth=189
	var w:=mesh(n,water,p,Vector3.ONE,MILK)
	var m:=ShaderMaterial.new()
	m.shader=preload("breakers.gdshader")
	w.material_override=m
	w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
func _gull(n:Node3D,p:Vector3,size:=1.)->Node3D:
	var b0:=group(n,p)
	b0.scale=Vector3.ONE*size
	b0.rotation.y=1.1
	for i in 2:
		coast.place(b0,"Wing",Vector3.ZERO,0.,V(1.-i*2.,1.,1.))
	coast.place(b0,"Gull")
	return b0
