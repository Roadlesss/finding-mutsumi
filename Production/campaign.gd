extends Node
const REVIEW=preload("res://set/review.gd")
const COPYBOOK=preload("res://wording.gd")

const ROUTES=["","","","rail","moss","gala","orbit","develop","wheat"]
var NAMES=["",COPYBOOK.text("ue1337e15ca"),COPYBOOK.text("u610451fb32"),COPYBOOK.text("u7f85855b96"),COPYBOOK.text("u7ffb93529a"),COPYBOOK.text("u694e36b14a"),COPYBOOK.text("ubc23640235"),COPYBOOK.text("u8ac7c1f48e"),COPYBOOK.text("u8b34c85353")]
const CAST=preload("res://actors/cast.gd")
const DECK=preload("res://ui/deck.gd")
const CUES=preload("res://ui/cues.gd")
const FX=preload("res://audio.gd")
var controls=preload("res://controls.gd").new()
var stills:=preload("res://profile/leader_still.gd").new()
var journal=preload("res://journal.gd").new()
var actors=CAST.new()
var film_light
var cinema=preload("res://ui/film_gate.gd").new()

func prepare_film(id:String)->bool:
	return cinema.prepare(id)

func insert_film(id:String,ending:Callable)->bool:
	return cinema.insert(id,ending)

var live:Node
var lobby:Node3D
var menu:Control
var signs:Control
var foley
var history:Dictionary={}
var changing:=false
var captured:=false
var automated:=false
var visit:=0
var take:=1
var trouble:=""
var epoch:=0
var cat_positions:=[]
var directions:Dictionary={}
var rewrites:Dictionary={}
var silences:Dictionary={}
var missing:Dictionary={}

func _script(name:String,required:bool=true)->Dictionary:
	var path:="res://lines/"+name+".json"
	if not FileAccess.file_exists(path):
		if required:push_error("Missing script "+path)
		return {}
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:return data
	push_error("Invalid script "+path)
	return {}

func read_script():
	directions=_script("Anti_01")
	rewrites=_script("Anti_全篇")
	var extra:=_script("Anti_增补",false)
	for id in extra:
		if id=="cuts":
			for text in extra[id]:silences[text]=true
		elif extra[id] is Dictionary:directions[id]=extra[id]

	preload("res://wording.gd").add_to(directions)

func line(id:String)->String:
	return str(directions.get(id,{}).get("text",""))

func approved(old:String)->String:
	if old in silences or old.is_empty():return ""
	if not rewrites.has(old):
		if not missing.has(old):
			missing[old]=true
			if automated:print("NO_SCRIPT ",old)
		return ""
	return str(rewrites[old])

func cancel_voice(id:String=""):
	if signs:signs.cancel_voice(id)

func voice_span(id:String,unvoiced:float)->float:
	if not signs or not foley or foley._speech_bus==&"":return unvoiced
	return signs.performance.seconds(id,unvoiced)

func aside(id:String,seconds:=2.7)->bool:
	return voice(id,seconds,[],true)

func voice(id:String,seconds:=2.7,voice_cues:Array=[],once:=false)->bool:
	var body:=line(id)
	if body=="" or not signs:return false
	var role:=str(directions[id].get("speaker",""))
	var timing=voice_cues if not voice_cues.is_empty() else directions[id].get("voice_cues",[])
	var ok:bool=signs.tell(role,body,seconds,timing if timing is Array else [],id,once)
	if ok and automated:print("VOICE ",id," ",role," ",body)
	return ok

var chapter:int:
	get:return journal.chapter
var flags:={}
var lens:=false
var ended:=false

# --user-data-dir is our launch contract. On Windows the 4.8 template still
# computes user:// from APPDATA; reject any mismatch *before* opening a save.
func _storage_ok()->bool:
	var args:=OS.get_cmdline_args()
	var index:=args.find("--user-data-dir")
	var declared:=OS.get_environment("MUTSUMI_SAVE_ROOT")
	if index<0:
		if declared.is_empty() and not OS.get_executable_path().replace("\\","/").to_lower().contains("/run_builds/qa15"):return true
		return false
	if index+1>=args.size() or args.count("--user-data-dir")!=1:return false
	var requested:=args[index+1].replace("\\","/").simplify_path()
	var actual:=OS.get_user_data_dir().replace("\\","/").simplify_path()
	if not declared.is_empty() and declared.replace("\\","/").simplify_path().nocasecmp_to(requested)!=0:return false
	if OS.get_name()=="Windows" and not requested.to_upper().begins_with("E:/"):return false
	if actual.nocasecmp_to(requested)!=0:return false
	print("SAVE_ROOT ",actual)
	return true

