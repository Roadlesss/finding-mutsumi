extends RefCounted

# The lesson belongs to an operation. A change in compass bearing, choice of
# road or control binding must not count as another first encounter.
const SCHOOL=preload("res://ui/action_memory.gd")
var coach=SCHOOL.new()
var camera=SCHOOL.new()
var camera_alpha:=.0
var last:=""
var may_retry:=false
var mistakes:=0

func watch(g,dt:float)->float:
	var take:String=g.instruction
	var actions:Array=[]
	var close:=false
	var used:=false
	var failed:=false
	var wanted:bool=not g.hud_line.is_empty()
	var pressure:=Input.is_action_just_pressed("retry")
	if g.assembled:
		var exposing:bool=g.scene_step==3 and g.step_t>.562
		camera_alpha=camera.tick(dt,"still" if exposing else "",["action","photo","extra","alt_action"],false,false,exposing,true)
		if exposing:return camera_alpha
		if g.scene_step==9:
			if g.echoes.station>=0:
				return coach.tick(dt,"recall",["action","forward","extra"],false,false,true)
			var subject:="jetty" if g.echoes.near<0 else "box"+str(g.echoes.near)
			return coach.tick(dt,subject,["action","forward","back","left","right","extra"],false,false,g.echoes.near>=0 or g.echoes.at_end)
		return .0
	if mistakes!=g.stumble_count:
		may_retry=mistakes<g.stumble_count
		mistakes=g.stumble_count
	if g.port.active:
		var sea=g.port
		if sea.angling!=sea.Rod.TRAVEL:
			match sea.angling:
				sea.Rod.AIM,sea.Rod.WINDUP:
					take="cast"
					actions=["action","extra"]
					used=sea.angling==sea.Rod.WINDUP
				sea.Rod.STRIKE:
					take="bite"
					actions=["action"]
					close=true
				sea.Rod.HAUL:
					take="reel"
					actions=["action","left","right"]
					used=sea.reeling and sea.strain>.17 and sea.strain<.85
				sea.Rod.PHOTO:
					take="caught"
					actions=["photo"]
					close=true
				sea.Rod.LOST:may_retry=true
		elif sea.depth_view:
			if sea._pin_photo():
				take="wreck"
				actions=["photo"]
				close=wanted
			else:
				take="surface" if sea.air_left<.451 or sea.boat.y< -3.1 else "ballast"
				actions=["jump"] if take=="surface" else ["jump","crouch"]
				used=Input.is_action_pressed("jump") and sea.current_speed.y>.24
				failed=sea.air_left<.311
		else:
			var district:int=sea._chart()
			if sea._gate_point()>=0:take="locks"
			elif district==0 and sea.time>3.8:take="mooring"
			elif district==1:take="fishing"
			elif district in [3,4]:take="dive"
			else:take="sail"
			close=wanted and take!="sail"
			actions=["extra","crouch"] if close else ["left","right","forward","back","lens"]
			used=take=="sail" and sea.current_speed.length()>1.47
	elif g.winter.active:
		var slope=g.winter
		if slope.squall>.0:may_retry=true
		take="slalom" if slope.distance<25. else "trunk"
		actions=["forward","left","right","back"] if take=="slalom" else ["jump"]
		used=absf(slope.side_speed)>.536 if take=="slalom" else slope.jump_v>.127
		close=take=="trunk" and wanted
	if pressure:may_retry=true
	if wanted and may_retry:
		failed=true
		may_retry=false
	if not wanted and last!="":take=last
	if wanted:last=take
	if take.is_empty():return .0
	return coach.tick(dt,take,actions,used,failed,close,not actions.is_empty())

func driving(g,dt:float)->float:
	var ctx:=""
	var keys:Array=[]
	var used:=false
	var close:=false
	var failed:=false
	match g.shot:
		g.Shot.ROAD:
			ctx="steer"
			keys=["left","right","back","forward"]
			used=absf(g.steering)>.279
			if g.drift.active:
				ctx="drift"
				keys=["forward","crouch","left","right"]
				failed=g.drift.stalled
				used=g.drift.burn>.2 and not failed
		g.Shot.AIM:
			ctx="aim"
			keys=["left","right","action","jump"]
		g.Shot.AIR:
			ctx="rope"
			keys=["jump"]
			close=g.launch_rank<0 and not g.cue_hook
		g.Shot.CABLE:
			ctx="swing"
			keys=["left","right","action"]
			close=g.catch_mark.visible
		g.Shot.RESET:
			may_retry=true
	if ctx=="":
		if g.shot in [g.Shot.CLAP,g.Shot.LAND,g.Shot.DROP] and last!="":
			coach.confirm()
			last=""
		return .0
	if may_retry:
		failed=true
		may_retry=false
	last=ctx
	return coach.tick(dt,ctx,keys,used,failed,close,true)
