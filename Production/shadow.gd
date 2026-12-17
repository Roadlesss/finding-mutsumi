extends Node3D
## Last Bell. The articulated paper parts keep their original hinge
## positions in the .case. No visual state drives contact or player movement.
const COAT=preload("res://prologue/prefect.gdshader")
const SHADE=preload("res://prologue/projection.gdshader")
const FINISH={"Brass":1,"Foil":1,"Ultramarine":2,"Ink":2,"India":2,"Beacon":3,"Pearl":4}
const PLACES={
	"Visor":"Bodice","Cap":"Visor","Pupil":"Visor","Shutter":"Visor",
	"BowL":"Bodice","BowR":"Bodice","WingL":"Bodice","WingR":"Bodice",
	"ArmL":"Bodice","ArmR":"Bodice","CuffL":"ArmL","CuffR":"ArmR",
	"CalfL":"ThighL","CalfR":"ThighR","Rule":"CuffL"
}
const PATH:="res://set/last_bell.case"
var g
var monitor
var joints:={}
var inks:={}
var rig:Node3D
var glow:OmniLight3D
var shadow:MeshInstance3D
var matte:ShaderMaterial
var gaze_yaw:=.0
var inspection:=.0
var stepping:=.0
var investigate:=false
var step:=0.
var alert:=0.
var impact:=0.
var t_last:=-1.
var startled:=0.
var tension:=0.
var aim:=1.92
var stride:=0.
var waking:=0.
var look:=Vector2.ZERO

func build(game):
	g=game
	monitor=get_parent().get_parent()
	rig=preload("res://set/reel_stock.gd").model(PATH)
	if not rig:return
	add_child(rig)
	for m in rig.find_children("*","MeshInstance3D",true,false):
		joints[String(m.name).trim_prefix("Art_")]=m
		for j in m.mesh.get_surface_count():
			var base:=m.mesh.surface_get_material(j) as StandardMaterial3D
			var id:=base.resource_name
			if id not in inks:
				var mat:=ShaderMaterial.new()
				mat.shader=COAT
				mat.set_shader_parameter("color",base.albedo_color)
				mat.set_shader_parameter("stock",FINISH.get(id,0))
				inks[id]=mat
			m.mesh.surface_set_material(j,inks[id])
	for id in PLACES:
		joints[id].reparent(joints[PLACES[id]],true)
	rig.scale=Vector3.ONE*.001
	glow=OmniLight3D.new()
	add_child(glow)
	glow.add_to_group("task_light")
	glow.light_color=Color("ff542f")
	glow.omni_range=1.96
	glow.light_energy=.31
	shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	matte=ShaderMaterial.new()
	matte.shader=SHADE
	shadow.material_override=matte
	add_child(shadow)
	shadow.hide()

func _throw_shadow():
	# A foreshortened cutout of the chasing prefect falls into the runner's
	# path. It never goes through the lens, the upper stage or a wall.
	var pos:Vector3=monitor.shadow.position
	var gap:Vector3=g.player.position-pos
	var d:=Vector2(gap.x,gap.z).length()
	var first:bool=monitor.pressure<1.54
	shadow.visible=not monitor.is_dazed() and not monitor.trapped and monitor.chase>0 and not monitor.on_dais and d<9.8 and gap.z>.01
	if not shadow.visible:return
	var size:=minf(10.9,maxf(5.82,d+3.62))
	var dir:=Vector3(gap.x,0,gap.z).normalized()
	var up:=Vector3.UP
	var center:=Vector3(pos.x,monitor.H+.049,pos.z)+dir*(size*.485)
	shadow.global_transform=Transform3D(Basis(up.cross(dir),up,dir)*Basis.from_scale(Vector3(1.67,1.,size*.5)),monitor.to_global(center))
	matte.set_shader_parameter("tension",tension)
	matte.set_shader_parameter("warning",1. if first else .3)
	matte.set_shader_parameter("reach",(1.-smoothstep(7.5,9.8,d))*smoothstep(0.,.34,monitor.pressure))
	matte.set_shader_parameter("sway",sin(step))

