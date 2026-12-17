extends "res://episodes/wheat/motor.gd"
# Switchbacks in the chase can be driven on analogue axes. The approach, lip,
# free flight and pendulum all use one chassis and one continuous coordinate space.
enum Shot { ROAD, AIM, CLAP, AIR, CABLE, DROP, LAND, OUT, RESET }
const BoardPose=preload("pose.gd")
const ANGLES=[.108,.291,.504]
const KICK:=13.
const WEIGHT:=14.1
const HUB:=Vector3(15.,9.652,0.)
const EARLY:=-105.
const REENTRY:=-5.
const CHICANES=[-80.,-52.,-27.]
var driving:=false
var shot:=Shot.ROAD
var shot_t:=0.
var travel_t:=0.
var mover_t:=0.
var request_lane:=1
var launch_a:=.291
var hand_t:=0.
var shutter_set:=-1
var throttle:=0.
var steer_v:=0.
var steering:=0.
var rolling:=false
var salt_x:=-105.
var salt_y:=0.
var salt_z:=0.
var v_ball:=Vector2.ZERO
var cable_l:=10.
var cable_a:=0.
var cable_w:=0.
var cue_hook:=false
var gate_no:=0
var film_pos:=[]
var launch_rank:=-1
var horizon_cache:={}
var shock_origin:=Vector3.ZERO
var afterglow:=0.
var which_board:=-1

func _voiced(cue_id:String,t:=2.27):
	if oncees.has(cue_id):return
	oncees[cue_id]=true
	if host.has_method("voice"):host.voice(cue_id,t)

func _position_of_pad(i:int)->float:
	var tilt:float=ANGLES[i]
	var time:=11./(cos(tilt)*KICK)
	return _curve(tilt,time).y

func _curve(tilt:float,t:float)->Vector2:
	return Vector2(cos(tilt)*KICK*t,5.*tan(tilt)+sin(tilt)*KICK*t-.5*WEIGHT*t*t)

func _in_cab(a):
	if not driving:return
	var sk:Skeleton3D=a.joints
	# Correct the pelvis to the seat rather than guessing if a clip is recorded
	# about the floor or the hips. The feet remain in the footwell.
	var hip:=sk.get_bone_global_pose(a.ids.Pelvis).origin
	var t:=sk.to_local(a.to_global(V(0.,1.124,.015)))
	var bone_pos:=sk.get_bone_pose_position(a.ids.Pelvis)
	sk.set_bone_pose_position(a.ids.Pelvis,bone_pos+t-hip)
	var brake:=float(rolling)
	var lean:=.086*steering
	var land:=.17*afterglow
	var forward:=(.116 if a.role=="taki" else .012)+land+brake*.067-.105*buggy.rotation.z
	a.joint("Spine",V(forward,0.,lean))
	a.joint("Neck",V(-forward*.61,0.,lean*-.7))
	# The wheel turns about its local Y axis. Keep the hands mounted
	# on two rim points through steering, compression and take-off.
	if a.role=="taki":
		for q in [-1.,1.]:
			var side:=".L" if q>.0 else ".R"
			if a.has_method("gesture"):a.gesture(side,"hold_prop",.938)
			var radial:=V(sin(.485),.0,-q*cos(.485))
			var reach:=steer.to_global(radial*.224+Vector3.UP*.052)
			var elbow:Vector3=a.to_global(V(q*.243,1.175,.034))
			BoardPose.grip(a,q,reach,steer.global_basis*Vector3.DOWN,1.,steer.global_basis*(-radial),elbow)
	elif a.role=="nyamu":
		for q in [-1.,1.]:
			var side:=".L" if q>.0 else ".R"
			if a.has_method("gesture"):a.gesture(side,"hold_prop",.96)
			var corner:=hand_board.to_global(V(.337*q,-.088,-.091))
			var elbow:Vector3=a.to_global(V(q*.243,1.126,.082))
			BoardPose.grip(a,q,corner,hand_board.global_basis*Vector3.BACK,1.,hand_board.global_basis*Vector3.LEFT*q,elbow)
	elif a.role=="mutsumi":
		a.joint("Head",V(-.047,-.086-.094*steering,.051*sin(travel_t*1.669)))
		for q in [-1.,1.]:
			var side:=".L" if q>.0 else ".R"
			if a.has_method("gesture"):a.gesture(side,"hold_prop",.799)
			BoardPose.grip(a,q,a.to_global(V(q*.179,1.165,.354)),frame.global_basis*Vector3.RIGHT,.989)