func _ready():
	if not _storage_ok():
		push_error("Save root mismatch. Please run the supplied launcher.")
		get_tree().quit(23)
		return
	REVIEW.attach(self)
	process_mode=Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name()!="headless" and DisplayServer.has_feature(DisplayServer.FEATURE_ICON):
		var badge:=Image.new()
		if badge.load_png_from_buffer(FileAccess.get_file_as_bytes("res://set/camera.emblem"))==OK:
			DisplayServer.set_icon(badge)
	var args:=OS.get_cmdline_user_args()
	automated=DisplayServer.get_name()=="headless" or "--quiet" in args or "--internal" in args
	for a in args:
		if a.begins_with("--visit="):
			visit=clampi(int(a.get_slice("=",1).get_slice(".",0)),1,8)
			take=clampi(int(a.get_slice(".",1)),1,4) if "." in a else 1
	read_script()
	journal.storage_failed.connect(_error)
	journal.setup(automated or visit>0)
	controls.setup(false)
	film_light=preload("res://set/lighting.gd").new()
	add_child(film_light)
	film_light.follow(self)
	controls.keys=journal.keys.duplicate()
	controls.prefs=journal.prefs.duplicate()
	controls.apply_all()
	var shelf:=CanvasLayer.new()
	shelf.layer=80
	add_child(shelf)
	signs=CUES.new()
	shelf.add_child(signs)
	signs.setup(self)
	menu=DECK.new()
	shelf.add_child(menu)
	menu.setup(self)
	_amp_hud=Control.new()
	_amp_hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_amp_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_amp_hud.draw.connect(_draw_amp_hud)
	shelf.add_child(_amp_hud)
	foley=FX.new()
	foley.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(foley)
	foley.setup(self)
	add_child(cinema)
	cinema.install(self)
	changeover.install(self)
	_apply()
	if visit>0:
		journal.new_game()
		# In-memory playtest slot. Never simulates completing a chapter.
		journal._run.main=journal._empty_slot(true,visit,take)
		_install()
	else:
		title()
	if trouble:signs.alert(trouble)
	elif not journal.health().recovered.is_empty():signs.alert(COPYBOOK.text("uac5db25a42"))

func _apply():
	var choice:int=controls.prefs.quality
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][clampi(choice,0,2)]
	get_viewport().scaling_3d_scale=.79 if choice==0 else 1.
	if not automated:
		var w=get_window()
		var fs:bool=controls.prefs.fullscreen
		if fs and w.mode!=Window.MODE_FULLSCREEN:w.mode=Window.MODE_FULLSCREEN
		elif not fs and w.mode==Window.MODE_FULLSCREEN:w.mode=Window.MODE_WINDOWED

func settings_changed():
	if not journal.save_settings(controls.prefs,controls.keys):
		controls.keys=journal.keys.duplicate()
		controls.prefs=journal.prefs.duplicate()
		controls.apply_all()
	_apply()

func _error(zone:String,err:int):
	trouble=COPYBOOK.text("u2b1f6d1d27")
	if is_instance_valid(signs):signs.alert(trouble)
	push_warning("Save %s %s"%[zone,err])

func start_raana_jam(world:Node,cat:Node3D)->bool:
	if world!=live or chapter!=6 or changing or world.has_node("Constellation") or not is_instance_valid(cat):return false
	var at:="res://episodes/orbit/resonance.gd"
	if not ResourceLoader.exists(at):return false
	var chart=load(at)
	if not chart or not chart.can_instantiate():return false
	var ring:=CanvasLayer.new()
	ring.name="Constellation"
	ring.layer=77
	ring.process_mode=Node.PROCESS_MODE_PAUSABLE
	world.add_child(ring)
	var hud=chart.new()
	ring.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ring.tree_exiting.connect(foley.end_concert,CONNECT_ONE_SHOT)
	hud.enter(self,world,cat)
	return true

