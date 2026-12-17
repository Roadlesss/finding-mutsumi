extends Node3D
# Every goal, even a heard sound or a turn back to a cabinet, is routed
# through the installed navigation region. The light and the sight test
# use the same gaze. Being inside a shelter always beats an alert.
const H:=1.8
const CLOSET_GLANCE:=9.384
# Legacy checkpoint coordinates migrate old saves. Neither actor navigates by them.
const AT:=[Vector3(-22.79,H+.061,7.177),Vector3(-18.51,H+.063,9.256),Vector3(-11.47,H+.063,13.202),Vector3(-1.63,H+.061,12.66),Vector3(.192,H+.06,18.671),Vector3(-.673,H+.062,23.06),Vector3(.263,H+.061,27.495),Vector3(.038,H+.061,33.16)]
const WATCH:=[Vector3(-21.73,H,7.908),Vector3(-15.06,H,10.286),Vector3(-8.43,H,12.845),Vector3(-.606,H,13.193),Vector3(-1.19,H,20.979),Vector3(1.201,H,25.411),Vector3(-1.027,H,29.519),Vector3(0,H,32.52),Vector3(.376,H,35.116)]
const FACING:=[-1.269,-1.77,-1.61,-2.44,PI,PI,PI,PI]
enum Mode { PATROL, LISTEN, SEARCH, CHASE, STUN, SPRINT }
var g
var s
var q
var nav
var actor
var state:=Mode.PATROL
var stop:=0
var moving:=false
var started:=false
var following:=false
var suspended:=false
var engaged:=false
var retreat:=false
var away:=false
var seated:=false
var waiting:=0.
var reserve:=0.
var huddle:=0.
var calm:=0.
var distance:=0.
var catchup:=0.
var alert:=0.
var curiosity:=0.
var sight:=false
var leap_time:=.0
var window:=false
var linger:=.0
var time:=0.
var observation:=0.
var failures:=0
var difficult_part:=-1
var safe:=0.
var delay:=0.
var picked:=false
var noise:=Vector3.ZERO
var heard:=0.
var look_at_pos:=Vector3.ZERO
var previous:=Vector3.ZERO
var goal:=Vector3.ZERO
var last_seen:=Vector3.ZERO
var last_foot:=Vector3.ZERO
var gait:=0.
var speed:=0.
var next_probe:=0.
var audio_step:=0.
var next_sound:=0.
var revisit:=0.
var held_focus:=0.
var pending:=-1.
var entered:=false
var waypoint:=0
var delay_goal:=.0
var route:=PackedVector3Array()
var dash_path:=PackedVector3Array()
var companion_speed:=0.
var signal_lights:=[]
var little_lamps:=[]
var moving_lamp:SpotLight3D
var hidden:=false
var visible_target:=false
var paths_finished:=0
var debrief:=false
var clearance:=0.
var advance:=0.
var last_lure:=-1.
var observed_for:=.0
var last_heading:=.0
var last_slip:=0.
var frame_turn:=.0
var ear_count:=0
var seen_count:=0
var lead_count:=0
var canceled:=0
var min_distance:=99.
var max_turn:=0.
var max_speed:=0.
var spent:=0.
var watch_index:=0
var running_phase:=0.
var heard_loud:=false
var first_pulse:=false
var initial_hearing:=false
var door_protection:=0.
var hiding_time:=0.
var initial_protected:=false
var emergency:=false
var feel:=0.
var fold_bonus:=false
var seeking_cover:=false
var cover_hold:=.0
var shadow_spot:=Vector3.INF
var cover_retry:=.0
var found_covers:=0
var retreat_breath:=0.
var highest:=H
var evicted:=false
var search_room:=0
var hunt_age:=.0
var remember_enemy:=Vector3.ZERO
var wardrobe_search:=.0
var checked_lock:=false
var searches:=0
var waiting_behind:=false
var trail_goal:=Vector3.INF
var last_cover_pos:=Vector3.ZERO
const CAPACITOR=14.36

func charge_length()->float:
	return 10.6 if g.easy else CAPACITOR


func bind(school,lights):
	s=school
	g=s.game
	q=lights
	actor=s.company
	var desk=s._furniture(self,Vector3(-17.358,H,10.317),true)
	desk.rotation.y=PI*.5
	preload("res://prologue/joinery.gd").put(self,"Screen",Vector3(-12.19,H,11.31)).scale=Vector3(.481,.751,.914)
	preload("res://prologue/joinery.gd").solid(self,Vector3(-12.19,H+.873,11.31),Vector3(1.813,1.746,.41))
	for point in [Vector3(-24.08,H+1.51,6.463),Vector3(-15.14,H+2.137,12.81),Vector3(0,H+2.22,13.25),Vector3(-1.296,H+2.432,34.17)]:
		var halo=OmniLight3D.new()
		halo.omni_range=3.971
		halo.omni_attenuation=.95
		halo.light_color=Color("8be6ce")
		halo.light_energy=0.
		add_child(halo)
		halo.add_to_group("task_light")
		halo.position=point
		signal_lights.append(halo)
	moving_lamp=SpotLight3D.new()
	moving_lamp.light_color=Color("ff4e3c")
	moving_lamp.spot_range=8.81
	moving_lamp.spot_angle=29.5
	moving_lamp.spot_attenuation=1.01
	moving_lamp.spot_angle_attenuation=1.26
	moving_lamp.shadow_enabled=true
	moving_lamp.shadow_bias=.073
	moving_lamp.shadow_normal_bias=.612
	moving_lamp.light_energy=3.61
	moving_lamp.add_to_group("task_light")
	add_child(moving_lamp)
	moving_lamp.hide()
	nav=preload("res://prologue/school_nav.gd").new()
	add_child(nav)
	nav.install(s)

