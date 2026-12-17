extends RefCounted

# IDs are the stable hashes of approved control strings, mapped by wording.gd.
const BOOK=preload("res://wording.gd")
const KEYS=preload("res://controls.gd")
const INTRO=["6eb9676001","b332943314","8f04e9b6a0","cbe8758453","52ccecd7a4","bea94d601c"]
var g
var active:=""
var cue_time:=0.
var shortcut:=""
var teach:=preload("res://ui/action_memory.gd").new()
var appear:=0.
var portrait:=preload("res://prologue/shutter_note.gd").new()
var frames:=0

static var _legend:RegEx
static func bind_names(data:String,controls)->String:
	if data.is_empty() or controls==null:return data
	# Match the authored control tokens only once. A rebound key may itself
	# spell an original binding (e.g. swapping F and E or the mouse buttons).
	if not _legend:
		_legend=RegEx.new()
		var choices:PackedStringArray=[]
		for code in [-MOUSE_BUTTON_LEFT,-MOUSE_BUTTON_RIGHT,KEY_SPACE]:
			choices.append(str(KEYS.SHORT[code]))
		_legend.compile("|".join(choices)+"|(?<![A-Za-z0-9_])(?:WASD|Ctrl/C|Ctrl|Shift|Alt|Tab|[WASDFEQR])(?![A-Za-z0-9_])")
	var actions:={"W":"forward","A":"left","S":"back","D":"right","F":"photo","E":"extra","Q":"alt_action","R":"retry","Tab":"objective","Shift":"sprint","Ctrl":"crouch","Ctrl/C":"crouch","Alt":"crouch"}
	actions[KEYS.SHORT[-MOUSE_BUTTON_LEFT]]="action"
	actions[KEYS.SHORT[-MOUSE_BUTTON_RIGHT]]="lens"
	actions[KEYS.SHORT[KEY_SPACE]]="jump"
	var start:=0
	var text:=""
	for found in _legend.search_all(data):
		var token:=found.get_string()
		text+=data.substr(start,found.get_start()-start)
		if token=="WASD":
			var mapped:PackedStringArray=[]
			for action in ["forward","left","back","right"]:mapped.append(controls.label(action))
			text+=token if "".join(mapped)==token else "/".join(mapped)
		else:text+=controls.label(actions[token])
		start=found.get_end()
	return text+data.substr(start)

static func resolve(id:String,host,controls)->String:
	if id.is_empty():return ""
	var key:=id.get_slice("|",0)
	var words:String=""
	if key.begins_with("#"):
		words=bind_names(BOOK.text(INTRO[int(key.substr(1))]),controls)
	elif host:words=host.line(key)
	else:words=BOOK.text(key)
	if words.is_empty():return ""
	if "|" in id:words=controls.label(id.get_slice("|",1))+"   "+words
	return words

func goal_id()->String:
	if g.chapter==2 and g.school_lights and (g.school_lights.caught>=.0 or g.school_lights.duck_cut.live):return ""
	# Shelter is a location, not a control tutorial. The window is a quiet beat.
	if g.chapter==2 and g.school_lights and g.school_lights.blackout and g.school and not g.school.asked:
		var vigil=g.school_lights.vigil
		if is_instance_valid(vigil):
			if vigil.safe_id==5:return ""
			if vigil.safe_id in [2,3,6]:return "2.shelter_goal"
	if g.chapter==1 and g.port and g.port.sea:return g.port.sea.objective_cue()
	if g.chapter==1 and g.port and g.port.act==2 and not g.port.sea:
		var set_piece=g.port.alley
		if set_piece and set_piece.has_method("anon_objective") and not set_piece.pulling and not g.port.midway.active:
			var note:String=set_piece.anon_objective()
			if not note.is_empty():return note
	var ref:=active.get_slice("|",0)
	match ref:
		"#0","#5":return ""
		"#3","1.duck_release","1.launch":return "1.tide"
		"#4":return "2.lead"
		"1.dolly","1.mixer","1.hand","1.booth","1.coin","u54cba1ab8b":return "1.screen" if g.flags.has("anon_met") else "#2"
	return ref

static func goal(ref:String,host)->String:
	if ref.is_empty():return ""
	if ref=="#1":return BOOK.text(INTRO[1]).get_slice("（",0)
	if ref=="#2":return BOOK.text(INTRO[2])
	if ref.begins_with("#") or not host:return ""
	var purpose:String=host.line(ref)
	if purpose.is_empty() or (purpose.length()<=4 and ref!="2.enter"):return ""
	# Never reconstruct a control caption here, even for stale save states.
	for code in ["objective","action","lens","alt_action","jump","crouch","photo","extra","sprint"]:
		var key:String=KEYS.SHORT.get(KEYS.DEFAULTS.get(code,0),"")
		if key.length()>=2 and purpose.contains(key):return ""
	for token in ["Tab","Alt","WASD","Ctrl","Shift","[","]","|"]:
		if purpose.contains(token):return ""
	return purpose

