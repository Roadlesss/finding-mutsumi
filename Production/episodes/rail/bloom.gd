extends RefCounted
# An optical bank attached to the active encounter. The stage owns the nodes;
# reuse the same draw passes for every ticket, impact and reflected hit.
const ARC=preload("res://episodes/rail/sweep.gdshader")
const REFRACTION=preload("res://episodes/rail/shimmer.gdshader")
const MOTES=preload("res://episodes/rail/sparks.gdshader")
const LENSES=preload("res://vfx/motes.gd")
const PRESETS={
	"reel":["ff5334","ffbb43","fff7ed",1.13],
	"burst":["ff7b2f","fc354f","fff7b7",1.442],
	"flash":["dbf5ff","5ecfff","fffffe",.94],
	"chord":["57e5ff","935bfa","d8fbff",1.19],
	"block":["5be6da","ffbf5d","e9ffe7",.912],
	"shock":["c087f8","e05176","fff1d7",.813],
	"ice":["7acaff","c190ff","dffcff",.887],
	"charge":["ffc752","fff4bc","fff9ec",.731],
	"smoke":["8798ae","6f428a","ebdaff",1.084]
}
static var noise:Texture2D
var g
var organ:Node3D
var front:MeshInstance3D
var elements:=[]
var arcs:=[]
var span:=.0
var alive:=4.
var mode:="reel"
var size:=1.
var finish:=false
var armed:=false
var answering:=false
var tint:=Color.WHITE

func texture()->Texture2D:
	if not noise:
		var bytes:=FileAccess.get_file_as_bytes("res://episodes/rail/soft.png")
		var src:=Image.new()
		if src.load_png_from_buffer(bytes)!=OK:return null
		src.generate_mipmaps()
		noise=ImageTexture.create_from_image(src)
	return noise

func paint(shader:Shader,settings:Dictionary)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=shader
	for prop in settings:m.set_shader_parameter(prop,settings[prop])
	m.set_shader_parameter("noise_texture",texture())
	return m

func install(game):
	g=game
	armed=false
	if DisplayServer.get_name()=="headless":return
	elements.clear()
	arcs.clear()
	organ=game.group(game.base_robot)
	front=MeshInstance3D.new()
	var plate:=QuadMesh.new()
	plate.size=Vector2(3.418,3.418)
	front.mesh=plate
	front.material_override=paint(REFRACTION,{})
	front.material_override.render_priority=-5
	front.cast_shadow=0
	organ.add_child(front)
	for j in 4:
		var m:=MeshInstance3D.new()
		var sweep:=SurfaceTool.new()
		sweep.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 73:
			var u:=k/72.
			var theta:float=(u-.473)*(2.36+.141*j)
			var feather:=pow(maxf(0.,sin(u*PI)),.461)
			for side in 2:
				var radius:float=1.182-(.519-.078*j)*(1-side)*feather
				sweep.set_uv(Vector2(u,side))
				sweep.set_normal(Vector3.BACK)
				sweep.add_vertex(Vector3(radius*sin(theta),radius*cos(theta)-.839,.073*feather))
		m.mesh=sweep.commit()
		m.material_override=paint(ARC,{"trail_length":1.032 if j<2 else .806,"sweep_end":1.761,"sweep_power":.532,"noise_strength":.681,"emission_energy":3.512})
		m.cast_shadow=0
		organ.add_child(m)
		arcs.append(m)
	cloud("spark_01",2,67,.465,Vector2(.104,.413),.38,2.47,6.231)
	cloud("star_04",5,29,.589,Vector2(.263,.263),.87,1.98,5.024)
	cloud("flare_01",1,6,.226,Vector2(.523,.512),.66,.0,1.248)
	cloud("smoke_04",4,16,.676,Vector2(.717,.693),.977,.61,2.36)
	cloud("magic_02",0,31,.469,Vector2(.221,.211),.863,1.131,3.917)
	alive=4.
	armed=true
	organ.hide()

func cloud(file:String,shape:int,n:int,lifetime:float,dims:Vector2,mask:float,slow:float,fast:float):
	var e:=GPUParticles3D.new()
	e.emitting=false
	e.one_shot=true
	e.amount=n
	e.lifetime=lifetime
	e.explosiveness=.972 if shape!=4 else .71
	e.randomness=.313
	e.cast_shadow=0
	e.fixed_fps=90
	e.local_coords=false
	e.visibility_aabb=AABB(Vector3(-4,-4,-4),Vector3(8,8,8))
	var mat:=ParticleProcessMaterial.new()
	mat.direction=Vector3(0.,1.,.0)
	mat.spread=180.
	mat.flatness=.913
	mat.initial_velocity_min=slow
	mat.initial_velocity_max=fast
	mat.gravity=Vector3(.15,.849 if shape==4 else (-5.1 if shape==2 else -1.116),0.)
	mat.damping_min=1.2
	mat.damping_max=2.175
	mat.scale_min=.321
	mat.scale_max=1.34
	mat.angle_min=-117.
	mat.angle_max=142.
	mat.angular_velocity_min=-274.
	mat.angular_velocity_max=312.
	if shape==2:mat.particle_flag_align_y=true
	e.process_material=mat
	var pass_mesh:=QuadMesh.new()
	pass_mesh.size=dims
	pass_mesh.material=paint(MOTES,{"shape":shape,"facing":int(shape==2),"ink_stamp":LENSES.stamp(file),"stamp_weight":mask,"erosion":.121 if shape==4 else .0,"noise_scroll":Vector2(.14,.361),"noise_scale":1.517,"proximity_fade":.05,"emission_energy":.371 if shape==4 else 3.614,"alpha_scale":.277 if shape==4 else 1.})
	e.draw_pass_1=pass_mesh
	organ.add_child(e)
	elements.append(e)