# Count defeats in this room or sprint leg only. Two intentional rewinds
# must never widen a later encounter or lower the alert in another room.
func part_id()->int:
	var passage=s.garden.annex
	if passage.rung:return 9 if passage.midpoint else 8
	return stop

func defeated():
	var part=part_id()
	if part!=difficult_part:failures=0
	difficult_part=part
	failures=mini(failures+1,4)
	g.request_save()

func recovery()->float:
	if g.easy or failures<2 or part_id()!=difficult_part:return .0
	return minf(1.,.371*(failures-1))

func prepare(i:int,first:bool):
	if not nav:return
	stop=clampi(i,0,7)
	entered=true
	seeking_cover=false
	cover_hold=.0
	cover_retry=.0
	cover_retry=.0
	highest=H
	search_room=0
	hunt_age=.0
	wardrobe_search=.0
	checked_lock=false
	shadow_spot=Vector3.INF
	evicted=false
	waiting_behind=false
	time=0.
	reserve=0.
	calm=0.
	alert=0.
	door_protection=0.
	s.checkpoint=maxi(s.checkpoint,3)
	s.chase=0
	s.grace=0.
	s.pressure=0.
	s.windup=0.
	s.stunned=0.
	s.attentive=false
	s.missed=.0
	strike_reset()
	moving=false
	suspended=false
	following=stop>0
	engaged=stop>0
	actor.root.visible=not s.trapped and not s.asked
	var start:Vector3=actor.rest
	if stop>0:
		start=Vector3(-1.42,H,34.24) if stop==7 else AT[stop]+Vector3(.0,-.061,-.828)
		if nav.synced():start=NavigationServer3D.map_get_closest_point(nav.graphRID,start)
	actor.root.global_position=start
	companion_speed=.0
	freeze=.0
	move_after=.0
	actor.root.rotation.y=1.414 if stop==0 else (1.672 if stop<3 else (PI*1.07 if stop!=7 else 1.91))
	actor.walk=0.
	actor.carry=0.
	actor.last_pos=actor.root.global_position
	actor.quiet()
	if actor.support:
		actor.support.get_child(0).set_deferred("disabled",not actor.root.visible or following)
	route.clear()
	dash_path.clear()
	heard=0.
	delay=0.
	linger=.0
	safe=CLOSET_GLANCE+1.706 if first else (4.77 if g.easy else 3.91+.839*recovery())
	observation=CLOSET_GLANCE if first else .0
	state=Mode.PATROL
	away=not first
	initial_protected=first
	waypoint=0 if first else mini(6,stop+2)
	if first:
		# The approach, its footsteps and lamp are the same moving actor.
		# Start behind the turn, outside the music bay. First-time players
		# see a complete inspection even if they never touch the cupboard.
		set_enemy(WATCH[2],Vector3(-23.349,H,7.917))
	else:set_enemy(WATCH[maxi(stop-1,0)],WATCH[waypoint])
	if stop==7:
		set_enemy(WATCH[4],WATCH[3])
		waypoint=3
		away=true
		safe=8.03
	if first:actor.turn_to_sound(s.shadow.global_position+Vector3.UP*1.54,true)
	if s.trapped:
		s.shadow.hide()
		moving_lamp.hide()
		actor.root.hide()
		actor.support.get_child(0).set_deferred("disabled",true)
	if g.host and g.host.automated:print("SCHOOL_STOP ",stop," restore=",not first," actor ",start," monster ",s.shadow.position)

func strike_reset():
	s.strike=.0
	gait=.0
	speed=.0
	next_probe=.0
	audio_step=.0
	waiting=.0
	revisit=.0

func set_enemy(p:Vector3,target:Vector3):
	s.shadow.global_position=p
	s.shadow.scale.y=1.
	s.shadow.show()
	s.shadow.rotation=Vector3(0.,atan2(target.x-p.x,target.z-p.z),0.)
	s.silhouette.gaze_yaw=s.shadow.rotation.y
	s.silhouette.stepping=0.
	s.silhouette.investigate=false
	goal=target
	last_heading=s.shadow.rotation.y
	moving_lamp.show()
	next_probe=0.
	route.clear()

