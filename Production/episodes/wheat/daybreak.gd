extends RefCounted
# A short walk on the level apron before the shutter is armed. Keep the
# engraved mark by the rangefinder as the pivot of both original endings.
const VISITS=[
	["8.greet.anon_taki","anon","taki","laugh","nod"],
	["8.greet.umiri_raana","umiri","raana","focus","nod"],
	["8.greet.tomori_soyo","tomori","soyo","nod","smile"],
	["8.greet.uika_sakiko","sakiko","uika","relief","smile"]
]
const HOME:=Vector3(-.331,0,6.587)
const WALK_EYE:=Vector3(1.101,1.667,8.642)
const WALK_LOOK:=Vector3(.032,1.286,7.193)
const PORTRAITS:=[
	Vector3(-1.673,1.648,2.228),Vector3(.811,1.706,2.787),
	Vector3(.552,1.575,2.651),Vector3(.897,1.585,2.326)
]
var lesson=preload("res://ui/action_memory.gd").new()
func tips(dt:float)->float:
	var at:="greet"+str(closest) if closest>=0 else "walk"
	return lesson.tick(dt,at,["extra","forward","back","alt_action"],visit>=0,false,closest>=0)
var focus:={}
# Keep the idle hands on their props. Only the pair being addressed looks
# away from the group, with the listener following a fraction later.
const GLANCES={
	"anon":Vector2(-.781,.052),"taki":Vector2(.246,-.153),
	"umiri":Vector2(-.237,-.028),"raana_bay":Vector2(-.187,-.037),
	"tomori":Vector2(-.292,.151),"soyo":Vector2(.553,-.162),
	"sakiko":Vector2(-.443,.038),"uika":Vector2(.547,.013)
}
func turn(g,actor):
	if not focus.has(actor) or not GLANCES.has(actor.role):return
	var t:float=focus[actor]
	var delta:Vector2=GLANCES[actor.role]
	var nod:=.038*sin(g.step_t*4.31)
	var q:=Vector3(delta.y+nod,delta.x,.017*cos(g.step_t*2.485))*smoothstep(.0,1.,t)
	actor.joint("Neck",q*.411)
	actor.joint("Head",q*.589)
func _notice(g,dt:float):
	for who in g.friends.values():
		if not is_instance_valid(who) or not "role" in who or not GLANCES.has(who.role):continue
		var target:=0.
		if visit>=0:
			var pair:Array=VISITS[visit]
			if who==g.friends[pair[2 if answering else 1]]:target=1.
			elif who==g.friends[pair[1 if answering else 2]]:target=.681
		var weight:=move_toward(float(focus.get(who,.0)),target,dt*2.24)
		if weight>.0:focus[who]=weight
		else:focus.erase(who)
var live:=false
var may_walk:=false
var returning:=false
var speed:=Vector2.ZERO
var closest:=-1
var visit:=-1
var delay:=0.
var answering:=false
var pending:=false
func _in_dialogue(g)->bool:
	if not "signs" in g.host or not g.host.signs:return false
	var cues=g.host.signs
	for row in [cues.current]+cues.queued:
		if not row.is_empty() and (row.size()<5 or not str(row[4]).begins_with("snap.react.")):return true
	return false
var step_left:=.0
var settled:=.0
var talks:={}
func start(g):
	focus.clear()
	lesson.reset()
	live=false
	# Don't carry a forward sprint through the previous cut, but do
	# remember W if it was freshly pressed while the lens settled.
	may_walk=not Input.is_action_pressed("forward")
	returning=false
	speed=Vector2.ZERO
	closest=-1
	visit=-1
	step_left=.0
	settled=.0
	if "velocity" in g.nyamu:g.nyamu.velocity=.0

func _say(g,second:bool):
	var pair:Array=VISITS[visit]
	var id:String=pair[0]+(".reply" if second else "")
	var who:Node3D=g.friends[pair[2 if second else 1]]
	var other:Node3D=g.friends[pair[1 if second else 2]]
	var length:=clampf(g.host.line(id).length()*.117+1.031,2.23,4.159)
	g.host.voice(id,length)
	g.motion(who,pair[4 if second else 3],length*.81,g.nyamu.position+Vector3.UP*1.31)
	if who.has_method("speak"):who.speak(length*.69)
	if "gaze" in other:other.gaze=who.position+Vector3.UP*1.318
	delay=length+.117
	answering=second
	if second:talks[pair[0]]=true

func input(g,e:InputEvent):
	if e.is_action_pressed("alt_action"):
		# Join the original path at its real starting point.
		returning=true
		visit=-1
		return
	if not e.is_action_pressed("extra") or returning:return
	g.wait_cap_release=true
	if closest<0 or visit==closest:return
	visit=closest
	if visit==1:g.stray.discover(g)
	pending=_in_dialogue(g)
	answering=false
	if not pending:_say(g,false)

func _which(x:float)->int:
	if x< -1.178:return 0
	if x< -.437:return 1
	if x<.536:return 2
	return 3

