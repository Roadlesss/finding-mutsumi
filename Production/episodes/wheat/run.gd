extends "res://episodes/wheat/leap.gd"

# Both runners move on a continuous apron. The camera can look along it
# from either shoulder; no part of the route advances while W is released.
var race_done:=false
var coast_intro:=false
var return_t:=.0
var rig_display:=.0
var warm:=.0
var alarm:=""
var side_aim:=.0
var taught:={}
var shoulder_yaw:=.0
var eye_lift:=.0
var flight_v:=.0
var last_pose:=""
var mutsu_pose:=""
var mutsu_pose_cd:=.0
var mutsu_x:=.52
var mutsu_y:=.0
var mutsu_vy:=.0
var mutsu_hop_delay:=.0
var foot_time:=.0
var station_sets:={}
var follow_light:=.0
var pair_pitch:=.0
var relief_step:=.0

func init_run():
	await preload("res://set/reel_stock.gd").next_frame(42./100.)
	_roll_set()
	await preload("res://set/reel_stock.gd").next_frame(.633)
	_score()
	# Kept for the optional snow, harbour and buggy outings. The contact
	# lens on the main stretch is the player's live camera.
	camera_prop=group(nyamu)
	clicker=group(nyamu)
	hand_clap=group(clicker)
	camera_prop.hide()
	clicker.hide()
	cam.environment.fog_enabled=true
	cam.environment.fog_light_color=Color("ffd8ab")
	cam.environment.fog_density=.009
	cam.environment.ambient_light_energy=.545
	sun.light_energy=1.032
	sun.light_color=Color("fff2d9")
	cam.far=294.
	sun.rotation=V(-.431,-2.64,.0)
	sun.shadow_enabled=true
	sun.shadow_blur=1.543
	sun.directional_shadow_max_distance=36.
	cam.fov=54.
	pin=clampi(int(mem.get("pin",0 if section==1 else (1 if section==2 else 5))),0,7)
	_load_station_data()
	await preload("res://set/reel_stock.gd").next_frame(.88)
	_return_to_field()

func _return_to_field():
	sprinting=false
	engaged=false
	nyamu.show()
	mutsu.show()
	return_t=.0
	frozen=.0
	lens=false
	raise_t=.0
	bend_t=.0
	penalty=.0
	pace=.0
	flight_v=.0
	grounded=true
	air=.0
	stride_v=Vector3.ZERO
	visible_tile=-999
	last_pose=""
	pos=Vector3.ZERO
	run_d=float(PINS[pin])
	if pin==0:run_d=-7.55
	if pin in [1,2] and int(remembered.get("pin",0))==pin:
		pos.x=clampf(float(remembered.get("x",0)),-5.2,5.2)
		run_d-=clampf(float(remembered.get("z",0)),-8.,.0)
	remembered.clear()
	road.position.z=run_d
	_keep_road()
	_actors_on_foot(.0)
	relay.advance(self,.0,true)
	voyage.spin(self)
	_eyepiece(1.)
	_side_trails()
	if not engaged:field_ready=true

var field_ready:=false
func _side_trails():
	var stop:=-1
	if absf(run_d-PINS[1])<31.:stop=0
	if absf(run_d-PINS[2])<31.:stop=1
	station_index=stop
	if stop<0:return
	station_pos=Vector3(pos.x,pos.y,PINS[stop+1]-run_d)
	transit=1.
	departure=-1
	if not station_sets.has(stop):
		deck=group(road,Vector3(.0,.0,-PINS[stop+1]))
		station_sets[stop]=deck
		if stop==0:winter.install(self)
		else:port.reserve(self)
		engaged=winter.active or port.active
		if engaged:_free_steps();return
	else:deck=station_sets[stop]
	if stop==0:winter.update_counter(self,winter.near(self),winter.best)
	elif stop==1:port._display()

func _optional_cart()->bool:
	return not driving and not engaged and Vector2(pos.x+4.864,run_d-259.22).length()<2.153

func _side_action()->bool:
	return not race_done and not driving and not engaged and (winter.near(self) or port.near(self) or _optional_cart())