func _drop():
	stills.cancel()
	if is_instance_valid(foley):foley.end_trial()
	if is_instance_valid(foley):foley.stop_guitar()
	cat_positions.clear()
	actors.clear()
	signs.clear_scene()
	get_tree().paused=cinema.active
	epoch+=1
	for n in [live,lobby]:
		if is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	live=null
	lobby=null

func title():
	_drop()
	capture(false)
	lobby=preload("res://ui/title_set.gd").new()
	add_child(lobby)
	lobby.compose(menu.letter,self)
	menu.open(false)
	changing=false

const STOCK=preload("res://set/reel_stock.gd")
const PLAN=preload("res://set/reel_plan.gd")
var stock:=STOCK.new()
var changeover:=preload("res://ui/leader.gd").new()
var mounting:=false

func _exit_tree():
	stock.finish(true)
	STOCK.curtain=null

func _install():
	if changeover.visible:return
	changing=true
	ended=false
	var reel:=int(chapter)
	var section:=int(journal.section)
	var path:="res://stage.tscn" if reel<=2 else "res://episodes/"+str(ROUTES[reel])+"/entry.gd"
	menu.hide()
	signs.clear_scene()
	REVIEW.mark("install.begin",[reel,section])
	changeover.start(reel,NAMES[reel],controls.prefs.reduced)
	get_tree().paused=true
	capture(false)
	# Commit an actual film frame before retiring the old world.
	await get_tree().process_frame
	await get_tree().process_frame
	_drop()
	get_tree().paused=true
	await get_tree().process_frame
	REVIEW.mark("stock.start",path)
	var error:=ResourceLoader.load_threaded_request(path)
	var status:=ResourceLoader.THREAD_LOAD_IN_PROGRESS
	var share:=[]
	stock.start(PLAN.for_scene(reel,section),actors.local)
	while true:
		status=ResourceLoader.load_threaded_get_status(path,share)
		var loaded:=stock.progress()
		changeover.goal=.03+.66*loaded+.07*(float(share[0]) if not share.is_empty() else .0)
		if loaded>=1. and status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:break
		await get_tree().process_frame
	REVIEW.mark("stock.drain")
	var ok:=stock.finish()
	REVIEW.mark("stock.ready",ok)
	# threaded_get is only allowed after the loader has finished.
	var scene:Resource
	if status==ResourceLoader.THREAD_LOAD_LOADED and error==OK:
		scene=ResourceLoader.load_threaded_get(path)
	if not ok or not scene or (reel>2 and not scene.can_instantiate()):
		push_error("Unable to prepare chapter %d (%s)"%[reel,error_string(error)])
		STOCK.warm.clear()
		changeover.hide()
		title()
		signs.alert(COPYBOOK.text("ucf43337f1a"))
		return
	STOCK.curtain=changeover
	mounting=true
	await STOCK.next_frame(.01)
	REVIEW.mark("scene.instantiate",path)
	if reel<=2:
		live=scene.instantiate()
		live.host=self
		live.entry_chapter=reel
		live.staged=true
	else:
		live=scene.new()
	live.process_mode=Node.PROCESS_MODE_PAUSABLE
	REVIEW.mark("scene.add")
	add_child(live)
	REVIEW.mark("scene.assemble")
	if reel<=2:await live.assemble()
	else:await live.begin(self,section)
	preload("res://actors/aim_reaction.gd").install(self,live)
	REVIEW.mark("scene.rack")
	preload("res://set/rack.gd").new().mount(live,self,reel)
	REVIEW.mark("scene.mounted")
	mounting=false
	STOCK.curtain=null
	STOCK.warm.clear()
	await get_tree().process_frame
	await changeover.finish()
	REVIEW.mark("install.playable",reel)
	changing=false
	get_tree().paused=cinema.active
	signs.open_take(chapter)
	stills.request(self)
	_mouse()
	if automated:print("OPEN ",chapter,".",journal.section," ",ROUTES[chapter])