func pose(time:float,frozen:bool):
	if not rig:return
	var dt:=clampf(time-t_last,.0,.1) if t_last>=0. else .025
	t_last=time
	var moving:bool=not frozen and stepping>.021 and not monitor.trapped
	var signaled:bool=investigate
	var w:=1.-exp(-dt*16.)
	var awake:=1.-smoothstep(.02,.88,monitor.pressure) if monitor.chase>0 else 0.
	waking=lerpf(waking,awake,w)
	stride=lerpf(stride,clampf(stepping*.369,.0,1.) if moving else .0,w)
	var stun:bool=frozen and not signaled
	startled=lerpf(startled,1. if stun else 0.,w)
	alert=monitor.windup
	impact=monitor.strike
	# Windup and impact are consecutive clocks. Blend through the exact hit
	# pose instead of dropping the lifted hand for one frame at the boundary.
	var lunge:=smoothstep(.79,.983,alert)+smoothstep(.0,.61,impact)
	var retreat:=lunge*(1.-smoothstep(.52,1.,impact)) if impact>0. else 0.
	tension=smoothstep(.005,.77,alert)*(1.-lunge)
	step+=dt*minf(13.46,stepping*3.26)*(1.-.86*tension)
	var beat:=step
	var running:=stride*(1.-.91*tension)*(1.-.83*lunge)
	var breath:=sin(time*2.51)*.044
	var glance:=Vector2.ZERO
	if not frozen:
		var side:=clampf(angle_difference(monitor.shadow.rotation.y,gaze_yaw),-.681,.681)
		var scan:float=.111*sin(time*3.1)*(1.-stride) if monitor.chase==0 else .0
		glance=Vector2(side+scan,.102+(.146 if signaled else -.027*cos(time*1.44)))
	look=look.lerp(glance,w)
	var recoil:=.12*startled*sin(time*36.)
	joints.Bodice.rotation=Vector3(.09*running+.19*lunge-.16*tension+.19*startled+.46*waking,.11*sin(beat)*running-.36*tension+.16*lunge+.36*retreat,.07*cos(beat)*running+.18*tension-.075*lunge)
	joints.Bodice.position.y=1190.-41.*absf(cos(beat))*running-92.*lunge-77.*waking
	joints.Visor.rotation=Vector3(look.y-.04+breath-.27*startled-.18*lunge,look.x+.19*tension-.18*retreat,.114*sin(time*1.77)-.27*tension+.31*startled+recoil+(.37 if signaled else .0))
	joints.Cap.rotation=Vector3(-.079+breath-.14*retreat,.128,.064-.09*startled)
	joints.Mantle.rotation=Vector3(.017+.19*running+.078*tension,.145*sin(beat)*running,.053*sin(time*4.1))
	# The inspector stoops into the slit, keeping its view facing out
	# while the hinged shoulders move. No change to sight tests or grace.
	if inspection>.001:
		joints.Bodice.rotation.x+=.548*inspection
		joints.Visor.rotation.x-=.472*inspection
		joints.Visor.rotation.y*=1.-inspection
		joints.Bodice.position.y-=inspection*clampf((joints.Pupil.global_position.y-3.139)*1000.,.0,527.)
	var blink:=.99*smoothstep(.97,1.,sin(time*2.45))*(1.-tension)*(1.-inspection)
	joints.Pupil.scale=Vector3(1.-.44*tension,.99-.86*blink,.99)
	joints.Pupil.position.x=24.*look.x+14.*recoil
	joints.Shutter.rotation.z=.216*time+1.86*tension+startled*sin(time*16.)*.4
	joints.Shutter.scale=Vector3.ONE*(1.+.133*tension-.08*startled)
	var energy:=clampf(tension+.59*lunge+.237*waking+.714*inspection,0.,1.)
	for id in ["Beacon","Pearl"]:
		inks[id].set_shader_parameter("light",energy)
		inks[id].set_shader_parameter("dazed",startled)
	glow.position=to_local(joints.Pupil.global_position)+Vector3.BACK*.13
	glow.light_energy=(.26+1.81*energy)*(1.-startled)
	for id in ["L","R"]:
		var s:float=-1. if id=="L" else 1.
		var phase:=s*sin(beat)*running
		var flow:=sin(time*6.6+s)
		joints["Thigh"+id].rotation.x=.534*phase-.199*running-.739*inspection
		joints["Calf"+id].rotation.x=.12*running+maxf(0.,phase)*.64+1.476*inspection
		joints["Wing"+id].rotation=Vector3(-.147-.135*running,.16*s,s*(.051+.084*flow+.542*tension+.266*waking-.225*startled))
		joints["Bow"+id].rotation=Vector3(-.19-.108*flow-.33*tension+.17*lunge,.039*s,s*(.037+.19*tension))
		joints["Arm"+id].rotation=Vector3(-.24-.41*phase-.134*tension,.083*s,s*(.309+.066*flow+.51*tension+.33*startled))
		joints["Cuff"+id].rotation=Vector3(-.577-.267*phase+.391*startled,0.,-.096*s)
	# Raise the folding rule high then sweep across the runner at chest height.
	# Contact and grace remain solely on the existing school.gd clock.
	var lift:=smoothstep(.075,.71,alert)*(1.-lunge)
	joints.ArmL.rotation=Vector3(-.17+.22*sin(beat)*running-1.02*lunge,.071+.136*lunge,-.41-1.136*lift-.14*lunge+.52*retreat+.202*startled)
	joints.CuffL.rotation=Vector3(-.46-.52*lift-.124*lunge,.055,.17-.23*lift)
	if impact<=0. and alert<.85:
		var target:=to_local(g.player.global_position)-Vector3(-.344,1.44,1.038)
		aim=1.571+clampf(atan2(target.x,maxf(.51,target.z)),-.73,.73)
	var course:=lerpf(.134+.51*running,aim,lunge)+.81*retreat
	var angle:=Vector3(.047,course,.08+.034*sin(time*4.)-.629*lift+.32*startled-.12*lunge)
	joints.Rule.global_basis=global_basis*Basis.from_euler(angle)*Basis.from_scale(Vector3.ONE*.001)
	_throw_shadow()
