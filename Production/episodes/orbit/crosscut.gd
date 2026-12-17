extends RefCounted
# One exchange at the first grounded, perfect close counter of this encounter.
# The normal parry has already earned poise. Only the *bonus* depends on this beat.
const SPAN:=1.432
const RELEASE:=.527
var spent:=false
var age:=.0
var exit_age:=-1.
var taps:=0
var cost:=3
var last:=-2.
var won:=false
var eye:=Transform3D.IDENTITY
var lens:=62.
var focus:=Vector3.ZERO
var along:=Vector3.BACK
var cross_axis:=Vector3.RIGHT
var side:=1.
func reset(g):
	if g.clash_live:
		g.cam.global_transform=eye
		g.cam.fov=lens
		g.clash_live=false
	spent=false
	exit_age=-1.
	won=false
	taps=0

func begin(g):
	g._restore_lens()
	g.clash_live=true
	spent=true
	age=.0
	last=-2.
	exit_age=-1.
	won=false
	taps=0
	cost=2 if g.safe else 3
	eye=g.cam.global_transform
	lens=g.cam.fov
	along=g._toward(g.rig.position,g.pos)
	cross_axis=Vector3.UP.cross(along)
	side=1. if cross_axis.dot(g.pos)<.0 else -1.
	# Look in from the open side of the platform.
	if absf(cross_axis.dot(g.pos))<4.2:side=1.
	focus=g.pos+Vector3.UP*1.088-along*.605
	g.parry_punch=.0
	g.hit_pause=.0
	g.shake=.0
	g.lock=.21
	g.stride_v=Vector3.ZERO
	g.jump_hold=.0
	g.queued_t=.0
	g.axe_time=.0
	g.action_cd=.0
	g.hotspot.hide()
	g.cue_t=.0
	g.tempest.reflection_side=g.arm_side
	_stage(g)

func react(g,e:InputEvent):
	if exit_age>=.0 or age>=SPAN or age-last<.058:return
	# is_action_pressed ignores OS autorepeat; only an actual new downbeat counts.
	if not (e.is_action_pressed("action") or e.is_action_pressed("jump")):return
	last=age
	taps+=1
	g.sfx("snap" if taps<cost else "guard")
	if g.ions.active:g.ions.particles(g.ions.focus,"b5fbff",5 if taps<cost else 18,.683)
	if taps>=cost:
		won=true
		exit_age=.0
		g.glow_pulse=.28 if g.steady else .64

func recoil()->float:
	var time:=age-last
	return sin(clampf(time/.18,.0,1.)*PI)
func pose_frame()->float:
	var charge:=float(taps)/float(cost)
	return 11.5+1.67*sin(age*9.)+3.1*charge+4.94*recoil()+13.*smoothstep(.0,.249,exit_age)
func _stage(g):
	var travel:=smoothstep(.0,SPAN,age)
	var pressure:=recoil() if not g.steady else .0
	var fling:=smoothstep(.0,.209,exit_age) if won else .0
	var relax:=smoothstep(.218,RELEASE,exit_age)
	var track:float=.0 if g.steady else travel-.25*pressure
	var offset:=cross_axis*side*(3.456-.388*track+.39*fling)-along*(.45+.47*track+.123*pressure)
	var target:=focus-along*(.103*track+.354*fling)+Vector3.UP*.047*pressure
	var point:=focus+offset-Vector3.UP*(.113+.136*track)
	var shot:=Transform3D(Basis.looking_at(target-point),point)
	g.cam.global_transform=shot.interpolate_with(eye,relax)
	g.cam.fov=lerpf(47.8-2.3*track+5.4*fling,lens,relax)
	g.sword_light.light_energy=1.12+.62*pressure+.8*fling
	g.hinge.scale.y=1.03+.164*pressure+.18*fling
	if g.ions.active:
		# The live emitter and the contact sprite are both tied to the animated
		# socket. Advance the reflected pulse up the arc only on release.
		var phase:=.157+.031*sin(age*23.)+.092*float(taps)/float(cost)
		if exit_age>=.0:phase=lerpf(phase,1.,smoothstep(.0,.275,exit_age))
		g.ions.decay=g.ions.duration*(1.-phase)

func step(g,dt:float):
	age+=dt
	if exit_age<.0:
		if age>=SPAN:exit_age=.0
	else:exit_age+=dt
	g.lock=.21
	_stage(g)
	if exit_age<RELEASE:return
	g.clash_live=false
	g.cam.global_transform=eye
	g.cam.fov=lens
	g.invul=.253
	g.jump_hold=.0
	g.shake=.0
	g.burst_time=.163
	if won or g.poise>=100.:
		g.poise=.0
		g._windup("down",3.37)
		if won:
			g.shake=.057 if not g.steady else .0
			g.spark(g.spine.global_position,g.BRASS,21)
