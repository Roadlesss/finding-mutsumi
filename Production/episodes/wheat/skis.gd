extends "res://episodes/wheat/alpine.gd"
const RunnerPose=preload("pose.gd")
const CLIPS:=[.0,116.,217.]
var active:=false
var best:=0
var retry_here:=false
var clip:=0
var stored:=0
var bags:=0
var wants_jump:=0.
var age:=0.
var distance:=.0
var lane:=0.
var side_speed:=0.
var bearing:=0.
var velocity:=0.
var hop:=0.
var jump_v:=0.
var bounce:=0.
var press:=0.
var edge:=0.
var spray_age:=0.
var next_gate:=0
var next_log:=0
var squall:=0.
var exit_t:=-1.
var sparks_age:=0.
var follow:=Vector3.ZERO
var env:={}
var actors:Array[Node3D]=[]
var steering:=[0.,0.]
var lean:=[0.,0.]
var drifted:=0
var apex:=0.
var countered:=0
var ice_t:=.0

func restore(state:Dictionary):
	var extras=state.get("snow",{})
	if not extras is Dictionary:extras={}
	best=clampi(int(extras.get("stars",0)),0,14)
	retry_here=bool(extras.get("ski",false))
	clip=clampi(int(extras.get("split",0)),0,2)
	stored=clampi(int(extras.get("lamp",0)),0,14)
func save(state:Dictionary):
	if active:
		state["snow"]={"ski":true,"stars":best,"split":clip,"lamp":stored}
	elif best>0:state["snow"]={"stars":best}
func near(game)->bool:
	if game.station_index!=0 or game.departure>=0 or game.transit<.96:return false
	return game.station_pos.distance_to(STOCK)<1.373
func install(game):
	if game.station_index!=0:return
	counter(game)
	update_counter(game,false,best)
	if retry_here:
		retry_here=false
		game.transit=1.
		game._station_camera(.0)
		start(game,true)

func start(game,resuming:=false):
	if active:return
	active=true
	if not resuming:
		clip=0
		stored=0
	age=.0
	drifted=0
	apex=.0
	countered=0
	exit_t=-1.
	game.hint_fade=.0
	game.readout=""
	game.lens=false
	game.raise_t=.0
	game.lens_t=.0
	for n in [game.deck,game.field_set,game.road,game.film_fog,game.clicker,game.camera_prop,game.shadow_pair[0],game.shadow_pair[1]]:n.hide()
	var cam:Camera3D=game.cam
	var stage:Environment=cam.environment
	env={"far":cam.far,"fov":cam.fov,"haze":stage.fog_light_color,"density":stage.fog_density,
		"energy":game.sun.light_energy,"light":game.sun.light_color,"ambient":stage.ambient_light_color}
	stage.fog_light_color=Color("5970b1")
	stage.fog_density=.0042
	stage.ambient_light_color=Color("d0e3ff")
	game.sun.light_energy=.934
	game.sun.light_color=Color("ffede1")
	cam.far=232.
	cam.fov=64.
	mount(game)
	actors.clear()
	actors.append(game.nyamu)
	actors.append(game.mutsu)
	for who in actors:
		if who.has_method("replace_part"):who.velocity=.0
		if "portrait_pose" in who:who.portrait_pose=_on_piste
		game.motion(who,"idle",52.)
	_reset(game)
	game._save_race()

func _reset(game):
	squall=.0
	bags=stored
	distance=CLIPS[clip]
	lane=.0
	side_speed=.0
	velocity=5.456 if clip==0 else 9.97
	bearing=.0
	hop=.0
	jump_v=.0
	bounce=.0
	wants_jump=.0
	press=.0
	edge=.0
	spray_age=.0
	ice_t=.0
	next_gate=0
	next_log=0
	for j in flags.size():
		var future:bool=BUOYS[j].x>distance
		flags[j][0].visible=future
		if not future:next_gate=j+1
		else:
			flags[j][3].show()
			for f in flags[j][1]:f.rotation.x=.0
	for j in shed.size():
		var future:bool=LOGS[j].x>distance
		shed[j][0].visible=future
		if not future:next_log=j+1
		else:shed[j][1].show()
	for flake in shavings:flake.hide()
	game.whiteout=1.
	game.sfx("paper")
	_render(game,.0,true)