func _input_run(ev:InputEvent):
	if driving:
		if ev.is_action_pressed("alt_action"):
			_disembark(false)
			_return_to_field()
			return
		_driver_input(ev)
		return
	if engaged:
		_lift_input(ev)
		return
	if race_done or ev.is_echo():return
	if ev is InputEventMouseMotion:
		var gain:float=host.sensitivity()*(.611 if lens else 1.)
		shoulder_yaw=clampf(shoulder_yaw-ev.relative.x*gain,-1.13,1.13)
		eye_lift=clampf(eye_lift-ev.relative.y*gain,-.439,.465)
	elif ev.is_action_pressed("jump") and grounded:
		flight_v=5.621
		grounded=false
		sfx("paper")
	elif (ev.is_action_pressed("extra") or ev.is_action_pressed("action")) and _side_action() and grounded:
		_free_steps()
		if _optional_cart():
			if "portrait_pose" in players.taki:players.taki.portrait_pose=Callable()
			players.taki.show()
			_take_wheel()
		else:
			engaged=true
			stride_v=Vector3.ZERO
			if winter.near(self):winter.start(self)
			else:port.start()
	elif ev.is_action_pressed("retry"):
		shoulder_yaw=.0
		eye_lift=.0
		_return_to_field()

func _free_steps():
	for who in [nyamu,mutsu]:
		if "footwork" in who:who.footwork=null

func _actors_on_foot(dt:float):
	var shift:=smoothstep(.1,1.3,pace)
	var drift:=clampf(stride_v.x*.083,-.318,.318)
	var rise:=pos.y
	var toward:=atan2(stride_v.x,stride_v.z) if pace>.1 else PI
	var moving:="idle" if pace<.21 else ("jog" if pace>2.94 else "walk")
	if not grounded:moving="jump"
	if moving!=last_pose:
		last_pose=moving
		motion(nyamu,moving,99.)
		if moving=="jump":mutsu_hop_delay=.17
		else:mutsu_pose_cd=.24 if moving=="idle" else .19
	# Mutsumi follows naturally with phase lag, independent lateral inertia, and delayed hop (no 100% clone sync).
	if mutsu_pose_cd>.0:
		mutsu_pose_cd=maxf(.0,mutsu_pose_cd-dt)
	if mutsu_hop_delay>.0:
		mutsu_hop_delay-=dt
		if mutsu_hop_delay<=.0 and mutsu_y<=.01:
			mutsu_vy=11.4
	if mutsu_y>.0 or mutsu_vy>.0:
		mutsu_vy-=dt*17.2
		mutsu_y=maxf(.0,mutsu_y+mutsu_vy*dt)
		if mutsu_y<=.0:mutsu_vy=.0
	var want_m:String="jump" if mutsu_y>.06 else ("idle" if pace<.18 else ("jog" if pace>3.25 else "walk"))
	if want_m!=mutsu_pose and (mutsu_pose_cd<=.0 or want_m=="jump"):
		mutsu_pose=want_m
		motion(mutsu,want_m,99.)
	var target_mx:float=pos.x+.58+.16*sin(age*.72)
	if dt<=.0:mutsu_x=target_mx
	else:mutsu_x=lerpf(mutsu_x,target_mx,1.-exp(-dt*3.4))
	for i in 2:
		var who:Node3D=[nyamu,mutsu][i]
		if "footwork" in who and not who.footwork:
			who.footwork=preload("coast_step.gd").new().track(road,.0 if i==0 else .47,1.0 if i==0 else 1.09)
		var step_offset:float=(.64+.21*sin(age*1.15))*shift
		var heel:float=relay.floor_y(run_d+(step_offset if i else .0))
		var ax:float=(pos.x-.42) if i==0 else mutsu_x
		var ay:float=(heel+rise) if i==0 else (heel+mutsu_y)
		who.position=V(ax,ay,.0 if i==0 else -.22-step_offset)
		var yaw_target:float=toward if i==0 else atan2(target_mx-mutsu_x+stride_v.x*.45,stride_v.z if absf(stride_v.z)>.15 else -1.)
		who.rotation.y=rotate_toward(who.rotation.y,yaw_target,dt*(9.63 if i==0 else 5.2)) if dt>0. else PI
		if "velocity" in who:who.velocity=clampf((1.06 if i==0 else .92)*pace,.0,4.151)
		if "gaze" in who:
			if i==1 and sin(age*.55)>.55:who.gaze=nyamu.global_position+Vector3(.0,1.42,.0)
			else:who.gaze=who.global_position+Vector3(drift*(2.1 if i==0 else 1.4),1.342,-3.672)
		shadow_pair[i].position=Vector3(who.position.x,heel+.026,who.position.z)
		shadow_pair[i].visible=(rise if i==0 else mutsu_y)<.553
	foot_time-=pace*dt
	if grounded and pace>.16 and foot_time<.0:
		foot_time=.644 if pace<2.94 else 1.287
		if host.foley:host.foley.point(nyamu,"step",-20.9,rng.randf_range(.923,1.048),9.)