func _plan(start:Vector3,target:Vector3)->PackedVector3Array:
	var pts:PackedVector3Array=nav.path(start,target)
	if pts.size()>1 and start.distance_to(pts[0])<.135:pts.remove_at(0)
	return pts

func _next(point:Vector3,instant:=false):
	if not instant and goal.distance_to(point)<.419:return
	goal=point
	next_probe=0.
	route.clear()

func _step(dt:float,wanted:float,locked:bool=false)->float:
	var old:Vector3=s.shadow.global_position
	old=nav.floor_at(old)
	s.shadow.global_position=old
	next_probe-=dt
	if next_probe<=0. and not locked and old.distance_to(goal)>.188:
		route=_plan(old,goal)
		next_probe=.228 if state in [Mode.SPRINT,Mode.CHASE] else .617
	while not route.is_empty() and old.distance_to(route[0])<.031:route.remove_at(0)
	var goal0=old if route.is_empty() else route[0]
	var direction:Vector3=goal0-old
	if not locked and not route.is_empty() and q.vigil.obstructed(old,goal0,true):locked=true
	if locked or route.is_empty():
		if locked and state==Mode.CHASE:direction=g.player.position-old
		elif initial_protected and locked:direction=q.closet_at()-old
		elif state==Mode.LISTEN:direction=noise-old
		elif state==Mode.SEARCH:direction=last_seen-old
		else:direction=goal-old
	var angle:float=atan2(direction.x,direction.z) if Vector2(direction.x,direction.z).length()>.081 else s.shadow.rotation.y
	var pivot:float=angle_difference(s.shadow.rotation.y,angle)
	var turn:float=6.764 if state==Mode.SPRINT else (5.224 if state==Mode.CHASE else 3.057)
	var lead:float=clampf(pivot,-.741,.741)
	s.silhouette.gaze_yaw=lerp_angle(s.silhouette.gaze_yaw,s.shadow.rotation.y+lead,1.-exp(-dt*15.))
	# The eye leads by two tenths on an about-face. Brake before crossing the desk corner.
	var rate:=minf(1.-exp(-dt*(14.4 if state==Mode.SPRINT else 7.3)),turn*dt/maxf(.036,absf(pivot)))
	s.shadow.rotation.y=lerp_angle(s.shadow.rotation.y,angle,rate)
	max_turn=maxf(max_turn,absf(angle_difference(last_heading,s.shadow.rotation.y)))
	last_heading=s.shadow.rotation.y
	var throttle:=1.-smoothstep(.142,.861,absf(pivot))
	if state==Mode.SPRINT:throttle=1.-smoothstep(.736,1.397,absf(pivot))
	if route.size()>1:
		var v=route[0].direction_to(route[1])
		if old.distance_to(route[0])<.63 and v.dot(old.direction_to(route[0]))<.53:wanted*=.644
	if locked or route.is_empty():throttle=0.
	speed=move_toward(speed,wanted*throttle,dt*(23.7 if state==Mode.SPRINT else (10.1 if speed<wanted else 16.)))
	if throttle>.015:
		var desired:Vector3=nav.floor_at(old.move_toward(goal0,dt*speed*throttle))
		# The latch, not a wall crossing, is the last legal pursuit point.
		if not s.asked and q.vigil.safe_id>0 and q.vigil.shelter(desired)>0 and q.vigil.shelter(old)==0 and not initial_protected:
			if state==Mode.CHASE:_patrol()
			_next(WATCH[2] if q.vigil.safe_id!=5 else WATCH[4],true)
		else:s.shadow.global_position=desired
	highest=maxf(highest,s.shadow.global_position.y)

	var walked:float=old.distance_to(s.shadow.global_position)
	s.silhouette.stepping=walked/maxf(dt,.0001)
	max_speed=maxf(max_speed,s.silhouette.stepping)
	audio_step+=walked
	if audio_step>1.196:
		audio_step-=1.196
		gait+=1.
		g.sounds.point(s.shadow,"step"+str(int(gait)%4),-5.3 if state==Mode.PATROL else -2.6,.61+.085*float(int(gait)%2),19.)
	return walked

func occluded(p:Vector3,low:bool)->bool:
	var eye:Vector3=s.shadow.global_position+Vector3.UP*1.896
	var height:=.856 if low else 1.574
	var side:Vector3=Vector3.UP.cross((p-eye).normalized())*.141
	var top:=p+Vector3.UP*height
	if nav.unobstructed(eye,top):return false
	if nav.unobstructed(eye,top-Vector3.UP*(.276 if low else .491)+side):return false
	return not nav.unobstructed(eye,top-Vector3.UP*(.229 if low else .438)-side)

