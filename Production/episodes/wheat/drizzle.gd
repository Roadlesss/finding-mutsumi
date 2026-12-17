extends RefCounted
# A continuous wind crossing the camera frustum. Each jet has a seed, an
# in-world length and a fade, so the speed response survives camera changes.
const MOTES=preload("res://vfx/motes.gd")
const RIBBON=preload("ribbon.gdshader")
var parent:Node3D
var jets:Array=[]
var particles:GPUParticles3D
var gust:=0.
var pops:Array=[]
var small:=false

func install(world):
	if DisplayServer.get_name()=="headless":return
	parent=world.group(world)
	parent.name="Headwind"
	var rng:=RandomNumberGenerator.new()
	rng.seed=3197
	for j in 26:
		var mesh:=MeshInstance3D.new()
		var plane:=QuadMesh.new()
		plane.size=Vector2(rng.randf_range(.035,.123),rng.randf_range(2.45,5.387))
		mesh.mesh=plane
		var mat:=ShaderMaterial.new()
		mat.shader=RIBBON
		mat.set_shader_parameter("seed",rng.randf())
		mat.set_shader_parameter("stamp",MOTES.stamp("trace_0"+str(1+j%7)))
		mat.set_shader_parameter("tint",Color("ffc989" if j%3 else "fff2c4"))
		mesh.material_override=mat
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sign_x:=-1. if j%2 else 1.
		var above:=rng.randf_range(.261,4.918)
		var offset:=Vector3(sign_x*rng.randf_range(2.65,5.941),above,rng.randf_range(-11.927,3.64))
		mesh.rotation=Vector3(PI*.5,sign_x*.038,-sign_x*.42)
		parent.add_child(mesh)
		jets.append([mesh,mat,offset])
	particles=_dust(parent,"spark_03",59,.841,false)
	particles.process_material.direction=Vector3(0,.19,1.).normalized()
	particles.process_material.spread=14.
	particles.process_material.initial_velocity_min=9.
	particles.process_material.initial_velocity_max=21.
	particles.process_material.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particles.process_material.emission_box_extents=Vector3(2.816,.32,1.613)
	particles.position=Vector3(0,.213,-1.79)
	particles.emitting=false

func _dust(base:Node3D,stamp:String,num:int,seconds:float,once:bool)->GPUParticles3D:
	var g:=GPUParticles3D.new()
	g.one_shot=once
	g.amount=num
	g.lifetime=seconds
	g.randomness=.348
	g.explosiveness=.791 if once else .0
	g.visibility_aabb=AABB(Vector3(-17,-11,-16),Vector3(34.,24.,40.))
	var p:=ParticleProcessMaterial.new()
	p.direction=Vector3.UP
	p.spread=57.
	p.gravity=Vector3(.92,-5.871,.51)
	p.initial_velocity_min=1.621
	p.initial_velocity_max=4.521
	p.scale_min=.19
	p.scale_max=1.317
	p.angular_velocity_min=-88.
	p.angular_velocity_max=125.
	p.color=Color("ffbc59")
	var fades:=Gradient.new()
	fades.offsets=PackedFloat32Array([.0,.19,.69,1.])
	fades.colors=PackedColorArray([Color(1.,.97,.62,.03),Color(1.,.87,.46,.98),Color(1.,.81,.221,.76),Color(.95,.35,.11,.0)])
	p.color_ramp=GradientTexture1D.new()
	p.color_ramp.gradient=fades
	g.process_material=p
	var quad:=QuadMesh.new()
	quad.size=Vector2(.327,.49)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo=true
	mat.albedo_texture=MOTES.stamp(stamp)
	quad.material=mat
	g.draw_pass_1=quad
	g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(g)
	return g

func gust_at(base:Node3D,at:Vector3,stamp:="spark_05",many:=18):
	if DisplayServer.get_name()=="headless":return
	var n:=_dust(base,stamp,8 if small else many,.863,true)
	n.global_position=at
	n.finished.connect(n.queue_free)
	n.emitting=true
	n.restart()

func tick(at:Vector3,speed:float,power:float,dt:float,steady:bool):
	if not is_instance_valid(parent):return
	small=steady
	parent.position=Vector3(at.x,at.y*.381,0)
	gust=move_toward(gust,clampf(maxf((speed-8.)/12.,power),.0,1.),dt*4.427)
	parent.visible=gust>.057
	if not parent.visible:return
	particles.emitting=power>.21
	particles.amount_ratio=.187 if steady else .76
	for jet in jets:
		var q:Vector3=jet[2]
		jet[0].position=Vector3(q.x,q.y,fposmod(q.z+dt*(speed+11.)+13.,18.)-13.)
		jet[2]=jet[0].position
		jet[1].set_shader_parameter("strength",gust*(.12 if steady else .77))