func film_action(op:String,number:int)->bool:
	if changing or not menu.visible or number<1 or number>journal.films.COUNT:return false
	var old_token:=str(journal.film_token)
	match op:
		"new":
			if not journal.new_game(number):return false
		"load":
			if not journal.select_film(number):return false
		"delete":
			var leaving:bool=number==journal.card_number
			if not journal.delete_film(number):return false
			if leaving:
				changing=true
				title.call_deferred()
			return true
		"save":
			if not menu.pause_mode or not is_instance_valid(live) or not journal.started:return false
			# Use the chapter's own safe checkpoint format. Never write the pause
			# interface or an unstable cut-scene transform into the selected reel.
			if chapter<=2 and live.has_method("store_stage"):live.store_stage()
			if journal.last_error!=OK or not journal.save_as(number):return false
			if stills.paused_frame and not journal.films.photograph(journal.film_token,stills.paused_frame):
				journal._report("still",journal.films.error)
				return false
			if old_token!=journal.film_token:epoch+=1
			stills.pending=""
			return true
		_:return false
	last_take=-1000
	flags.clear()
	history.clear()
	lens=false
	changing=true
	if journal.started:_install.call_deferred()
	else:title.call_deferred()
	return true

func _process(_dt:float):
	stills.update(self)

func command(op:String,ch:=1,part:=1):
	if changing:return
	match op:
		"back":set_paused(false)
		"checkpoint","previous":
			# Keep the last durable state, including replay slot, camera roll
			# and the current bindings. Never save over it before reloading.
			if not menu.visible or not menu.pause_mode or not journal.started:return
			if op=="previous" and not journal.step_back():return
			changing=true
			_install.call_deferred()
		"quit":get_tree().quit()
		"title":
			changing=true
			title.call_deferred()
		"start","load","jump","main":
			if op=="start" and not journal.new_game():return
			if op=="jump" and not journal.start_replay(ch,part):return
			if op=="main" and not journal.leave_replay():return
			if not journal.started:
				title()
				return
			changing=true
			_install.call_deferred()

func advance():
	if changing:return
	changing=true
	var old=chapter
	var next=journal.advance()
	if next<0:
		changing=false
		set_paused(true)
		return
	if automated:print("CUT ",old," -> ",next)
	# Let the old scene finish the current physics tick before retiring its nodes.
	if next==0:title.call_deferred()
	else:_install.call_deferred()

func enter_school():
	if changing or chapter!=1:return
	if journal.replay:
		advance()
		return
	var n=journal.advance()
	if n==2:
		signs.clear_scene()
		signs.open_take(2)
		stills.request(self)
	elif n<0:
		trouble=COPYBOOK.text("u549e10d7c9")
		signs.alert(trouble)

func checkpoint(section:int,data:Dictionary={})->bool:
	if changing and not mounting:return false
	var before:int=journal._route.generation
	var ok:=bool(journal.checkpoint(section,data))
	if not ok:push_warning("CHECKPOINT_FAILED %s.%s"%[chapter,section])
	elif signs and not mounting and journal._route.generation!=before:
		signs.saved()
		stills.request(self)
	return ok
func resume_state()->Dictionary:return journal.resume_state()
func mark(id:String)->bool:return journal.mark(id)
func has_mark(id:String)->bool:return journal.has_mark(id)
func assist()->bool:return controls.prefs.assist
func sensitivity()->float:return .00196*float(controls.prefs.speed)
func prompt_label(key:String)->String:return controls.label(key)
func album_obj(key:String,im:Image)->bool:return journal.album_obj(key,im)
func album_prints(count:=4)->Array[Texture2D]:return journal.album_prints(count)
func photo(key:String)->bool:
	if DisplayServer.get_name()=="headless":return false
	var t=get_viewport().get_texture()
	if not t or not t.get_rid().is_valid():return false
	var im=t.get_image()
	if im==null or im.is_empty():return false
	var ok:=bool(journal.photo(key,im))
	if ok:photo_saved()
	return ok

