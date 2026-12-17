extends "res://episodes/wheat/pace_car.gd"
# The tyre heading, direction of travel and camber are independent. A handbrake
# turn increases yaw but initially preserves the velocity across the chicane.
var active:=false
var won:=false
var distance:=0.
var lane:=0.
var yaw:=0.
var slip:=0.
var bank:=0.
var gas:=0.
var clock:=0.
var camera_d:=0.
var burn:=0.
var lap:=-1.
var boosts:=0
var scrapes:=0
var curb:=.0
var stalled:=false
var tread_d:=0.
var facing:=Vector3.ZERO
var passed:=false
var snap:Transform3D
var race_end:=0.

func mount(game):
	active=false
	create(game)
	race_end=curve.length-27.
func _set_backcloth(game,m:float):
	# The harbour flats part on fly wires. The chase occupies a real strip of 
	# deck above the water, with all scaffolding clear of wheels and camera.
	game.city_panels.position.z=-56.863*smoothstep(.0,31.,m)*(1.-smoothstep(302.,357.,m))
	game.stage_cranes.position.y=-26.73*smoothstep(.0,19.,m)*(1.-smoothstep(curve.length-9.,curve.length,m))
	game.west_set.position.y=-7.614*smoothstep(217.,279.,m)*(1.-smoothstep(323.,359.,m))
func release(game):
	if not active:return
	active=false
	_set_backcloth(game,.0)
	show_time(false)

func fork(game)->bool:
	if game.salt_x<SWITCH or game.salt_x>SWITCH+2.381 or game.salt_z> -3.117:return false
	active=true
	won=false
	clock=.0
	distance=clampf(game.salt_x-SWITCH,.0,2.4)
	camera_d=11.215
	lane=clampf(game.salt_z-POINTS[0].z,-.633,.53)
	yaw=.0
	slip=.0
	bank=.0
	burn=.0
	gas=maxf(8.116,game.throttle)
	lap=-1.
	scrapes=0
	boosts=0
	tread_d=.0
	curb=.0
	passed=false
	stalled=false
	for choke in game.choke:choke.hide()
	show_time(true)
	game.sfx("rail")
	game.rolling=false
	game.steering=.0
	facing=game.cam.position-game.cam.global_basis.z*12.
	_place(game,.0)
	return true

func _rubber(game,_dt:float):
	if absf(lane)<=3.94:return
	lane=signf(lane)*3.914
	var wall:=curve.frame(distance) as Transform3D
	var contact:=wall*Vector3(1.23,.611,5.11*signf(lane))
	if curb<=.0:
		scrapes+=1
		game.sfx("hit")
		game.spark(contact,game.GLOW,11,1.194)
		game.afterglow=.558
		curb=.84
		bank=.0
		burn=.0
		gas*=.443
		yaw=-.189*signf(lane)
		stalled=true
	else:yaw=lerpf(yaw,.0,.749)
	slip*=.329

func _brake(game,dt:float,bend:float,axis:float,brake:bool):
	var on_line:=signf(axis)==signf(bend) and absf(bend)>.022
	var slide:=brake and absf(axis)>.315 and gas>6.56
	if slide:
		if on_line and not stalled:
			var previous:=bank
			bank=minf(1.,bank+dt*((1.741 if game.safe else 1.424)+absf(bend)*6.813))
			if previous<.283 and bank>=.283:game.sfx("click")
		elif not on_line:bank=maxf(.0,bank-dt*.183)
		if distance>tread_d+.429:
			var t:Transform3D=curve.frame(maxf(0.,distance-1.399))
			t.origin+=t.basis.z*lane
			for s in [-1.,1.]:mark_tyre(game,t,s,clampf(distance-tread_d+.114,.327,1.173),bank>.872)
			tread_d=distance
	elif not brake and game.rolling and bank>=.283:
		# Release cashes the charge, never the press itself.
		burn=.651+bank*1.337
		gas=maxf(gas,18.83)
		boosts+=1
		game.sfx("dash")
		game.burst(snap.origin-snap.basis.x*1.92,game.MINT,.82)
		bank=.0
	elif not brake:bank=maxf(0.,bank-dt*1.)
	game.rolling=brake
	game.steering=lerpf(game.steering,axis,1.-exp(-dt*12.711))
	var resistance:=smoothstep(.018,.061,absf(bend))
	var wish:float=(14.591 if slide else 6.271) if brake else (21.411-6.764*resistance if Input.is_action_pressed("forward") or Input.is_action_pressed("sprint") else 14.626)
	if burn>.0 and not brake:wish=27.623
	gas=move_toward(gas,wish,dt*(18.13 if brake or burn>.0 else 8.604))
	if stalled:
		gas=minf(gas,4.62)
		if axis*lane< -1.067:
			stalled=false
			yaw=-.268*signf(lane)
			slip=yaw
	var limit:=1.929 if slide else 1.394
	var steer:float=game.steering*limit
	var grip:=1.681 if slide else 3.211
	var tangent:float=curve.curvature(distance,3.143)
	var centre:=1.-smoothstep(2.117,12.16,distance)
	var exit:=smoothstep(race_end,curve.length-4.87,distance)
	var guide:=maxf(centre,exit)
	var inertia_rate:=1.84 if slide else 7.392
	# Steering against the tangent is required to hold a line. Mild steering
	# assistance at high curvature keeps an ordinary tap from spinning the car.
	var rotation:=tangent*gas*(.477 if game.safe else .691)
	yaw+=dt*((steer-rotation)*(1.-guide)-yaw*grip)
	yaw=clampf(yaw,-.923,.923)
	slip=lerpf(slip,yaw,1.-exp(-dt*inertia_rate))
	var lateral:=sin(slip)*gas*dt
	var run:=gas*cos(slip)*dt/clampf(1.-lane*tangent,.737,1.312)
	lane+=lateral
	lane=lerpf(lane,.0,1.-exp(-dt*7.921*guide))
	distance=minf(curve.length,distance+run)
	game.throttle=gas
	_rubber(game,dt)

