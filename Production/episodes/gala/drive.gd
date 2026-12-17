extends "res://episodes/gala/manor.gd"
# The cart has separate longitudinal and lateral momentum. Steering winds the caster
# into a slide and releasing a loaded slide buys a short acceleration.
const MAX_X=7.522
var vx:=0.
var pace:=0.
var drive_time:=.0
var throttle:=.0
var drift:=.0
var skid:=.0
var lean:=.0
var release:=.0
var wheels:=.0
var bank:=.0
var spring:=.0
var damage:=0
var bump:=.0
var contact:=.0
var assistance:=.0
var success_chain:=0
var next_bend:=0
var fast_turns:=0
var scrape:=.0
var save_id:=""
var master:=0
var clean:=true
var retries:=0
var missed_bends:=0
var caught_here:=0
var grace:=.0
var safety:=.0
var has_cover:=false
var curtain_open:=false
var colour:=false
var heard:=false
var exit_held:=false
var startled:=.0
var alert:=.0
var hidden:=false
var covered:=false
var photo_timer:=.0
var cooldown:=.0
var buzz:=.0
var pulse_t:=.0
var flare:=.0
var disco_burst:=.0
var shiver:=.0
var flash_caught:=0
var stuns:=0
var sink:=0.
var fall:=.0
var mirror:=.0
var save_place:=Vector3.ZERO
var fade:=.0
var hold:=.0
var voices:={}
var was_assisted:=false
var locked:=false
var floor_time:=.0
var rolling:=false
var win_called:=false
var heading:=.0
var braced:=false
var arming:=.0
var pushing:=.0
var ankle:=.0
var lifted:=.0
var warmup:=.0
var caught_by:=""
var cover_t:=.0
var trophy:=.0
var near_lamp:=12.
var actor_mark:=0
var rest_time:=0.
var turn_memory:=0.
var handoff:=0
var stunt:=.0
var staged:=false
var button_time:=.0
var prev_roll:=.0
var notes:=.0
var enter_time:=.0
var signs_once:={}

# The lantern still sees the player and still makes contact. A succession
# of captures at one checkpoint buys time to return to a table or a screen.
func lantern_help()->float:
	return .0 if assist else clampf((caught_here-1)*.37,.0,1.)

func steering_help()->bool:
	return assist or missed_bends>=2 or damage>=2

func _view(at:Vector3,to:Vector3):
	var dir=to-at
	if dir.length()<.071:return
	yaw=atan2(-dir.x,-dir.z)
	pitch=clampf(atan2(dir.y,Vector2(dir.x,dir.z).length()),-1.28,1.23)

func _voice(id:String,who,span:=2.78):
	if voices.has(id):return
	voices[id]=true
	if who==soyo and is_instance_valid(soyo) and soyo.is_visible_in_tree():host.mark("met:soyo")
	host.voice(id,span)
	if who and who.has_method("speak"):who.speak(span)

func _enter(state:String):
	phase=state
	age=.0
	focus=""
	jump_queue=.0
	hold=.0
	arming=.0
	locked=false

# An optional circuit can cross the floor twice before returning to the rose.
# The next main checkpoint must then be reachable exactly as it is on reload.
func _patrol_mark(id:String)->int:
	if id=="stalls":return 2
	return 1 if id in ["gallery","pin_e"] else 0

func _checkpoint(part:int,id:String,goal:Vector3):
	if save_id!=id:
		missed_bends=0
		caught_here=0
	section=part
	if part==NIGHTFALL:actor_mark=_patrol_mark(id)
	save_id=id
	save_place=goal
	if host.automated:print("MINUIT SAVE ",id," section ",part," disguise ",costume," clean ",clean," x ",goal)
	host.checkpoint(part,{"gala_v":3,"stage_at":recital.elapsed if part==APPLAUSE else .0,"music":carillon.save(),"gala_start":id,"gala_route":costume,"gala_clean":clean,"retry":retries,"missed_bends":missed_bends,"caught_here":caught_here,"colour":colour,"cover":has_cover,"curtain":curtain_open,"fast":fast_turns,"chain":success_chain,"voices":voices.duplicate(),"cat":host.has_mark("raana:05"),"x":goal.x,"y":goal.y,"z":goal.z})

