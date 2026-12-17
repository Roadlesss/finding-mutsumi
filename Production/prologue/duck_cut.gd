extends RefCounted
## A single chance at a live contact in each route segment. The normal
## seek, locker, dais and tape rewind logic own all other outcomes.
const WINDOW=.643
const EXIT=.724
var live:=false
var age:=0.
var choice:=""
var allow_flash:=false
var phase:=-1.
var spent:={}
var basis0:=Basis.IDENTITY
var feel:=0.
var rise:=0.
var way:=Vector3.ZERO
var start:=Vector3.ZERO
var start_view:=Transform3D.IDENTITY
var start_fov:=0.
var travel:=0.
var tilt:=1.

func begin(q)->bool:
	var s=q.s
	var g=q.g
	var a=s.pursuit
	var part=a.part_id()
	if live or q.caught>=.0 or q.locker_active or g.rewinding or not q.blackout or s.on_dais or s.trapped or spent.has(part):return false
	spent[part]=true
	live=true
	age=.0
	choice=""
	phase=-1.
	allow_flash=g.flags.has("camera") and a.freeze<=.0 and q.vigil.safe_id!=6
	start=g.player.global_position
	start_view=g.cam.transform
	start_fov=g.cam.fov
	basis0=g.cam.global_basis
	g.lens=false
	g.target=-1
	g.sliding=.0
	g.duck_buffer=.0
	g.buffer=.0
	g.player.velocity=Vector3.ZERO
	q.hand.want=false
	q.hand.hands.hide()
	s.props.quiet()
	s.strike=.0
	a.speed=.0
	a.moving_lamp.light_energy=.36
	g.sounds.point(s.shadow,"page3",-3.4,.568,8.)
	g.record("prefect:last_second:"+str(part))
	return true

func handle(e:InputEvent):
	if phase>=.0 or choice!="":return
	if e.is_action_pressed("crouch"):choice="fold"
	elif allow_flash and e.is_action_pressed("photo"):choice="light"

func _route(q):
	var g=q.g
	var actor:CharacterBody3D=g.player
	g.low=true
	g.capsule.height=.96
	g.actor_shape.position.y=.48
	var away:Vector3=start-q.s.shadow.global_position
	away.y=.0
	if away.length_squared()<.001:away=actor.global_basis.z
	away=away.normalized()
	var right=away.cross(Vector3.UP)
	var best=-1.
	var body=actor.global_transform
	body.origin+=Vector3.UP*.03
	# Test the whole crouching capsule and the landing floor. Prefer a
	# clear lateral path, then a retreat, then a stationary duck in a nook.
	way=Vector3.ZERO
	var select=Input.get_axis("left","right")
	for dir in [(right+.35*away).normalized(),(-right+.35*away).normalized(),away]:
		var ahead:Vector3=dir*1.77
		var report=KinematicCollision3D.new()
		if actor.test_move(body,ahead,report,.002):
			ahead=dir*maxf(0.,report.get_travel().dot(dir)-.079)
		for cut in [1.,.66,.32]:
			var step:Vector3=ahead*cut
			var next=body
			next.origin+=step
			if not actor.test_move(next,Vector3.DOWN*.205):continue
			if absf(q.s.pursuit.nav.elevation(next.origin.x,next.origin.z)-start.y)>.204:continue
			var grade=step.length()*(1.+.191*step.normalized().dot(actor.global_basis.x)*select+.14*absf(dir.dot(right)))
			if grade>best:best=grade;way=step
			break
	tilt=-1. if way.dot(actor.global_basis.x)<.0 else 1.
	travel=.0

func _reply(q):
	var s=q.s
	var g=q.g
	var a=s.pursuit
	var lit=choice=="light"
	phase=.0
	rise=g.cam.position.y
	feel=g.cam.fov
	basis0=g.cam.global_basis
	if lit:
		g.sfx("snap")
		g.flash=1.
		q.charges+=1
		q.muted=.396
		q.battery=maxf(.02,q.battery-.062)
		a.freeze=a.charge_length()
		a.exposures+=1
		g.record("prefect:blind")
	g.sfx("paper")
	g.sounds.point(s.shadow,"growl",-12.5,.728,14.)
	_route(q)
	s.stunned=2.267 if lit else 1.206
	s.windup=.0
	s.missed=1.49
	a.safe=s.stunned+.53
	a.alert=.0
	g.record("prefect:break_"+choice)

func _clear(q):
	var g=q.g
	live=false
	g.cam.transform=start_view
	g.cam.position.y=minf(.723,start_view.origin.y)
	g.cam.fov=minf(start_fov,64.)
	g.player.velocity=Vector3.ZERO
	g.kick=.197
	g.sliding=.089
	g.flash=.0
	q.s.strike=.0
	q.hand.want=true
	q.hand.held=.0
	q.hand.hands.show()
	q.fringe.light_energy=.343
	if q.image_mat:q.image_mat.set_shader_parameter("grab",.0)
	g.record("prefect:freed")