func _rider(n:Node3D,at:Vector3,id:String):
	film_pos.append([n,n.get_parent(),n.transform])
	n.reparent(frame,false)
	n.position=at
	n.rotation=V(.0,PI*.5,.0)
	if "velocity" in n:n.velocity=0.
	n.set_meta("contact_wrists",true)
	if "portrait_pose" in n:n.portrait_pose=_in_cab
	n.show()
	motion(n,id,3600.)
	if n.has_method("replace_part"):n.replace_part(id)

func _take_wheel():
	driving=true
	lens=false
	raise_t=0.
	sprint_boost=0.
	glow_pulse=0.
	penalty=0.
	guard_lock=0.
	bend_t=0.
	hud_line=""
	hud_note=""
	horizon_cache={"fog":cam.environment.fog_density,"fov":cam.fov,"bg":cam.environment.background_color,
		"light":cam.environment.fog_light_color,"far":cam.far,"energy":sun.light_energy,"colour":sun.light_color}
	road.hide()
	for q in [field_set,film_fog,camera_prop,clicker,track_flash,shadow_pair[0],shadow_pair[1]]:q.hide()
	_rigging([_position_of_pad(0),_position_of_pad(1),_position_of_pad(2)])
	pendulum.position=HUB
	film_pos.clear()
	_rider(players.taki,V(.267,0.,.412),"drive")
	_rider(nyamu,V(-.67,0.,.414),"sit")
	_rider(mutsu,V(.261,0.,-.422),"sit")
	motion(players.taki,"push",.811)
	cam.fov=57.
	cam.far=298.
	cam.environment.fog_density=.00471
	cam.environment.background_color=Color("ed9e87")
	cam.environment.fog_light_color=Color("c4798a")
	sun.light_color=Color("ffddbb")
	sun.light_energy=.914
	request_lane=1
	launch_a=ANGLES[1]
	travel_t=0.
	mover_t=.0
	whiteout=1.
	_voiced("8.wheel")
	sfx("rail")
	_rewind_cab()
	_refresh_cab(0.)
	_cross_camera(.0,true)

func _disembark(completed:=true):
	driving=false
	for info in film_pos:
		var n:Node3D=info[0]
		n.reparent(info[1],false)
		n.transform=info[2]
		n.set_meta("contact_wrists",false)
		if "portrait_pose" in n:n.portrait_pose=Callable()
		if n.has_method("replace_part"):n.replace_part("")
		motion(n,"idle",.3)
	film_pos.clear()
	runway.hide()
	runway.queue_free()
	road.show()
	field_set.show()
	for mark in shadow_pair:mark.show()
	cam.environment.fog_density=horizon_cache.fog
	cam.environment.background_color=horizon_cache.bg
	cam.environment.fog_light_color=horizon_cache.light
	cam.fov=horizon_cache.fov
	cam.far=horizon_cache.far
	sun.light_energy=horizon_cache.energy
	sun.light_color=horizon_cache.colour
	whiteout=1.
	if not completed:return
	pin=6
	_save_race()
	sfx("snap")
	_voiced("8.return")

func _set_shot(which:int):
	shot=which
	shot_t=.0

func _rewind_cab():
	if drift.active:
		drift.release(self)
		buggy.rotation=Vector3.ZERO
		underbody.rotation=Vector3.ZERO
		cam.position=V(EARLY-8.836,4.27,0.)
		cam.look_at(V(EARLY+9.64,1.21,0.))
	salt_x=REENTRY if stage_wheel==1 else EARLY
	salt_y=0.
	salt_z=0.
	v_ball=Vector2.ZERO
	throttle=0.
	steer_v=.0
	steering=.0
	rolling=false
	afterglow=.0
	hand_t=.0
	gate_no=3 if stage_wheel==1 else 0
	cue_hook=false
	launch_rank=-1
	buggy.rotation=Vector3.ZERO
	haul.hide()
	pendulum.show()
	safety.hide()
	for j in 3:
		choke[j].visible=j>=gate_no
		catches[j].show()
		catches[j].scale=Vector3.ONE
	_set_shot(Shot.AIM if stage_wheel==1 else Shot.ROAD)
	_swing_sets()

