extends RefCounted
const FOILS=preload("foils.gd")
const BOOK=preload("res://wording.gd")
const ART=preload("exhibits.gd")
const INK=Color("0a0a0d")
const NIGHT=Color("101a33")
const GOLD=Color("e8b84b")
const SCARLET=Color("d91e2a")
const PAPER=Color("f5f2eb")
const ORDER=[1,2,0]
const HINTS=["3.slip1","3.slip2","3.slip3"]
const ITEMS=["slip","coffee","pick"]
var g
var started:=false
var solved:=false
var active:=false
var found:=0
var stage:=0
var selected:=0
var slip:=[]
var lamp:=[]
var pieces:=[]
var mode:=0
var carry:=-1
var moved:=false
var handed:=-1
var peak:=0.
var shot:=-1.
var final_playing:=false
var final_visible:=false
var final_issued:=false
func _final_cut():
	if final_issued or not g.host.has_method("insert_film"):return
	final_issued=true
	final_playing=true
	final_visible=false
	final_visible=g.host.insert_film("A3-02",_resume_broadcast)

func _resume_broadcast():
	if not final_playing:return
	final_playing=false
	if not active or not success or not is_instance_valid(g):return
	if final_visible and shot<1.664:
		shot=1.711
		tremor=.761
		flash=.907
		g.sfx("glass")

var hush:=.0
var began:=-1.
var trial_time:=.0
var silence:=.0
var pulse:=.0
var tremor:=.0
var touched:=false
var closing:=.0
var auto_open:=-1.
var announce:=.0
var success:=false
var fizzle:=.0
var queued:=false
var gate:=false
var typeface:SystemFont
var flashing:=false
var pointer:=Vector2.ZERO
var flick:=Vector2.ZERO
var pick_at:=Vector2.ZERO
var last:=Vector2.ZERO
var high:=0
var recite:=-1
func word(id:String)->String:
	BOOK.ready()
	return BOOK.text(id) if BOOK._bank.has(id) else ""
func voice(id:String,time:float):
	if g.host.has_method("voice") and g.host.line(id)!="":g.host.voice(id,time)

# The cards already carry the subtitled text. Use the same transport as the
# walking cast, without adding a second subtitle or a competing audio player.
var broadcast_row:Array=[]
var broadcast_time:=.0
func _broadcast(id:String):
	if not active or not g.host.get("signs"):return
	var desk=g.host.signs
	if not desk.get("performance"):return
	if not desk.current.is_empty() or not desk.queued.is_empty() or desk.gal.active or desk.opening>.0:
		desk.clear_scene()
	broadcast_row=["",word(id),2.7,[],id]
	broadcast_time=.0
	desk.performance.start(g.host,broadcast_row)
	if "--soundcheck" in OS.get_cmdline_user_args():
		print("COURT_LINE ",id," clip=",desk.performance.buffered," channel=",desk.performance.channel)
	if not desk.performance.buffered:
		desk.performance.dismiss()
		broadcast_row=[]

func _end_broadcast(fade:=true):
	if broadcast_row.is_empty():return
	var desk=g.host.get("signs")
	if desk and desk.get("performance") and desk.performance.track_id==broadcast_row[4]:
		desk.performance.dismiss(fade)
	broadcast_row=[]
	broadcast_time=.0

func _speak_step(dt:float):
	if broadcast_row.is_empty():return
	var reader=g.host.signs.performance
	if reader.track_id!=broadcast_row[4]:
		broadcast_row=[]
		return
	broadcast_time=reader.advance(g.host,broadcast_row,broadcast_time+dt,dt)
	if broadcast_time>=float(broadcast_row[2]):_end_broadcast(false)

func setup(game,data:Dictionary):
	g=game
	high=clampi(int(data.get("furthest",0)),0,3)
	solved=g.host.has_mark("umiri:proof")
	started=bool(data.get("invited",false)) or solved
	found=7 if solved else clampi(int(data.get("evidence",0)),0,7)
	trust=clampi(int(data.get("trust",3)),0,3)
	exhausted=trust==0 and not solved
	stage=3 if solved else clampi(int(data.get("stage",0)),0,2)
	closing=.981 if solved and data.get("answer_due",false) else .0
	_build()
func store()->Dictionary:
	return {"furthest":maxi(high,g.ambient_car),"invited":started,"evidence":found,"stage":stage,"trust":trust,"answer_due":solved and closing>0.}
func _build():
	# The last carriage has a tea service across from the projection motors.
	# A cup left here belongs to the team who worked on the valve overnight.
	var snack:Node3D=g.group(g.cabins[2][0],Vector3(1.72,.0,.693))
	g.EXPRESS.dress(g,snack,"Bistro",[Transform3D.IDENTITY],0)
	g.EXPRESS.dress(g,snack,"Porcelain",[Transform3D.IDENTITY],0)
	g.EXPRESS.dress(g,snack,"Silverpot",[Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.82),Vector3(.057,.872,.187))],0)
	# Car 0 dining table (slip), Car 2 salon tea table (coffee),
	# Car 1 waist-high single luggage trunk at z=2.227 top=0.649m (pick, zero clipping!).
	_prop(0,0,Vector3(1.472,1.18,1.767),.44)
	_prop(1,2,Vector3(1.409,1.19,.564),.44)
	_prop(2,1,Vector3(1.58,1.08,2.15),.38)
	for j in 3:
		g.spot(ITEMS[j],slip[j],.316,2.866,word("key.3.take"))
func _prop(j:int,car:int,at:Vector3,extent:float):
	var n:Node3D=g.group(g.cabins[car][0],at)
	var lamp0:OmniLight3D=g.lamp(n,Vector3(0,.111,.117),"ffcb62",1.194,.93)
	lamp0.light_specular=.14
	n.hide()
	slip.append(n)
	lamp.append(lamp0)
	var art:Node3D=g.group(n)
	pieces.append(art)
	if DisplayServer.get_name()=="headless":return
	var paper=ART.picture(j)
	for k in [2,1,0]:
		var node:=MeshInstance3D.new()
		var mesh:=QuadMesh.new()
		mesh.size=Vector2.ONE*extent
		node.position.z=-k*.004
		node.mesh=mesh
		var shape:=ShaderMaterial.new()
		shape.shader=preload("standee.gdshader")
		shape.set_shader_parameter("print_image",paper)
		shape.set_shader_parameter("depth",k*.5)
		node.material_override=shape
		node.cast_shadow=0
		art.add_child(node)