func _need()->String:
	if g.paused or g.ended or g.rewinding:return ""
	if g.chapter==2:
		if not g.school_lights or not g.school:return ""
		if g.school_lights.locker_active:return "2.observe"
		if g.school_lights.blackout and g.school_lights.intro.front>=.0 and g.school.pursuit.initial_protected:return "2.enter"
		if g.school.asked:return "2.escape"
		if g.flags.has("school_radio"):return "2.broadcast"
		if g.school_lights.blackout or g.flags.has("power_cut"):
			if g.flags.get("hide_intro",false) and not g.flags.get("hide_learned",false):return "#4"
			if g.school.pursuit and g.school.pursuit.stop>=6:return "2.broadcast"
			return "2.lead"
		return "2.sky_search"
	if g.chapter!=1 or not g.port:return ""
	var q=g.port
	if q.sea:
		var v=q.sea
		if v.has_method("first_cue"):return v.first_cue()
		if not v.cam_owned:return ""
		if v.brush:return "1.sail" if v.sail_draw else "#3"
		if not v.ducks_done:return "#3"
		return "1.sail" if v.racked>.99 else ""
	if q.alley.pulling or q.midway.active:return ""
	if q.act==2 and q.midway.in_reach():return "1.coin|extra"
	if q.act==1:
		if q.frame_time<0.:return "#1"
		if q.parting<0.:return "1.aim|action" if q.frame_time>2.4 else ""
		return "1.door" if q.parting>5.5 else ""
	if q.alley.grabbable():return "1.hand|action"
	if q.alley.has_method("anon_prompt"):
		var help:String=q.alley.anon_prompt()
		if not help.is_empty():return help
	if g.target>=0 and g.target<g.targets.size():
		var n=g.targets[g.target][0]
		if n==q.alley.anon:return "u54cba1ab8b|action"
		if n==q.alley.door_hit:return "1.booth|action"
		if n==q.alley.cue_desk:return "1.mixer|action"
		if n==q.alley.trolley:return "1.dolly|action"
	return "1.screen" if g.flags.has("anon_met") else "#2"

func setup(stage):g=stage
func tick(_dt:float):
	if not is_instance_valid(g):return
	if g.chapter==1 and g.port and g.port.act==2:g.port.level_start+=_dt
	var id=_need()
	if id!=active:
		active=id
		cue_time=0.
		shortcut=id.get_slice("|",1) if "|" in id else ""
	cue_time+=_dt
	if g.chapter==1 and (active=="#1" or portrait.opacity>.0):appear=portrait.tick(g,_dt)
	_update_lesson(_dt)
	if g.chapter!=1:return
	if active=="#1":return
	var binds:=[shortcut] if not shortcut.is_empty() else ["action","lens"]
	appear=teach.tick(_dt,active,binds,false,false,shortcut!="")

func toggle():
	if g.host:g.host.signs.toggle_objective()

# The action strip is anchored to the viewfinder. The objective has neither
# access to these labels nor any action metadata, including on fresh profiles.
func _short(id:String)->String:
	if id=="u54cba1ab8b":
		return BOOK.text("u54cba1ab8b").get_slice("/",0).strip_edges()
	var t:String=g.host.line(id if id.begins_with("key.") else "key."+id)
	if t.is_empty():t=g.host.line(id)
	return t if t.length()<=4 or (id in ["1.enter_next","key.1.enter_next"] and t.length()<=5) else ""

func _looking_at_parcel(include_lens:=false)->bool:
	if g.chapter!=1 or not g.host or (g.lens and not include_lens) or g.target<0 or g.target>=g.targets.size():return false
	var item=g.targets[g.target][0]
	return is_instance_valid(item) and item.name=="WindowParcel" and item.is_visible_in_tree()

func _labels()->Array:
	if _looking_at_parcel(true):
		if g.targets[g.target][0].reading():return []
		if not g.lens:return [["extra",g.host.line("key.1.cucumber")]]
	if active in ["#1","key.1.enter_next|extra"] or lesson_fade>.0:return []
	if active=="#4":return [["crouch",BOOK.text("u7a3f57ad17").strip_edges()]]
	if active=="#3":return [["action",_short("1.launch")],["lens",_short("1.retake")]]
	if active.is_empty() or shortcut.is_empty():return []
	var action:=_short(active.get_slice("|",0))
	if action=="":
		action=BOOK.text("u54cba1ab8b").get_slice("/",0).strip_edges()
	return [[shortcut,action]]