func _wind()->float:
	var rate:=.68 if safe else 1.
	return rate

func _swing_sets():
	for j in 3:
		var p:Node3D=catches[j]
		p.position.z=fposmod((mover_t*5.16+11.07*j-2.909)+16.605,33.21)-16.605
		p.visible=p.position.z<5.977
		var size0:=1.-smoothstep(3.413,6.,p.position.z)
		p.scale=Vector3.ONE*maxf(.038,size0)
		landing_lights[j].visible=request_lane==j
		var f:float=1.+.019*sin(mover_t*6.317)
		landing_lights[j].scale=V(f,1.,1.)
	var latched:=_overlap()
	current_cone.visible=latched and shot==Shot.AIM
	current_cone.position=V(11.,_position_of_pad(request_lane)+.02,catches[request_lane].position.z)
	current_cone.rotation.z=.067*sin(mover_t*4.17)
	if latched and which_board!=request_lane and shot==Shot.AIM:
		which_board=request_lane
		sfx("chime")
	if not latched:which_board=-1

func _overlap()->bool:
	return absf(catches[request_lane].position.z)<(2.484 if safe else 1.895)+(.664 if timed_heat else .0)

func _adjust_pitch(step:int):
	var choice:=clampi(request_lane+step,0,2)
	if choice==request_lane:return
	request_lane=choice
	sfx("paper")
	_swing_sets()

func _missed_car():
	if shot in [Shot.OUT,Shot.RESET]:return
	if shot==Shot.AIR:_voiced("8.hook")
	stumble_count+=1
	_save_race()
	shock_origin=buggy.position if drift.active else V(salt_x,salt_y,salt_z)
	_set_shot(Shot.RESET)
	burst(shock_origin+Vector3.UP*1.023,ROSE,2.074,true)
	spark(shock_origin+Vector3.UP*1.019,WARM,24)
	sfx("hit")
	afterglow=1.
	hand_t=.0

func _clap(lock_cable:bool):
	# One actual lock moment. The airborne collision still checks a swept
	# intersection with the fixed deck, so misses cannot snap to a platform.
	cue_hook=lock_cable
	launch_a=ANGLES[request_lane]
	launch_rank=request_lane if not cue_hook and _overlap() else -1
	for j in 3:
		if j!=launch_rank:catches[j].hide()
		else:catches[j].scale=Vector3.ONE
	current_cone.hide()
	_set_shot(Shot.CLAP)
	hand_t=.451
	sfx("snap")
	burst(frame.global_position+Vector3.UP*1.332,GLOW,1.724,true)

func _driver_input(ev:InputEvent):
	if ev.is_echo():return
	if ev.is_action_pressed("retry"):
		_missed_car()
		return
	match shot:
		Shot.AIM:
			if ev.is_action_pressed("left") or ev.is_action_pressed("back"):_adjust_pitch(-1)
			elif ev.is_action_pressed("right") or ev.is_action_pressed("forward"):_adjust_pitch(1)
			elif ev.is_action_pressed("action") or ev.is_action_pressed("extra"):_clap(false)
			elif ev.is_action_pressed("jump"):_clap(true)
		Shot.CLAP,Shot.AIR:
			if ev.is_action_pressed("jump"):cue_hook=true
		Shot.CABLE:
			if ev.is_action_pressed("action") or ev.is_action_pressed("jump") or ev.is_action_pressed("extra"):_tow_release()