func offer()->bool:
	if solved or started:return false
	if g.roofs:return false
	started=true
	voice("3.umiri_quest",6.997)
	g.companion_wait=6.997
	g.host.perform(g.umi,"talk",3.41,g.cam.position)
	g.folio.leaf()
	g.sfx("paper")
	g.save(g.phase)
	return true

func _play_reply():
	g.host.perform(g.umi,"talk",3.271,g.cam.position)
	g.folio.leaf()
	voice("3.umiri_thanks",6.14)
	g.companion_wait=6.14
	g.save(g.phase)

func near_gate()->bool:
	return started and not solved and found==7 and g.cleared_here() and not g.roofs

func use(which:String)->bool:
	if active:return true
	if which=="chat":
		if near_gate():
			open()
			return true
		if not started and (g.meet_seen or g.ambient_car!=0) and not g.roofs:
			offer()
			return true
	var j:=ITEMS.find(which)
	if j<0:return false
	if found&(1<<j):return false
	if not started:offer()
	found|=1<<j
	g.sfx("chime")
	peak=1.487
	handed=j
	if found==7 and not solved:auto_open=1.45
	g.save(g.phase)
	return true

func input(options:Array):
	if solved or g.ambient_car>2:return
	var item:int=[0,2,1][g.ambient_car]
	if not (found&(1<<item)):options.append(ITEMS[item])
	if near_gate():
		if not gate:gate=true
		g.spots.chat[3]=word("3.trial_start")
	elif gate:
		gate=false
		g.spots.chat[3]=g.T.t("3.talk")

func roam(dt:float):
	high=maxi(high,g.ambient_car)
	if not started and not g.roofs and g.companion_wait<.02 and g.age>1.36 and (g.meet_seen or g.ambient_car>0) and not solved:
		offer()
	if closing>.0:
		closing-=dt
		if closing<=.0:_play_reply()
	if auto_open>.0 and not active and not solved and not g.roofs and g.phase in ["walk","intro"]:
		auto_open-=dt
		if auto_open<=.0:
			auto_open=-1.
			open()
			return
	if peak>.0:peak-=dt
	var prompt:=false
	for j in 3:
		var art:Node3D=pieces[j]
		var n:Node3D=slip[j]
		n.visible=g.phase in ["walk","intro"] and not solved and not g.roofs and not (found&(1<<j)) and g.ambient_car<3 and [0,2,1][g.ambient_car]==j
		if not n.visible:continue
		var at:Vector3=n.global_position
		var d:Vector3=g.cam.global_position-at
		var bob:float=g.clock*2.541+j*1.16
		art.rotation=Vector3(-.076,atan2(d.x,d.z),sin(bob)*.114)
		art.position.y=.069+.067*sin(bob)
		var t:=smoothstep(.04,.72,g.age)
		var sc:=1.07+.076*sin(bob*.731)
		art.scale=Vector3.ONE*(.627+sc*.371)
		art.rotation.x-=(1.-t)*PI*.49
		var pointed:bool=g.focus==ITEMS[j]
		if pointed:art.scale*=1.217
		lamp[j].light_energy=(.733+sin(bob*1.671)*.263+(.791 if pointed else .0))*t
		if d.length()<2.371 and g.cam.is_position_in_frustum(at):
			prompt=true
			if not touched and hush<=.0:
				g.sfx("chime")
				hush=4.741
	touched=prompt
	hush=maxf(0.,hush-dt)
func glimmer(u):
	if solved or DisplayServer.get_name()=="headless":return
	for j in 3:
		var n:Node3D=slip[j]
		if not n.is_visible_in_tree() or not g.cam.is_position_in_frustum(n.global_position):continue
		var at:Vector2=u.local_pt(g.cam.unproject_position(pieces[j].global_position))
		var d:float=g.cam.global_position.distance_to(n.global_position)
		var width:=clampf(147./maxf(.74,d),21.,143.)
		var bloom:=1.-smoothstep(4.32,7.66,d)
		for k in 5:
			var a:float=g.clock*2.822+k*2.012
			var s:float=(.46+.49*sin(a))*bloom
			var p:=at+Vector2(cos(k*3.71),-sin(k*2.51)-.129)*width
			if s>.11:_star(u,p,4.762*s,Color("ffefab",s))
	if handed>=0 and peak>.0:
		var u0:=1.-peak/1.487
		var q:=smoothstep(.093,.643,u0)
		var alpha:=1.-smoothstep(.61,.986,u0)
		var w:=188.-83.*q
		var pt:=Vector2(830.+567.*q,569.-327.*q-82.*sin(PI*q))
		u.draw_texture_rect(ART.picture(handed),Rect2(pt-Vector2.ONE*w*.5,Vector2.ONE*w),false,Color(PAPER,alpha))
		u.txt(word(HINTS[handed]),pt.x-196,pt.y+w*.5+17.,392.,23,Color(PAPER,alpha))

func _caption(u,p:Vector2,line:String,size:int,tint:=PAPER,width:=340.):
	var m:float=u.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1.,size).x
	var fit:=maxi(12,mini(size,floori(size*width/maxf(.01,m))))
	var dx:float=u.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1.,fit).x*.5
	var at:=Vector2(p.x-dx,p.y+fit*.339).round()
	u.draw_string_outline(u.font,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1.,fit,7,Color("100914de"))
	u.draw_string(u.font,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1.,fit,tint)

func _star(u,p:Vector2,w:float,c:Color):
	u.draw_colored_polygon([p-Vector2(0,w*1.814),p+Vector2(w*.181,-w*.267),p+Vector2(w,.0),p+Vector2(w*.181,w*.19),p+Vector2(0,w*1.813),p+Vector2(-w*.18,w*.192),p-Vector2(w,0),p-Vector2(w*.18,w*.19)],c)

