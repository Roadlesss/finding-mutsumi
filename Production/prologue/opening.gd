extends Node
## Story cues live here so a checkpoint never replays a pickup or spawns a second actor.
var g
var ui
var anchors:={}
var fired:={}
var elapsed:=0.
var before_retry:=false
var thought:=""
var thought_time:=0.
var cue_priority:=0
var arrival:=-1.
var parting:=-1.
var glance_left:=0.
var exit_vector:=Vector3.ZERO
var caught:=false
var ask_node:Node3D
var flutter:=0.
var note_time:=0.
var tapped:=0.
# A five-note rising phrase, played by hand on the suspended tubes.
const CHIME_TUNE:=[0,1,2,3,4]
const CHIME_HZ:=[523.25,587.33,659.26,783.99,880.]
var notes:Array[int]=[]
var chime_reply:=.0
var echo:=[.0,.0,.0,.0,.0]
var cat1:Node3D
var cat2:Node3D
var bowl:Array[Node3D]=[]
var pipes:Array[Node3D]=[]
var contact:={}
var previous_z:=0.
var restored:=false
var restoring:=false
var escaped:=false
var near_miss:=""
var hit_time:=0.
var last_z:=0.
var lens_released:=false
var rail_viewed:=false
var last_lens:=false
var drop_warn:=0.
var radio_time:=0.
var current_chapter:=1
var memory=preload("res://prologue/sky_echo.gd").new()
const CORD_LENGTH:=.235
const TIP_LENGTH:=.1826

func anchor(parent:Node3D,key:String,at:Vector3,yaw:=0.)->Node3D:
	var n:=Node3D.new()
	n.name=key.replace(":","_")
	parent.add_child(n)
	n.position=at
	n.rotation.y=yaw
	anchors[key]=n
	return n

func cast(key:String,at:Node3D):
	if g.has_method("cast_cue"):g.cast_cue(key,at)

func prompt(key:String)->String:
	if g.has_method("prompt_label"):return g.prompt_label(key)
	return preload("res://controls.gd").new().label(key)

func setup(game,layer):
	g=game
	ui=layer
	if g.chapter==2:school_begin()

func school_begin():
	anchor(g.school,"tomori",Vector3(-24.08,1.82,6.463),PI).hide()
	cat2=anchor(g.school_lights.court,"raana:02",g.school_lights.court.slopes.MUSIC_BAY,.12)
	g.hot(anchors.tomori,Vector3.UP*.677,.659,_return_film,3.68)
	_foley()
	_school_cast()

func _school_cast():
	if fired.has("cast_2"):return
	fired.cast_2=true
	current_chapter=2
	cast("raana:02",cat2)
	anchors.tomori.show()
	cast("tomori",anchors.tomori)
	g.school.attach_actor(anchors.tomori)
	if g.flags.has("curtain"):anchors.tomori.hide()

func _return_film():
	g.school.shelter_action()

func _foley():
	var s=g.school_lights.court
	g.school._furniture(s,Vector3(3.137,1.44,-74.941),true).rotation.y=-PI*.5
	var cup=preload("res://actors/trail.gd").new()
	s.add_child(cup)
	cup.dress(2,Vector3(3.137,2.2605,-74.941),-PI*.5)
	var catalog=preload("res://prologue/joinery.gd")
	for z in [-69.384,-66.39]:
		var rail=catalog.put(s,"Handrail",Vector3(4.792,1.44,z),PI*.5)
		rail.scale.z=1.835/1.54
		catalog.solid(s,Vector3(4.792,1.87,z),Vector3(1.835,.86,.112))
	catalog.put(s,"FurinArm",Vector3(5.642,2.43,-69.384))
	for i in 5:
		var n:=Node3D.new()
		s.add_child(n)
		n.position=Vector3(4.257+i*.224,4.229,-69.381)
		# The y=4.220 brass eyes and the beam stay in their original sockets.
		# Shorter cords leave both the longest tube and its jewel clear of the rail.
		var h:=1.14-.105*i
		var bottom:=-CORD_LENGTH-h
		catalog.put(n,"Cord",Vector3(0,-CORD_LENGTH,0.)).scale.y=(CORD_LENGTH+.013)/.6063
		catalog.put(n,"Chime",Vector3(0,bottom,0.)).scale.y=h/1.021
		catalog.put(n,"ChimeTip",Vector3(0,bottom,0.))
		pipes.append(n)
		g.hot(n,Vector3.UP*(bottom+h*.5),.056,_tap.bind(i),3.17)
		g.targets.back().append(_pipe_focus.bind(n,bottom-TIP_LENGTH))