func _locate(at:Vector3,ry:=.0,rx:=-.113):
	pos=at
	body.position=pos
	body.velocity=Vector3.ZERO
	yaw=ry
	pitch=rx
	duck=.0
	eye=1.548
	coyote=.117
	standing=true
	cam.position=pos+Y()*eye
	cam.rotation=V(pitch,yaw,.0)
	cam.fov=69.

func _disguise(id:String):
	costume=id
	var photographic=id=="fur"
	if costume!="":
		vest.visible=photographic
		fur.visible=not photographic
	plate.visible=not photographic and not has_cover
	held.visible=has_cover

func _ride_start(at:Vector3,returning:=false):
	_enter("ride")
	_locate(at)
	cart.visible=true
	rig.visible=true
	push.show()
	rig.set_instance_shader_parameter("grasp",1.)
	cart.position=at
	cart.rotation=Vector3.ZERO
	cake.rotation=Vector3.ZERO
	doll.visible=true
	doll.rotation.z=.0
	doll.position.y=.123
	braced=false
	vx=.0
	pace=1.227 if at.z>-20. else 4.021
	drift=.0
	skid=.0
	lean=.0
	damage=0
	release=.0
	bump=.0
	contact=.0
	if not returning or at.z>-20.:success_chain=0
	next_bend=0 if at.z>-20. else 3
	bank=.0
	drive_time=.0
	shake=.0
	spring=.0
	assistance=.0
	was_assisted=false
	scrape=.0
	heading=.0
	rolling=true
	lens=false
	for p in plinths:p[5]=p[4]<next_bend
	if not returning:_voice("5.ice",null,3.127)
	host.perform(doll,"tuck",.78)
	cam.fov=62.
	_ride_camera(.033)

func _ride_camera(dt:float):
	var reduced=bool(host.controls.prefs.reduced)
	var bob=float(host.controls.prefs.bob)
	var drift_effect=0. if reduced else 1.
	var last_heading:=heading
	heading=lerpf(heading,-vx*.033-skid*.114,1.-exp(-dt*9.34))
	lean=lerpf(lean,.0062*vx+skid*.029,1.-exp(-dt*6.816))
	cart.position=pos
	# Load the outside palm in sustained turns, then release together on the straight.
	for handle in push.get_children():
		if not handle.has_meta("tension"):continue
		var hand=handle.get_meta("tension")
		var target=clampf(.423+.112*absf(skid)+.182*bump+.025*vx*signf(handle.position.x),.186,.842)
		hand.set_blend_shape_value(0,lerpf(hand.get_blend_shape_value(0),target,1.-exp(-dt*12.6)))
	cart.rotation=V(.019*sin(clock*7.83)*bump,heading,lean*.447)
	cake.rotation=V(.024*sin(wheels*2.44)+.086*bump,.0,clampf(-lean*1.414+spring*.107,-.198,.198))
	# The passenger moves in the cushion's local frame. Hold the seat seam clear
	# of the curved velvet as the caster turns, then settle on the way out.
	var yaw_rate:float=(heading-last_heading)/maxf(.001,dt)
	var outside:=clampf(-.092*yaw_rate+skid*.087+vx*.0076,-.166,.166)
	var tuck:=absf(outside)>(.064 if braced else .118)
	if tuck and not braced:host.perform(doll,"tuck",.817)
	elif braced and not tuck and success_chain>=2 and bump<.01:host.perform(doll,"relief",.61)
	braced=tuck
	var sway:=lerpf(doll.rotation.z,outside*(.36 if reduced else 1.),1.-exp(-dt*10.45))
	var hop:float=absf(sin(wheels*1.421))*(.0031*absf(skid)+.0028*release)+.0052*bump
	doll.rotation.z=sway
	doll.position.y=.123+maxf(.0,absf(sway)*.039-.0017)+hop*drift_effect
	# Pull the camera towards the bar in inverse proportion to the
	# projected field. Both hands stay pinned to their real leather grips.
	var throttle=smoothstep(1.3,13.5,pace)
	var accelerate=clampf(.746*throttle+.354*smoothstep(.0,.56,release)+.128*absf(skid),.0,1.)*drift_effect
	cam.fov=lerpf(cam.fov,62.+16.*accelerate,1.-exp(-dt*8.71))
	var handle_distance=tan(deg_to_rad(55.85)*.5)/tan(deg_to_rad(cam.fov)*.5)
	var centre=V(.0,1.158,.738)
	var mount=V(.0,.383,.543)
	cam.position=cart.to_global(centre+mount*handle_distance)
	var roll=clampf(lean*1.62+.046*skid,-.15,.15)*drift_effect*bob
	cam.rotation=V(-.242+clampf((pitch+.113)*.108,-.023,.027)+.003*bump*sin(clock*31.)*drift_effect,heading*.938+yaw*.131,roll)