# Authentic Ace Attorney (逆转裁判) 3-round cross-examination:
# - Every statement is a complete, grammatical sentence (no chopped header fragments).
# - Stage 0 (Bar / Coffee): direct lie on stmt 2 OR Press stmt 1/2 to unlock stmt 3 (smoking gun).
# - Stage 1 (Pressure / Pick): classic Ace Attorney Press-to-Expose! Stmts 0..2 are airtight;
#   Press stmt 1 or 2 to force witness slip-up -> appends stmt 3 ("制动阀完全没有人工维修痕迹"), then present Pick!
# - Stage 2 (Shift Log / Slip): witness shifts excuses from Rounds 1&2; direct lie on stmt 2 OR Press 1/2 -> stmt 3.
const BENCH=preload("stands.gd")
const SHELF=[2,0,1]
# Indexed by stage (0=bar/coffee, 1=valve/pick, 2=log/slip)
const STAGE_ANS=[1,2,0]
const VALID_STMTS=[[2,3],[3],[2,3]]
const PRESS_UNLOCK=[[1,2],[1,2],[1,2]]
const KEYWORDS=[
	["夜间巡航","没有录到","根本没在车厢守夜","连杯热饮都没人碰过"],
	["压力表读数","自行回稳","普通传感器误报","完全没有人工维修痕迹"],
	["不能算正式在岗","亲笔签收记录","连一页值班交接单都没有签过","签字栏全员空白"]
]
var bench=BENCH.new()
var pending_broadcast:=""
var pending_delay:=-1.
var shot_row:=0
var shot_idx:=0
var trust:=3
var exhausted:=false
var asked:=-1
var claims:=[-1,-1]
var row:=0
var turns:=0
var focus_t:=.0
var flash:=.0
var cursor:=-1
var disclosed:=[false,false,false]
var clue_pos:=-1
var hint:=.0
var wrong:=.0
var wrong_msg:=""
var transition:=.0
var entry_time:=.0
var brush:SystemFont
var velvet:GradientTexture2D
var fold:=.0
var preface:=false
var preface_time:=.0
var preface_end:=.0
var extra_unlocked:=false
var pressed_mask:=0
var press_sys:=""
var press_hint:=""
var press_is_new:=false
var rebuttal_active:=false
var rebuttal_t:=.0
const PROLOGUE:="3.umiri_trial"
func intro_ratio()->float:
	if not preface:return 0.
	return 1. if g.reduced else smoothstep(.0,.38,maxf(0.,preface_end-preface_time))

func _finish_preface():
	if not preface:return
	preface=false
	_end_broadcast()
	loading_hand()

func present(dt:float):bench.update(dt)
func open():
	active=true
	trial_time=.0
	preface=stage==0 and not exhausted and not g.host.journal.heard(PROLOGUE)
	if preface:
		preface_time=0.
		shot=-1.
		entry_time=0.
		_broadcast(PROLOGUE)
		preface_end=(float(broadcast_row[2]) if not broadcast_row.is_empty() else 5.4)+.39
		g.host.journal.note_voice(PROLOGUE)
	else:loading_hand()
	g.host.capture(false)
	g.lens=false
	g.focus=""
	g.save("walk")
	g.sfx("slide")
	if g.host.get("foley") and g.host.foley.has_method("begin_trial"):g.host.foley.begin_trial()
	bench.start(self)
func loading_hand():
	final_visible=false
	final_playing=false
	final_issued=false
	if stage==2 and g.host.has_method("prepare_film"):g.host.prepare_film("A3-02")
	claims=[0,-1]
	row=0
	selected=SHELF[0]
	clue_pos=0
	asked=-1
	extra_unlocked=false
	pressed_mask=0
	press_sys=""
	press_hint=""
	press_is_new=false
	rebuttal_active=false
	rebuttal_t=.0
	wrong_msg=""
	pending_broadcast=""
	pending_delay=-1.
	shot_row=0
	shot_idx=0
	cursor=-1
	focus_t=.0
	success=false
	entry_time=trial_time
	flash=.0
	wrong=.0
	hint=.0
	transition=.0
	silence=.0
	carry=-1
	moved=false
	tremor=.0
	fold=.0
	shot=-1.
	if exhausted:
		_broadcast("3.wrong_evidence")
	elif stage==0:
		_broadcast("3.lie2")
	elif stage==2:
		_broadcast("3.lie1")
	else:
		# Stage 1 (Press-to-Expose): do not play contradictory 3.lie3.ogg before pressing!
		g.sfx("bell")
func close():
	preface=false
	rebuttal_active=false
	_end_broadcast()
	active=false
	bench.end()
	if g.host.get("foley") and g.host.foley.has_method("end_trial"):g.host.foley.end_trial()
	g.host.capture(true)
	g.input_delay=.266
	if solved:
		g.spots.chat[3]=g.T.t("3.talk")
		closing=.0
		_play_reply()
		var desk=g.host.get("signs")
		if desk and desk.gal:
			desk.gal.active=true
			desk.gal.entered=.18
			desk.gal.depth=.91
			desk.gal.tail=.43
	g.save("walk")
	g.sfx("chime" if solved else "paper")
func restart():
	exhausted=false
	stage=0
	trust=3
	trial_time=0.
	turns+=1
	loading_hand()
	g.sfx("slide")
	g.save("walk")
func statement()->int:
	return ORDER[mini(stage,2)]
func _stmt_count()->int:
	return 4 if extra_unlocked else 3
func _stmt_text(idx:int)->String:
	var st:=mini(stage,2)
	var k:="3.court.s%d_%d"%[st,clampi(idx,0,3)]
	var txt:=word(k)
	if txt!="":return txt
	return word(("3.lie" if idx<3 else "3.press_")+str(statement()+1))
func line_rect(i:int)->Rect2:
	return Rect2(416.,132.+62.*i,788.,56.)
func card(i:int)->Rect2:
	return Rect2(394.+276.*i,534.-(11. if i==clue_pos else 0.),264.,142.)
func target()->Rect2:
	if shot>=.0:return line_rect(clampi(shot_idx,0,3)).grow(10.)
	return line_rect(clampi(claims[0],0,_stmt_count()-1)).grow(10.)
func button(i:int)->Rect2:
	match i:
		0:return Rect2(65.,772.,317.,108.)
		1:return Rect2(611.,772.,378.,108.)
		2:return Rect2(1190.,772.,353.,108.)
		3:return Rect2(1283.,24.,275.,91.)
		_:return Rect2(617.,513.,366.,118.)