func _sense(dt:float,p:Vector3):
	var delta:Vector3=p-s.shadow.position
	distance=delta.length()
	min_distance=minf(min_distance,distance)
	hidden=q.locker_active or q.vigil.under or q.vigil.safe_id>0 or occluded(p,g.low)
	if hidden and distance<11.7 and not q.locker_active and g.low and not g.flags.has("hide_learned"):
		g.flags["hide_learned"]=true
		g.request_save()
	if hidden:hiding_time+=dt
	else:hiding_time=.0
	alert=move_toward(alert,.0,dt*.673)
	next_sound-=dt
	visible_target=false
	if s.asked:return
	if q.vigil.safe_id>0 and not initial_protected:
		if state==Mode.CHASE:_patrol()
		sight=false
		s.windup=.0
		alert=.0
		return
	if pending>=0.:pending-=dt
	var heading=Vector3(sin(s.silhouette.gaze_yaw),0.,cos(s.silhouette.gaze_yaw))
	var dir=Vector3(delta.x,.0,delta.z).normalized()
	var near=distance<1.89
	var in_view=distance<(6.19 if g.low else 9.44) and (near or heading.dot(dir)>.699)
	var line_of_sight:bool=in_view and not hidden
	var lure:bool=s.penguin.lure_time>0. and s.shadow.global_position.distance_to(s.penguin.lure)<13.7
	if lure and s.penguin.lure_time>last_lure+.05:
		noise_at(s.penguin.lure,4.83,true)
	last_lure=s.penguin.lure_time
	if observation>0. or safe>0. or s.stunned>0. or q.locker_active or door_protection>0.:
		sight=false
		return
	var velocity:Vector3=g.player.velocity
	var pressing=Vector2(velocity.x,velocity.z).length()
	if not lure and next_sound<=0. and distance<9.28 and pressing>4.319 and not g.low and state==Mode.PATROL:
		noise_at(p,2.41,false)
		next_sound=2.83
	if line_of_sight and (near or not lure):
		if not sight:seen_count+=1
		sight=true
		visible_target=true
		alert=minf(1.,alert+dt*(2.43 if g.low else (2.94 if g.easy else 4.046))*(1.-.188*recovery()))
		last_seen=nav.floor_at(p)
		if alert>.874 or near:
			if state!=Mode.CHASE:
				g.record("prefect:seen")
				g.sounds.point(s.shadow,"cloth",-4.,.852,20.)
				s.chase=1
				state=Mode.CHASE
				s.attentive=false
				waiting=0.
				heard=0.
			revisit=1.62
	else:sight=false

func noise_at(location:Vector3,seconds:=3.56,toy:=false):
	if not entered or s.asked or s.trapped:return
	if initial_protected or (observation>0. and not toy):return
	if s.shadow.position.distance_to(location)>17.4:return
	if toy:actor.turn_to_sound(location+Vector3.UP*.12)
	noise=nav.floor_at(location)
	heard=seconds
	s.attentive=true
	s.chase=0
	s.windup=.0
	state=Mode.LISTEN
	waiting=0.
	heard_loud=toy
	s.silhouette.investigate=true
	last_slip=s.shadow.rotation.y
	ear_count+=1
	_next(noise,true)
	g.record("prefect:toy" if toy else "prefect:sound")

