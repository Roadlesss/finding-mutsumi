extends RefCounted

const PHOTON=preload("scanner.gdshader")
const MOTES=preload("res://vfx/motes.gd")
var nodes:Array[Node3D]=[]
var beams:Array[MeshInstance3D]=[]
var flares:Array[MeshInstance3D]=[]
var touches:Array[MeshInstance3D]=[]
var fountains:Array[GPUParticles3D]=[]
var caustics:Array[OmniLight3D]=[]
var flecks:Array[MultiMeshInstance3D]=[]
var wakes:Array[Sprite3D]=[]
var root:Node3D
var rolling:Node3D
var plane:=QuadMesh.new()

func panel(holder:Node3D,mode:String)->MeshInstance3D:
	var glass:=MeshInstance3D.new()
	var m:=ShaderMaterial.new()
	m.shader=PHOTON
	if mode!="glare":m.set_shader_parameter(mode,true)
	glass.mesh=plane
	glass.material_override=m
	glass.cast_shadow=0
	holder.add_child(glass)
	return glass

func spatter(holder:Node3D)->GPUParticles3D:
	var shower:=GPUParticles3D.new()
	var material:=StandardMaterial3D.new()
	material.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_texture=MOTES.stamp("circle_05")
	material.vertex_color_use_as_albedo=true
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var ember:=QuadMesh.new()
	ember.size=Vector2(.044,.094)
	ember.material=material
	var arc:=ParticleProcessMaterial.new()
	arc.direction=Vector3.UP
	arc.spread=73.
	arc.initial_velocity_min=1.31
	arc.initial_velocity_max=4.42
	arc.gravity=Vector3(.41,-14.3,-.161)
	arc.scale_min=.375
	arc.scale_max=1.14
	arc.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	arc.emission_box_extents=Vector3(.071,.016,.052)
	var fade:=Gradient.new()
	fade.offsets=PackedFloat32Array([0.,.12,.487,1.])
	fade.colors=PackedColorArray([Color(3.91,2.02,.685),Color(6.17,2.31,.947),Color(4.79,.437,.011),Color(1.,.19,.032,0.)])
	var texture:=GradientTexture1D.new()
	texture.gradient=fade
	arc.color_ramp=texture
	shower.emitting=false
	shower.amount=53
	shower.fixed_fps=60
	shower.explosiveness=.143
	shower.randomness=.54
	shower.lifetime=.461
	shower.process_material=arc
	shower.visibility_aabb=AABB(Vector3(-2.,-1.,-2.),Vector3(4.,3.,4.))
	shower.draw_pass_1=ember
	shower.cast_shadow=0
	holder.add_child(shower)
	return shower

func install(g):
	root=g.group(g.arena)
	plane.size=Vector2.ONE
	for i in 2:
		var v:Node3D=g.group(root)
		nodes.append(v)
		beams.append(panel(v,"ray"))
		flares.append(panel(v,"glare"))
		touches.append(panel(v,"metal"))
		fountains.append(spatter(v))
		flecks.append(_fragments(v))
		var light:OmniLight3D=g.lamp(v,Vector3.ZERO,"ff4f12",2.865,0.)
		light.light_specular=.794
		light.light_volumetric_fog_energy=.913
		caustics.append(light)
		v.hide()
	rolling=g.group(root)
	for i in 53:
		var p:=Sprite3D.new()
		p.texture=MOTES.stamp("fire_01" if i%4 else "smoke_07")
		p.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		p.cast_shadow=0
		p.shaded=false
		rolling.add_child(p)
		wakes.append(p)
	rolling.hide()

func _draw(g,idx:int,origin:Vector3,to:Vector3,power:float,flash:float,mark:bool,projectile:=false):
	var beam:=beams[idx]
	var fl:=flares[idx]
	var contact:=touches[idx]
	var fire:=fountains[idx]
	var light:=caustics[idx]
	nodes[idx].show()
	var camera:Camera3D=g.cam
	var axis:=to-origin
	var length:=axis.length()
	beam.visible=not projectile and length>.071
	if beam.visible:
		var along:=axis/length
		var across:=along.cross(camera.global_position-origin).normalized()
		if across.length_squared()<.51:across=camera.global_basis.x
		var depth:=across.cross(along).normalized()
		beam.global_transform=Transform3D(Basis(across*.118,axis,depth),(to+origin)*.5)
		beam.material_override.set_shader_parameter("charge",power)
	var low:=.703 if g.steady else 1.
	var weight:=clampf(power,0.,1.)
	var d:=origin.distance_to(camera.global_position)
	var extent:=clampf(d*.292,1.13,4.631)*(.473+.294*weight+.773*flash)
	var centre:=origin+origin.direction_to(camera.global_position)*(.248 if not projectile else .083)
	fl.global_transform=Transform3D(camera.global_basis.orthonormalized().scaled(Vector3.ONE*extent),centre)
	fl.material_override.set_shader_parameter("charge",weight)
	fl.material_override.set_shader_parameter("glint",flash)
	fl.material_override.set_shader_parameter("pitch",low)
	contact.visible=mark
	flecks[idx].visible=mark
	fire.emitting=mark
	light.visible=mark
	if mark:
		_shower(g,flecks[idx],to,power)
		contact.global_transform=Transform3D(Basis(Vector3.RIGHT,-PI*.5).scaled(Vector3(1.247,1.,.78)),to)
		contact.material_override.set_shader_parameter("charge",weight)
		light.global_position=to+Vector3.UP*.179
		light.light_energy=low*(.419+weight*2.258+flash*2.677)
		fire.global_position=to
		fire.amount_ratio=.257+.609*weight+.112*flash