func select_line(i:int):
	var idx:=clampi(i,0,_stmt_count()-1)
	row=0
	claims[0]=idx
	hint=.0
	wrong=.0
	g.sfx("hover")
func _step_cursor(delta:int):
	var count:=_stmt_count()
	var cur:=clampi(claims[0],0,count-1)
	select_line(posmod(cur+delta,count))
func ask():
	if rebuttal_active:
		_finish_rebuttal()
		return
	var st:=mini(stage,2)
	var idx:=clampi(claims[0],0,_stmt_count()-1)
	claims[0]=idx
	asked=idx
	pressed_mask|=1<<idx
	turns+=1
	tremor=.35
	focus_t=1.
	hint=.0
	wrong=.0
	wrong_msg=""
	press_sys=word("3.court.p%d_%d"%[st,idx])
	press_hint=word("3.court.h%d_%d"%[st,idx])
	var unlocked_now:bool=(not extra_unlocked) and (idx in PRESS_UNLOCK[st])
	press_is_new=unlocked_now
	if unlocked_now:
		extra_unlocked=true
		transition=.852
		claims[0]=3
		g.sfx("chime")
		pending_broadcast="3.press_"+str(statement()+1)
	else:
		g.sfx("bell")
		pending_broadcast=""
	if FileAccess.file_exists("res://voice/3.press_call.ogg"):
		_broadcast("3.press_call")
		pending_delay=maxf(.52,(float(broadcast_row[2])-.22) if not broadcast_row.is_empty() else .60) if pending_broadcast!="" else -1.
	elif pending_broadcast!="":
		pending_delay=-1.
		_broadcast(pending_broadcast)
		pending_broadcast=""
func select_bullet(i:int):
	clue_pos=posmod(i,3)
	selected=SHELF[clue_pos]
	fold=.393
	disclosed[selected]=true
	g.sfx("paper")
func clickable(p:Vector2)->int:
	if button(3).has_point(p):return 3
	if exhausted:return 4 if button(4).has_point(p) else -1
	if rebuttal_active:return 5 if Rect2(376.,388.,868.,134.).has_point(p) else -1
	for i in 3:
		if button(i).has_point(p):return i
		if card(i).has_point(p):return 10+i
	for i in _stmt_count():
		if line_rect(i).has_point(p):return 20+i
	return -1
func _remapped(e:InputEvent)->bool:
	for tag in ["left","right","forward","back","jump","extra","alt_action","action","lens","retry"]:
		if e.is_action(tag):return true
	return false
func _finish_rebuttal():
	if not rebuttal_active:return
	rebuttal_active=false
	rebuttal_t=.0
	stage+=1
	if stage>=3:
		solved=true
		g.host.mark("umiri:proof")
		close()
		return
	loading_hand()
	g.sfx("slide")
	g.save("walk")
func command(e:InputEvent):
	if final_playing:return
	if preface:
		if e.is_action_pressed("retry") or e.is_action_pressed("lens"):close()
		elif preface_time>.32 and (e.is_action_pressed("action") or e.is_action_pressed("jump") or e.is_action_pressed("extra")):
			_finish_preface()
		return
	if e is InputEventMouse:
		pointer=g.hud.local_pt(e.position)
		cursor=clickable(pointer)
	if e.is_action_pressed("lens") or (e.is_action_pressed("retry") and not exhausted) or (e.is_action_pressed("action") and cursor==3):
		if shot>=.0:_settle()
		if active:close()
		return
	if rebuttal_active:
		if rebuttal_t>.28 and (e.is_action_pressed("action") or e.is_action_pressed("jump") or e.is_action_pressed("extra")):
			_finish_rebuttal()
		return
	if exhausted:
		if e.is_action_pressed("retry") or e.is_action_pressed("jump") or e.is_action_pressed("extra") or (e.is_action_pressed("action") and cursor==4):restart()
		return
	if shot>=.0:return
	if e is InputEventKey and e.pressed and not e.echo:
		cursor=-1
		var j:=int(e.keycode)-KEY_1
		if j in [0,1,2] and not _remapped(e):
			select_bullet(j)
			return
		if e.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and not _remapped(e):
			if e.keycode in [KEY_UP,KEY_LEFT]:_step_cursor(-1)
			else:_step_cursor(1)
			return
	if e.is_action_pressed("forward"):_step_cursor(-1)
	if e.is_action_pressed("back"):_step_cursor(1)
	if e.is_action_pressed("left"):_step_cursor(-1)
	if e.is_action_pressed("right"):_step_cursor(1)
	if e.is_action_pressed("alt_action"):select_bullet(clue_pos+1)
	if e.is_action_pressed("extra"):ask()
	if e.is_action_pressed("jump"):fire()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:select_bullet(clue_pos-1 if clue_pos>=0 else 2)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:select_bullet(clue_pos+1)
	if e is InputEventMouseMotion:
		if carry>=0 and pointer.distance_to(pick_at)>12.:moved=true
		return
	if e.is_action_pressed("action"):
		match cursor:
			0:ask()
			1:select_bullet(clue_pos+1)
			2:fire()
			10,11,12:
				select_bullet(cursor-10)
				carry=clue_pos
				pick_at=pointer
				moved=false
			20,21,22,23:select_line(cursor-20)
	elif e.is_action_released("action") and carry>=0:
		if moved and cursor in [20,21,22,23]:
			select_line(cursor-20)
			fire()
		carry=-1
		moved=false
func fire():
	if shot>=.0 or exhausted or rebuttal_active:return
	moved=false
	carry=-1
	if selected<0:
		clue_pos=0
		selected=SHELF[0]
	var idx:=clampi(claims[0],0,_stmt_count()-1)
	claims[0]=idx
	pending_broadcast=""
	pending_delay=-1.
	_end_broadcast(false)
	wrong=.0
	wrong_msg=""
	shot=.0
	hint=.0
	turns+=1
	shot_row=0
	shot_idx=idx
	flick=card(clue_pos).get_center()
	var st:=mini(stage,2)
	var valid_stmts:Array=VALID_STMTS[st]
	var right_item:bool=(selected==STAGE_ANS[st])
	var right_stmt:bool=(idx in valid_stmts)
	success=right_item and right_stmt
	if not success:
		if st==1 and not extra_unlocked:
			wrong_msg=word("3.court.err_need_press")
		elif right_item and not right_stmt:
			wrong_msg=word("3.court.err_wrong_line")
		elif right_stmt and not right_item:
			wrong_msg=word("3.court.err_wrong_item")
		else:
			wrong_msg=word("3.court.err_both")
		if wrong_msg=="":wrong_msg=word("3.wrong_evidence")
	g.sfx("snap")
