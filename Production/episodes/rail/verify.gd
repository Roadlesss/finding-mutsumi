extends SceneTree
# Godot --headless --audio-driver Dummy --path <copy of project> --script res://episodes/rail/verify.gd
# Isolated traversal: no profile IO, project host, audio, or external assets. Exit 1 means at least one failure.
class StandIn extends Node:
	var marks=[]
	var state={}
	var advanced=false
	var assist_mode=false
	var next_section=0
	func _ready():
		for s in ["left","right","forward","back","sprint","crouch","jump","action","lens","alt_action","extra","retry","photo"]:
			if not InputMap.has_action(s):InputMap.add_action(s)
	func actor(_key):return Marker3D.new()
	func perform(_a,_m,_t=1.0,_v=Vector3.ZERO):pass
	func mark(id):marks.append(id)
	func has_mark(id):return id in marks
	func resume_state():return state.duplicate(true)
	func checkpoint(s,st={}):
		next_section=s
		state=JSON.parse_string(JSON.stringify(st))
	func say(_speaker,_line,_t=1.0):pass
	func photo(_k):return true
	func sfx(_k):pass
	func cat_song(_ch,_who):pass
	func capture(_t):pass
	func sensitivity():return .002
	func assist():return assist_mode
	func advance():advanced=true
	func prompt_label(s):return s

var test_count:=0
var errors=[]
var g
var h
func _initialize():
	seed(12151)
	exercise.call_deferred()
func check(ok,label):
	test_count+=1
	if not ok:
		errors.append(label)
		printerr("FAILED: ",label)
func open_episode(name:String,part:=1,reset:=true):
	if is_instance_valid(g):g.free()
	if reset:
		h.marks=[]
		h.state={}
		h.advanced=false
	g=load("res://episodes/"+name+"/entry.gd").new()
	h.add_child(g)
	g.begin(h,part)
	g.set_physics_process(false)
	g.set_process(false)
func tick(n:=1,dt:=.03125):
	for f in n:g._physics_process(dt)
func send(action:String):
	var ev:=InputEventAction.new()
	ev.action=action
	ev.pressed=true
	g._unhandled_input(ev)
	ev.pressed=false
	g._unhandled_input(ev)

const RailBot=preload("res://episodes/rail/dispatch_walk.gd")

func play_card():
	RailBot.drive(g)

func walk_to(x:float,z:float):
	var dst:=Vector3(x,g.pos.y,z)
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 344:
		if g.pos.distance_to(dst)<.03:break
		var v:Vector3=dst-g.pos
		g.yaw=atan2(-v.x,-v.z)
		g.pitch=-.127
		tick(1,1./90.)
	Input.action_release("sprint")
	Input.action_release("forward")
	check(g.pos.distance_to(dst)<.03,"walk to "+str(dst))

func see(id:String,trigger:="action")->bool:
	var v:Vector3=g.spots[id][0].global_position-g.cam.global_position
	g.yaw=atan2(-v.x,-v.z)
	g.pitch=atan2(v.y,Vector2(v.x,v.z).length())
	tick()
	check(g.focus==id,"face "+id+" got "+g.focus)
	if g.focus!=id:return false
	send(trigger)
	return true

func exercise():
	h=StandIn.new()
	root.add_child(h)
	for part in [1,2,3,4]:
		open_episode("rail",part)
		tick(9)
		check(g.section==part,"segment "+str(part))
		if part==4:
			check(g.phase=="run","chase starts at sill")
			send("action")
			tick(48)
			check(g.phase=="fall","duck prompt has a real consequence")
			tick(31)
			check(g.phase=="run" and g.run_index==0,"retry at sill")
			continue
		if part==3:
			walk_to(.07,-3.173)
			see("roof")
			tick(39)
			check(g.phase=="roof","on the roof")
		walk_to(.052,.822)
		see("fight")
		tick(33)
		if part==1:
			send("jump")
			check(g.phase=="fight" and g.lesson()==0,"opening locked")
		var copy:Dictionary=g.d.pack_turn()
		g.play_slot(0)
		tick(24)
		copy=g.d.pack_turn()
		open_episode("rail",part,false)
		tick(38)
		check(g.d.pack_turn().hash()==copy.hash(),"restored cards, units, deck order and next random draw")
		var previous:int=g.d.hp
		for i in 270:
			if g.phase=="fight":RailBot.drive(g)
			tick(6)
			if g.d.result!=0:break
		check(g.d.result==1 and g.d.hp>0,"fight complete "+str(part)+" at "+str(previous))
		var arrival:="run" if part==3 else "walk"
		for i in 106:
			if g.phase==arrival:break
			tick(1)
		check(g.phase==arrival,"walk or chase resumes directly "+str(part)+" stage "+g.phase)
	print("rail checks ",test_count," failures ",errors)
	quit(int(not errors.is_empty()))