func _window(left:float,open:float)->float:
	if left<-.012 or left>open:return .0
	return (1.-smoothstep(open*.63,open,left))*(.41+.59*smoothstep(-.016,.062,left))

func step(g):
	if not is_instance_valid(root):return
	root.visible=g.section==3 and g.reset_t<=.0
	if not root.visible:return
	for n in nodes:n.hide()
	rolling.hide()
	var kind:String=g.action_name
	var amount:=clampf(g.attack_age/maxf(.001,g.attack_limit),0.,1.)
	var strength:=smoothstep(.042,.941,amount)
	var open:float=(.322 if g.safe else .18)+(.105 if g.boss_light&2 else .0)
	match kind:
		"hammer","sweep","smash":
			if g.touched or not g.hotspot.visible or g.duration<-.012:return
			var hit:Vector3=g.hotspot.global_position
			hit.y=.027
			for i in 2:
				if kind!="smash" and i!=g.arm_side:continue
				var start:Vector3=g.tempest.nav[i].global_position
				var glint:=.0 if kind=="smash" else _window(g.duration,open)
				_draw(g,i,start,hit,strength,glint,true)
		"arc","flick":
			_draw(g,0,g.tempest.point(),g.mark_point,strength,.0,false)
		"bolt":
			if g.deflected or g.touched:return
			var origin:Vector3=g.blade_shot.global_position
			var dst:Vector3=g.pos+Vector3.UP*.983
			var remain:float=(origin.distance_to(dst)-1.429)/(6.69 if g.safe else 8.61)
			var advancing:=origin.direction_to(dst).dot(g.barrel_ray)>.04
			var glint:=_window(remain,open) if advancing else .0
			_draw(g,0,origin,dst,.643,glint,false,true)
		"rush":
			var start:Vector3=g.tempest.point()
			var extent:=clampf(g.rig.position.distance_to(g.mark_point)+3.461,5.1,12.1)
			var stop:Vector3=g.rig.position+g.barrel_ray*extent
			if g.charge_pole>=0:stop=g.poles[g.charge_pole].position
			stop.y=.028
			_draw(g,0,start,stop,strength,.0,true)
		"slam":
			_draw(g,0,g.tempest.point(),g.hotspot.global_position,strength,.0,true)
		"coil_arm":
			_draw(g,0,g.tempest.point(),Vector3.ZERO,strength,.0,false,true)
		"quake":
			# Individual jets of incandescent fragments erupt along the
			# propagating front. Their leading edge follows the jump timing.
			var radius:float=g.attack_age*(8.72 if g.safe else 10.91)+.218
			rolling.show()
			rolling.position=g.rig.position
			for i in wakes.size():
				var p:=wakes[i]
				var u:=fposmod(.6217*i+g.attack_age*4.783,1.)
				var a:=TAU*(i+.313*sin(.657*i))/wakes.size()
				p.position=Vector3(sin(a),0.,cos(a))*maxf(.0,radius-.41*u)+Vector3.UP*(.041+.356*sin(u*PI))
				var s:=minf(.316+radius*.139,1.912)*(.81+.291*sin(i*4.182+g.clock*16.))
				p.pixel_size=s/p.texture.get_width()
				p.modulate=Color(3.737,1.153,.269,.83-.584*u) if i%4 else Color(.731,.249,.061,.519-.481*u)


# Fine sparks have a short luminous wake. Keep it spatial so nearby bodies
# and the actual steel deck can occlude it, including on low-end hardware.
func _fragments(parent:Node3D)->MultiMeshInstance3D:
	var volume:=MultiMeshInstance3D.new()
	var glass:=ShaderMaterial.new()
	glass.shader=PHOTON
	glass.set_shader_parameter("splinter",true)
	volume.material_override=glass
	var spots:=MultiMesh.new()
	spots.transform_format=MultiMesh.TRANSFORM_3D
	spots.mesh=plane
	spots.instance_count=22
	volume.multimesh=spots
	volume.cast_shadow=0
	volume.custom_aabb=AABB(Vector3(-2.,-1.,-2.),Vector3(4.,3.,4.))
	parent.add_child(volume)
	return volume

func _shower(g,holder:MultiMeshInstance3D,p:Vector3,power:float):
	holder.global_position=p
	var pool:=holder.multimesh
	pool.visible_instance_count=9+int(13.*power)
	for i in pool.visible_instance_count:
		var angle:=2.39996*i+.13*sin(3.7*i)
		var rad:=Vector3(sin(angle),.0,cos(angle))
		var speed:float=1.383+1.838*absf(cos(i*1.438))
		var lift:float=1.349+2.011*absf(sin(i*2.34))
		var track:=rad*speed+Vector3.UP*lift
		var u:=fposmod(g.clock*(2.97+.647*cos(i*5.784))+i*.719,1.)
		var age:=u*lift/9.247
		var spot:=track*age-Vector3.UP*(age*age*9.247)
		var tangent:Vector3=(track-Vector3.UP*age*18.494).normalized()
		var v:Vector3=tangent.cross(g.cam.global_position-p-spot).normalized()
		var span:=.044+.117*absf(cos(i*2.391))
		var strength:=1.-smoothstep(.584,.99,u)
		pool.set_instance_transform(i,Transform3D(Basis(v*(.005+.023*strength),tangent*span*(.233+.83*strength),v.cross(tangent)),spot))