func _settle():
	shot=-1.
	if success:
		if stage>=2:
			stage=3
			solved=true
			g.host.mark("umiri:proof")
			close()
			return
		# Show authentic Ace Attorney logical rebuttal before shifting to next testimony!
		rebuttal_active=true
		rebuttal_t=.0
		press_sys=""
		press_hint=""
		wrong=.0
		wrong_msg=""
		g.sfx("paper")
	else:
		trust=maxi(0,trust-1)
		wrong=4.5
		_broadcast("3.wrong_evidence")
		exhausted=trust==0
		if not exhausted and clue_pos<0:
			clue_pos=0
			selected=SHELF[0]
		success=false
	g.save("walk")
func tick(dt:float):
	if final_playing:return
	_speak_step(dt)
	if preface:
		preface_time+=dt
		if preface_time>=preface_end:_finish_preface()
		return
	if rebuttal_active:
		trial_time+=dt
		rebuttal_t+=dt
		tremor=maxf(.0,tremor-dt*1.843)
		flash=maxf(.0,flash-dt*1.713)
		if rebuttal_t>=5.8:_finish_rebuttal()
		return
	if pending_delay>=.0 and shot<.0:
		pending_delay-=dt
		if pending_delay<=.0 and not pending_broadcast.is_empty():
			var next_id:=pending_broadcast
			pending_broadcast=""
			pending_delay=-1.
			_broadcast(next_id)
	trial_time+=dt
	focus_t=maxf(.0,focus_t-dt*.512)
	tremor=maxf(.0,tremor-dt*1.843)
	flash=maxf(.0,flash-dt*1.713)
	fold=maxf(.0,fold-dt)
	wrong=maxf(.0,wrong-dt)
	hint=maxf(.0,hint-dt)
	transition=maxf(.0,transition-dt)
	if shot<.0:return
	var old:=shot
	shot+=dt
	if old<.286 and shot>=.286:
		tremor=.731 if success else .992
		flash=.9 if success else .0
		g.sfx("boom" if success else "lock")
		if success and FileAccess.file_exists("res://voice/3.objection.ogg"):_broadcast("3.objection")
		if success and stage==2:_final_cut()
	if success and old<1.142 and shot>=1.142:
		flash=1.
		tremor=.9
		g.sfx("glass")
		if FileAccess.file_exists("res://voice/3.contradiction.ogg"):_broadcast("3.contradiction")
	if shot>(2.38 if success else .743):_settle()


func _foiled(u,i:int,r:Rect2,strong:bool):
	var text:=_stmt_text(i)
	var st:=mini(stage,2)
	var kw:String=KEYWORDS[st][clampi(i,0,3)]
	var pos:=text.find(kw)
	var a:=text.substr(0,pos) if pos>=0 else text
	var b:=kw if pos>=0 else ""
	var c:=text.substr(pos+kw.length()) if pos>=0 else ""
	var font:Font=u.font
	var base_fs:=24 if strong else 22
	var max_w:=r.size.x-152.
	var raw_w:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,base_fs).x
	var fs:=maxi(15,mini(base_fs,floori(base_fs*max_w/maxf(1.,raw_w))))
	var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs).x
	var start_x:=maxf(r.position.x+86.,r.get_center().x-width*.5)
	var p:=Vector2(start_x,r.get_center().y+fs*.34)
	for j in 3:
		var v:String=[a,b,c][j]
		if v.is_empty():continue
		var n:=font.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs).x
		if j==1:
			var foil:=Color("ffcc59").lerp(Color("fff7b0"),.61 if strong else .18)
			u.draw_line(p+Vector2(0.,4.),p+Vector2(n,4.),Color(foil,.88),2.,true)
			u.draw_string_outline(font,p,v,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs,4,Color("4d1d18") if strong else INK)
			u.draw_string(font,p,v,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs,foil)
		else:
			u.draw_string_outline(font,p,v,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs,4,Color("391512c7"))
			u.draw_string(font,p,v,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs,PAPER)
		p.x+=n
func _crosshair(u,c:Vector2,a:float):
	var r:=18.+3.5*sin(a*8.)
	for i in 4:
		var angle:=i*PI*.5
		var k:=Vector2.from_angle(angle)
		u.draw_line(c+k*(r-4.),c+k*(r+5.),GOLD,2.6,true)
		u.draw_arc(c,r,angle+.11,angle+PI*.5-.11,12,PAPER,2.1,true)
		u.draw_arc(c,r+4.,angle+.17,angle+.41,6,SCARLET,1.8,true)
	_star(u,c,4.2,GOLD)
func _burst(u,origin:Vector2,t:float):
	if t<0. or t>.402 or g.reduced:return
	var line:=_stmt_text(clampi(shot_idx,0,3))
	var z:=clampf(t/.402,.0,1.)
	for j in line.length():
		var a:float=float(j)*2.39996+.46
		var k:=fposmod(.7221*j,1.)
		var v:=Vector2.from_angle(a)
		var p:=origin+Vector2((j-line.length()*.5)*21.,0.)*(1.-z)+v*(37.+517.*z)*(.6+k)+Vector2(0.,z*z*112.)
		u.draw_set_transform(u.origin+p*u.unit,z*(a-11.),Vector2.ONE*u.unit)
		var tone:=Color(GOLD if j%3==1 else PAPER,1.-smoothstep(.591,.996,z))
		var tx:=Vector2(-15.,10.)
		u.draw_string_outline(u.font,tx,line.substr(j,1),HORIZONTAL_ALIGNMENT_LEFT,-1.,31,8,Color(INK,tone.a))
		u.draw_string(u.font,tx,line.substr(j,1),HORIZONTAL_ALIGNMENT_LEFT,-1.,31,tone)
	u.draw_set_transform(u.origin,0.,Vector2.ONE*u.unit)

