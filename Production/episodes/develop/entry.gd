extends "res://episodes/develop/aperture.gd"
const HUD=preload("res://episodes/develop/margin.gd")
const SAFE={"taki":Vector3(4.583,.034,-23.957),"loft":Vector3(13.31,2.371,-24.321),"proof":Vector3(13.31,2.371,-33.56),"door":Vector3(.0,.036,4.743),"hanger":Vector3(.0,.036,-15.371),"stair":Vector3(-2.329,.036,-28.794),"stair_r":Vector3(2.393,.036,-28.770),"tear":Vector3(.0,.036,-37.187),"glass":Vector3(.0,.035,-49.727),"chase":Vector3(.0,.037,-59.371),"sink":Vector3(.0,.034,-75.898),"negative":Vector3(.03,.032,-84.53),"after":Vector3(.26,.026,-86.218)}
const STARTS=[[],["door"],["hanger","stair","stair_r","taki","loft","proof"],["tear","glass","chase"],["sink","negative","after"]]
var ready_for_input:=false
var last_safe:="door"
func begin(h:Node,part:int):
	process_priority=18
	stage=clampi(part,1,4)
	var saved:Dictionary=h.resume_state()
	var active=int(saved.get("silver_version",-1)) in [2,3]
	var anchor=String(saved.get("silver_safe","")) if active else ""
	last_safe=anchor if anchor in STARTS[stage] else STARTS[stage][0]
	assist=h.assist()
	await _make_world(h)
	await preload("res://set/reel_stock.gd").next_frame(71.0/100.)
	_negative_mount()
	_shadow_rig()
	await preload("res://set/reel_stock.gd").next_frame(83.0/100.)
	_prepare_reveal()
	contact=preload("res://episodes/develop/afterprint.gd").new()
	root.add_child(contact)
	contact.build(self,saved)
	optics.build(self)
	exchange.build(self)
	if active:
		failures=clampi(int(saved.get("silver_falls",0)),0,999)
		breaks=clampi(int(saved.get("silver_caught",0)),0,failures)
		slips=clampi(int(saved.get("silver_steps",0)),0,failures-breaks)
		frame_count=clampi(int(saved.get("silver_pasted",0)),0,9999)
		camera_shot_count=clampi(int(saved.get("silver_clicks",0)),0,9999)
		if saved.get("silver_words",null) is Dictionary:words=saved.silver_words.duplicate()
		_restore_prints(saved.get("silver_paths",{}))
	else:
		# A direct chapter start or a legacy save begins on a real bank.
		# Nothing in the retired reel, spool, grid or plate data can open a route.
		frame_count=0
	if last_safe in ["proof","loft"] and ("3" not in paths or (last_safe=="proof" and "4" not in paths)):last_safe="hanger"
	verified_saved=active
	optics.load_plate(saved if active else {})
	_reset(false)
	exchange.restore(saved if active else {})
	hud=HUD.new()
	hud.show_in(self)
	ready_for_input=true
	_presentation(.016)
	hud.tick(.016)
	_save(last_safe)
func _save(anchor:String):
	if not anchor in STARTS[stage]:return
	if anchor!=last_safe:slips=0
	last_safe=anchor
	var d={"silver_version":3,"emulsion":optics.save(),"sun_first":exchange.first_id,"sun_last":exchange.last_id,"silver_safe":anchor,"silver_falls":failures,"silver_caught":breaks,"silver_steps":slips,"silver_paths":paths.duplicate(true),"silver_pasted":frame_count,"silver_clicks":camera_shot_count,"silver_words":words.duplicate(),"taki_roll":contact.save()}
	host.checkpoint(stage,d)
	if host.automated:print("SILVER SAVE ",stage,".",anchor," frames ",frame_count," paths ",JSON.stringify(paths))