func _drive_chicane(dt:float):
	var axis:=Input.get_axis("left","right")
	rolling=Input.is_action_pressed("back") or Input.is_action_pressed("crouch")
	var push:=Input.is_action_pressed("forward") or Input.is_action_pressed("sprint")
	var wish:=6.21 if rolling else (17.81 if push else 12.11)
	var approach:=smoothstep(-22.,-6.,salt_x)
	var local_dt:=dt*_wind()
	steering=lerpf(steering,axis,1.-exp(-11.16*dt))
	throttle=move_toward(throttle,wish,dt*(17.7 if rolling else 9.816))
	steer_v=lerpf(steer_v,axis*(9.717 if rolling else 7.211),1.-exp(-dt*(5.11 if rolling else 8.42)))
	salt_z=clampf(salt_z+steer_v*local_dt,-4.373,4.373)
	salt_z=lerpf(salt_z,.0,1.-exp(-dt*approach*10.56))
	salt_x=minf(REENTRY,salt_x+throttle*local_dt*(1.-.69*approach))
	if gate_no==0 and drift.fork(self):return
	for j in 3:
		var distance:float=CHICANES[j]-salt_x
		choke[j].visible=distance> -2.16
		if j!=gate_no or distance>1.193:continue
		var safe_margin:=1.502 if safe else 1.88
		var good:=salt_z>safe_margin if j==0 else (salt_z< -safe_margin if j==1 else absf(salt_z)>safe_margin+.34)
		if not good:
			_missed_car()
			return
		gate_no+=1
		sfx("click")
		spark(V(salt_x,.169,salt_z),MINT,7)
	if salt_x>=REENTRY:
		stage_wheel=1
		_save_race()
		salt_z=.0
		steering=.0
		throttle=0.
		rolling=false
		_set_shot(Shot.AIM)
		_voiced("8.lip",3.78)
		sfx("paper")

func _haul_start():
	for n in catches:n.hide()
	launch_rank=-1
	_set_shot(Shot.CABLE)
	var off:=Vector2(salt_x-HUB.x,salt_y-HUB.y)
	cable_l=off.length()
	cable_a=atan2(off.x,-off.y)
	var tang:=Vector2(cos(cable_a),sin(cable_a))
	cable_w=clampf(v_ball.dot(tang)/cable_l,.921,1.796)
	haul.show()
	safety.show()
	sfx("rail")
	burst(_pressure_point(),GLOW,1.026,true)
	hand_t=.327

func _pressure_point()->Vector3:
	return V(salt_x,salt_y+.51,.0)

func _swing_steer(dt:float):
	# Constrained motion under gravity, with a powered winch and real
	# tangential velocity on release. Reeling in raises the angular speed.
	var change:=Input.get_axis("back","forward")
	var goal:=10.996-1.42*change
	var pull:=Input.get_axis("left","right")
	var pivot_old:=cable_l
	cable_l=move_toward(cable_l,goal,dt*5.23)
	cable_w*=pow(pivot_old/cable_l,1.353)
	cable_w+=(-WEIGHT*sin(cable_a)/cable_l-.041*cable_w+pull*.78*cos(cable_a))*dt
	# Small motor in the crane keeps returning a missed release window.
	if absf(cable_a)<.2 and absf(cable_w)<.924:
		cable_w+=(.772 if cable_w>=0. else -.772)*dt
	cable_w=clampf(cable_w,-1.914,1.914)
	cable_a+=cable_w*dt
	if absf(cable_a)>1.294:
		cable_w=-.76*cable_w
		cable_a=clampf(cable_a,-1.294,1.294)
	salt_x=HUB.x+sin(cable_a)*cable_l
	salt_y=HUB.y-cos(cable_a)*cable_l
	v_ball=Vector2(cos(cable_a),sin(cable_a))*cable_l*cable_w
	var predicted:=_project_cut()
	var good:=predicted>=19.84 and predicted<=46.61
	catch_mark.visible=good
	catch_mark.position.x=predicted-safety.position.x
	if good and safe and shot_t>1.052:_tow_release()

func _project_cut()->float:
	var discriminant:=v_ball.y*v_ball.y+2.*WEIGHT*(salt_y-safety.position.y)
	if discriminant<=0. or v_ball.x<0.:return -1.
	var t:=(v_ball.y+sqrt(discriminant))/WEIGHT
	return salt_x+t*v_ball.x

func _tow_release():
	cue_hook=false
	haul.hide()
	pendulum.hide()
	hand_t=.427
	sfx("snap")
	_set_shot(Shot.DROP)

func _car_lands(id:int):
	final_cut=id
	_set_shot(Shot.LAND)
	salt_y=safety.position.y if id==3 else _position_of_pad(id)
	if id<3:
		safety.position=V(salt_x+18.56,salt_y,0.)
		safety.show()
		catch_mark.hide()
		catches[id].position.z=0.
	afterglow=.99
	v_ball=Vector2.ZERO
	throttle=8.97
	pendulum.hide()
	sfx("drop")
	spark(_pressure_point(),GLOW,17,1.67)