# A real in-world negative. No HUD, subtitle, wrist model or achievement credit.
var candids:=preload("res://actors/candid.gd").new()
var developing:=false
var last_take:=-1000
func free_photo():
	if automated and DisplayServer.get_name()=="headless":return
	if developing or changing or ended or not is_instance_valid(live):return
	if menu.visible or get_tree().paused or not captured or cinema.active:return
	if live.has_method("in_panel") and live.in_panel():return
	if live.has_method("in_cg") and live.in_cg():return
	var cam:=get_viewport().get_camera_3d()
	if not is_instance_valid(cam):return
	var shot:=SubViewport.new()
	var ratio:=get_viewport().get_visible_rect().size.aspect()
	shot.size=Vector2i(1920,clampi(roundi(1920./maxf(.1,ratio)),540,1680))
	shot.world_3d=cam.get_world_3d()
	shot.msaa_3d=get_viewport().msaa_3d
	shot.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(shot)
	var finder:=Camera3D.new()
	shot.add_child(finder)
	finder.global_transform=cam.global_transform
	finder.cull_mask=cam.cull_mask & ~2 if chapter==1 else cam.cull_mask
	# The phone, rangefinder, tray and moving wrists belong to the viewer.
	if not cam.has_meta("cotton_frame"):finder.cull_mask &= ~(1<<19)
	finder.projection=cam.projection
	finder.keep_aspect=cam.keep_aspect
	finder.fov=cam.fov
	finder.size=cam.size
	finder.near=cam.near
	finder.far=cam.far
	finder.environment=cam.environment
	finder.current=true
	var page=chapter
	var on_stage:bool=page==5 and live.get("phase")=="stage" and not cam.has_meta("selfie_lens") and not journal.has_mark("album:05-4")
	var credit:="" if on_stage else str(cam.get_meta("portrait_subject",""))
	if cam.has_meta("cotton_frame"):credit="mutsumi_doll"
	var subject:Dictionary={} if on_stage else candids.frame(self,cam,finder.cull_mask)
	if not subject.is_empty() and credit.is_empty():credit=str(subject.get("credit",subject.role))
	if cam.has_meta("selfie_lens"):
		if credit.is_empty() or credit=="nyamu":credit="nyamu"
		elif not credit.begins_with("nyamu+"):credit="nyamu+"+credit
	var take_id=epoch
	var before=journal._album.serial
	var film:String=journal.film_token
	developing=true
	last_take=maxi(last_take+1,Time.get_ticks_msec())
	if page>2 and page!=7:
		signs.shutter()
		if page in [4,6,8]:sfx("snap")
	await RenderingServer.frame_post_draw
	developing=false
	if not is_instance_valid(shot):return
	var still:=shot.get_texture().get_image()
	shot.queue_free()
	if take_id!=epoch or film!=journal.film_token or before!=journal._album.serial:return
	if not still or still.is_empty():return
	var saved:bool=journal.photo("05-4",still) if on_stage else journal.free_print(page,still,credit)
	if page==7 and is_instance_valid(live) and live.has_method("expose_image"):
		live.expose_image(still,"snap-07-%08d"%journal._album.serial if saved else "")
	if saved:
		photo_saved()
		candids.respond(self,subject)

func photo_saved():
	signs.alert(COPYBOOK.text("u55a9f99518"))

func actor(key:String)->Node3D:return actors.spawn(key)
func perform(who:Node3D,mood:String,seconds:=2.4,look:=Vector3.INF):
	actors.play(who,mood,seconds,look)
func cue(key:String,at:Node3D,scene:Node):
	if scene!=live:return
	if key.begins_with("raana_tap"):
		sfx("cat")
		return
	actors.cue(self,key,at,scene)
func cat_song(ch:int,where:Node3D):
	if not is_instance_valid(where):return
	for old in cat_positions:
		if is_instance_valid(old[0]) and old[0]==where:return
	cat_positions.append([where,ch,0.,false,0.,0.])
func say(person:String,line:String,seconds:=2.7,once:=false):
	var text=approved(line)
	if signs and not text.is_empty():
		signs.tell(person,text,seconds,[],"d"+line.sha256_text().left(12),once)
		if automated:print("DIALOGUE ",person," ",text)
func sfx(key:String):
	if is_instance_valid(foley):foley.play_cue(key)

func capture(on:bool):
	if not on and is_instance_valid(foley):foley.stop_guitar()
	captured=on
	_mouse()
func _mouse():
	if cinema.active:return
	if not automated:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if captured and not get_tree().paused and not menu.visible else Input.MOUSE_MODE_VISIBLE