func play(at:Vector3,type:String,finisher:=false,emphasis:=1.):
	if not armed or not is_instance_valid(organ):return
	organ.global_position=at
	organ.global_basis=g.cam.global_basis
	mode=type
	alive=0.
	finish=finisher
	var choice:Array=PRESETS[type]
	tint=Color(choice[0])
	var second:=Color(choice[1])
	var ice:=Color(choice[2])
	size=choice[3]*emphasis*(1.28 if finish else 1.)*(.62 if g.reduced else 1.)
	answering=g.phase=="strike"
	span=.158 if answering else .468 if finish else .357
	front.visible=not g.reduced
	front.material_override.set_shader_parameter("tint",tint.lerp(second,.278))
	front.material_override.set_shader_parameter("strength",.016 if mode!="flash" else .009)
	front.material_override.set_shader_parameter("radiance",1.132 if finisher else .684)
	front.scale=Vector3.ONE*size
	for j in arcs.size():
		var arc:MeshInstance3D=arcs[j]
		var paint:ShaderMaterial=arc.material_override
		paint.set_shader_parameter("color",tint if j%2==0 else second)
		paint.set_shader_parameter("core_color",ice)
		paint.set_shader_parameter("weight",.671 if mode!="flash" else .28)
		arc.rotation.z=[-.613,2.534,.535,-2.495][j]
		if mode=="block":arc.rotation.z=.5*PI*(j+.19)
		elif mode=="chord":arc.rotation.z=[.172,3.182,-.368,2.792][j]
		elif mode=="flash":arc.rotation.z=PI*.5*j
	organ.show()
	for j in elements.size():
		var bits:GPUParticles3D=elements[j]
		bits.visible=not answering or j==0 or j==1
		if not bits.visible:continue
		if g.reduced and j!=1:continue
		if mode=="block" and j==3:continue
		if mode=="smoke" and j!=3:continue
		if j==3:
			bits.draw_pass_1.material.set_shader_parameter("alpha_scale",1.461 if mode=="smoke" else .218)
			bits.draw_pass_1.material.set_shader_parameter("emission_energy",1.196 if mode=="smoke" else .211)
			bits.process_material.scale_max=2.841 if mode=="smoke" else 1.316
		if j==2:
			bits.draw_pass_1.material.set_shader_parameter("alpha_scale",1. if mode=="flash" else .246)
			bits.process_material.scale_max=.997 if mode!="flash" else 1.212
		if mode in ["reel","burst"] and j==4:continue
		var mat:ParticleProcessMaterial=bits.process_material
		var ramp:=Gradient.new()
		ramp.colors=PackedColorArray([ice,tint if j%2==0 else second,second,Color(second,0.)])
		ramp.offsets=PackedFloat32Array([0.,.219,.492,1.])
		var hot:=GradientTexture1D.new()
		hot.gradient=ramp
		mat.color_ramp=hot
		bits.restart()
		bits.emitting=true
	step(.017)

func step(dt:float):
	if not armed or not is_instance_valid(organ) or alive>.78:return
	alive+=dt
	if alive>.78 or answering and alive>.155:
		organ.hide()
		return
	organ.global_basis=g.cam.global_basis
	var travel:=clampf(alive/span,0.,1.)
	front.material_override.set_shader_parameter("age",travel)
	front.visible=not g.reduced and travel<.997
	for j in arcs.size():
		var arc:MeshInstance3D=arcs[j]
		var offset:float=.019*j
		var t:=clampf((alive-offset)/(span*.86),0.,1.)
		arc.visible=mode!="smoke" and t>0. and t<1. and (j<2 or finish or mode in ["chord","block"])
		if not arc.visible:continue
		var amp:=size*lerpf(.614,1.046,1.-pow(1.-t,2.))
		var ripple:=.131 if mode=="block" else -.024 if mode=="chord" else .0
		arc.position=Vector3(cos(arc.rotation.z)*(.231 if j>1 else -.118)*(1.-t),sin(arc.rotation.z)*.095+ripple,.024*j)
		arc.scale=Vector3(amp,amp*(.627 if mode=="chord" else .929),amp)
		arc.material_override.set_shader_parameter("phase",t)