func _reset(retry:bool):
	_change("walk")
	_locate(SAFE[last_safe])
	contact.reset_attempt()
	optics.rewind()
	# A sideways print remains where it was placed. On a repeated fall,
	# face the uninterrupted edge of that print, not the middle of a gap.
	if slips>=2 and stage==1 and paths.has(str(stage-1)) and last_safe in ["door","hanger","stair","stair_r","glass"]:
		var span:Transform3D=_frame_transform(paths[str(stage-1)])
		var entrance:Vector3=span*Vector3(.0,.352,2.427)
		if pos.z>entrance.z+.389:_aim_at(entrance)
	if last_safe=="taki":_aim_at(Vector3(6.587,1.354,-23.965))
	elif last_safe=="proof":_aim_at(Vector3(13.301,3.262,-34.93))
	phantom=false
	hunter.hide()
	pressed=false
	pending={}
	scent.clear()
	frozen=.0
	afterimage=.0
	danger=.0
	blood=-1.
	panic=.0
	hunger=.0
	dark_pulse=.0
	breathing=.0
	blink=.0
	vanishing=1. if retry else .0
	gesture.hide()
	reach_back.hide()
	ready_for_input=true
	_focal_index=-200
	chase_started=false
	rescued=last_safe=="after"
	checked=rescued
	lifted=rescued
	sent=rescued
	turn_over=2.641 if rescued else .0
	mutsumi.visible=rescued
	mutsumi.position=ANGEL
	mutsumi.scale=Vector3.ONE
	doll.visible=stage==4 and not rescued
	camera_loop.visible=rescued
	host.perform(mutsumi,"relief" if rescued else "idle",1.681,cam.position)
	_focus_lens(1. if rescued else .0)
	screen_gate.material_override.set_shader_parameter("develop",1. if rescued else .31)
	screen_gate.material_override.set_shader_parameter("sepia",1. if rescued else .0)
	usher=false
	settled=false
	exit_requested=false
	if rescued:
		exchange.reunited()
		_aim_at(exchange.HOME+Vector3.UP*1.24)
		handoff.update(self)
	if stage==3 and last_safe=="chase" and not optics.pinned:_awaken()
	if retry:
		_save(last_safe)
		host.foley.play_cue("paper",-5.,.785)

func _progress():
	if not standing:return
	if stage==1 and pos.z< -14.841 and paths.has("0"):
		stage=2
		_save("hanger")
		sfx("rail")
	if stage==2:
		if pos.x>6.41:
			if pos.x>11.536 and standing and pos.y>2.232:
				if pos.z> -25.851 and pos.z< -22.321 and last_safe!="loft" and paths.has("3"):_save("loft")
				elif pos.z< -32.316 and pos.z> -35. and last_safe!="proof" and paths.has("4"):_save("proof")
			return
		if last_safe in ["loft","proof"] and pos.x<6.19 and pos.y<.43:_save("taki")
		if last_safe=="taki" and pos.x<3.13:_save("hanger")
		if pos.z< -27.261 and last_safe in ["hanger","taki"] and pos.z> -30. and pos.y<.291:_save("stair" if pos.x<.0 else "stair_r")
		if pos.z< -36.767 and optics.cut_open:
			optics.clear_carry()
			stage=3
			_save("tear")
			host.foley.point(hunter,"growl",-19.,.816,11.)
	if stage==3:
		if not chase_started and not optics.pinned and optics.blacked and pos.z< -53.166:_awaken()
		if pos.z< -50.984 and last_safe=="tear" and pos.z> -52.:_save("glass")
		if pos.z< -58.821 and last_safe!="chase" and optics.pinned:_save("chase")
		if pos.z< -74.034 and optics.pinned:
			stage=4
			phantom=false
			hunter.hide()
			danger=.0
			under_cover=false
			hunger=.0
			frozen=.0
			panic=.0
			last_frame={}
			pending={}
			held_photo=null
			preview.hide()
			doll.show()
			host.foley.silence(.526)
			host.say(preload("res://wording.gd").text("ub6aee22c47"),"前面亮着红光的那台机器是……暗房的照片放大机？！如果把变小的睦放进放大光圈下重新显影的话，说不定能把她变回原样！",4.6)
			_save("sink")

func _look_at_world():
	focus=""
	if stage<4:
		if stage==2 and pos.y>.932 and pos.distance_to(cat.position)<2.43 and cat.in_shot(cam):focus="cat"
		return
	if not rescued:
		var target=ALTAR+V(.0,.19,.027)
		var d=target-cam.position
		if d.length()<2.667 and d.normalized().dot(-cam.global_basis.z)>.577:focus="hand"
	elif pos.z< -88.687 and absf(pos.x)<3.043:focus="sun"

func _title(id:String,fallback:String)->String:
	var book=preload("res://wording.gd")
	book.ready()
	return id if book._bank.has(id) else fallback