func _air_steer(dt:float):
	var leap:=shot==Shot.AIR
	var start:=Vector2(salt_x,salt_y)
	var target_y:=_position_of_pad(request_lane) if leap else safety.position.y
	var end:=start+v_ball*dt-Vector2(0.,.5*WEIGHT*dt*dt)
	v_ball.y-=dt*WEIGHT
	salt_x=end.x
	salt_y=end.y
	if leap and cue_hook and salt_x>=9.15 and salt_x<=17.95:
		_haul_start()
		return
	if start.y>=target_y and end.y<=target_y:
		var t:=inverse_lerp(start.y,end.y,target_y)
		var cross_x:=lerpf(start.x,end.x,t)
		if leap and launch_rank==request_lane and _overlap() and absf(cross_x-11.)<3.91:
			salt_x=cross_x
			_car_lands(request_lane)
			return
		if not leap and cross_x>=19.84 and cross_x<=46.61:
			salt_x=cross_x
			_car_lands(3)
			return
	if salt_x>51. or salt_x<2. or salt_y< -13.:
		if leap and salt_x<2. and v_ball.x>0.:return
		_missed_car()

func _cross_tick(dt:float)->bool:
	travel_t+=dt
	shot_t+=dt
	whiteout=maxf(0.,whiteout-dt*4.116)
	hand_t=maxf(.0,hand_t-dt)
	afterglow=maxf(0.,afterglow-dt*1.89)
	if shot in [Shot.ROAD,Shot.AIM]:
		mover_t+=dt*_wind()
		_swing_sets()
	if drift.active and shot==Shot.ROAD:
		drift.tick(self,dt)
		if not drift.active:timed_heat=drift.won
		return false
	match shot:
		Shot.ROAD:
			_drive_chicane(dt)
			if drift.active:return false
		Shot.AIM:
			launch_a=move_toward(launch_a,ANGLES[request_lane],dt*1.824)
		Shot.CLAP:
			var t:=clampf(shot_t/.784,.0,1.)
			salt_x=-5.*(1.-pow(t,2.016))
			salt_y=(5.+salt_x)*tan(launch_a)
			throttle=KICK*t
			if t>=1.:
				v_ball=Vector2(cos(launch_a),sin(launch_a))*KICK
				_set_shot(Shot.AIR)
				sfx("dash")
		Shot.AIR:
			var slow:=launch_rank<0 and salt_x>6.37
			var scale0:=.267 if slow else .79
			_air_steer(dt*scale0*_wind())
		Shot.CABLE:_swing_steer(dt*.764*_wind())
		Shot.DROP:_air_steer(dt*.893*_wind())
		Shot.LAND:
			throttle+=dt*4.638
			salt_x+=dt*throttle
			if shot_t>1.189:
				_set_shot(Shot.OUT)
				sfx("rail")
		Shot.OUT:
			whiteout=smoothstep(.004,.433,shot_t)
			salt_x+=dt*throttle
			if shot_t>.45:return true
		Shot.RESET:
			whiteout=smoothstep(.32,.66,shot_t)
			if shot_t>.677:_rewind_cab()
			if drift.active:return false
	_refresh_cab(dt)
	_cross_camera(dt)
	return false