# Project the sight line onto the swinging tube's own axis. A single
# target per tube covers the entire brass body and its dangling crystal.
func _pipe_focus(origin:Vector3,direction:Vector3,n:Node3D,tip:float)->Vector3:
	var eyelet:=n.global_position
	var offset:=eyelet-origin
	if offset.length_squared()>24.:return eyelet
	var axis:=n.global_basis.y
	var side:=axis-direction*axis.dot(direction)
	var along:=-offset.dot(side)/maxf(.000001,side.length_squared())
	return eyelet+axis*clampf(along,tip,-CORD_LENGTH)

func _tap(i:int):
	if tapped>.0 or g.school_lights.blackout:return
	tapped=.069
	echo[i]=.86
	g.flag("wind_chime")
	if g.host:
		g.sounds.point(pipes[i],"bowl"+str(i%4),-23.,1.+.05*i,4.)
		g.sounds.point(pipes[i],"chime",-13.5,CHIME_HZ[i]/713.,5.)
	else:g.sfx("bell")
	if fired.has("bloom"):return
	notes.append(i)
	if notes.size()>CHIME_TUNE.size():notes.pop_front()
	if notes!=CHIME_TUNE:return
	fired["bloom"]=true
	g.school_lights.court.chime_gust()
	chime_reply=.385