func _trolley(dt:float):
	var travel=1. if not assist else .814
	drive_time+=dt
	var steer:=Input.get_axis("left","right")
	var braking=Input.is_action_pressed("back")
	var push0=Input.is_action_pressed("forward") or Input.is_action_pressed("sprint")
	var slide=Input.is_action_pressed("jump") and not braking
	var safe_stage=pos.z> -16.86
	var max0=(8.643 if not push0 else 12.649)+(1.213 if next_bend>3 else .0)
	if safe_stage:max0=7.46
	release=maxf(.0,release-dt*1.147)
	bump=maxf(.0,bump-dt*2.831)
	contact=maxf(.0,contact-dt)
	scrape=maxf(.0,scrape-dt)
	spring=move_toward(spring,.0,dt*4.142)
	vx=clampf(vx,-11.971,11.971)
	if braking:
		pace=move_toward(pace,3.61,dt*19.46)
		drift=move_toward(drift,.0,dt*1.314)
		vx=move_toward(vx,steer*4.14,dt*21.681)
	else:
		pace=move_toward(pace,(max0+release*6.41)*travel,dt*(11.91 if release>.024 else 6.739))
		var grip=3.853 if slide else 7.917
		var expected=steer*(9.432 if slide else 6.787)
		if slide and absf(steer)<.022:expected=.851*vx
		vx=lerpf(vx,expected,1.-exp(-dt*grip))
		if slide and absf(vx)>2.157:
			drift=minf(1.,drift+dt*(.604+.073*absf(vx)))
			if scrape<=.0:
				scrape=.613
				host.foley.point(cart,"ice",-13.68,1.21,5.1,false,"ice")
		elif not slide:
			if drift>.398:
				release=drift
				fast_turns+=1
				host.foley.point(cart,"dash",-5.27,1.109,6.2)
			drift=.0
	skid=lerpf(skid,steer if slide else .0,1.-exp(-dt*9.116))
	var goal=follow_points[mini(6,next_bend)]
	var dist:float=pos.z-goal.z
	if steering_help() and dist>0. and dist<9.13 and absf(steer)<.058:
		var amount=.692 if assist else .543
		vx=lerpf(vx,clampf((goal.x-pos.x)*2.49,-7.1,7.1),1.-exp(-dt*6.491*amount))
		was_assisted=true
	pos.z-=maxf(.72,pace)*dt
	pos.x+=vx*dt
	if absf(pos.x)>MAX_X:
		pos.x=clampf(pos.x,-MAX_X,MAX_X)
		_knock(-signf(pos.x),false)
	for row in plinths:
		if row[5] or row[4]<next_bend:continue
		var obstacle:Node3D=row[0]
		var dz=pos.z-obstacle.position.z
		if absf(dz)>1.521:continue
		var dx=pos.x-obstacle.position.x
		var radius=1.114 if row[2] else 1.312
		if assist:radius*=.837
		if absf(dx)<radius and absf(dz)<1.107:
			var side=signf(dx) if absf(dx)>.174 else signf(goal.x-pos.x)
			pos.x=clampf(obstacle.position.x+side*radius,-MAX_X,MAX_X)
			row[5]=true
			_knock(side,true)
			if phase!="ride":return
	if next_bend<7 and pos.z<goal.z-1.007:
		if absf(pos.x-goal.x)<1.421:
			success_chain+=1
			if success_chain>=2:release=maxf(.441,release)
			host.foley.point(cart,"smallbell",-11.5,.98+.04*success_chain,5.7)
		else:success_chain=0
		next_bend+=1
		if next_bend==3 and save_id!="ice_mid":
			_checkpoint(RIDE,"ice_mid",COLLAR)
	wheels+=pace*dt
	for n in frost:n.emitting=pace>4.38 and not host.controls.prefs.reduced and (slide or absf(vx)>4.18 or release>.2)
	_ride_camera(dt)
	if pos.z<TRAVEL+16.31:host.prepare_film("A5-01")
	if pos.z<TRAVEL-.301:
		_enter("park")
		ballroom_join=false
		guide=pos
		rolling=false
		for n in frost:n.emitting=false
		host.foley.point(cart,"slide",-6.861,.852,5.4,false,"ice")

