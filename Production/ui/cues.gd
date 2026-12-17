extends Control
const PRINT=preload("res://ui/cinema_type.gd")
const DESIGN=preload("res://ui/engraving.gd")
const COPYBOOK=preload("res://wording.gd")
var game
var recit:=preload('res://ui/recit.gd').new()
var objective=preload("res://ui/objective.gd").new()
var trophy=preload("res://ui/trophy.gd").new()
const TRACK=preload("res://ui/line_track.gd")
var track:=TRACK.new()
var gal:=preload("res://episodes/rail/gal_stage.gd").new()
var performance:=preload("res://actors/dialogue.gd").new()
var shade:=GradientTexture2D.new()
var queued:=[]
var current:=[]
var remaining:=0.
var anchor_side:=0
var stamp:=[]
var hold:=0.
var notice:=""
var display:=0.
var opening:=0.
var brief_open:=false
var brief_alpha:=0.
var brief_age:=0.
var chapter_name:=""
var last_chapter:=0
var font:=SystemFont.new()
var small:=SystemFont.new()
var label:=SystemFont.new()

var COLORS={
	COPYBOOK.text("ub6aee22c47"):"e2bcff",COPYBOOK.text("u229920a6b6"):"c2e9b5",COPYBOOK.text("u95ae2224c6"):"c2e9b5",COPYBOOK.text("u4278603e40"):"abcfff",COPYBOOK.text("ue0dca9e180"):"ffb0c7",
	COPYBOOK.text("ufd799e535f"):"c1bbec",COPYBOOK.text("u9f52fb1147"):"90dfde",COPYBOOK.text("u012bcb3e87"):"d9e7ff",COPYBOOK.text("u7edd915fdb"):"ffdb90",COPYBOOK.text("u28656d4702"):"dad2ec",COPYBOOK.text("u0c2c09b8a6"):"f5c393"
}

func _ticket()->bool:
	return game.chapter==3 and is_instance_valid(game.live) and game.live.has_method("in_panel") and game.live.in_panel()

func _cutin()->bool:
	if game.chapter!=3 or not is_instance_valid(game.live):return false
	var live=game.live
	return live.phase=="fight" and live.fx and (live.fx.age<live.fx.cut_time or live.fx.act.closeup)

func can_show_stamp():
	if _ticket():return false
	if objective.attention>.05 and objective.fly>.02:return false
	if not is_instance_valid(game.live):return false
	if game.live.has_method("defer_awards") and game.live.defer_awards():return false
	if not current.is_empty() or not queued.is_empty():return false
	return true

func setup(h):
	game=h
	shade.width=4
	shade.height=256
	shade.fill_from=Vector2(.5,.0)
	shade.fill_to=Vector2(.5,1.)
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.15,.38,.61,.81,1.])
	ramp.colors=PackedColorArray([Color("05081100"),Color("05081110"),Color("05081164"),Color("050811c8"),Color("050811ef"),Color("050811ff")])
	shade.gradient=ramp
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","SimHei"])
	small.font_names=PackedStringArray(["Consolas","DejaVu Sans Mono"])
	label.font_names=PackedStringArray(["STZhongsong","SimSun","Noto Serif CJK SC"])
	label.font_weight=650
	gal.install(self)
	add_child(objective)
	objective.bind(game,font,small)
	add_child(trophy)
	trophy.setup(self)

func toggle_objective():objective.toggle()

func can_answer_shutter()->bool:
	return is_visible_in_tree() and remaining<=0. and current.is_empty() and queued.is_empty() and not _cutin() and not _court()

static func _aside(row:Array,prefix:String)->bool:
	return row.size()>=5 and str(row[4]).begins_with(prefix)

func end_aside(prefix:String):
	if prefix.is_empty():return
	if _aside(current,prefix):_release()
	for i in range(queued.size()-1,-1,-1):
		if _aside(queued[i],prefix):queued.remove_at(i)

const PLAN=preload("res://ui/speech_plan.gd")
var last_request:Dictionary={}
var scene_clock:=0.

func speaking(id:String)->bool:
	if current.size()>=5 and current[4]==id:return true
	for line in queued:
		if line[4]==id:return true
	return false

func _release():
	performance.dismiss(true)
	if game.chapter!=3:gal.depart()
	track.reset()
	current=[]
	remaining=.0
	queue_redraw()

func cancel_voice(id:String):
	if id=="" and game and game.chapter==3:gal.depart()
	if not current.is_empty() and (id=="" or current[4]==id):_release()
	for i in range(queued.size()-1,-1,-1):
		if id=="" or queued[i][4]==id:queued.remove_at(i)