func set_paused(on:bool):
	if cinema.active:
		cinema.resume_pause=on
		return
	if not is_instance_valid(live) or changing:return
	if on:
		stills.freeze(self)
		if live.has_method("cancel_paint"):live.cancel_paint()
		get_tree().paused=true
		menu.open(true)
	else:
		menu.hide()
		get_tree().paused=false
	_mouse()
func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not automated and is_node_ready() and not changing and is_instance_valid(live) and not menu.visible:set_paused(true)
func _input(event:InputEvent):
	if changing:
		get_viewport().set_input_as_handled()
		return
	if cinema.active:
		cinema.accept(event)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F11:
		controls.prefs.fullscreen=not controls.prefs.fullscreen
		settings_changed()
	elif menu.visible:return
	elif event.is_action_pressed("pause"):set_paused(true)
	elif event.is_action_pressed("objective"):
		if signs.has_method("toggle_objective"):signs.toggle_objective()
	elif is_instance_valid(_amp_node) and listening() and not _live_lens() and event.is_action_pressed("extra"):
		if is_instance_valid(foley):
			foley.toggle_guitar(_amp_node,chapter)
			foley.play_cue("click")
			if is_instance_valid(_amp_hud):_amp_hud.queue_redraw()
	else:return
	get_viewport().set_input_as_handled()

func _live_lens()->bool:
	if lens or Input.is_action_pressed("lens"):return true
	if is_instance_valid(live):
		if bool(live.get("lens")):return true
		if live.has_meta("viewfinder"):
			var vf=live.get_meta("viewfinder")
			if is_instance_valid(vf) and (bool(vf.get("active")) or bool(vf.get("selfie_live"))):return true
		if chapter==1 and "port" in live and live.port and live.port.sea and live.port.sea.brush:return true
	return false

var _amp_hud:Control
var _amp_node:Node3D=null
var _amp_prompt:=""

func _amp_world_pos(n:Node3D)->Vector3:
	if n.has_meta("tour_collectible") and "cabinet" in n and is_instance_valid(n.cabinet):
		return n.cabinet.global_position+Vector3.UP*.34
	if chapter==1 and is_instance_valid(live) and "port" in live and live.port and live.port.sea and live.port.sea.duet and is_instance_valid(live.port.sea.duet.solo.cabinet):
		return live.port.sea.duet.solo.cabinet.global_position+Vector3.UP*.34
	return n.global_position+Vector3.UP*.42