func print_controls(canvas:Control,font:Font,dim:Vector2):
	if g.paused or g.ended or g.rewinding or not g.host or g.host.changing:return
	if g.chapter!=1:return
	var labels:=_labels()
	if labels.is_empty():return
	var t:=cue_time if not g.controls.prefs.reduced else 1.
	var fade:=1. if _looking_at_parcel() else appear
	if fade<.003:return
	var zoom:=clampf(minf(dim.x/1472.,dim.y/866.),.74,2.65)
	var pos:=Vector2(dim.x*.037,dim.y*.937)
	if active=="#1":
		if not g.controls.prefs.reduced:t=portrait.age
		zoom=minf(zoom,dim.x/959.)
		if g.lens:pos=Vector2(dim.x*.075,dim.y*.894)
	var key:=StyleBoxFlat.new()
	key.set_corner_radius_all(5)
	key.set_border_width_all(1)
	key.shadow_size=3
	key.shadow_color=Color(.015,.012,.016,.25*fade)
	for ordinal in labels.size():
		var action:String=labels[ordinal][0]
		var title:String=labels[ordinal][1]
		if title.is_empty():continue
		var letter:String=g.controls.label(action)
		var w:=maxf(31.,ceilf(font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+14.))
		var tw:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		var phase:=smoothstep(.085*ordinal,.085*ordinal+.18,t)
		var a:=phase*fade
		var glow:=1.0 if Input.is_action_pressed(action) else .0
		if active=="#1" and action=="action" and portrait.framed:
			glow=1. if g.controls.prefs.reduced else .76+.24*cos(t*4.1)
		canvas.draw_set_transform(pos.round()+Vector2(0,(1.-phase)*9.*zoom),0.,Vector2.ONE*zoom)
		key.bg_color=Color(Color("fff1cf").lerp(Color("ffc969"),glow),a*.96)
		key.border_color=Color(.91,.78,.55,a)
		canvas.draw_style_box(key,Rect2(0,-20,w,28))
		canvas.draw_string(font,Vector2(0,0),letter,HORIZONTAL_ALIGNMENT_CENTER,w,16,Color(.125,.075,.10,a))
		var pt:=Vector2(w+8.,0.)
		canvas.draw_string_outline(font,pt+Vector2.DOWN,title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,5,Color(.045,.022,.014,.58*a))
		canvas.draw_string(font,pt,title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(1.,.97,.89,a))
		canvas.draw_set_transform(Vector2.ZERO)
		pos.x+=(w+tw+29.)*zoom

# This strip belongs to gameplay. Captions and the objective never inherit it.
var lesson:=""
var lesson_fade:=.0
var lesson_time:=.0
var aim_mark:=Vector3.INF
var aim_fade:=.0

func _lesson_id()->String:
	if g.paused or g.ended or g.rewinding or not g.host or g.host.changing:return ""
	if g.chapter==2 and g.school and g.school.has_method("teach_cue"):return g.school.teach_cue()
	if g.chapter!=1 or not g.port:return ""
	if g.port.sea:
		# Exit uses the same world-space eligibility and remappable control as
		# interaction. The corner strip must not repeat this centre-screen cue.
		if active=="key.1.enter_next|extra":return active
		return g.port.sea.teach_cue()
	if active=="#1" and not portrait.finished and g.port.frame_time<0. and g.port.parting<0.:return "1.teach_camera"
	# Single-use steps disappear only when the interaction actually changes
	# the stage. A miss while looking at a moving sheet never counts.
	if g.port.act==2 and not g.port.alley.pulling and not g.port.midway.active:
		if active.get_slice("|",0) in ["key.1.dolly","key.1.mixer","key.1.shutter","key.1.script"]:return active
		if active=="1.hand|action":return "key.1.hand|action"
	return ""

func _focus()->Vector3:
	if g.paused or g.ended or g.rewinding or g.lens:return Vector3.INF
	if g.chapter==2 and g.school and g.school.has_method("focus_world"):return g.school.focus_world()
	if g.chapter!=1 or not g.port:return Vector3.INF
	if g.port.sea:return g.port.sea.focus_world()
	if g.port.midway.active or g.port.alley.pulling:return Vector3.INF
	# tick_focus already tests range, reticle cone, visibility and solid cover.
	if g.target<0 or g.target>=g.targets.size():return Vector3.INF
	var t:Array=g.targets[g.target]
	var ob=t[0]
	if not is_instance_valid(ob) or not ob.is_visible_in_tree() or not t[3].is_valid():return Vector3.INF
	if ob==g.port.mutsumi or ob==g.port.sakiko or ob==g.port.alley.anon:return Vector3.INF
	if ob.get_meta("spent",false):return Vector3.INF
	var mark:Vector3=ob.to_global(t[1])
	if g.cam.global_position.distance_to(mark)>minf(3.35,t[4]):return Vector3.INF
	return mark