func tell(person:String,s:String,t:float,voice_cues:Array=[],id:="",once:=false)->bool:
	if t<=0 or s.strip_edges()=="":return false
	var rank:=PLAN.priority(id)
	once=once or PLAN.once(id)
	if once and game and game.journal and game.journal.heard(id):return true
	if not current.is_empty() and current[1]==s:return false
	for row in queued:
		if row[1]==s:return false
	if id!="" and scene_clock<float(last_request.get(id,-999.)):return false
	# Never queue a proximity bark behind another line. Callers can retry
	# while the subject is still in view, not after the player has left.
	if rank==PLAN.ASIDE and (current or queued or _court() or _cutin()):return false
	if not current.is_empty() and (rank>current[5] or PLAN.replaces(id,current[4])):_release()
	for i in range(queued.size()-1,-1,-1):
		var prev:Array=queued[i]
		if rank>prev[5] or PLAN.replaces(id,prev[4]):queued.remove_at(i)
	if queued.size()>=4:return false
	var stamps:=voice_cues.duplicate(true) if TRACK.valid(s,voice_cues) else []
	var span:=PLAN.duration(s,t) if stamps.is_empty() else float(stamps[-1].end)+.35
	queued.append([person,s,span,stamps,id,rank,once])
	if id!="":last_request[id]=scene_clock+(6.5 if rank==PLAN.ASIDE else 1.25)
	return true

# A non-lexical take shares dialogue priority, pause, bus and decoder timing.
# Silence is a valid caption; a missing clip must never block the scene.
func exclamation(id:String)->bool:
	if id not in ["monitor_fall_scream","ch5_asuka_pain_rewind"]:return false
	if speaking(id) or not FileAccess.file_exists("res://voice/"+id+".ogg"):return false
	if not game.line(id).is_empty():return game.voice(id)
	queued.append(["","",.35,[],id,PLAN.STORY,false])
	return true

func clear_scene():
	shutter_age=-1.
	stamp_age=-1.
	last_saved=-10.
	scene_clock=.0
	last_request.clear()
	gal.depart()
	performance.dismiss(true)
	objective.reset()
	track.reset()
	current=[]
	queued.clear()
	remaining=0.
	opening=0.
	brief_open=false
	brief_alpha=0.
	brief_age=0.
	display=0.
	queue_redraw()
func open_take(ch:int):
	chapter_name=game.NAMES[ch]
	last_chapter=ch
	brief_open=false
	brief_alpha=0.
	brief_age=0.
	opening=PRINT.OPEN_DUR if ch>=1 and ch<=8 and game.journal.section<=1 else 0.
var shutter_age:=-1.
func shutter():
	shutter_age=.0
	queue_redraw()

var stamp_age:=-1.
var last_saved:=-10.
func saved():
	if scene_clock-last_saved<1.6:return
	last_saved=scene_clock
	stamp_age=.0
	queue_redraw()

func _save_mark():
	if stamp_age<0. or _ticket() or _cutin():return
	var k:=clampf(stamp_age/1.24,.0,1.)
	var opacity:=smoothstep(.0,.13,k)*(1.-smoothstep(.60,1.,k))
	var u:=clampf(size.y/990.,.77,2.)
	var at:=size-Vector2(65,49)*u
	var color:=Color(1.,.96,.811,.92*opacity)
	var shade:=Color(.033,.023,.039,.67*opacity)
	draw_set_transform(at,0.,Vector2.ONE*u)
	for off in [Vector2(0,1.3),Vector2.ZERO]:
		var ink:=shade if off.y>0. else color
		var radius:=2.55 if off.y>0. else 1.45
		draw_arc(off,10.,.0,TAU,32,ink,radius,true)
		for j in 4:
			var angle:=PI*.5*j+(.0 if game.controls.prefs.reduced else smoothstep(.0,.60,k)*PI*.5)
			draw_circle(off+Vector2.from_angle(angle)*5.2,1.90,ink,true,-1.,true)
		draw_polyline(PackedVector2Array([off+Vector2(8,8),off+Vector2(12,12),off+Vector2(20,3)]),ink,radius+1.,true)
	draw_set_transform(Vector2.ZERO)

func alert(t:String):
	notice=t
	display=2.8
func _court()->bool:
	return game.chapter==3 and is_instance_valid(game.live) and game.live.has_method("in_panel") and game.live.hearing.active

func skip_current():
	if current.is_empty() and queued.is_empty():return
	if not current.is_empty():
		_release()
	if not queued.is_empty():
		remaining=0.

func _input(event:InputEvent):
	if not game or game.changing or (game.menu and game.menu.visible):return
	if _court() or _cutin() or _ticket():return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_H and game.chapter>=1 and game.chapter<=8:
		if opening>0.:
			opening=0.
			brief_open=false
			brief_alpha=0.
		else:
			brief_open=not brief_open
			if brief_open:
				brief_age=0.
				last_chapter=game.chapter
				chapter_name=game.NAMES[game.chapter]
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if current.is_empty() and queued.is_empty():return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_RIGHT]:
			skip_current()
			get_viewport().set_input_as_handled()