func _testimony_list(u):
	var glow:=.46+.48*cos(trial_time*14.)
	var count:=_stmt_count()
	for i in count:
		var r:=line_rect(i)
		var hover:=cursor==20+i
		var current:bool=claims[0]==i
		var is_extra:bool=(i==3)
		var was_pressed:bool=bool(pressed_mask&(1<<i))
		if hover:r.position.x-=7.
		if is_extra and transition>.0 and not g.reduced:
			r.position.x+=96.*(1.-smoothstep(.0,.32,.852-transition))
		var tint:=Color.WHITE if current or hover else Color(.92,.88,.86)
		if is_extra and current:tint=Color(1.22,1.12,.96)
		if hover:tint=Color(1.43,1.37,1.181)
		FOILS.banner(u,"testimony_active" if current else "testimony_idle",r,tint)
		var tag:String="★04" if is_extra else ("%02d"%(i+1))
		_caption(u,Vector2(r.position.x+48.,r.get_center().y),tag,18,Color("ffdf80") if is_extra else GOLD,56.)
		_foiled(u,i,r,current)
		var mark:=Vector2(r.end.x-42.,r.get_center().y)
		if current and selected!=-1:
			_crosshair(u,mark,trial_time)
		elif hover:
			_star(u,mark,7.+glow*1.7,GOLD)
		elif was_pressed:
			_caption(u,mark,"✓",18,Color("8ef5b4"),26.)

func _dialogue_panel(u):
	var box:=Rect2(376.,386.,868.,124.)
	u.draw_rect(Rect2(box.position+Vector2(3.,6.),box.size),Color("09050dd6"),true)
	u.draw_rect(box,Color("160e1feb"),true)
	var border_col:=GOLD if rebuttal_active or press_is_new else (SCARLET if wrong>.0 else Color("c99848c4"))
	u.draw_rect(box,border_col,false,2.5,true)
	if rebuttal_active:
		var st:=mini(stage,2)
		var ra:=word("3.court.reb%d_a"%st)
		var rb:=word("3.court.reb%d_b"%st)
		_caption(u,Vector2(box.get_center().x,box.position.y+30.),ra,21,Color("ffe79e"),box.size.x-44.)
		_caption(u,Vector2(box.get_center().x,box.position.y+68.),rb,20,PAPER,box.size.x-44.)
		_caption(u,Vector2(box.get_center().x,box.position.y+102.),word("3.court.next_prompt"),18,GOLD,420.)
		return
	if wrong>.0:
		var msg:=wrong_msg if wrong_msg!="" else word("3.wrong_evidence")
		_caption(u,Vector2(box.get_center().x,box.position.y+42.),"！质证未成立",20,Color("ff8b8b"),240.)
		_caption(u,Vector2(box.get_center().x,box.position.y+82.),msg,22,PAPER,box.size.x-44.)
		return
	if press_sys!="":
		_caption(u,Vector2(box.get_center().x,box.position.y+38.),press_sys,21,PAPER,box.size.x-44.)
		if press_hint!="":
			_caption(u,Vector2(box.get_center().x,box.position.y+84.),press_hint,21,Color("ffe28a"),box.size.x-44.)
		return
	var idle:=word("3.court.idle")
	var sub_tip:="提示：本轮三条证言暂未露出直接破绽，先按【E 追问】逼出新证言！" if (stage==1 and not extra_unlocked) else "提示：先看清哪条证言撒了谎，或按【E 追问】获取海铃提示（不扣信用）"
	_caption(u,Vector2(box.get_center().x,box.position.y+38.),idle,20,PAPER,box.size.x-40.)
	_caption(u,Vector2(box.get_center().x,box.position.y+82.),sub_tip,20,Color("ffe28a"),box.size.x-40.)

func _file(u,j:int):
	var r:=card(j)
	var i:int=SHELF[j]
	var held:=clue_pos==j
	var hover:=cursor==10+j
	var pop:=0. if not held or g.reduced else 10.*sin(fold/.393*PI)
	r.position.y-=pop+(.0 if not hover else 4.)
	var paper:=FOILS.ink("ui_ch3_evidence_card")
	var tint:=Color(1.563,1.272,.996) if held else Color.WHITE if hover or selected<0 else Color("d1c5bd")
	u.draw_texture_rect(paper,Rect2(r.position+Vector2(2.,8.),r.size),false,Color("130c12d6"))
	u.draw_texture_rect(paper,r,false,tint)
	var size:=78. if held else 70.
	var print_pos:=r.position+Vector2(124.,48.)
	u.draw_texture_rect(ART.picture(i),Rect2(print_pos-Vector2.ONE*size*.5,Vector2.ONE*size),false)
	var line:=word(HINTS[i])
	var mid:=ceili(line.length()*.5)
	for k in 2:
		var fragment:=line.substr(0,mid) if k==0 else line.substr(mid)
		u.txt(fragment,r.position.x+16.,r.position.y+98.+20.*k,184.,19,PAPER if not held else Color("ffe084"))
	_caption(u,r.position+Vector2(226.,108.),str(j+1),22,GOLD,32.)
	if held:
		for d in [-1.,1.]:
			var p:=r.position+Vector2(124.+d*67.,46.)
			u.draw_line(p,p+Vector2(22.*d,0.),GOLD,1.4,true)
			_star(u,p,5.5,GOLD)
		_star(u,r.position+Vector2(12.,12.),5.8,GOLD)
		_star(u,r.end-Vector2(12.,12.),5.8,GOLD)

func _cta(u,i:int,label:String,hot:bool):
	var r:=button(i)
	var hover:=cursor==i
	var pulse:=.49+.49*cos(trial_time*9.)
	if hover:r.position.y-=4.
	if hot and hint>.0:r.position.x+=4.*pulse
	var tint:=Color(1.5+.29*pulse,1.26+.182*pulse,1.127) if hot or hover else Color.WHITE
	FOILS.banner(u,"button_plaque",r,tint)
	var center:=r.get_center()
	_caption(u,center,label,24 if i!=3 else 20,Color("ffe197") if hot or hover else PAPER,r.size.x*.637)
	if hot or hover:
		for d in [-1.,1.]:
			_star(u,center+Vector2(d*(r.size.x*.5-r.size.y*.255),.0),6.45+pulse*2.11,GOLD)