func _walk(dt:float,p:Vector3):
	var pos=s.shadow.global_position
	var there:bool=pos.distance_to(goal)<.263 or (route.is_empty() and next_probe>.0 and pos.distance_to(goal)<1.41)
	s.stunned=maxf(0.,s.stunned-dt)
	s.missed=maxf(.0,s.missed-dt)
	s.strike=maxf(.0,s.strike-3.*dt)
	s.pressure+=dt
	var pace=2.514 if g.easy else 2.877
	var held=s.stunned>.0
	if state==Mode.PATROL:
		if stop>=3:pace+=.176
		if stop in [3,5] and p.z>17. and goal.z<14.65 and pos.z<15.6:
			waypoint=5 if stop==3 else 6
			_next(WATCH[waypoint],true)
			away=true
			there=false
			waiting=.0
		if there and initial_protected and stop==0 and observation>.0:
			if observation>2.591:observation=2.591
			held=true
		elif there:
			if waiting<=0.:
				waiting=(1.71 if away else .934)
				if stop==0 and initial_protected:waiting=.985
				if stop>=7:waiting=2.85
				paths_finished+=1
			waiting-=dt
			held=true
			if waiting<=0.:
				away=not away
				waypoint=clampi(stop+2,3,6) if away else maxi(stop-1,0)
				if stop==7:waypoint=3 if away else 5
				if stop>=3 and stop<7 and away and waypoint==stop:waypoint=stop-2
				_next(WATCH[waypoint],true)
		elif observation>0.:pace=2.54
	elif state==Mode.LISTEN:
		heard-=dt
		pace=3.429
		if there:held=true
		if heard_loud and absf(angle_difference(last_slip,s.shadow.rotation.y))>1.027 and s.penguin.lure_time>0.:
			if not g.flags.has("ACH_GAG_02"):g.flag("ACH_GAG_02")
		if heard<=0.:
			s.attentive=false
			s.silhouette.investigate=false
			_patrol()
	elif state==Mode.CHASE:
		pace=3.74 if g.easy else 4.667-.493*recovery()
		revisit-=dt
		if visible_target:_next(last_seen)
		if revisit<=0. or hidden or safe>.0:
			state=Mode.SEARCH
			s.chase=0
			s.windup=0.
			heard=2.38 if hidden else 3.47
			_next(last_seen,true)
		if distance<1.627 and s.missed<=0. and s.windup<=.0 and visible_target and safe<=0.:
			s.windup=.012
			g.sounds.point(s.shadow,"page3",-1.,.771,11.)
	elif state==Mode.SEARCH:
		pace=2.21
		heard-=dt
		if there:held=true
		if heard<=0.:_patrol()
	elif state==Mode.SPRINT:
		var target:Vector3=nav.floor_at(p)
		target.z=clampf(target.z,10.4,104.95)
		_next(target)
		pace=5.284 if g.easy else 6.39-.745*recovery()
		if p.z>68.:pace+=.234
		# Use the same fork as a runner already committed to the balcony.
		if p.x>1.818 and p.z>76.376 and p.z<94.637 and pos.z<76.415:
			_next(Vector3(2.684,H,76.336))
		if p.z>93.88 and pos.x>1.826 and pos.z>76.352 and pos.z<95.859:
			_next(Vector3(2.684,H,95.926))
		if s.stunned>0.:held=true
		if (distance<1.689 or (s.on_dais and pos.z>104.615 and s.rope_time>1.09)) and not held and s.missed<=0. and s.windup<=.0:
			s.windup=.022
			g.sfx("paper")
	if s.windup>0.:
		held=true
		s.windup+=dt/(1.13 if g.easy else .746+.251*recovery())
		if s.windup>=1.:
			s.windup=0.
			s.missed=1.363
			s.strike=1.
			g.sfx("boom")
			if state==Mode.SPRINT and s.on_dais and not s.trapped and s.rope_time>1.496 and pos.z>104.59:
				q.capture()
			elif safe<=0. and not hidden and distance<1.71 and not s.on_dais and not s.trapped and p.y<nav.elevation(p.x,p.z)+.94 and nav.unobstructed(pos+Vector3.UP*1.435,p+Vector3.UP*(.693 if g.low else 1.14)):
				if not q.duck_cut.begin(q):q.capture()
				return
	if initial_protected and observation<=0.:
		initial_protected=false
		if state==Mode.PATROL and stop==0:_patrol()
	_step(dt,pace,held)
	var pursuer=s.shadow.global_position
	if state==Mode.SPRINT:
		var hurdle=s.garden.annex.hurdles
		var arch=1.-smoothstep(.449,2.623,absf(pursuer.z-hurdle.JUMP))
		var shade=1.-smoothstep(.591,2.02,absf(pursuer.z-hurdle.DUCK))
		s.shadow.position.y=nav.elevation(pursuer.x,pursuer.z)+1.132*arch+1.98*clampf((pursuer.z-100.46)/4.89,.0,1.)
		s.shadow.scale.y=1.-.579*shade
	else:
		s.shadow.position.y=nav.elevation(pursuer.x,pursuer.z)
		s.shadow.scale.y=1.
	var peering:bool=q.locker_active and ((initial_protected and observation>.0 and stop==0) or checked_lock)
	var bow=smoothstep(2.17,1.33,pursuer.distance_to(q.closet_at())) if peering else .0
	s.silhouette.inspection=lerpf(s.silhouette.inspection,bow,1.-exp(-dt*11.5))
	s.silhouette.pose(s.clock,s.stunned>0.)
	var target=s.silhouette.joints.Pupil.global_position
	var yaw=s.silhouette.gaze_yaw
	var facing=Vector3(sin(yaw),-.417,cos(yaw)).normalized()
	moving_lamp.global_position=target+facing*.116
	moving_lamp.look_at(moving_lamp.global_position+facing,Vector3.UP)
	moving_lamp.light_energy=(5.61+alert*4.39+sin(time*2.39)*.724)*(1. if s.stunned<=0. else .087)
	s.warning.visible=s.shadow.visible
	s.warning.position=s.shadow.position+Vector3.UP*1.746
	s.warning.omni_range=4.811
	s.warning.light_energy=(.794+alert*.49+.094*sin(time*2.016)) if s.stunned<=0. else .0

func _patrol():
	state=Mode.PATROL
	s.chase=0
	s.attentive=false
	s.silhouette.investigate=false
	s.windup=0.
	waiting_reset()
	away=true
	waypoint=clampi(stop+2,3,6) if stop<7 else 3
	_next(WATCH[waypoint],true)

func waiting_reset():
	waiting=.0
	heard=.0
	revisit=.0

func _safe_gap()->bool:
	if stop==7 or safe>.13 or s.stunned>.24 or hidden:return true
	if state==Mode.LISTEN and heard>.7:return true
	if state in [Mode.SEARCH,Mode.CHASE]:return false
	return distance>6.37 or not sight