func _process(dt):
	var fading:=performance.fade_step(dt)
	if game.changing:return
	if _court():
		if current or queued or gal.active or opening>0.:
			performance.dismiss(true)
			gal.depart()
			current=[]
			queued.clear()
			remaining=.0
			opening=.0
			queue_redraw()
		return
	if game.menu and game.menu.visible:
		gal.depart()
		performance.suspend(true)
		trophy.modulate.a=0.
		if display>0:
			display=maxf(0,display-dt)
			queue_redraw()
		return
	scene_clock+=dt
	if shutter_age>=0.:
		shutter_age+=dt
		if shutter_age>.143:shutter_age=-1.
		queue_redraw()
	if stamp_age>=0.:
		stamp_age+=dt
		if stamp_age>1.24:stamp_age=-1.
		queue_redraw()
	if not trophy.active and can_show_stamp() and not game.journal._pending.is_empty():
		var id:String=game.journal._pending.front()
		stamp=game.journal.pop_toast()
		if stamp.size()>0:trophy.launch(id,stamp)
	if trophy.active:trophy.advance(dt,can_show_stamp())
	hold=trophy.show_for
	if _cutin():
		gal.depart()
		performance.suspend(true)
		queue_redraw()
		return
	if not fading and remaining<=0. and not queued.is_empty():
		current=queued.pop_front()
		if current.size()>6 and current[6]:game.journal.note_voice(current[4])
		track.reset()
		performance.start(game,current)
		remaining=current[2]
		anchor_side=game.live.subtitle_side() if is_instance_valid(game.live) and game.live.has_method("subtitle_side") else 0
	if brief_open:
		brief_age+=dt
		if brief_age>18.:brief_open=false
	brief_alpha=move_toward(brief_alpha,1. if brief_open else 0.,dt*6.5)
	if maxf(maxf(hold,display),maxf(maxf(opening,brief_alpha),remaining))<=0. and not gal.active:return
	if not current.is_empty():
		var time:=performance.advance(game,current,float(current[2])-remaining+dt,dt)
		remaining=maxf(.0,float(current[2])-time)
	opening=maxf(0,opening-dt)
	display=maxf(0,display-dt)
	if remaining==0 and not current.is_empty():
		performance.dismiss()
		current=[]
	gal.tick(self,dt)
	queue_redraw()

func letters(f:Font,t:String,p:Vector2,px:int,col:Color,center:=false):
	var start:=p.round()
	if center:start.x-=roundf(f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5)
	draw_string_outline(f,start+Vector2(0.,2.),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,6,Color(.012,.012,.044,col.a*.28))
	draw_string_outline(f,start,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color(.018,.036,.068,col.a*.71))
	draw_string(f,start,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)