func _font():
	if not brush:
		brush=SystemFont.new()
		brush.font_names=PackedStringArray(["STXingkai","STKaiti","KaiTi","DFKai-SB","SimHei"])
		brush.font_weight=900
		brush.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
func _impact(u):
	var p:=flick.lerp(target().get_center(),smoothstep(.0,.286,shot))
	if shot<=.34:
		p.y-=83.*sin(PI*clampf(shot/.286,.0,1.))
		u.draw_line(flick,p,GOLD,21.412,true)
		u.draw_line(flick,p,PAPER,8.134,true)
		u.draw_texture_rect(ART.picture(selected),Rect2(p-Vector2.ONE*96.,Vector2.ONE*192.),false)
		return
	if not success:
		var zone:=target().get_center()
		for h in [-1.,1.]:
			var v:=Vector2(93.,91.*h)
			u.draw_line(zone-v,zone+v,INK,42.,true)
			u.draw_line(zone-v,zone+v,SCARLET,29.,true)
			u.draw_line(zone-v*1.19,zone+v*1.17,PAPER,5.,true)
		return
	var t:=shot-.286
	var second:=shot>=1.142
	var q:=t if not second else shot-1.142
	var c:=GOLD if second else PAPER
	var shift:=.0 if g.reduced else 1.-smoothstep(.0,.136,q)
	var face:=FOILS.ink("cutin_trial_umiri" if second else "cutin_trial_nyamu")
	var off:=shift*1780.*(1. if second else -1.)
	var a:=1.-smoothstep(1.391,1.596,t)
	var full:Vector2=u.size/u.unit
	u.draw_rect(Rect2(-u.origin/u.unit,full),Color(INK,.927*a))
	var zoom:=1. if g.reduced else 1.002+.013*q
	var cover:=maxf(1.,full.x/1600.)
	var dims:=Vector2(1600.,900.)*zoom*cover
	off*=cover
	var left:=Vector2(800.+off,450.)-dims*.5
	if cover>1.:
		left.y=450.*(1.-zoom)-(.024 if second else .041)*(dims.y-900.*zoom)
	var bevel:=shift*.25
	var begin:=bevel if second else .0
	var finish:=1. if second else 1.-bevel
	var uv:=PackedVector2Array([Vector2(begin,.0),Vector2(1.,.0),Vector2(finish,1.),Vector2(.0,1.)])
	var pts:=PackedVector2Array()
	for corner in uv:pts.append(left+corner*dims)
	if face:u.draw_polygon(pts,PackedColorArray([Color(Color.WHITE,a)]),uv,face)
	if shift>.001:
		var idx:=0 if second else 1
		u.draw_line(pts[idx],pts[3-idx],Color(INK,a),23.,true)
		u.draw_line(pts[idx],pts[3-idx],Color(GOLD,a),9.,true)
	var glow:=left+dims*(Vector2(.836,.284) if second else Vector2(.033,.109))
	if not g.reduced:
		for j in 37:
			var ray:=Vector2.from_angle(2.39996*j+q*.251)
			var k:=fposmod(j*.738+q*1.47,1.)
			var p0:=glow+ray*(272.+k*408.)
			if second and p0.x<903. or not second and p0.x>734.:continue
			if second and Rect2(.452,.248,.367,.471).has_point((p0-left)/dims):continue
			if not second and p0.y<430. and p0.x<616.:continue
			u.draw_line(p0,p0+ray*(37.+118.*k),Color(c,.47*a),1.027+2.21*k,true)
		if second:
			for j in range(44):
				var v:=Vector2.from_angle(2.39996*j)
				var k:=fposmod(.731*j,1.)
				var center:=glow+v*(107.+q*(392.+k*553.))+Vector2(0.,q*q*222.)
				if center.x<820. or Rect2(.452,.248,.367,.471).has_point((center-left)/dims):continue
				var size:float=3.+k*10.
				var poly:=PackedVector2Array([center-v*size,center+v*size*1.37,center+v.orthogonal()*size*.645])
				u.draw_colored_polygon(poly,Color(Color("bdffff") if j%2==0 else GOLD,a*.719))
				_star(u,center,size*.419,Color(c,a))
			_star(u,glow,15.+8.*sin(q*17.),Color(PAPER,a*.993))
	var hero:=Vector2((1235. if second else 355.)+off*.36,738.)
	var accent:=q
	if second and cover>1.:
		hero+=Vector2(.352*full.x-435.,29.)*smoothstep(1.,1.28,cover)
		if not g.reduced:
			a*=smoothstep(.136,.166,q)
			accent-=.034
	var weight:=1. if g.reduced else .93+.118*sin(clampf(accent/.29,.0,1.)*PI)
	u.draw_set_transform(u.origin+hero*u.unit,-.114 if not second else .087,Vector2.ONE*u.unit*weight)
	_font()
	var line:=word("3.contradiction" if second else "3.objection")
	var length:=186
	var s:=brush.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,length)
	var at:=Vector2(-s.x*.5+37.,.31*length)
	u.draw_string_outline(brush,at+Vector2(9.,11.),line,HORIZONTAL_ALIGNMENT_LEFT,-1,length,24,Color(INK,a))
	u.draw_string_outline(brush,at+Vector2(3.,5.),line,HORIZONTAL_ALIGNMENT_LEFT,-1,length,16,Color(SCARLET,a))
	u.draw_string_outline(brush,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,length,7,Color(INK,a))
	u.draw_string(brush,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,length,Color(c,a))
	u.draw_set_transform(u.origin,0.,Vector2.ONE*u.unit)

func _shadows(u):
	if not velvet:
		var ramp:=Gradient.new()
		ramp.colors=PackedColorArray([Color("240512c2"),Color("30081ada"),Color("3510218e"),Color("390a1300")])
		ramp.offsets=PackedFloat32Array([.0,.674,.814,1.])
		velvet=GradientTexture2D.new()
		velvet.gradient=ramp
		velvet.width=256
		velvet.height=80
		velvet.fill=GradientTexture2D.FILL_SQUARE
		velvet.fill_from=Vector2(.5,.5)
		velvet.fill_to=Vector2(1.,.5)
	u.draw_texture_rect(velvet,Rect2(351.,28.,912.,88.),false)
	u.draw_texture_rect(velvet,Rect2(2.,24.,284.,96.),false)
	for j in 3:
		var center:=Vector2(70.+66.*j,72.)
		for i in 9:
			u.draw_circle(center,38.-i,Color("1c091121"),true,-1.,true)