func objective_cue()->String:
	if phase=="listen":return "7.listen"
	if phase=="frame":return _title("7.frame_goal","7.negative_goal")
	if phase!="walk":return ""
	if stage==2 and contact.objective()!="":return contact.objective()
	if stage==4:return "7.together" if rescued else "7.rescue"
	if stage==1:
		if paths.has("0"):return "7.path_open"
		return "7.place" if not last_frame.is_empty() else _title("7.table_goal","7.expose")
	if stage==2:return "7.wall_goal" if not optics.cut_open else "7.path_open"
	if not optics.blacked:return "7.scale_goal"
	if optics.pinned:return "7.path_open"
	return _title("7.trap_goal","7.place" if optics.held_t>.0 else "7.expose")

func prompt_cue()->String:
	if phase=="print" and timer>.793 and turn_over<=.0:return "uaa8a2892ce|action"
	if phase=="offer":return "7.give|extra"
	if phase in ["frame","listen"]:return "7.shutter|photo"
	if phase!="walk":return ""
	if stage==2 and contact.prompt()!="":return contact.prompt()
	if focus=="hand":return "7.hold|action"
	if focus=="sun" and not exit_requested:return "7.together|action"
	if stage>3:return ""
	if stage==2 and last_frame.get("kind","")=="door" and not last_frame.get("rotated",false):return "7.transpose|extra"
	if preview.visible or optics.point():
		if optics.held_t>.0 and _title("key.7.pin_negative","")!="":return "7.pin_negative|action"
		return "7.ink|action"
	if (lens and exposure_t>.371) or (stage==3 and phantom) or (last_frame.is_empty() and optics.close_up()):return "7.shutter|photo"
	if stage==1 and not paths.has("0") and not last_frame.is_empty() and pos.z>INLETS[0]+.311 and pos.z<INLETS[0]+3.824:return "7.erase|photo"
	return ""

# The same key dismisses an enlarged print and normally takes a picture.
# The campaign sees it first, so close the viewer without exposing a new
# negative or replacing the photograph the player is still carrying.
func in_panel()->bool:
	return stage==2 and is_instance_valid(contact) and contact.detail>.0

func _unhandled_input(e:InputEvent):
	if gone or not ready_for_input or e.is_echo():return
	if phase in ["frame","offer","listen"]:
		exchange.input(e)
		return
	if e.is_action_pressed("retry") and phase=="walk":_fail(false,true);return
	if phase=="print":
		if e.is_action_pressed("action") and timer>.593 and turn_over==.0:turn_over=.001
		return
	if phase!="walk":return
	if e is InputEventMouseMotion:
		look_input(e)
		return
	if e.is_action_pressed("jump"):jump_queue=.186+.098*_footing()
	if stage==2 and contact.respond(e):return
	if e.is_action_pressed("extra") and optics.turn():return
	if e.is_action_pressed("action"):
		if focus=="hand":_begin_lift();return
		if focus=="sun":_leave();return
		if _press_sheet():
			_save("taki" if stage==2 and pos.x>3.2 and pos.z> -26.21 and pos.x<6.811 and paths.has("3") else last_safe)
			return
	elif not e.is_action_pressed("photo"):return
	if preload("res://actors/shutter.gd").take(host):
		handheld.kick=1.
		_exposing()

func _physics_process(dt:float):
	if not ready_for_input or gone:return
	clock+=dt
	timer+=dt
	assist=host.assist()
	vanishing=move_toward(vanishing,.0,dt*2.713)
	if phase=="walk":
		_locomotion(dt)
		if phase=="walk":
			_progress()
			_linger(dt)
			_look_at_world()
			contact.tick(dt)
			if stage==4:_follow(dt)
	elif phase=="defocus":
		vanishing=smoothstep(.067,.692,timer)
		if timer>.793:_reset(true)
	elif phase=="lift":_lift(dt)
	elif phase in ["approach","frame","through","offer","return","listen","redevelop"]:exchange.tick(dt)
	elif phase=="print":
		_examine(dt)
		if seal:
			seal=false
			_save("after")
	elif phase=="leave":_together(dt)
	if gone:return
	_presentation(dt)
	optics.commit(dt)
	_impression_tick(dt)
	handheld.ride(self,phase in ["frame","listen"] or (phase=="walk" and not rescued and (not activated.visible or activated.time>.556)),dt)
	hud.tick(dt)
func _process(_dt):
	if not ready_for_input or gone or not is_instance_valid(mutsumi):return
	if exchange.visible:exchange.props()
	if camera_loop.visible:
		handoff.update(self,phase=="return")
		if phase=="return":handoff.accept(self)
		elif phase=="leave":handoff.together(self)

