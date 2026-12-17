extends RefCounted
const T=preload("tickets.gd")
var roam=preload("res://ui/action_memory.gd").new()
var run=preload("res://ui/action_memory.gd").new()
var move_alpha:=.0
var dash_alpha:=.0
var dash:=""
var lessons_to_repeat:={}
var last_phase:=""
func confirmed():
	roam.confirm()
func pulse(g,dt:float):
	if g.phase in ["intro","walk","safe","roof"]:
		var target:String=g.focus
		var id:="prize" if target.begins_with("gift") else target
		move_alpha=roam.tick(dt,id,["action"],false,false,not id.is_empty(),true)
	elif last_phase in ["intro","walk","safe","roof"]:
		roam.reset()
		move_alpha=.0
	if g.phase=="run":_sprint(g,dt)
	elif last_phase=="run":
		if g.phase=="fall":
			lessons_to_repeat[run.subject]=true
		else:run.confirm()
		run.reset()
		dash=""
		dash_alpha=.0
	last_phase=g.phase
func _sprint(g,dt:float):
	var word:=""
	var topic:=""
	var commands:=[]
	var near:=false
	var done:=false
	if g.run_index==0:
		topic="handle"
		commands=["jump"]
		word=g.key("jump")+T.t("uc11b84b938") if g.route.ready else ""
		near=g.route.ready
	elif g.run_index==1 and g.rx>3.06 and g.rx<11.65:
		topic="duck"
		commands=["crouch"]
		word=g.key("crouch")+T.t("u86e9c48a36")
		done=g.rx>9.7 and Input.is_action_pressed("crouch")
	elif g.run_index==1 and g.rx>11.65:
		topic="cable"
		commands=["action","jump"]
		word=g.key("action")+(T.t("u78716f861a") if g.high_hook else T.t("u9ef4d7361c"))+"    /    "+g.key("jump")+T.t("ub865eb1de6")
	elif g.run_index==2 and g.high_hook and not g.linked:
		topic="transfer"
		commands=["action"]
		word=g.key("action")+T.t("ubd622e9c9b") if g.rx>17.5 else T.t("uaf6f649003")
		near=g.rx>17.5
	elif g.wall:
		topic="vault"
		commands=["jump"]
		word=g.key("jump")+T.t("ue8d96c6c0c")
	elif g.run_index==3 and not g.linked and g.rx>26.23 and g.rx<32.15:
		topic="gap"
		commands=["jump"]
		word=g.key("jump")+T.t("u6bbbbc06ad")
		done=g.rx>28. and g.vy>0.
	elif g.run_index==3 and g.rx>=30:
		topic="rescue"
		commands=["action"]
		near=g.hatch.within(g)
		word=g.key("action")+T.option("key.3.hatch",T.t("u54ef8d5d00")) if near else ""
	if run.subject!="" and run.subject!=topic:run.confirm()
	var repeat:bool=lessons_to_repeat.has(topic)
	if repeat:lessons_to_repeat.erase(topic)
	dash_alpha=run.tick(dt,topic,commands,done,repeat,near,true)
	dash=word