func _discover(n:Node3D,which:String,h:float):
	if g.flags.has(which):return
	var at:=n.global_position+Vector3.UP*h
	var collectible:=n.get_node_or_null("Player_raana")
	if collectible and collectible.has_meta("tour_collectible"):
		if not collectible.in_shot(g.cam):return
		at=collectible.face.global_position
	if not g.cam.is_position_in_frustum(at):return
	var eye:Vector3=g.cam.global_position
	if eye.distance_to(at)>4.35:return
	var q:=PhysicsRayQueryParameters3D.create(eye,at,1,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(q)
	# The window collision glass is transparent. A solid wall, case or foam flat is not.
	if hit:return
	g.flag(which)
	g.sfx("success")

func _music(dt:float,p:Vector3):
	tapped=maxf(0,tapped-dt)
	var first:bool=g.chapter==1
	var n:=cat1 if first else cat2
	var dist:=n.global_position.distance_to(p)
	if dist<=5.:_discover(n,"raana:01" if first else "raana:02",1.535 if first else 1.52)
	if chime_reply>.0:
		chime_reply=maxf(.0,chime_reply-dt)
		if chime_reply==.0 and g.host and not g.school_lights.blackout:
			g.sounds.point(cat2,"reply_guitar",-1.5,1.,30.,true)
			if not g.host.has_mark("raana:02") and not g.flags.has("raana:02"):
				g.host.voice("2.chime_easter",2.91)
	# The player can be next to the chimes yet far from the hidden amp.
	# Retain an unfinished phrase while they remain at the instrument.
	if first or pipes.is_empty():return
	if pipes[2].global_position.distance_squared_to(p)>8.5*8.5:
		notes.clear()
		return
	for i in pipes.size():
		echo[i]=maxf(.0,echo[i]-dt)
		var beat:float=sin((.86-echo[i])*16.)*echo[i]
		pipes[i].rotation.x=.011*sin(elapsed*6.1+i)+beat*.082
		pipes[i].rotation.z=.012*sin(elapsed*5.8+i)+beat*.019

func say(s:String,time:=2.2,priority:=1):
	if thought_time>.1 and priority<cue_priority:return
	cue_priority=priority
	if g.host:
		g.host.say(preload("res://wording.gd").text("ub6aee22c47"),s,time)
		thought=""
		thought_time=0.
		return
	thought=s
	thought_time=time

func once(key:String,s:String,time:=2.2,priority:=1):
	if fired.has(key) or (thought_time>.22 and priority<=cue_priority):return
	fired[key]=true
	say(s,time,priority)

func impact(s:String,hazard:=""):
	hit_time=.58
	near_miss=g.host.approved(s) if g.host else s
	if hazard!="" and g.school.bracing:
		var side:float=g.player.velocity.x if hazard=="desk" else -1.
		if g.school.bracing.start(hazard,side):return
	g.kick=.54
	g.sfx("snap")

func radio()->bool:
	return g.chapter==2 and g.school.broadcast()

func chalk_help(_index:int):
	if not g.drawn.has("school"):g.kick=.12

func _school(dt:float,p:Vector3):
	var s=g.school
	if current_chapter!=2:_school_cast()
	memory.tick(g,dt,p)
	if s.garden.entering:return
	if not g.school_lights.blackout and p.z<-22.94 and p.z>-24.1 and s.paper_hit:
		fired["paper"]=true

func _retry():
	if before_retry:return
	before_retry=true
	var reason:String=g.checkpoint_reason
	# This is the school water crossing. The high sky walk has a real
	# lower route. Missing a jump there must keep its original reaction.
	if g.chapter==2 and reason=="rail" and not rail_viewed and not g.lens:
		say(preload("res://wording.gd").text("dec6fb5c20f72"),2.82,4)
		return
	var lines={"trough":preload("res://wording.gd").text("dc45b74c99818") if lens_released else preload("res://wording.gd").text("dec6fb5c20f72"),

		"rail":preload("res://wording.gd").text("d439d5c216def") if g.lens else preload("res://wording.gd").text("d046d03f54a38"),
		"ruler":preload("res://wording.gd").text("dc209adcd996c"),
		"rope":preload("res://wording.gd").text("d440ab7befab9"),
		"canopy":preload("res://wording.gd").text("d025721600fc0"),
		"silk":preload("res://wording.gd").text("dc10d9969cf8a"),
		"void":preload("res://wording.gd").text("dda5cb6769e66")}
	if lines.has(reason):say(lines[reason],2.82,4)

func tick(dt:float):
	elapsed+=dt
	thought_time=maxf(0,thought_time-dt)
	hit_time=maxf(0,hit_time-dt)
	if g.rewinding:
		_retry()
		return
	if g.get("host")!=null and g.get_tree().paused:return
	before_retry=false
	var p:Vector3=g.player.position
	if g.chapter==1:return
	if p.z< -7.79 or p.z>9.431:rail_viewed=false
	elif g.lens:rail_viewed=true
	if last_lens!=g.lens:
		lens_released=last_lens and p.z< -25.9 and p.z> -28.1
		if not g.lens and g.chapter==2 and g.school.sliding:say(preload("res://wording.gd").text("d4ec0050a7395"),1.)
		last_lens=g.lens
	for i in g.marks.size():
		var a=g.marks[i]
		if a.node.is_visible_in_tree():a.node.animate(dt,g.painting==i)
	_school(dt,p)
	_music(dt,p)
	previous_z=p.z

func restore(mem:Dictionary={}):
	var f:Dictionary=g.flags
	for a in g.marks:
		if f.has("chalk:"+a.key):g.drawn[a.key]=true
		a.node.refresh()
	if g.chapter==2:
		_school_cast()
		var sec:int=g.host.journal.section if g.host else 1
		var fresh:bool=mem.is_empty() or not mem.has("school")
		var old:bool=int(mem.get("garden",{}).get("v",0))<2
		if fresh or old:
			var patrol=g.school.pursuit
			if f.has("curtain") or sec>=4:
				f["curtain"]=true
				f["school_bell"]=true
				f["school_radio"]=true
				f["power_cut"]=true
				g.checkpoint=Vector3(.0,3.867,g.school.OFFSET+41.61)
				g.facing=PI
			elif sec>=3 or (not fresh and g.checkpoint.z>=30.77 and g.checkpoint.x>=-3.78):
				f["school_radio"]=true
				f["power_cut"]=true
				g.checkpoint=patrol.AT[7]
				g.facing=PI
			elif sec==2 or f.has("glass_clear") or mem.get("dark",{}).get("night",false):
				f["power_cut"]=true
				g.checkpoint=patrol.AT[0]
				g.facing=patrol.FACING[0]
			elif fresh:
				g.checkpoint=Vector3(.0,.06,-104.7)
				g.facing=PI
			elif g.checkpoint.x< -3.75 or g.checkpoint.z>16.4:
				g.checkpoint=Vector3(-13.72,1.865,12.824)
				g.facing=1.343
	g.restore()
	var z:float=g.checkpoint.z
	if g.chapter==2:
		_school_cast()
		var s=g.school
		s.checkpoint=int(mem.get("school_cp",4 if z>30.7 else (3 if z>=9 else (2 if z> -9. else (1 if z> -16 else 0)))))
		s.garden.recall(mem)
		if f.has("school_radio"):s.checkpoint=4
		s.grabbed=f.has("storyboard")
		s.paper_hit=f.has("paper_contact")
		s.note.visible=not s.grabbed
		s.props.restore(f)
		s.penguin.restore(f)
		memory.prepare(g)
		if f.has("curtain"):
			s.open_route()
			g.lens=false
	restored=true