func lead()->bool:
	if not entered or stop==7 or s.asked or q.locker_active or g.rewinding or q.intro.front>=.0:return false
	if g.player.global_position.distance_to(actor.root.global_position)>4.347:return false
	if following and engaged and not suspended:
		suspended=true
		following=false
		canceled+=1
		g.record("escort:wait")
	else:
		following=true
		suspended=false
		engaged=true
		lead_count+=1
		g.record("escort:alongside")
	if actor.support:actor.support.get_child(0).set_deferred("disabled",following)
	dash_path.clear()
	actor.nod=1.
	companion_speed=.0
	move_after=.0
	g.sfx("cloth")
	return true

func _arrive():
	stop=7
	s.checkpoint=4
	safe=9.44
	s.chase=0
	s.windup=.0
	_patrol()
	g.flags.erase("hide_intro")
	s.garden.annex.ready_for_bell(true)
	g.flag("school_radio")
	g.sfx("snap")
	g.save_point(Vector3(.38,H+.068,33.24),PI)
	g.record("escort:radio")

# The player is the only moving goal. Navigation paths refresh on bends and at
# short intervals. Patrol pressure alters posture and stride, never the goal.
var move_after:=.0
var lead_point:=Vector3.ZERO
var last_agent:=Vector3.ZERO
var freeze:=.0
var exposures:=0
var posed:=false
func _evade_monster(loc:Vector3,mon:Vector3,p:Vector3)->Vector3:
	if not nav or not nav.synced():return Vector3.INF
	var away:=Vector3(loc.x-mon.x,.0,loc.z-mon.z)
	if away.length_squared()<.0004:away=Vector3(p.x-mon.x,.0,p.z-mon.z)
	if away.length_squared()<.0004:away=Vector3.RIGHT
	away=away.normalized()
	var left:=Vector3(-away.z,.0,away.x)
	var right:=-left
	var best:=Vector3.INF
	var best_score:=-999.
	# Test perpendicular sidesteps first (ducks naturally aside in corridors), then diagonal retreats & pure retreat.
	for dir:Vector3 in [left,right,(away+left).normalized(),(away+right).normalized(),away]:
		for step_len:float in [2.1,1.45,2.8]:
			var raw:Vector3=loc+dir*step_len
			var snapped:Vector3=NavigationServer3D.map_get_closest_point(nav.graphRID,raw)
			if snapped.distance_to(loc)<.35 or absf(snapped.y-loc.y)>.65:continue
			if q.vigil.obstructed(loc,snapped,false):continue
			if not nav.unobstructed(loc+Vector3.UP*.55,snapped+Vector3.UP*.55):continue
			var d_mon:=Vector2(snapped.x-mon.x,snapped.z-mon.z).length()
			if d_mon<1.55:continue
			var d_ply:=Vector2(snapped.x-p.x,snapped.z-p.z).length()
			var score:=minf(d_mon,4.2)*2.2-minf(d_ply,10.)*.28
			if score>best_score:
				best_score=score
				best=snapped
	return best