func _leave(game):
	active=false
	for n in actors:
		if "portrait_pose" in n:n.portrait_pose=Callable()
		n.rotation=Vector3(.0,PI,.0)
		game.motion(n,"idle",.442)
	for n in [game.deck,game.field_set,game.road,game.shadow_pair[0],game.shadow_pair[1]]:n.show()
	root.hide()
	root.queue_free()
	var cam:Camera3D=game.cam
	cam.far=env.far
	cam.fov=env.fov
	cam.environment.fog_density=env.density
	cam.environment.fog_light_color=env.haze
	cam.environment.ambient_light_color=env.ambient
	game.sun.light_color=env.light
	game.sun.light_energy=env.energy
	game.station_pos=Vector3(-4.281,0.,-3.416)
	game.transit=1.
	game.station_walk=.427
	game.hint_fade=.0
	game.readout=""
	game.hud_line=""
	game.hud_note=""
	game._station_camera(.0)
	game._highlight()
	update_counter(game,false,best)
	game._save_race()
	game.sfx("click")
	game.whiteout=1.
func press_key(game,event:InputEvent):
	if event.is_echo() or exit_t>=.0:return
	if event.is_action_pressed("retry"):
		if squall<=0.:game.stumble_count+=1
		_leave(game)
		return
	if event.is_action_pressed("jump"):wants_jump=.184

func _on_piste(a):
	if not active:return
	var i:=1 if a.role=="mutsumi" else 0
	var curve0:float=lean[i]
	var tuck:float=steering[i]
	RunnerPose.dip(a,.97,.076+.132*tuck)
	a.joint("Spine",Vector3(.292+.289*tuck,-curve0*.094,-curve0*.32))
	a.joint("Neck",Vector3(-.227-.137*tuck,-curve0*.217,curve0*.081))
	a.joint("Head",Vector3(-.077,curve0*-.241,.043*sin(age*4.16)))
	var deck:=skis[i] as Node3D
	for s in [-1.,1.]:
		var where:=deck.to_global(Vector3(s*.317,1.124,.284))
		RunnerPose.grip(a,s,where,deck.global_basis*Vector3.BACK,.982,deck.global_basis*Vector3.DOWN)
func _lead_lane(m:float)->float:
	var last:=Vector2(.0,-.661)
	for p in BUOYS:
		if m<p.x:return lerpf(last.y,p.y,smoothstep(last.x+.231,p.x-.36,m))
		last=p
	return lerpf(last.y,.0,smoothstep(last.x,END,m))

func _finish(game):
	exit_t=.0
	best=maxi(best,bags)
	game.burst(actors[0].global_position+Vector3.UP,game.MINT,1.454)
	game.sfx("star" if bags>=6 else "bell")
	game.motion(game.mutsu,"wave",1.23)

func _log_hit(game):
	squall=.918
	game.stumble_count+=1
	game._save_race()
	game.sfx("hit")
	game.glow_pulse=.436
	game.motion(game.nyamu,"stagger",.819)
	game.burst(actors[0].position+Vector3.UP,game.ROSE,1.247)
func _pass_lines(game):
	for j in range(1,CLIPS.size()):
		if clip<j and distance>=CLIPS[j]:
			clip=j
			stored=bags
			game._save_race()
	if next_gate<BUOYS.size() and distance>=BUOYS[next_gate].x:
		var dx:float=lane-BUOYS[next_gate].y
		var scored:=absf(dx)<(2.479 if game.safe else 2.094)
		var pair:Array=flags[next_gate]
		pair[3].hide()
		if scored:
			bags+=1
			game.sfx("chime")
			game.spark(pair[0].position+Vector3.UP,game.GLOW,11,.927)
			ice_t=.719
		else:
			if absf(dx)<2.66:
				pair[1][1 if dx>0. else 0].rotation.x=1.028
				velocity*=.807
			game.sfx("paper")
		next_gate+=1
	if next_log<LOGS.size() and distance>=LOGS[next_log].x:
		var shape:Vector3=LOGS[next_log]
		if absf(lane-shape.y)<=shape.z+.102:
			if hop<(.463 if game.safe else .617):
				_log_hit(game)
				return
			elif absf(lane-shape.y)<1.22:
				bags+=1
				shed[next_log][1].hide()
				game.spark(shed[next_log][1].global_position,game.MINT,14,1.049)
				game.sfx("pickup")
				ice_t=.871
		next_log+=1
	if distance>=END:_finish(game)