func _refresh_cab(dt:float):
	var lift0:=maxf(0.,1.33-absf(salt_x-REENTRY))*.49*tan(launch_a)
	buggy.position=V(salt_x,salt_y+lift0,salt_z)
	slope.scale.x=5./cos(launch_a)
	slope.rotation.z=launch_a*(1.-smoothstep(1.16,5.88,salt_x))
	var turn:=-steering*.226 if shot==Shot.ROAD else 0.
	var spin:=.0
	if shot==Shot.AIM:spin=launch_a*.5
	elif shot==Shot.CLAP:spin=launch_a
	elif shot in [Shot.AIR,Shot.DROP]:spin=clampf(v_ball.angle()*.751,-.737,.642)
	elif shot==Shot.CABLE:spin=cable_a*.543
	elif shot==Shot.RESET:spin=-.342*afterglow
	buggy.rotation.z=lerp_angle(buggy.rotation.z,spin,1.-exp(-dt*12.971))
	buggy.rotation.y=lerp_angle(buggy.rotation.y,turn,1.-exp(-dt*9.47))
	frame.rotation.x=(.084 if rolling else .042)*steering
	frame.rotation.z=-.029*float(rolling)+.047*afterglow
	frame.position.y=-.088*afterglow+.012*sin(travel_t*14.65)*minf(1.,throttle*.14)
	flywheel.rotation.z=.412*smoothstep(.246,.0,hand_t)
	var sway:=travel_t*(5.272+.012*throttle)
	spoke.rotation.z=.085+.096*sin(sway)+steering*.157
	spoke.rotation.x=.11*sin(sway*.813)+.206*afterglow
	spoke.rotation.y=1.319+.089*sin(sway*1.11)+.22*steering
	caudal.rotation.x=.297*sin(sway*1.316)
	caudal.rotation.y=.323*sin(sway)+.53*steering
	caudal.rotation.z=-.527+.637*sin(sway*1.321)-afterglow*.44
	var hoist:=0.
	if shot==Shot.CABLE:hoist=smoothstep(.0,.34,shot_t)
	elif shot==Shot.DROP:hoist=1.
	elif shot==Shot.LAND and launch_rank<0:hoist=1.-smoothstep(.0,.42,shot_t)
	sailcloth.visible=hoist>.016
	sailcloth.rotation.z=.217+.078*sin(travel_t*7.31)-.117*steering
	sailcloth.scale.y=maxf(.012,hoist)
	hand_board.rotation.z=.038+hand_t*.67
	underbody.position=V(salt_x,.013,salt_z)
	underbody.visible=shot==Shot.ROAD
	steer.rotation.y=-steering*.667
	for i in 4:
		wheels[i].rotation.z-=throttle*dt/.398
		if i%2==1:wheels[i].get_parent().rotation.y=turn
	for lamp0 in lamps:lamp0.visible=rolling or shot==Shot.AIM
	for i in ribbons.size():
		var ribbon:=ribbons[i]
		ribbon.scale.x=.312+.691*clampf(throttle*.087,0.,1.)
		ribbon.rotation.z=.211*sin(travel_t*7.126+i*.931)+.072*float(i%3)
	var aim:=shot==Shot.AIM
	var swing:=shot==Shot.CABLE
	var t_fall:=maxf(.23,(v_ball.y+sqrt(maxf(.0,v_ball.y*v_ball.y+2.*WEIGHT*(salt_y-safety.position.y))))/WEIGHT)
	for i in line_marks.size():
		var dot0:=line_marks[i]
		dot0.visible=(aim or shot==Shot.CLAP) or (swing and v_ball.x>.0)
		if not dot0.visible:continue
		var frac:=(i+1.)/line_marks.size()
		var where:Vector2
		if aim or shot==Shot.CLAP:
			var t:=11.*frac/(cos(launch_a)*KICK)
			where=_curve(launch_a,t)
		else:
			var t:=t_fall*frac
			where=Vector2(salt_x,salt_y)+v_ball*t-Vector2(0,.5*WEIGHT*t*t)
		var live:=_overlap() if aim else catch_mark.visible
		var breeze:=sin(travel_t*-7.847+i*.912)
		dot0.position=V(where.x,where.y+.203+.051*breeze,.094*sin(i*2.4))
		var d:=(.177+.102*pow(.5+.5*breeze,4.))*(1.354 if live else .92)
		if i==line_marks.size()-1:d=.551 if live else .343
		dot0.rotation=Vector3(sin(i*2.41),.074*breeze,.342*breeze-frac*.488)
		dot0.scale=V(d,1.44*d,d*1.665)
	if swing:
		var hitch:=frame.to_global(V(-.411,1.094,.012))
		haul.position=hitch.lerp(HUB,.5)
		haul.rotation.z=cable_a
		haul.scale.y=hitch.distance_to(HUB)
		haul.quaternion=Quaternion(Vector3.UP,hitch.direction_to(HUB))
	if shot==Shot.AIR:pendulum.visible=cue_hook or launch_rank<0