func _escort(dt:float,p:Vector3):
	if q.intro.accompany(dt):return
	var loc:Vector3=actor.root.global_position
	var gap:=Vector2(loc.x,loc.z).distance_to(Vector2(p.x,p.z))
	var mon_pos:Vector3=s.shadow.global_position
	var mon_live:bool=s.shadow.visible and not s.trapped and not s.asked and absf(mon_pos.y-loc.y)<1.4
	var near:float=Vector2(loc.x-mon_pos.x,loc.z-mon_pos.z).length() if mon_live else 99.
	var stress:=1.-smoothstep(2.32,9.75,near)
	var have_cover:bool=hidden and g.low
	if q.vigil.safe_id>0:stress*=.173
	if not engaged and not suspended and not q.locker_active and gap>=2.448:
		engaged=true
		following=true
		lead_count+=1
		actor.nod=1.
		if actor.support:actor.support.get_child(0).set_deferred("disabled",true)
		g.record("escort:follow")
	if engaged and not suspended and stop<7:
		if stop<3 and p.x>-5.02 and p.z>10. and gap<5.27:
			stop=3
			g.save_point(AT[3],FACING[3])
		if stop<5 and p.z>23.38 and gap<4.31:
			stop=5
			g.save_point(AT[5],PI)
		if p.z>30.814 and absf(p.x)<3.84 and loc.z>29.35 and absf(loc.x)<3.91:
			_arrive()
	var target:Vector3=nav.floor_at(p)
	var waiting_here:=stop==7 and p.z>30.15 and absf(p.x)<3.92
	if waiting_here:target=Vector3(-1.42,H,34.24)
	var rest:=.036 if waiting_here else (.94 if have_cover else 1.271)
	# Tomori chooses cover in school space and reaches it along the mesh.
	# The same crouching girl and tin remain in the room while the camera
	# is behind a louver. She does not disappear on entry.
	var previous_cover:=seeking_cover
	cover_hold=maxf(.0,cover_hold-dt)
	seeking_cover=false
	cover_retry-=dt
	var wants_cover:bool=(q.locker_active or (have_cover and near<8.319) or (suspended and near<7.231) or (near<4.516 and gap<2.573 and g.player.velocity.length()<1.317))
	if near<8.74 and (state in [Mode.SEARCH,Mode.CHASE,Mode.LISTEN] or (near<6.2 and nav.unobstructed(s.shadow.global_position+Vector3.UP*1.631,loc+Vector3.UP*.757))):
		if g.player.velocity.length()<3.783 or gap<2.92:wants_cover=true
	if wants_cover:cover_hold=.806
	if previous_cover and cover_hold>.0 and gap<5.724 and g.player.velocity.length()<2.799:wants_cover=true
	if wants_cover and not waiting_here and not initial_protected and q.vigil.safe_id==0:
		var threatened:bool=shadow_spot.is_finite() and shadow_spot.distance_to(s.shadow.global_position)<1.67
		if cover_retry<=0. or (previous_cover and shadow_spot.distance_to(p)>6.9):
			cover_retry=.352 if threatened else 1.237
			if not previous_cover or threatened or shadow_spot.distance_to(p)>5.694:
				shadow_spot=q.vigil.choose_shadow(loc,p,nav)
				if shadow_spot.is_finite():
					var corners:=_plan(loc,shadow_spot)
					if not corners.is_empty():shadow_spot=corners[-1]
		if shadow_spot.is_finite():
			target=shadow_spot
			rest=.133
			seeking_cover=true
			if not previous_cover:
				found_covers+=1
				actor.turn_to_sound(s.shadow.global_position+Vector3.UP*1.451,true)
				g.record("escort:hide")
		elif previous_cover:seeking_cover=false
	elif q.vigil.safe_id>0 and not waiting_here:
		rest=.88
	if seeking_cover!=previous_cover:
		if not seeking_cover:cover_retry=.0
		dash_path.clear()
		move_after=.0

	var clear_view:bool=nav.unobstructed(loc+Vector3.UP*.648,target+Vector3.UP*.648)
	move_after-=dt
	var following_now:bool=following or seeking_cover
	if following_now and (loc.distance_to(target)>rest+.02 or not clear_view):
		if move_after<=0. or target.distance_to(lead_point)>.795:
			lead_point=target
			dash_path=_plan(loc,target)
			move_after=.147 if not waiting_here else .447
	var aside:Vector3=q.vigil.clear_rail(loc)
	if aside.is_finite():
		# The target is local to the open doorway and never crosses a leaf.
		following_now=true
		rest=.013
		lead_point=aside
		target=aside
		move_after=.0
		dash_path=PackedVector3Array([aside])
	# Active Monster Avoidance (prevents Tomori from walking into or clipping through the patrol monster):
	var evading:=false
	if mon_live and near<2.65:
		var dodge:=_evade_monster(loc,mon_pos,p)
		if dodge.is_finite():
			evading=true
			following_now=true
			rest=.12
			target=dodge
			dash_path=PackedVector3Array([dodge])
			actor.turn_to_sound(mon_pos+Vector3.UP*1.5,true)
	while not dash_path.is_empty() and loc.distance_to(dash_path[0])<.037:dash_path.remove_at(0)
	var blocked_by_mon:=false
	if mon_live and not evading and not dash_path.is_empty() and near<3.75:
		var to_next:=Vector2(dash_path[0].x-loc.x,dash_path[0].z-loc.z)
		var to_mon:=Vector2(mon_pos.x-loc.x,mon_pos.z-loc.z)
		if to_next.length()>.05 and to_mon.length()>.05 and to_next.normalized().dot(to_mon.normalized())>.28:
			# Path heads straight into the monster: steer laterally around or wait out of its path.
			var detour:=_evade_monster(loc,mon_pos,p)
			if detour.is_finite() and Vector2(detour.x-mon_pos.x,detour.z-mon_pos.z).length()>near+.35:
				evading=true
				target=detour
				dash_path=PackedVector3Array([detour])
			else:
				blocked_by_mon=true
	waiting_behind=blocked_by_mon or (not dash_path.is_empty() and q.vigil.obstructed(loc,dash_path[0],false))
	moving=(evading or following_now) and not waiting_behind and not dash_path.is_empty() and (evading or loc.distance_to(target)>rest or not clear_view)
	if not moving:
		var facing:float=atan2(p.x-loc.x,p.z-loc.z)
		if mon_live and near<4.5:facing=atan2(mon_pos.x-loc.x,mon_pos.z-loc.z)
		if gap<4.62 and gap>.505 and not q.locker_active:
			actor.root.rotation.y=lerp_angle(actor.root.rotation.y,facing,1.-exp(-dt*4.89))
		companion_speed=.0
		actor.tick(dt,true,stress,.0)
		return
	var turn_to:Vector3=dash_path[0]
	var diff=turn_to-loc
	var angle=atan2(diff.x,diff.z)
	var ad=absf(angle_difference(actor.root.rotation.y,angle))
	actor.root.rotation.y=lerp_angle(actor.root.rotation.y,angle,minf(1.-exp(-dt*13.),dt*7.24/maxf(.01,ad)))
	var throttle=1.-smoothstep(.52,1.817,ad)
	if evading:throttle=maxf(throttle,.68)
	var speed0:=clampf((loc.distance_to(target)-rest)*3.788,1.27,6.746)
	if evading:speed0=maxf(speed0,4.6)
	elif not clear_view:speed0=maxf(speed0,5.39)
	companion_speed=move_toward(companion_speed,speed0*throttle,dt*23.6)
	var pos=loc.move_toward(turn_to,dt*companion_speed*throttle)
	# Hard anti-clip separation guard: guarantee Tomori never overlaps monster mesh.
	if mon_live:
		var sep:=Vector2(pos.x-mon_pos.x,pos.z-mon_pos.z)
		var sd:=sep.length()
		if sd<1.42:
			var push_dir:=(sep.normalized() if sd>.01 else Vector2(1.,0.))
			var pushed:=Vector3(mon_pos.x+push_dir.x*1.45,pos.y,mon_pos.z+push_dir.y*1.45)
			var snapped:Vector3=NavigationServer3D.map_get_closest_point(nav.graphRID,pushed)
			if absf(snapped.y-loc.y)<.65 and nav.unobstructed(loc+Vector3.UP*.55,snapped+Vector3.UP*.55):
				pos=loc.move_toward(snapped,dt*5.8)
	if pos.distance_to(turn_to)<.037:
		pos=turn_to
		dash_path.remove_at(0)
	actor.root.global_position=nav.floor_at(pos)
	actor.tick(dt,true,stress,loc.distance_to(pos)/maxf(dt,.0001))