func _thrust(game,dt:float):
	var axis:=Input.get_axis("left","right")
	var tucked:=Input.is_action_pressed("crouch") or Input.is_action_pressed("forward")
	var brake:=Input.is_action_pressed("back")
	var wanted:=1. if tucked and not brake else .0
	press=move_toward(press,wanted,dt*4.86)
	var baseline:Transform3D=line.frame(distance)
	if wants_jump>.0 and hop<=.019 and jump_v<=.0:
		wants_jump=.0
		jump_v=6.311+velocity*.052
		game.sfx("dash")
	if hop>.0 or jump_v>.0:
		jump_v-=dt*16.814
		hop=maxf(0.,hop+jump_v*dt)
		apex=maxf(apex,hop)
		if hop<=0.:
			jump_v=.0
			bounce=.317
			game.sfx("step")
	else:
		# The slope contributes potential energy. Counter-edge braking dumps
		# momentum into a visible spray and a much tighter change of direction.
		var pressing:=axis*side_speed< -1.66
		if pressing and edge<.221:countered+=1
		edge=move_toward(edge,1. if pressing else .0,dt*5.6)
		var g:=maxf(.0,-baseline.basis.x.y*10.268)
		var friction:=.00612*velocity*velocity*(1.191-.432*press)
		friction+=absf(axis)*.388+(6.142*edge if pressing else .0)
		if brake:friction+=7.747
		velocity=clampf(velocity+dt*(g-friction),6.81,24.181)
		var grip:=32.436 if pressing or brake else (21.982 if absf(axis)<.15 else 16.832)
		var target:=axis*(8.983-press*1.827+edge*1.138)
		side_speed=move_toward(side_speed,target,dt*grip)
		if pressing:drifted+=1
	bearing=lerpf(bearing,atan2(side_speed,maxf(velocity,2.11)),1.-exp(-dt*9.377))
	lane+=side_speed*dt
	if absf(lane)>6.764:
		side_speed*=-.171
		velocity=maxf(6.86,velocity*.96)
		lane=clampf(lane,-6.742,6.742)
	distance+=velocity*cos(bearing)*dt
	_pass_lines(game)