func tick(q,dt:float):
	var s=q.s
	var g=q.g
	var cam:Camera3D=g.cam
	var reduced=bool(g.controls.prefs.reduced)
	age+=dt
	q.since+=dt
	q.elapsed+=dt
	q.tape.sample(q,dt)
	var pupil:Vector3=s.silhouette.joints.Pupil.global_position
	var near:Vector3=cam.global_position-s.shadow.global_position
	var turn=atan2(near.x,near.z)
	s.shadow.rotation.y=lerp_angle(s.shadow.rotation.y,turn,1.-exp(-dt*13.))
	s.silhouette.gaze_yaw=s.shadow.rotation.y
	s.silhouette.stepping=.0
	s.silhouette.inspection=.0
	if phase<.0:
		var close=smoothstep(.0,.325,age)
		var beat=clampf(age/WINDOW,.0,1.)
		var eye:Vector3=pupil-cam.global_position
		if eye.length_squared()>.001 and absf(eye.normalized().y)<.993:
			cam.global_basis=basis0.slerp(Basis.looking_at(eye.normalized()),close)
		cam.fov=lerpf(start_fov,55. if reduced else 48.,close)
		s.strike=.174+.33*beat
		s.silhouette.pose(s.clock+age*.246,false)
		s.warning.light_energy=1.445+.583*beat
		q.fringe.light_energy=.831
		if q.image_mat:
			q.image_mat.set_shader_parameter("tear",(.097 if reduced else .497)*smoothstep(.0,.119,age)*(1.-smoothstep(.211,.624,age)))
			q.image_mat.set_shader_parameter("grab",(.174+beat*.183)*close)
			q.image_mat.set_shader_parameter("clock",q.since)
		if choice!="" and age>.131:_reply(q)
		elif age>=WINDOW:
			live=false
			q.capture()
		return
	phase+=dt
	var t=minf(1.,phase/EXIT)
	var sweep=smoothstep(.04,.92,t)
	var filmed=sin(PI*t)
	var lit=choice=="light"
	var flash=(1.-smoothstep(.0,.284,t)) if lit else .0
	var step=way*(sweep-travel)
	travel=sweep
	if step.length_squared()>.0000001:g.player.move_and_collide(step)
	var roll=sin(PI*smoothstep(.0,1.,t))
	cam.position.y=lerpf(rise,.694,smoothstep(.0,.375,t))-.191*filmed
	cam.global_basis=basis0.slerp(g.player.global_basis*start_view.basis,smoothstep(.0,.952,t))
	cam.rotate_object_local(Vector3.BACK,tilt*roll*(.078 if reduced else .819))
	cam.rotate_object_local(Vector3.RIGHT,filmed*(-.046 if reduced else -.238))
	cam.fov=lerpf(feel,61.,sweep)+filmed*(1. if reduced else 6.)
	g.flash=flash
	s.strike=1.-smoothstep(.0,.52,t)
	s.silhouette.pose(s.clock+age*1.26,true)
	s.warning.light_energy=.115
	s.pursuit.moving_lamp.light_energy=.0
	q.fringe.light_energy=.22+flash*3.78
	q.beamlight.light_energy=1.195+flash*(2.38 if reduced else 10.832)
	if q.image_mat:
		q.image_mat.set_shader_parameter("grab",.113*filmed)
		q.image_mat.set_shader_parameter("tear",(.018 if reduced else .237)*filmed)
		q.image_mat.set_shader_parameter("clock",q.since)
	if t>=1.:_clear(q)

func draw(q,c,dim:Vector2):
	var g=q.g
	var u=minf(dim.x/1920.,dim.y/1080.)
	var center=dim*Vector2(.5,.696)
	var c0=Color("b5efe3")
	var red=Color("ff8c78")
	if phase>=.0:
		var pulse=1.-smoothstep(.0,EXIT*.488,phase)
		if choice=="light" and pulse>.0:c.draw_rect(Rect2(Vector2.ZERO,dim),Color(c0,pulse*(.146 if g.controls.prefs.reduced else .441)))
		return
	var timeleft=1.-clampf(age/WINDOW,.0,1.)
	var urgency=smoothstep(.487,.917,1.-timeleft)
	var pa=c0.lerp(red,urgency)
	var side=204. if allow_flash else 103.
	var base=center+Vector2.DOWN*33.*u
	var width0=side*u
	var pen=maxf(1.,1.52*u)
	var dim0=Color(.021,.051,.062,.741)
	# The two exposure scales close on the split in the tape.
	for j in [-1.,1.]:
		var line=Vector2(j*width0,0.)
		var pin=base+line*timeleft
		c.draw_line(base,base+line,dim0,4.*pen)
		c.draw_line(base,pin,pa,pen*1.56,true)
		c.draw_line(pin-Vector2.UP*3.*pen,pin+Vector2.UP*3.*pen,pa,pen,true)
		for k in range(1,9):
			var spot=base+line*k/8.
			c.draw_line(spot,spot+Vector2.DOWN*pen*(4. if k%2==0 else 2.),Color(pa,.612),pen)
	for i in (2 if allow_flash else 1):
		var pos=center+(Vector2((-1. if i==0 else 1.)*107.,0.)*u if allow_flash else Vector2.ZERO)
		var action="photo" if i else "crouch"
		var msg=g.host.line("key.2.stun" if i else "key.2.sky_duck")
		var text=g.prompt_label(action)+"   "+msg
		g.overlay.caption(text,pos,maxi(13,roundi(27.*u)),pa)