func _step(g,dt:float,axis:Vector2):
	var p:Vector3=g.nyamu.position
	var stride:=3.256 if returning or Input.is_action_pressed("sprint") else 2.113
	if returning:axis=Vector2(.0,1.)
	speed=speed.move_toward(axis*stride,dt*(21.41 if axis.is_zero_approx() else 13.16))
	var dest:=p+Vector3(speed.x,0,speed.y)*dt
	dest.z=clampf(dest.z,2.551,HOME.z)
	# Stay clear of Mutsumi beside the camera and of the raised front step.
	var mouth:=smoothstep(4.535,6.522,dest.z)
	dest.x=clampf(dest.x,lerpf(-2.23,HOME.x,mouth),lerpf(2.23,HOME.x,smoothstep(3.807,5.417,dest.z)))
	var delta:=dest-p
	var ds:=delta.length()
	if ds>.0001:
		step_left-=ds
		if step_left<=.0:
			step_left=.571 if stride<3. else .683
			if "foley" in g.host and is_instance_valid(g.host.foley):g.host.foley.point(g.nyamu,"step",-21.1,.961,7.2)
		g.motion(g.nyamu,"jog" if stride>3. else "walk",.227,dest+delta.normalized()*1.9+Vector3.UP*1.317)
		settled=.0
	else:settled+=dt
	if "velocity" in g.nyamu:g.nyamu.velocity=ds/maxf(.0001,dt)
	g.nyamu.position=dest
	g.pos=dest
	var toward:=atan2(delta.x,delta.z) if ds>.0001 else PI
	if dest.z<3.536:
		closest=_which(dest.x)
		var pair:Array=VISITS[closest]
		var at:Vector3=(g.friends[pair[1]].position+g.friends[pair[2]].position)*.5
		if ds<.0001:
			toward=atan2(at.x-dest.x,at.z-dest.z)
			if "gaze" in g.nyamu:g.nyamu.gaze=at+Vector3.UP*1.285
		if visit!=closest:visit=-1
	else:
		closest=-1
		visit=-1
	g.nyamu.rotation.y=rotate_toward(g.nyamu.rotation.y,toward,dt*8.1)

func _look(g,dt:float):
	var p:Vector3=g.nyamu.position
	var time:=smoothstep(.0,1.87,HOME.z-p.z)
	var from:=WALK_EYE.lerp(p+Vector3(1.133,1.749,3.461),time)
	var at:=WALK_LOOK.lerp(Vector3(p.x*.538,1.119,p.z-1.947),time)
	var field:=lerpf(42.79,43.9,time)
	if visit>=0:
		var pair:Array=VISITS[visit]
		var a:Vector3=g.friends[pair[1]].position
		var b:Vector3=g.friends[pair[2]].position
		var lead:=.579 if not answering else .421
		if visit==1:lead=.516 if not answering else .249
		var mark:Vector3=b.lerp(a,lead)+Vector3.UP*[1.362,1.329,1.321,1.368][visit]
		var eye:Vector3=PORTRAITS[visit]
		if visit==1:
			mark.y-=.381*g.stray.bending
			eye=Vector3(-1.89,1.281,3.231)
		var wide:=maxf(1.,1.53/g.get_viewport().get_visible_rect().size.aspect())
		var fade:=smoothstep(.0,.498,settled)
		if g.steady:fade=smoothstep(.0,.798,settled)
		from=from.lerp(mark+(eye-mark)*wide,fade)
		at=at.lerp(mark,fade)
		field=lerpf(field,[28.2,49.4,34.1,29.8][visit],fade)
	g._shoot(from,at,field,dt,6.84 if not g.steady else 5.16)
	# Lift the lens while crossing Nyamu's shoulder on the near side.
	var gap:=Vector2(g.cam.position.x-p.x,g.cam.position.z-p.z).length()
	if gap<.742:
		g.cam.position.y=maxf(g.cam.position.y,1.39+.534*(1.-smoothstep(.189,.742,gap)))
		g.cam.look_at(g.sea_focus)

# Return true only while this side walk owns movement and the E button.
func step(g,dt:float)->bool:
	var axis:=Input.get_vector("left","right","forward","back")
	if not live:
		if axis.length()<.179:may_walk=true
		if not may_walk or axis.y>-.287 or g.press_t>.001:return false
		live=true
		g.press_t=.0
		g.wait_cap_release=true
	_step(g,dt,axis)
	if g.nyamu.position.z>=HOME.z-.002 and speed.y>0.:
		var jetty:=returning
		g._choice()
		if jetty:g.echoes.enter(g)
		return true
	if visit>=0:
		if pending:
			if not _in_dialogue(g):
				pending=false
				_say(g,false)
		else:delay-=dt
		if not pending and delay<=.0 and not _in_dialogue(g):
			if answering:visit=-1
			else:_say(g,true)
	_notice(g,dt)
	_look(g,dt)
	if returning or visit>=0:return true
	var tripod:String=g.host.line("key.8.tripod")
	var label:String=g.key("back")+" "+("📷" if tripod.is_empty() else tripod)
	if closest>=0:
		label=g.key("extra")+" "+g.chart.text("key.8.greet")+"      "+label
	else:
		label=g.key("forward")+" "+g.chart.text("key.8.greet")+"      "+label
	g.hud_line=label
	return true