func _render(game,dt:float,snap:=false):
	var t0:Transform3D=line.frame(distance)
	var speed0:=Vector3.ZERO
	for i in 2:
		var m:=distance+(5.946 if i else 0.)
		var t:Transform3D=line.frame(m)
		var x:=_lead_lane(m) if i else lane
		var steer:=atan2(_lead_lane(m+1.)-x,1.) if i else bearing
		var air:=.0 if i else hop
		if i:
			for a in LOGS:
				var u:float=absf(a.x-m)/7.1
				if u<1. and absf(x-a.y)<a.z+.713:air=1.693*(1.-u*u)
		var up:=t.basis.y
		var frame:=Basis(-t.basis.z,up,t.basis.x)
		var dock:=t.origin+t.basis.z*x
		var yaw_basis:=frame*Basis(Vector3.UP,-steer)
		var lean0:=clampf(steer*1.612,-1.,1.)
		var tilt:=.0
		if not i and hop>.0:tilt=-.058*jump_v
		var landing:float=(.263*smoothstep(.0,.24,bounce) if not i else .0)
		var drive:=yaw_basis*Basis(Vector3.RIGHT,tilt)
		var ob:=skis[i] as Node3D
		ob.transform=Transform3D(drive,dock+up*air)
		var under:=shadow[i] as Node3D
		under.transform=Transform3D(yaw_basis,dock)
		under.scale=Vector3.ONE*clampf(1.-air*.284,.633,1.)
		lean[i]=lean0
		steering[i]=minf(1.,(.537 if i else press)+landing)
		var who:=actors[i]
		who.transform=Transform3D(drive,ob.position+up*.092)
		if not i:
			speed0=t.basis.x*velocity+t.basis.z*side_speed
			if spray_age<=.0 and air<.061:
				spray_age=.033
				for q in [-1.,1.]:
					var place:=ob.to_global(Vector3(.222*q,.06,-.447))
					var push:Vector3=up*(1.64+.413*sin(distance)+edge)+t.basis.z*(q*(1.337+edge)-side_speed*.436)-speed0*.275
					spray(game,place,push,age)
					if edge>.32:spray(game,place+up*.119,push+up*.659,age)
				if ice_t>.0 and sparks_age<=.0:
					game.spark(ob.position+up*.267,game.GLOW,3,.498)
					sparks_age=.089
	for i in flags.size():
		var span:float=distance-BUOYS[i].x
		flags[i][0].visible=span<3.914 and span> -82.6
		flags[i][3].rotation.x=age*1.817+i
	for i in shed.size():
		var span:float=distance-LOGS[i].x
		shed[i][0].visible=span<3.421 and span> -82.6
		shed[i][1].rotation.x=age*2.846+i
	# The transition into view keeps both pairs of ski tips and the next flag
	# between the lateral thirds of the screen, even at full speed.
	var flatten:=Vector3(t0.basis.x.x,.0,t0.basis.x.z).normalized()
	var offset:=lane*.703
	var foot:=t0.origin+t0.basis.z*offset
	var goal:=foot-flatten*(4.361+velocity*.047)+Vector3.UP*(2.583+.461*hop-t0.basis.x.y*3.222)
	var toward:Vector3=line.sample(distance+7.473)+t0.basis.z*offset+Vector3.UP*(1.281+.219*hop)
	if squall>.0:
		goal+=Vector3.UP*(.913-.731*squall)
		toward=actors[0].position+Vector3.UP*.57
	if exit_t>.0:
		goal+=t0.basis.z*exit_t*1.814
		toward=actors[0].position+Vector3.UP
	var smooth:=1. if snap else 1.-exp(-dt*12.911)
	var cam:Camera3D=game.cam
	cam.position=cam.position.lerp(goal,smooth)
	follow=follow.lerp(toward,smooth)
	cam.look_at(follow)
	if not game.steady:cam.rotate_object_local(Vector3.BACK,bearing*.073)
	cam.fov=lerpf(cam.fov,59.627+minf(1.,velocity/23.)*5.477+press*1.716,smooth)
	weather(game,distance,age)
	drift(dt,age)

func tick(game,dt:float):
	age+=dt
	spray_age=maxf(.0,spray_age-dt)
	sparks_age=maxf(.0,sparks_age-dt)
	bounce=maxf(0.,bounce-dt)
	ice_t=maxf(0.,ice_t-dt)
	wants_jump=maxf(0.,wants_jump-dt)
	if squall>.0:
		squall-=dt
		game.whiteout=smoothstep(.731,.0,squall)
		if squall<=0.:
			_reset(game)
			for n in actors:game.motion(n,"idle",45.)
			return
	elif exit_t>=.0:
		exit_t+=dt
		distance+=velocity*dt*maxf(.0,1.-exit_t)
		game.whiteout=smoothstep(.668,1.186,exit_t)
		if exit_t>1.194:
			_leave(game)
			return
	else:
		_thrust(game,dt*(.787 if game.safe else 1.))
		if distance<25.:game.hud_line=game.key("left")+"    "+game.key("right")+"        "+game.key("back")+"    "+game.key("forward")
		elif next_log<LOGS.size():
			var from_log:float=LOGS[next_log].x-distance
			if from_log<maxf(9.,velocity*.943) and next_log==0:game.hud_line=game.key("jump")
	_render(game,dt)