func _short_circuit(u):
	if g.reduced or shot<1.792:return
	for horn in bench.twin:
		var p:Vector2=u.local_pt(g.cam.unproject_position(horn.global_position))
		for j in 27:
			var life:=fposmod((shot-1.792)*(2.59+j*.044)+j*.353,1.)
			var ray:=Vector2.from_angle(j*2.39996+1.37)*Vector2(1.33,.87)
			var offset:=Vector2(.0,life*life*201.)
			var lead:=p+offset+ray*life*(249.+(j%4)*55.)
			var tail:=lead-(ray+Vector2.DOWN*life*.64)*(12.+44.*(1.-life))
			var a:=(1.-smoothstep(.261,.93,life))*(1.-smoothstep(2.172,2.267,shot))
			u.draw_line(tail,lead,Color(SCARLET,a*.81),6.2,true)
			u.draw_line(tail,lead,Color(GOLD,a),2.89,true)
			if j%4==0 and a>.121:_star(u,lead,6.*(1.-life),Color(PAPER,a))

func draw(u):
	if DisplayServer.get_name()=="headless":return
	var shake:float=0. if g.reduced else tremor*11.8
	u.draw_set_transform(u.origin+Vector2(cos(trial_time*77.),sin(trial_time*95.))*shake*u.unit,0.,Vector2.ONE*u.unit)
	if preface:
		var band:=Rect2(189.,714.,1222.,118.)
		FOILS.banner(u,"testimony_idle",band,Color(1.,1.,1.,.96))
		_caption(u,band.get_center(),word(PROLOGUE).trim_suffix("。"),29,PAPER,1118.)
		u.draw_set_transform(u.origin,0.,Vector2.ONE*u.unit)
		return
	u.draw_rect(Rect2(-617.,-516.,2844.,1928.),Color("0e0a1d04"))
	for j in range(78):
		var a:=float(j)*2.39996
		var ray:=Vector2.from_angle(a)*Vector2(1.779,1.)
		var v:=ray.orthogonal().normalized()
		var p:=Vector2(800.,430.)
		var dyn:=.0 if g.reduced else trial_time*.436
		var t:=fposmod(j*.317+dyn,1.)
		var r:=471.-t*121.-shake*3.
		if ray.x<.0 and p.y+ray.y*r>116. and p.y+ray.y*r<696.:continue
		var w:=.6+3.*t
		u.draw_colored_polygon([p+ray*r,p+ray*673.+v*w,p+ray*681.-v*w],Color(PAPER,.29+.28*t))
	if success and shot>=1.664:
		_short_circuit(u)
		if shot<1.882:_impact(u)
		u.draw_set_transform(u.origin,0.,Vector2.ONE*u.unit)
		return
	_shadows(u)
	var title:=word("3.court.title."+str(mini(stage,2)))
	if title=="":title="%02d / 03"%(stage+1)
	_caption(u,Vector2(810.,52.),title,23,Color("ffe28a"),560.)
	for i in 3:
		var cx:=Vector2(764.+46.*i,90.)
		if i!=0:u.draw_line(cx-Vector2(37.,0.),cx-Vector2(9.,0.),Color("ffdf87"),1.25,true)
		_star(u,cx,10.5 if i==stage else 7.2,INK)
		_star(u,cx,8.0 if i==stage else 5.2,GOLD if i<stage else PAPER if i==stage else SCARLET)
	var badge:=word("3.trust")
	if badge!="":_caption(u,Vector2(258.,71.),badge,22,GOLD,96.)
	for i in 3:
		var center:=Vector2(70.+66.*i,72.)
		var seal:=FOILS.ink("ui_ch3_seal_lit" if i<trust else "ui_ch3_seal_dim")
		var radius:=31.81 if i<trust else 28.
		u.draw_texture_rect(seal,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.),false)
	var leave:String=g.key("lens") if exhausted else g.key("retry")+" / "+g.key("lens")
	_cta(u,3,leave+"   "+g.T.t("3.back"),false)
	if exhausted:
		FOILS.banner(u,"testimony_active",Rect2(345.,346.,921.,106.))
		_caption(u,Vector2(805.,399.),word("3.wrong_evidence"),30,PAPER,803.)
		var again:=word("3.retry")
		_cta(u,4,g.key("retry")+"   "+(again if again!="" else word("3.trial_start")),true)
		return
	_testimony_list(u)
	_dialogue_panel(u)
	for i in 3:_file(u,i)
	# Always display the selected evidence's Court Record detail bar (like Ace Attorney!)
	if selected>=0:
		var detail:=word("3.slip_detail"+str(selected+1))
		if detail!="":
			var dbox:=Rect2(376.,690.,868.,56.)
			u.draw_rect(dbox,Color("140c1cd4"),true)
			u.draw_rect(dbox,Color("c89c5298"),false,1.6,true)
			_caption(u,dbox.get_center(),detail,20,Color("fff1cc"),dbox.size.x-36.)

	var press_hot:bool=(not extra_unlocked) and (stage==1 or not bool(pressed_mask&(1<<clampi(claims[0],0,3))))
	var present_hot:bool=(not rebuttal_active) and selected>=0 and claims[0]>=0 and (stage!=1 or extra_unlocked)
	_cta(u,0,g.key("extra")+"    "+word("key.3.press"),press_hot)
	_cta(u,1,g.key("alt_action")+"     "+word("key.3.switch_clue"),selected<0)
	_cta(u,2,g.key("jump")+"    "+word("key.3.present"),present_hot)
	if carry>=0 and moved:
		u.draw_line(card(carry).get_center(),pointer,Color(GOLD,.86),4.11,true)
		u.draw_texture_rect(ART.picture(selected),Rect2(pointer-Vector2.ONE*64.,Vector2.ONE*128.),false)
	if shot>=.0:
		_impact(u)
		if success and shot<.517:_burst(u,target().get_center(),shot-.286)
	u.draw_set_transform(u.origin,0.,Vector2.ONE*u.unit)
