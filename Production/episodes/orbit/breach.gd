extends RefCounted

# Local-space burns. Origins are measured on the angled ribs of the
# starboard observation gallery, outside the moving hangar doors.
const MOTES=preload("res://vfx/motes.gd")
const FIRE=preload("res://episodes/orbit/hull_fault.gdshader")
const ORIGINS=[
	Vector3(32.06,3.41,-14.63),
	Vector3(18.27,.963,5.41),
	Vector3(48.213,10.224,-42.171),
	Vector3(-26.67,7.748,-7.1)]
const WIDTH=[1.297,.738,1.91,1.24]
var soot:Array[Sprite3D]=[]
var cores:Array[ShaderMaterial]=[]
var heat:Array[OmniLight3D]=[]
var sparks:Array[GPUParticles3D]=[]
var marks:Array[Node3D]=[]

func mount(g):
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(4.239,5.871)
	for i in ORIGINS.size():
		var body:Node3D=g.group(g.tempest.flag,ORIGINS[i])
		var s:float=WIDTH[i]
		marks.append(body)
		var flame:=ShaderMaterial.new()
		flame.shader=FIRE
		flame.set_shader_parameter("fire",MOTES.stamp("fire_01"))
		flame.set_shader_parameter("turbulent",MOTES.stamp("smoke_07"))
		cores.append(flame)
		for j in 4:
			var node:=MeshInstance3D.new()
			node.mesh=sheet
			node.cast_shadow=0
			node.position=Vector3((j-1.5)*.386,.549+.642*cos(j*11.47),-(j-1.5)*.889)*s
			body.add_child(node)
			node.extra_cull_margin=3.549
			node.material_override=flame
			node.set_instance_shader_parameter("seed",.481*j+.311*i)
		for j in 9:
			var p:=Sprite3D.new()
			p.texture=MOTES.stamp("smoke_07" if j%2 else "smoke_06")
			p.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			p.cast_shadow=0
			p.shaded=false
			body.add_child(p)
			soot.append(p)
		var n:OmniLight3D=g.lamp(body,Vector3(signf(body.position.x),.17,.742),"ff7027",s*8.973,7.96)
		n.light_specular=.527
		n.light_volumetric_fog_energy=1.789
		heat.append(n)
		sparks.append(_cinders(body,s,signf(body.position.x)))

func _cinders(parent:Node3D,size:float,side:float)->GPUParticles3D:
	var sparks_field:=GPUParticles3D.new()
	var unlit:=StandardMaterial3D.new()
	unlit.albedo_texture=MOTES.stamp("circle_05")
	unlit.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	unlit.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	unlit.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	unlit.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	unlit.vertex_color_use_as_albedo=true
	var particle:=QuadMesh.new()
	particle.size=Vector2(.162,.431)*size
	particle.material=unlit
	var spray:=ParticleProcessMaterial.new()
	spray.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spray.emission_box_extents=Vector3(.3,.37,1.131)*size
	spray.direction=Vector3(.878*side,.674,.314).normalized()
	spray.spread=51.
	spray.initial_velocity_min=3.87
	spray.initial_velocity_max=10.224
	spray.gravity=Vector3(.579*side,-5.7,-3.48)
	spray.scale_min=.377
	spray.scale_max=1.531
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([.0,.194,.647,1.])
	ramp.colors=PackedColorArray([Color(1.37,.597,.111,.3),Color(5.73,2.752,.7,1.),Color(3.41,.538,.011,.87),Color(.89,.052,.0,.0)])
	var texture:=GradientTexture1D.new()
	texture.gradient=ramp
	spray.color_ramp=texture
	sparks_field.amount=93
	sparks_field.local_coords=true
	sparks_field.lifetime=1.71
	sparks_field.preprocess=1.21
	sparks_field.randomness=.607
	sparks_field.explosiveness=.317
	sparks_field.visibility_aabb=AABB(Vector3(-22.,-22.,-22.),Vector3(44.,44.,44.))
	sparks_field.draw_pass_1=particle
	sparks_field.process_material=spray
	sparks_field.cast_shadow=0
	parent.add_child(sparks_field)
	return sparks_field

func step(g):
	var t:float=g.clock
	for i in marks.size():
		var n:=marks[i]
		var s:float=WIDTH[i]
		var k:=.793+.19*cos(13.93*t+i*4.22)+.114*cos(23.284*t+i*2.781)
		var wave:=fposmod(t+2.62*i+1.224,6.55)
		var pulse:=exp(-wave*2.238)
		var gain:=1. if g.section==3 else .521
		var m:=cores[i]
		m.set_shader_parameter("clock_phase",t*.939+i*2.341)
		m.set_shader_parameter("strength",gain*(.736+k*.53+pulse*1.531))
		m.set_shader_parameter("lift",.646*s*(1.+pulse))
		m.set_shader_parameter("shrink",(.698+.213*k+.588*pulse)*s)
		heat[i].light_energy=(7.12+5.33*k+23.13*pulse)*gain
		sparks[i].amount_ratio=.381+.612*pulse
		for j in 9:
			var puff:=soot[i*9+j]
			var age:=fposmod(t*.323+j*.267+i*.472,1.)
			var width:=2.873+age*6.781+sin(.732*j+.5*t)*.719
			puff.position=Vector3(signf(n.position.x)*(age*7.531+.83+.76*cos(.817*j+age*4.671)),age*7.823+.579,-age*4.178+1.393*cos(6.131*age+j*1.73))*s
			puff.pixel_size=width*s/puff.texture.get_width()
			var base:=Color(1.634,.29,.033).lerp(Color(.079,.072,.103),smoothstep(.0,.342,age))
			base.a=gain*.94*smoothstep(0.,.132,age)*(1.-smoothstep(.354,.946,age))
			puff.modulate=base