func _cross_camera(dt:float,direct:=false):
	var rear:=V(salt_x-8.836,4.27,salt_z*.793)
	var road_look:=V(salt_x+9.64,1.21,salt_z*.437)
	var eye:=V(2.528,6.061,17.283)
	var where:=V(3.119,.378,0.)
	var lens0:=54.
	if shot==Shot.ROAD:
		# Orbit during braking. Never drive the eye through the last set wall.
		var r:=smoothstep(-18.,-5.46,salt_x)
		var orbit:=V(-9.541*cos(r*1.815),5.752,13.91*sin(r*1.711))+V(salt_x,0.,0.)
		eye=rear.lerp(orbit,r).lerp(eye,smoothstep(.682,1.,r))
		where=road_look.lerp(where,r)
		lens0=lerpf(62.117,54.,r)
	elif shot in [Shot.AIR,Shot.CABLE,Shot.DROP,Shot.LAND,Shot.OUT,Shot.RESET]:
		if shot==Shot.RESET and stage_wheel==0:
			eye=rear
			where=road_look
		else:
			var pull:=smoothstep(0.,9.5,salt_x)
			var fall:=maxf(-3.42,minf(1.,salt_y)*.482)
			var follow:=V(salt_x+1.34,fall+4.1,16.44)
			var target:=V(salt_x+2.144,fall+1.068,0.)
			if shot in [Shot.LAND,Shot.OUT]:
				var f:=smoothstep(0.,1.134,shot_t) if shot==Shot.LAND else 1.
				follow=follow.lerp(V(salt_x+5.015,salt_y+2.107,4.782),f)
				target=target.lerp(V(salt_x+.073,salt_y+1.177,.0),f)
			eye=eye.lerp(follow,pull)
			where=where.lerp(target,pull)
			if pendulum.visible and shot in [Shot.AIR,Shot.CABLE]:
				# A high rig should fit in the skyline without moving the pivot.
				var headroom:=1.-smoothstep(13.8,19.26,salt_x)
				where.y+=headroom*1.952
				eye.z+=headroom*.983
			lens0=56.817
			# A low three-quarter tracking pass only after the jump is committed.
			# Leave all three landing decks and the optional hook in the wide shot.
			if not steady and shot==Shot.AIR and not pendulum.visible:
				var sweep:=smoothstep(-.5,4.98,salt_x)*(1.-smoothstep(6.11,10.47,salt_x))
				eye=eye.lerp(V(salt_x+3.574,salt_y-.396,5.914),sweep)
				where=where.lerp(V(salt_x+.104,salt_y+1.072,0.),sweep)
				lens0=lerpf(lens0,37.617,sweep)
	if not steady:where.y+=.061*afterglow*sin(travel_t*64.853)
	var f:=1. if direct else 1.-exp(-dt*11.75)
	cam.position=cam.position.lerp(eye,f)
	cam.look_at(where)
	horizon.position=cam.position
	if is_instance_valid(sun_track):sun_track.rotation.y=age*.716
	cam.fov=lerpf(cam.fov,lens0,f)

# Leave the moving car and the landing silhouette entirely clear of HUD.
# A small legend at the lower print edge appears only for new inputs.
func _crossing_hud(dt:float):
	var legend:=""
	var tint:=SPRAY
	var opacity:float=navigator.driving(self,dt)
	match shot:
		Shot.ROAD:
			legend=key("left")+"   "+key("right")+"        "+key("back")+"   "+key("forward")
			if drift.active:
				legend=key("forward")+"      "+key("crouch")+"   +   "+key("left")+"   "+key("right")
				if drift.stalled:
					legend=key("left") if drift.lane>.0 else key("right")
		Shot.AIM:
			legend=key("left")+"   "+key("right")+"        "+key("action")
			if shot_t>3.1:legend+="       "+key("jump")
			tint=MINT if _overlap() else SPRAY
		Shot.AIR:
			if launch_rank<0 and not cue_hook:legend=key("jump")
		Shot.CABLE:
			legend=key("left")+"   "+key("right")+"        "+key("action")
			tint=MINT if catch_mark.visible else SPRAY
		_:opacity=.0
	gild.prompt(legend,opacity,steady,tint==MINT,navigator.coach.central)