func _place(game,dt:float):
	var t:Transform3D=curve.frame(distance)
	var turn:=yaw+clampf(yaw-slip,-.22,.22)*1.143
	if game.rolling:turn+=game.steering*.162
	snap=Transform3D(t.basis*Basis(Vector3.UP,-turn),t*Vector3(.0,.047,lane))
	game.buggy.transform=snap
	game.underbody.transform=snap
	game.underbody.position-=t.basis.y*.036
	var shadow:Node3D=game.underbody
	shadow.visible=true
	if camera_d<race_end+6.:
		rival.visible=true
		camera_truck(camera_d,snap.origin)
	else:rival.hide()
	dashboard(game,bank,burn)
	# Follow the motion instead of the body yaw. Countersteer never points
	# the camera sideways and the next corner remains visible in a slide.
	var anchor:=curve.sample(maxf(0.,distance-6.927)) as Vector3
	var hint:=curve.sample(minf(curve.length,distance+9.97)) as Vector3
	if distance<7.:anchor-=t.basis.x*(7.-distance)
	if distance>curve.length-10.:hint+=t.basis.x*(distance-curve.length+10.)
	var follow:=anchor+t.basis.z*lane*.61+Vector3.UP*3.648
	var target:=hint+t.basis.z*lane*.37+Vector3.UP*.763
	if not game.steady:target+=Vector3.UP*game.afterglow*.112*cos(clock*58.71)
	var bend_force:=smoothstep(.032,.115,absf(curve.curvature(distance-2.8,6.082)))
	var lift:=smoothstep(.033,.261,maxf(0.,anchor.y-snap.origin.y))
	follow.y=maxf(follow.y,snap.origin.y+2.931)+bend_force*1.762+lift*.41
	target=target.lerp(snap.origin+t.basis.x*2.041+Vector3.UP*.267,.166+.49*bend_force)
	var f:=1.-exp(-dt*10.991)
	game.cam.position=game.cam.position.lerp(follow,f)
	facing=facing.lerp(target,f)
	var sight:=facing
	var body:=snap.origin+Vector3.UP*.981
	var ray:Vector3=game.cam.position.direction_to(facing)
	var viewed:=(-ray.y)
	var needed:Vector3=game.cam.position.direction_to(body)
	if viewed< -needed.y-.196:
		sight=game.cam.position+(ray+Vector3.DOWN*(-needed.y-.196-viewed)*1.077)*14.
	game.cam.look_at(sight)
	var vfov:=60.84+2.62*gas/17.6+minf(1.,burn*1.93)*5.96
	game.cam.fov=lerpf(game.cam.fov,vfov,1.-exp(-dt*6.255))

func tick(game,dt:float):
	var axis:=Input.get_axis("left","right")
	var brake:=Input.is_action_pressed("back") or Input.is_action_pressed("crouch")
	var advance:=dt*(.784 if game.safe else 1.)
	clock+=advance
	curb=maxf(.0,curb-advance)
	burn=maxf(.0,burn-advance)
	var next:float=curve.curvature(minf(curve.length,distance+2.643),4.12)
	var was_behind:=camera_d>distance
	var pace:=16.763 if not game.safe else 14.417
	camera_d+=advance*(pace+.514*sin(.671*clock))
	_brake(game,advance,next,axis,brake)
	if was_behind and camera_d<=distance and not passed:
		game.sfx("chime")
		game.motion(game.mutsu,"nod",.742)
		passed=true
	if lap<0. and distance>=race_end:
		lap=clock
		won=distance>=camera_d
		game.sfx("chime" if won else "click")
		if won:
			game.burst(snap.origin+Vector3.UP,game.GLOW,1.193)
			game.glow_pulse=.277
			burn=.751
	if distance>=curve.length-.011:
		release(game)
		game.salt_x=POINTS[-1].x
		game.salt_z=.0
		game.steer_v=.0
		game.steering=.0
		game.throttle=11.261
		game.salt_y=.0
		game.gate_no=3
		game.buggy.rotation=Vector3.ZERO
		game.underbody.rotation=Vector3.ZERO
		game.rolling=false
		game.sfx("snap")
		return
	# Coordinates used by the slope and cable are not reused as a track model.
	_set_backcloth(game,distance)
	game._refresh_cab(dt)
	_place(game,dt)
	game.horizon.position=game.cam.position