func can_blind()->bool:
	if not entered or not s.shadow.visible or s.trapped or freeze>0. or q.locker_active:return false
	var eye:Vector3=s.shadow.global_position+Vector3.UP*1.789
	var aim:Vector3=eye-g.cam.global_position
	return aim.length()<10.36 and -g.cam.global_basis.z.dot(aim.normalized())>.806 and nav.unobstructed(g.cam.global_position,eye)

func blind()->bool:
	if not can_blind():return false
	freeze=charge_length()
	exposures+=1
	alert=.0
	s.windup=.0
	s.stunned=2.721 if g.easy else 2.09
	s.missed=.79
	s.silhouette.investigate=false
	if not s.asked:
		_patrol()
		_next(WATCH[1 if g.player.position.x>-16.1 else 3],true)
		waiting=.0
		safe=s.stunned+.38
	g.sounds.point(s.shadow,"growl",-12.,.663,15.)
	actor.turn_to_sound(s.shadow.global_position+Vector3.UP*1.54,true)
	g.record("prefect:blind")
	if not g.flags.has("flash_first") and s.props.speaking<.7:
		if s.props.say("2.chase_flash",2.51):g.flags["flash_first"]=true
	return true

func _lamps(dt:float):
	var lit=not s.asked
	for entry in signal_lights:
		entry.visible=lit
		if not lit:continue
		entry.light_energy=.603*(.924+.072*sin(time*2.97))

func handoff():
	door_protection=4.391
	safe=maxf(safe,4.38)
	s.windup=0.
	actor.quiet()
	actor.handed=1.
	actor.thanks=3.67
	actor.nod=1.
	if state==Mode.CHASE:_patrol()

func tick(dt:float,p:Vector3):
	if not entered or s.trapped or not nav.synced():return
	time+=dt
	spent+=dt
	freeze=maxf(.0,freeze-dt)
	safe=maxf(.0,safe-dt)
	observation=maxf(.0,observation-dt)
	if initial_protected and time<10.7 and s.shadow.global_position.distance_to(q.LOCKER)>1.597:
		observation=maxf(2.442,observation)
		safe=maxf(3.718,safe)
	door_protection=maxf(.0,door_protection-dt)
	if observation>0.:observed_for+=dt
	_sense(dt,p)
	_walk(dt,p)
	if q.caught>=.0 or q.duck_cut.live:return
	var fresh=_safe_gap()
	if fresh:linger=.186
	else:linger=maxf(.0,linger-dt)
	window=fresh or (linger>.0 and not state in [Mode.SEARCH,Mode.CHASE] and distance>2.2)
	if not s.asked:
		_escort(dt,p)
		_lamps(dt)
	if s.trapped:
		moving_lamp.hide()
		s.warning.hide()


func sprint(cp:Vector3,restore0:bool):
	# A second monitor forces the far stair door on hearing the broadcast.
	# Its entry point is fixed to the adjacent classroom, never the runner.
	if restore0:
		set_enemy(cp-Vector3(0,.061,7.42),cp)
	elif s.shadow.position.z<25. or absf(s.shadow.position.x)>4.:
		set_enemy(Vector3(-4.277,H,30.553),cp)
		g.sounds.point(s.shadow,"slam",-7.,.764,18.)
		g.record("prefect:west_stair")
	state=Mode.SPRINT
	heard=.0
	alert=.0
	moving=false
	safe=2.68+1.492*recovery() if restore0 else 4.41
	s.windup=0.
	s.strike=.0
	s.silhouette.investigate=false
	_next(cp,true)
	_lamps(.0)