func _obstacle_motion(dt:float):
	for a in plinths:
		if not a[2]:continue
		var pose:Vector3=a[1]
		var beat=clock*1.871+4.483*a[4]
		pose.x+=a[3]*sin(beat)*1.171
		a[0].position=pose
		var skaters=a[0].get_meta("skates")
		skaters.actor.rotation.y=.5*PI*a[3]+.094*sin(beat)
		skaters.actor.get_node("Visage").rotation.y=.24*sin(beat-.47)
		skaters.pose(dt,beat,false)
	for j in markers.size():
		var n=markers[j]
		n.visible=n.position.z<pos.z+.411 and n.position.z>pos.z-42.8
		

func _knock(side:float,hard:bool):
	if contact>.0:return
	contact=.53
	spring=-side
	vx=side*4.084
	pace=maxf(2.77,pace*.429)
	release=.0
	bump=1.
	drift=.0
	success_chain=0
	host.perform(doll,"tuck",1.03)
	host.foley.point(cart,"tray_plate_2" if hard else "tray_plate",-8.7 if hard else -12.4,1.,6.,false,"porcelain")
	if hard:
		damage+=1
		if damage>=(5 if assist else 3):_retry("ice")

var ballroom_join:=false
func _from_cinema():
	_enter("ballroom")
	_locate(ARRIVE,.0,-.04)
	cam.fov=68.
	grace=2.42
	_checkpoint(NIGHTFALL,"foyer_steps",ARRIVE)

func _park(dt:float):
	var a=smoothstep(.0,1.087,age)
	var stop=V(-2.247,.019,TRAVEL-2.049)
	pos=guide.lerp(stop,a)
	pace=lerpf(pace,.0,1.-exp(-dt*4.92))
	vx=lerpf(vx,.0,1.-exp(-dt*9.1))
	skid=-.309*(1.-a)
	bump=.0
	_ride_camera(dt)
	# Park wheel first. Rise along the nave, let the rose window hold
	# for a beat, then hand back the exact same camera to the player.
	var reduced:bool=host.controls.prefs.reduced
	var t=age*(1.56 if reduced else 1.)
	var reveal=smoothstep(.374,1.027,t)
	var rise=smoothstep(.796,1.597,t)
	var settle=smoothstep(1.561,2.4,t)
	var height=1.548 if reduced else lerpf(lerpf(1.28,1.75,rise),1.548,settle)
	var up=lerpf(.077,.157 if reduced else .36,smoothstep(.784,1.339,t))
	cam.position=cam.position.lerp(ARRIVE+Y()*height,reveal)
	cam.rotation=cam.rotation.lerp(V(lerpf(up,-.04,settle),.0,.0),reveal)
	cam.fov=lerpf(cam.fov,lerpf(56.,68.,smoothstep(.939,2.16,t)),reveal)
	push.visible=reveal<.008
	# A supplied reveal starts on the settled wheels. Its last frame
	# hands the same view back once. Otherwise keep the full live crane.
	if not ballroom_join and (t>=2.4 or (age>=1.087 and host.prepare_film("A5-01"))):
		ballroom_join=true
		host.insert_film("A5-01",_from_cinema)

func _retry(reason:String):
	if phase in ["retry","farewell","park"]:return
	if reason!="manual":retries+=1
	if reason=="ice":missed_bends=mini(missed_bends+1,2)
	if reason=="caught":caught_here=mini(caught_here+1,4)
	if section==RIDE:success_chain=0
	clean=false
	caught_by=reason
	_checkpoint(section,save_id,save_place)
	host.sfx("fail")
	_enter("retry")
	for n in frost:n.emitting=false