var _amp_font:Font
func _draw_amp_hud():
	if _amp_prompt.is_empty() or not is_instance_valid(_amp_hud):return
	if _amp_font==null:_amp_font=preload("res://ui/cinema_type.gd").face(1,"goal")
	var f:Font=_amp_font
	var sz:Vector2=_amp_hud.size
	var u:=clampf(minf(sz.x/1440.,sz.y/850.),.75,2.2)
	var px:=clampi(roundi(19.*u),15,40)
	var tw:=f.get_string_size(_amp_prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var pad_x:=18.*u
	var h:=float(px)*1.95
	var w:=tw+pad_x*2.
	var pos:=Vector2((sz.x-w)*.5,sz.y-108.*u).round()
	var box:=StyleBoxFlat.new()
	box.set_corner_radius_all(roundi(8.*u))
	box.set_border_width_all(1)
	box.bg_color=Color(.06,.05,.08,.82)
	box.border_color=Color(.96,.82,.48,.88)
	_amp_hud.draw_style_box(box,Rect2(pos,Vector2(w,h)))
	var tp:=Vector2(pos.x+pad_x,pos.y+(h+f.get_ascent(px)-f.get_descent(px))*.5).round()
	_amp_hud.draw_string_outline(f,tp,_amp_prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color(.02,.01,.02,.85))
	_amp_hud.draw_string(f,tp,_amp_prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(1.,.96,.84,.98))

func listening()->bool:
	if not is_instance_valid(live) or changing or get_tree().paused or not captured:return false
	if menu.visible or ended:return false
	if chapter==2 and (journal.section>1 or live.flags.get("power_cut",false)):return false
	if chapter<=2 and (live.paused or live.ended or live.rewinding):return false
	if live.has_method("in_panel") and live.in_panel():return false
	return true

# Detection is deliberately independent of discovery. A wall colours the sound,
# it does not veto it. Only a clear reveal can switch to the complete take.
func _physics_process(dt:float):
	if cinema.active:return
	if not is_instance_valid(foley):return
	if get_tree().paused:
		if not _amp_prompt.is_empty():
			_amp_node=null
			_amp_prompt=""
			if is_instance_valid(_amp_hud):_amp_hud.queue_redraw()
		return
	if not listening() or cat_positions.is_empty():
		if not _amp_prompt.is_empty():
			_amp_node=null
			_amp_prompt=""
			if is_instance_valid(_amp_hud):_amp_hud.queue_redraw()
		if foley.guitar_chapter>0 and not foley.guitar_user_paused:foley.stop_guitar()
		return
	var c:=get_viewport().get_camera_3d()
	if not c:
		foley.stop_guitar()
		return
	var found:=false
	var focus_amp:Node3D=null
	var best_dot:=.945
	var forward:=-c.global_basis.z
	var aiming_cam:=_live_lens()
	var on_ch6_jam:bool=(chapter==6 and is_instance_valid(live) and live.get("section")==2 and bool(live.get("summit")) and live.get("pos").x>6.2)
	for item in cat_positions:
		if item[1]!=chapter or not is_instance_valid(item[0]):continue
		var n:Node3D=item[0]
		if not n.is_inside_tree() or not n.is_visible_in_tree():continue
		item[2]=maxf(0.,item[2]-dt)
		var amp_pos:=_amp_world_pos(n)
		var amp_d:=c.global_position.distance_to(amp_pos)
		if amp_d<=4.2 and not aiming_cam and not on_ch6_jam:
			var aim_dot:=forward.dot((amp_pos-c.global_position).normalized())
			if aim_dot>best_dot:
				# On Ch1 gantry, don't steal interact if player is aiming directly at a water bowl.
				var on_bowl:bool=(chapter==1 and is_instance_valid(live) and "port" in live and live.port and live.port.sea and live.port.sea._bowl_at()>=0)
				if not on_bowl:
					best_dot=aim_dot
					focus_amp=n
		var same:bool=is_instance_valid(foley.guitar) and foley.guitar.get_parent()==n
		if same and foley.guitar_user_paused and amp_d<16.:
			found=true
			continue
		if item[3] and not same:continue
		var target:=n.global_position+Vector3.UP*minf(1.,n.global_basis.y.length()*.89)
		if n.has_meta("tour_collectible") and n.face:target=n.face.global_position
		var gaze:=target-c.global_position
		var d:=gaze.length()
		if d>=(15.4 if chapter==2 else 11.8):
			item[4]=0.
			continue
		var near_enough:=d<=4.32 and not c.is_position_behind(target) and c.is_position_in_frustum(target)
		var ray:=PhysicsRayQueryParameters3D.create(c.global_position,target,1)
		ray.hit_from_inside=false
		if chapter<=2:ray.exclude=[live.player.get_rid()]
		var hit:=c.get_world_3d().direct_space_state.intersect_ray(ray)
		var blocked:bool=not hit.is_empty() and hit.position.distance_to(target)>.56
		var clearly:bool=near_enough and not blocked
		item[4]+=dt
		if not same and item[4]>=.09 and (clearly or item[2]<=.0) and not is_instance_valid(foley.guitar):
			if foley.phrase(n,chapter,clearly):
				item[5]+=1.
				item[2]=11.85+1.56*sin(float(item[5])*3.8+float(chapter)*1.3)
				same=true
		if same:
			foley.within_earshot(d,clearly,blocked or absf(gaze.y)>2.6)
			if clearly:
				item[3]=true
				for slot in cat_positions:
					if slot[1]==chapter:slot[3]=true
			found=true
			break
	if not found and foley.guitar_chapter>0:foley.stop_guitar()
	var next_prompt:=""
	if is_instance_valid(focus_amp):
		var st:String=foley.guitar_state(focus_amp,chapter)
		if st=="playing":next_prompt="[E] 暂停音箱（单次播放，不循环）"
		elif st=="paused":next_prompt="[E] 继续播放音箱"
		else:next_prompt="[E] 播放 / 重播音箱摇滚曲"
	if focus_amp!=_amp_node or next_prompt!=_amp_prompt:
		_amp_node=focus_amp
		_amp_prompt=next_prompt
		if is_instance_valid(_amp_hud):_amp_hud.queue_redraw()