func _draw():
	if not game or game.changing:return
	var bottom:=size.y
	if _court():return
	if display>0. and not _ticket():
		letters(font,notice,Vector2(size.x*.5,maxf(74.,size.y*.082)+font.get_ascent(22)*.35),22,Color(Color.WHITE,minf(display*4.,1.)),true)
	if game.menu and game.menu.visible:return
	if shutter_age>=.0 and not game.controls.prefs.reduced:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1.,.961,.873,.155*(1.-smoothstep(.0,.143,shutter_age))))
	if stamp_age>=.0:_save_mark()
	if remaining>0. and current and not current[1].is_empty() and not _cutin() and not (game.chapter==3 and is_instance_valid(game.live) and game.live.phase in ["loadout","list"]):
		var a:=minf(1.,minf(remaining*8.,(float(current[2])-remaining+.03)*9.))
		var face:=PRINT.face(DESIGN.theme(game))
		var fs:=clampi(roundi(25*float(game.controls.prefs.subtitle)),17,43)
		var bench:bool=gal.active and game.chapter==3 and not _ticket()
		if bench:fs=clampi(roundi(33.*minf(size.x/1920.,size.y/1080.)*float(game.controls.prefs.subtitle)),18,62)
		var who:=str(current[0])
		var sig:=who+"：" if not who.is_empty() else ""
		var ink:=Color(COLORS.get(who,"fff2d5"),a)
		var prefix:=face.get_string_size(sig,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		var cg:bool=is_instance_valid(game.live) and game.live.has_method("in_cg") and bool(game.live.in_cg())
		var margin:=maxf(49.,size.x*.046)
		var limit:=minf(minf(1180.,size.x*.777),size.x-2.*margin-28.)-prefix
		if bench:limit=gal.layout(size,fs).x-maxf(138.*size.x/1920.,3.1*fs)
		var glyphs:=38 if bench else 32
		if track.cuts.is_empty() or track.capacity!=glyphs or track.face!=face or track.px!=fs or absf(track.width-limit)>.4:
			track.compose(str(current[1]),float(current[2]),face,fs,limit,current[3] if current.size()>=4 else [],glyphs)
		var elapsed:=maxf(0.,float(current[2])-remaining)
		var line:=track.at(elapsed)
		if not line.is_empty():
			var cue:=track.cuts[track.index]
			var shot_time:=elapsed-float(cue.start)
			if bench:
				gal.paint(self,face,fs,line,shot_time,a)
				letters(font,"Enter / → 快进",Vector2(size.x-158.,size.y-24.),14,Color(1.,1.,1.,.58*a),false)
			else:
				var steady:bool=game.controls.prefs.reduced
				var scroll:=0. if steady else 1.-smoothstep(.0,.124,shot_time)
				# Single baseline at all times, even crossing between two phrases.
				var op:=a*(1.-.44*scroll)
				var longest:=face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
				var pad:=151. if game.chapter in [3,4,6,7,8] else 78.
				# Move with the cabinet glass as the player inserts the coin.
				if game.chapter==1 and _aside(current,"1.cabinet_near") and is_instance_valid(game.live):
					var cabinet=game.live.port.midway
					if cabinet.active:
						pad=roundf(lerpf(pad,size.y*.025,smoothstep(0.,.52,cabinet.entering)))
				if cg:pad=roundf(maxf(43.,size.y*.067))
				var panel:=Rect2(roundf((size.x-longest-prefix)*.5)-19,bottom-pad-(fs+9)-9,longest+prefix+38,fs+27.)
				if not cg and _ticket():
					var field:bool=game.live.phase in ["fight","strike","wind"]
					panel.position.y=maxf(71.,game.live.hud.dialogue_bottom()-panel.size.y if field else size.y*.25-panel.size.y*.5)
				elif not cg and anchor_side>0:
					panel.position.y=158. if opening>0. else 67.
					if anchor_side==1:panel.position.x=maxf(margin-4.,46.)
					if anchor_side==2:panel.position.x=size.x-panel.size.x-maxf(margin-4.,46.)
				if cg or (anchor_side==0 and not _ticket()):
					var feather:=minf(size.y*.37,pad+panel.size.y+maxf(.062*size.y,55.))
					draw_texture_rect(shade,Rect2(0.,bottom-feather,size.x,feather),false,Color(Color.WHITE,a*(.45 if cg else (.32 if game.chapter in [1,2,4,8] else .16))))
				if not cg:recit.enter(self,panel,a,ink,prefix)
				var pos:=panel.position+Vector2(19,fs+9+roundf(scroll*6.))
				if sig:
					var byline:=ink.lerp(Color.WHITE,.19)
					letters(face,sig,pos,fs,Color(byline,op),false)
				pos.x+=prefix
				var tint:=ink.lerp(Color.WHITE,.92)
				letters(face,line,pos,fs,Color(tint,op),false)
				letters(font,"Enter / → 快进",Vector2(panel.end.x-112,panel.end.y+16),13,Color(1.,1.,1.,.58*op),false)
	if opening>0. and last_chapter>=1 and last_chapter<=8 and not _ticket() and not _cutin():
		var compact:bool=is_instance_valid(game.live) and game.live.has_method("in_cg") and bool(game.live.in_cg())
		PRINT.entrance(self,last_chapter,chapter_name,opening,game.controls.prefs.reduced,compact)
		if not compact and last_chapter>=1 and last_chapter<=8:
			var t_open:=PRINT.OPEN_DUR-opening
			var card_op:=(smoothstep(.0,.25,t_open) if game.controls.prefs.reduced else smoothstep(1.05,1.55,t_open))*smoothstep(.0,.55,opening)
			if card_op>.002:
				var pfx:="guide.%d."%last_chapter
				PRINT.briefing(self,last_chapter,chapter_name,game.line(pfx+"kind"),game.line(pfx+"why"),game.line(pfx+"keys"),game.line(pfx+"side"),card_op,maxf(166.,size.y*.195),false)
	elif brief_alpha>.002 and not _ticket() and not _cutin() and game.chapter>=1 and game.chapter<=8:
		var ch_id:=clampi(game.chapter,1,8)
		var top_y:=148. if (anchor_side==1 and remaining>0.) else maxf(66.,size.y*.082)
		var pfx:="guide.%d."%ch_id
		PRINT.briefing(self,ch_id,game.NAMES[ch_id],game.line(pfx+"kind"),game.line(pfx+"why"),game.line(pfx+"keys"),game.line(pfx+"side"),brief_alpha,top_y,true)