func _eyepiece(dt:float):
	var eye:=raise_t
	var moving:=smoothstep(1.,5.61,pace)
	var glance:Vector2=relay.framed(run_d)
	var gaze:=shoulder_yaw+glance.x*(1.-eye)
	var orbit:=Vector3(sin(gaze),.0,cos(gaze))
	var base:=Vector3(pos.x,relay.floor_y(run_d),0.)
	var from:=base+orbit*lerpf(4.13+moving*.659,-.79,eye)
	from.y+=lerpf(1.46+.247*moving,1.397,eye)+pos.y*.39
	var toward:=base-orbit*lerpf(4.896,6.392,eye)
	toward.y+=1.054+eye*.503+eye_lift*5.131+glance.y*.671+pos.y*.212
	var blend:=1.-exp(-dt*(12.9 if not steady else 9.763))
	var lens_pitch:=lerpf(49.81+moving*3.837,51.648,eye)
	cam.fov=lerpf(cam.fov,lens_pitch,blend)
	cam.position=cam.position.lerp(from,blend)
	cam.quaternion=cam.quaternion.slerp(Basis.looking_at(toward-cam.position,Vector3.UP).get_rotation_quaternion(),blend)
	for actor0 in [nyamu,mutsu]:
		var relative:=Vector2(cam.position.x-actor0.position.x,cam.position.z-actor0.position.z)
		actor0.visible=relative.length()>.782 and eye<.667

func _on_foot(dt:float):
	lens=Input.is_action_pressed("lens")
	raise_t=move_toward(raise_t,1. if lens else 0.,dt*4.38)
	if not lens:
		shoulder_yaw=move_toward(shoulder_yaw,.0,dt*1.169)
		eye_lift=move_toward(eye_lift,.0,dt*.387)
	var v:=Input.get_vector("left","right","forward","back")
	var aim:=2.21 if lens else (5.842 if Input.is_action_pressed("sprint") else 3.826)
	var wanted:=Vector3(v.x,0,v.y)*aim
	var accel:=23.63 if v.is_zero_approx() else 17.8
	stride_v=stride_v.move_toward(wanted,dt*accel)
	var d:=clampf(run_d-stride_v.z*dt,-12.,END_D)
	var corrected:=relay.sweep(self,Vector2(pos.x,run_d),Vector2(pos.x+stride_v.x*dt,d))
	var old_x:=pos.x
	var last:=run_d
	pos.x=corrected.x
	run_d=corrected.y
	pace=Vector2(pos.x-old_x,run_d-last).length()/maxf(dt,.001)
	if not grounded:
		flight_v-=dt*15.372
		pos.y+=dt*flight_v
		if pos.y<=.0:
			pos.y=.0
			grounded=true
			flight_v=.0
			if host.foley:host.foley.point(nyamu,"step",-11.71,.941,8.)
	road.position.z=run_d
	_keep_road()
	voyage.spin(self)
	_actors_on_foot(dt)
	relay.advance(self,dt,false)
	if pin<7 and run_d>=PINS[pin+1]:
		pin+=1
		reel_checkpoint=-1
		section=3 if pin>=5 else 2
		_save_race()
		if host.foley and pin in [1,5]:host.foley.chapter(8,section)
	_side_trails()
	_eyepiece(dt)
	if winter.near(self):hud_line=key("extra")+" "+chart.text("8.ridge")
	elif port.near(self):hud_line=key("extra")+" "+chart.text("8.basin")
	elif _optional_cart():hud_line=key("extra")+" "+chart.text("8.flight")
	if run_d>=END_D-.0001:
		race_done=true
		_free_steps()
		lens=false
		nyamu.show()
		mutsu.show()
		for a in [nyamu,mutsu]:
			if "velocity" in a:a.velocity=.0
			motion(a,"idle",1.3)

func run_tick(dt:float):
	whiteout=maxf(.0,whiteout-dt*3.6)
	if driving:
		if _cross_tick(dt):
			_disembark()
			_return_to_field()
		return
	if engaged:
		if winter.active:winter.tick(self,dt)
		elif port.active:port.tick(dt)
		if not winter.active and not port.active:
			engaged=false
			station_index=-1
			stride_v=Vector3.ZERO
			last_pose=""
			sprinting=false
		return
	if race_done:
		return_t+=dt
		whiteout=smoothstep(.128,.756,return_t)
		if return_t>.806:coast_intro=true
		return
	_on_foot(dt)