func finish_portrait():
	portrait.finished=true
	portrait.opacity=.0
	if lesson=="1.teach_camera":
		lesson=""
		lesson_fade=.0
		lesson_time=.0

func _update_lesson(dt:float):
	var next:=_lesson_id()
	if not next.is_empty() and next!=lesson:
		lesson=next
		lesson_time=.0
		lesson_fade=.0
	lesson_time+=dt
	lesson_fade=move_toward(lesson_fade,float(next!=""),dt*(5.2 if next!="" else 4.2))
	if lesson_fade<=.0:lesson=""
	var mark:=_focus()
	if mark.is_finite():
		if not aim_mark.is_finite() or aim_mark.distance_to(mark)>.57:aim_fade=.0
		aim_mark=mark
	aim_fade=move_toward(aim_fade,float(mark.is_finite()),dt*6.4)
	if aim_fade<=.0:aim_mark=Vector3.INF

func draw_lesson(canvas:Control,font:Font,dim:Vector2,covered:bool):
	if not g.host or g.host.changing or g.paused or g.ended or g.rewinding:return
	var u:=clampf(minf(dim.x/1440.,dim.y/850.),.69,2.5)
	if not covered and aim_fade>.003 and aim_mark.is_finite() and not g.cam.is_position_behind(aim_mark):
		var dot:Vector2=g.cam.unproject_position(aim_mark)
		var a:=smoothstep(.0,1.,aim_fade)
		canvas.draw_circle(dot,5.2*u,Color(.08,.035,.016,a*.58),true,-1.,true)
		canvas.draw_circle(dot,3.2*u,Color(1.,.977,.873,a*.965),true,-1.,true)
	if lesson_fade<=.001 or lesson=="" or (covered and g.chapter==1 and not g.port.sea):return
	var parts:=PackedStringArray()
	for ref in lesson.split(";",false):
		var caption:=resolve(ref,g.host,g.controls) if "|" in ref else bind_names(g.host.line(ref),g.controls)
		if ref=="1.teach_camera":
			# A legacy copybook included the objective key as a third chip.
			var chips:=caption.split("·")
			if chips.size()>2:caption="  ·  ".join([chips[0].strip_edges(),chips[1].strip_edges()])
		if not caption.is_empty():parts.append(caption)
	var words:="      ".join(parts)
	if words.is_empty():return
	var px:=clampi(roundi(24.*u),17,58)
	var width:=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if width>dim.x*.882:
		px=maxi(13,floori(px*dim.x*.882/width))
		width=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var fade:=smoothstep(.0,1.,lesson_fade)
	var center:=Vector2(dim.x*.5, minf(dim.y*.788,dim.y-164.*u)).round()
	if not g.controls.prefs.reduced:center.y+=roundf(7.*u*(1.-fade))
	# Feathered backing only behind the line; no luminous material on objects.
	var h:=float(px)*1.91
	var half:=width*.5
	var pad:=float(px)*1.9
	var dark:=Color(.048,.023,.028,.64*fade)
	for side:float in [-1.,1.]:
		for r:int in 4:
			var x0:=side*(half*.92+pad*r*.25)
			var x1:=side*(half*.92+pad*(r+1)*.25)
			var c0:=Color(dark,dark.a*(1.-smoothstep(.0,4.,r)))
			var c1:=Color(dark,dark.a*(1.-smoothstep(.0,4.,r+1)))
			canvas.draw_polygon(PackedVector2Array([center+Vector2(x0,-h*.5),center+Vector2(x1,-h*.5),center+Vector2(x1,h*.5),center+Vector2(x0,h*.5)]),PackedColorArray([c0,c1,c1,c0]))
	canvas.draw_rect(Rect2(center-Vector2(half*.92,h*.5),Vector2(width*.92,h)),dark)
	var p:=(center+Vector2(-half,(font.get_ascent(px)-font.get_descent(px))*.5)).round()
	canvas.draw_string_outline(font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,roundi(4.*u),Color(.045,.024,.027,.81*fade))
	canvas.draw_string(font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(1.,.966,.85,fade))
