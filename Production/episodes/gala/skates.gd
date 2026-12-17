extends RefCounted
# The same pair of clockwork skates fits each of the two fitted boots.
# Distance is measured on the current path, including the curved return.
const R:=.031
const SOLE:=.068
const GOLD:=Color("cc9149")
const LIGHT:=Color("ffdb83")
const TYRE:=Color("472937")
static var wheel:Mesh
static var shoe:Mesh
var rolling:MultiMesh
var glider:Node3D
var actor:Node3D
var shoes:Array[Node3D]=[]
var last:=Vector3.ZERO
var ready:=false
var revolutions:=.0
var hand=preload("res://episodes/gala/shield_eyes.gd").new()
var heading:=.0
var stride:=.0

static func _vertex(tool:SurfaceTool,x:float,r:float,a:float,ink:Color):
	tool.set_color(ink)
	tool.add_vertex(Vector3(x,cos(a)*r,sin(a)*r))

static func _cast(curve:Array,slices:int)->Mesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i in slices:
		var a:=TAU*i/slices
		var b:=TAU*(i+1)/slices
		for j in range(1,curve.size()):
			var prev:Array=curve[j-1]
			var next:Array=curve[j]
			var tint:Color=next[2]
			if next[1]>.018 and next[1]<.026 and i%6<2:tint=LIGHT
			if prev[1]>.0:
				_vertex(tool,prev[0],prev[1],a,tint)
				_vertex(tool,next[0],next[1],b,tint)
				_vertex(tool,prev[0],prev[1],b,tint)
			if next[1]>.0:
				_vertex(tool,prev[0],prev[1],a,tint)
				_vertex(tool,next[0],next[1],a,tint)
				_vertex(tool,next[0],next[1],b,tint)
	tool.generate_normals()
	tool.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.metallic=.65
	mat.roughness=.296
	mat.clearcoat_enabled=true
	mat.clearcoat=.38
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	tool.set_material(mat)
	return tool.commit()

func fit(model:Node3D):
	actor=model
	hand.bind(actor.get_node("Gown"))
	model.position.y=SOLE
	if not wheel:
		wheel=_cast([[-.015,.0,GOLD],[-.015,.007,LIGHT],[-.012,.009,GOLD],
			[-.011,.020,TYRE],[-.012,.024,GOLD],[-.011,.027,LIGHT],[-.008,R,TYRE],
			[.008,R,TYRE],[.011,.027,TYRE],[.012,.024,LIGHT],[.011,.020,GOLD],
			[.012,.009,TYRE],[.015,.007,GOLD],[.015,.0,LIGHT]],24)
		shoe=_cast([[-.094,.0,GOLD],[-.088,.004,LIGHT],[-.054,.006,GOLD],
			[.054,.006,GOLD],[.088,.004,LIGHT],[.094,.0,GOLD]],10)
	for key in ["BootL","BootR"]:
		var boot:Node3D=model.get_node(key)
		shoes.append(boot)
		boot.position.y=.833
		var frame:=MeshInstance3D.new()
		boot.add_child(frame)
		frame.mesh=shoe
		frame.position=Vector3(.0,-.836,.043)
		frame.rotation.y=PI*.5
		frame.scale.z=5.
	glider=Node3D.new()
	model.add_child(glider)
	glider.name="Skating"
	var set0:=MultiMeshInstance3D.new()
	glider.add_child(set0)
	rolling=MultiMesh.new()
	rolling.transform_format=MultiMesh.TRANSFORM_3D
	rolling.mesh=wheel
	rolling.instance_count=8
	set0.multimesh=rolling
	set0.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pose(.0,.0,false)
	ready=false

func pose(dt:float,beat:float,paused:bool):
	hand.shade(dt,paused)
	var now:=actor.global_position
	var distance:=now-last
	distance.y=.0
	var len0:=distance.length() if ready and not paused else .0
	var yaw:=actor.rotation.y
	var lean:=.0
	if dt>0. and len0<.23 and ready and not paused:
		var roll:=distance.dot(actor.global_basis.z)
		revolutions=wrapf(revolutions+roll/R,-PI,PI)
		stride=wrapf(stride+len0*2.75,.0,TAU)
		lean=clampf(angle_difference(heading,yaw)/dt,-1.5,1.5)*.036
	heading=yaw
	last=now
	ready=true
	var sweep:=sin(stride)*.044
	var index:=0
	for boot in shoes:
		var d:=signf(boot.position.x)
		boot.position.z=d*sweep
		boot.rotation.y=d*(.058+.019*cos(stride))
		for lateral in [-.034,.034]:
			for z0 in [-.023,.108]:
				var seat:=boot.transform*Vector3(lateral,-.833-SOLE+R+.0011,z0)
				rolling.set_instance_transform(index,Transform3D(boot.basis*Basis(Vector3.RIGHT,revolutions),seat))
				index+=1
	var coat:Node3D=actor.get_node("Gown")
	var neck:Node3D=actor.get_node("Visage")
	var bow:=-.104 if paused else (.024+.009*cos(beat*1.71))
	var turn:=.0 if paused else (lean+.026*sin(stride))
	var trailing:=.0 if paused else (.041*cos(stride)+.032*sin(beat*2.12))
	coat.rotation=coat.rotation.lerp(Vector3(bow,trailing,turn),1.-exp(-dt*12.))
	# Pivot around the fitted waist. The mask stays seated on its collar.
	var waist:=Vector3.UP*.856
	coat.position=waist-coat.basis*waist
	neck.position=coat.transform*Vector3(0,1.442,0)