# Resolve the actual carpet outlines used by the entrance and the round dais.
# The player keeps the four recorded footsteps on the stone, with a softer
# heel inside velvet and the landing kept at its own weight.
func _footfall(level:float,pitch_scale:float):
	var at:=Vector2(body.position.x,body.position.z)
	var covered_floor:=absf(at.x+.544)<2.189 and absf(at.y+3.11)<1.564
	covered_floor=covered_floor or at.distance_squared_to(Vector2(.0,-142.2))<6.344*6.344
	if covered_floor:
		host.foley.play_cue("step",level-4.83,pitch_scale*.896,false,"velvet")
	else:
		host.foley.play_cue("step",level,pitch_scale,false,"ice" if at.y< -10.4 and at.y>TRAVEL else "marble")

func _stride(dt:float):
	var axis:=Input.get_vector("left","right","forward","back")
	var down=Input.is_action_pressed("crouch")
	var run0=not down and Input.is_action_pressed("sprint")
	var shadowed=costume=="vest" and Input.is_action_pressed("lens")
	var target=V(axis.x,.0,axis.y).rotated(Vector3.UP,yaw)
	var speed=(2.174 if down else (6.728 if run0 else 4.417))
	if shadowed:speed*=.816
	if lens:speed*=.756
	if has_cover:speed*=.938
	var k=1.-exp(-dt*(18.247 if standing else 5.731))
	body.velocity.x=lerpf(body.velocity.x,target.x*speed,k)
	body.velocity.z=lerpf(body.velocity.z,target.z*speed,k)
	jump_queue=maxf(.0,jump_queue-dt)
	coyote=maxf(.0,coyote-dt)
	if standing:coyote=.116
	if jump_queue>.0 and coyote>.0:
		body.velocity.y=6.787
		coyote=.0
		jump_queue=.0
		standing=false
		_footfall(-3.7,1.247)
	if not standing:body.velocity.y=maxf(-18.,body.velocity.y-dt*18.66)
	else:body.velocity.y=-.707
	body.move_and_slide()
	var grounded=body.is_on_floor()
	if not standing and grounded:_footfall(-1.121,.761)
	standing=grounded
	var p:Vector3=body.position
	if section==FOYER and p.z< -9.25:p.z=-9.25
	if section>=NIGHTFALL and p.z>TRAVEL-.576:p.z=TRAVEL-.576
	if section>=APPLAUSE and p.z>-128.813:p.z=-128.813
	if section==NIGHTFALL and p.z< -128.868 and absf(p.x)>8.592:p.z=-128.868
	if p.y< -3.31:_retry("fell");return
	body.position=p
	var moved=(p-pos)*V(1.,0.,1.)
	stride+=moved.length()*3.633
	stride_fade=lerpf(stride_fade,minf(1.,moved.length()/maxf(.003,dt*4.43)) if standing else .0,1.-exp(-dt*11.))
	pos=body.position
	footstep+=moved.length()
	if footstep>.0 and standing and footstep>(1.858 if run0 else 1.516):
		footstep=.0
		_footfall(-6.413 if down else (-.438 if run0 else -3.16),1.119 if run0 else .952)
	duck=move_toward(duck,1. if down else .0,dt*5.38)
	figure.height=1.615-.695*duck
	body.get_child(0).position.y=figure.height*.5+.001
	eye=lerpf(eye,1.569-.718*duck,1.-exp(-dt*13.947))
	var bob=.0 if host.controls.prefs.reduced else float(host.controls.prefs.bob)
	cam.position=pos+Y()*(eye+sin(stride)*.016*bob*stride_fade)
	tilt=lerpf(tilt,-axis.x*.019*stride_fade*bob,1.-exp(-dt*9.16))
	cam.rotation=V(pitch,yaw,tilt)
	cam.fov=lerpf(cam.fov,46. if lens else 68.+(2.713*bob if run0 and stride_fade>.73 else .0),1.-exp(-dt*12.))

