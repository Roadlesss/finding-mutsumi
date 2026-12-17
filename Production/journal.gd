extends RefCounted
# The campaign, player preferences and permanent collection have independent backups.
# Only callers with real in-world triggers can add a print or progress a grouped award.
const Store := preload("res://profile/store.gd")
const Album := preload("res://profile/album.gd")
const Controls := preload("res://controls.gd")
const DEFAULT_PATH := "user://production/profile"
const GROUPS := ["ACH_EXPLORE_01","ACH_GAG_01","ACH_GAG_03","ACH_EXPLORE_06","ACH_GAG_05"]
const FULL_RUN := {"ACH_SKILL_02":2,"ACH_SKILL_04":4,"ACH_EXPLORE_04":5,"ACH_SKILL_06":8}
const PRANKS := ["pedal","valve","dolly"]
const CATS := ["raana:01","raana:02","raana:03","raana:04","raana:05","raana:06","raana:07","raana:08"]
const CAST := {"met:mutsumi":[1,4],"met:sakiko":[1],"met:tomori":[2],"met:soyo":[5],"met:taki":[7]}
const FLAGS := PRANKS + CATS + ["arcade_crown"]
# Independent keepsakes. Completing an optional scene never counts as spotting the guitarist.
const MEMORY_CHAPTERS := [1,2,3,4,5,6,6,7]
const MEMORIES := ["anon_memento","film_return_prop","umiri:proof","tea:04","soyo_musicbox","raana:jam","uika:radio","taki_portrait"]
signal storage_failed(domain:String, code:int)
signal unlocked(id:String)

const Films:=preload("res://profile/reels.gd")
var films:Films
var _public:Dictionary={}
var _original:Dictionary={}
var card_number:int:
	get:return films.selected if films else 0
var film_token:String:
	get:return str(films.cards[card_number].token) if card_number else ""

func _load_card():
	var c:=films.current()
	# An empty shelf after a deletion must never reopen the old unnumbered save.
	var book:Dictionary=c.get("local",{})
	_route=c.route if c else Store.new(path.path_join("route"),"route",no_disk,_valid_route)
	_run=c.get("run",{})
	if _run.is_empty():_run={"main":_empty_slot(false),"side":{}}
	logbook=_public.duplicate()
	for id in book.get("marks",{}):
		if id in FLAGS or id in MEMORIES or CAST.has(id):logbook[id]=true
	_album=Album.new(path.path_join("album"),no_disk,book.get("photos",{}))
	if no_disk:_album.memory=films.memory
	if not c.is_empty() and c.corrupt:_report("route",ERR_FILE_CORRUPT)
	last_error=OK if c.is_empty() or (not c.corrupt and not _route.future) else ERR_FILE_CORRUPT
	if card_number and last_error==OK and not book.get("cast_v1",false) and not _journal.future and not films.catalog.future and not c.notes.future and not _run.is_empty():
		_recover_cast()

# Per-film history. A public completion stamp or a menu jump is never evidence
# of having met the optional visitor at the enlarger.
func _recover_cast():
	var seen:={}
	var main:Dictionary=_run.main
	var ch:=int(main.chapter)
	if ch>1 or (ch==1 and int(main.section)>1 and int(main.entry)==1):
		seen["met:mutsumi"]=true
		seen["met:sakiko"]=true
	if ch>2 or (ch==2 and int(main.section)>1 and int(main.entry)==1) or has_mark("film_return_prop"):
		seen["met:tomori"]=true
	if ch>5 or (ch==5 and int(main.section)>1 and int(main.entry)==1) or has_mark("soyo_musicbox"):
		seen["met:soyo"]=true
	if has_mark("taki_portrait") or _album.has_photo("taki_portrait"):seen["met:taki"]=true
	for run in [main,_run.side]:
		if run.is_empty():continue
		var stops:Array=run.get("past",[]).duplicate()
		stops.push_front(run)
		for stop in stops:
			var d:Dictionary=stop.data
			var flags=d.get("flags",{})
			match int(stop.chapter):
				1:
					if flags is Dictionary and (flags.get("sun_pose")==true or flags.get("portrait")==true):
						seen["met:mutsumi"]=true
					if flags is Dictionary and (flags.get("sakiko_left")==true or flags.get("left_set")==true):
						seen["met:sakiko"]=true
				2:
					if flags is Dictionary and flags.get("power_cut")==true:seen["met:tomori"]=true
				4:
					var box=d.get("glasshouse",{})
					if box is Dictionary and box.get("held")==true:seen["met:mutsumi"]=true
				5:
					var music=d.get("music",{})
					if music is Dictionary and music.get("invited")==true:seen["met:soyo"]=true
					var voices=d.get("voices",{})
					if voices is Dictionary and voices.get("5.foyer")==true:seen["met:soyo"]=true
				7:
					var roll=d.get("taki_roll",{})
					if roll is Dictionary and (roll.get("asked")==true or roll.get("done")==true):
						seen["met:taki"]=true
	if not seen.is_empty():_collect("","",{},seen)

func reunion_count()->int:
	var total:=0
	for role in CAST:
		if logbook.has(role):total+=1
	return total

func _private(marks:Dictionary,shots:Dictionary)->Dictionary:
	var flags:={}
	for key in marks:
		if key in FLAGS or key in MEMORIES or CAST.has(key):flags[key]=true
	return {"marks":flags,"photos":shots,"cast_v1":true}

func select_film(number:int)->bool:
	if not films.activate(number):return _report("reels",films.error)
	_load_card()
	return true

func delete_film(number:int)->bool:
	var was_current:=card_number==number
	if not films.remove(number):return _report("reels",films.error)
	if was_current:_load_card()
	return true

func save_as(number:int)->bool:
	if not started or not card_number:return _report("route",ERR_UNCONFIGURED)
	if number==card_number:return _save_route(_run,true)
	var r:=_run.duplicate()
	r.saved_at=Time.get_datetime_string_from_system(false,true)
	if not films.create(number,r,_private(logbook,_album.records),films.current().slide):return _report("reels",films.error)
	_load_card()
	return true

var path := DEFAULT_PATH
var no_disk := true
var items:Array = []
var logbook := {}
var prefs := {}
var keys := {}
var last_error := OK
var _ids := {}
var _journal:Store
var _route:Store
var _options:Store
var _album:Album
var _times := {}
var _pending := []
var _run := {}
var generation:int:
	get:return _journal.generation if _journal else 0
var chapter:int:
	get:return int(_slot().get("chapter",1))
var section:int:
	get:return int(_slot().get("section",1))
var started:bool:
	get:return bool(_slot().get("active",false))
var replay:bool:
	get:return not _run.get("side",{}).is_empty()
var cleared:bool:
	get:return has_mark("ACH_MAIN_08")
var cats_bitmask:int:
	get:
		var mask := 0
		for n in 8:
			if has_mark("raana:%02d" % (n+1)):mask |= 1 << n
		return mask
var keycap_mask:int:
	get:return int(has_mark("pedal")) | (int(has_mark("valve")) << 1) | (int(has_mark("dolly")) << 2)

func setup(sim:bool=false, area:String=DEFAULT_PATH):
	path = area
	no_disk = sim
	last_error = OK
	items = Store.json_value(FileAccess.get_file_as_string("res://awards.json"))
	for award in items:
		if award.id=="ACH_SKILL_04":
			award.hint=preload("res://wording.gd").text("award.ACH_SKILL_04.hint")
	_ids.clear()
	for i in items.size():_ids[items[i].id] = i
	_journal = Store.new(path,"journal",sim,_valid_journal)
	_options = Store.new(path.path_join("options"),"options",sim,_valid_options)
	var book := _journal.load_best()
	logbook = {}
	_times = {}
	_pending = []
	for id in book.get("marks",{}):
		if id in FLAGS or id in MEMORIES or CAST.has(id) or _ids.has(id):logbook[id] = true
	for id in book.get("times",{}):
		if _ids.has(id) and logbook.has(id):_times[id] = book.times[id]
	for id in book.get("pending",[]):
		if _ids.has(id) and logbook.has(id) and id not in _pending:_pending.append(id)
	_public={}
	for name in logbook:
		if _ids.has(name):_public[name]=true
	_original=_private(logbook,book.get("photos",{}))
	_original.cast_v1=book.get("cast_v1",false)
	films=Films.new(path,sim,_valid_route,_original)
	_load_card()
	if films.error!=OK:_report("reels",films.error)
	var options := _options.load_best()
	var defaults := Controls.new()
	prefs = defaults.prefs.duplicate()
	keys = Controls.DEFAULTS.duplicate()
	if not options.is_empty():
		for name in prefs:
			if options.prefs.has(name):
				var value = options.prefs[name]
				prefs[name] = int(value) if typeof(prefs[name]) == TYPE_INT else value
		for name in keys:
			keys[name] = int(Controls.config_key(options.keys,name))
		Controls.migrate_defaults(keys,2 if options.get("layout_version",1)==2 else 1)
	for bank in [_journal,_route,_options,films.catalog]:
		if bank.future:_report(bank.kind,ERR_UNAVAILABLE)

	# Older saves tracked a cabinet score, but had no medal. Only accept
	# an actual chapter-one score in an intact, readable story/replay slot.
	if not _journal.future and not _route.future and not logbook.has("ACH_GAG_03"):
		for slot in [_run.main,_run.get("side",{})]:
			if slot.get("chapter",0)!=1:continue
			var state=slot.get("data",{}).get("flags",{})
			if state is Dictionary and _integer(state.get("midway_best"),99991,99999):
				mark("arcade_crown")
				break

func health() -> Dictionary:
	var fallback:Array[String] = []
	var readonly:Array[String] = []
	for bank in [_journal,_route,_options,films.catalog]:
		if bank.recovered:fallback.append(bank.kind)
		if bank.future:readonly.append(bank.kind)
	return {"recovered":fallback,"read_only":readonly,"missing":_album.missing.duplicate(),"last_error":last_error}

func _report(domain:String, code:int) -> bool:
	last_error = code
	if code != OK:storage_failed.emit(domain,code)
	return false

static func _valid_journal(data:Dictionary) -> bool:
	if not data.get("marks") is Dictionary or not data.get("times") is Dictionary:return false
	if not data.get("pending") is Array or not data.get("photos") is Dictionary:return false
	for id in data.marks:
		if not id is String or not data.marks[id] is bool or not data.marks[id]:return false
	for id in data.pending:
		if not id is String:return false
	for stamp_time in data.times.values():
		if not stamp_time is String:return false
	return Album.valid_metadata(data.photos)

# Incidental speech belongs to this playthrough, never to global unlocks.
func heard(id:String)->bool:
	return id!="" and _slot().get("heard",{}).has(id)

func note_voice(id:String):
	if id.is_empty() or heard(id) or not started:return
	var slot:=_slot().duplicate()
	var log:Dictionary=slot.get("heard",{}).duplicate()
	log[id]=true
	slot.heard=log
	var trial:=_run.duplicate()
	trial["side" if replay else "main"]=slot
	_save_route(trial)

func has_mark(id:String) -> bool:
	if id.begins_with("album:"):return _album.has_photo(id.substr(6))
	return logbook.has(id)

func state(i:int) -> Array:
	if i < 0 or i >= items.size():return []
	var a:Dictionary = items[i]
	return [a.title,a.after,a.emphasis] if logbook.has(a.id) else ["？？？",a.hint,false]

func unlocked_at(id:String) -> String:
	return _times.get(id,"")

func pop_toast() -> Array:
	if _pending.is_empty():return []
	var rest := _pending.duplicate()
	var key = rest.pop_front()
	if not _save_book(logbook,_times,rest,_album.records):return []
	return state(_ids[key])

func _save_book(marks:Dictionary,times:Dictionary,pending:Array,shots:Dictionary) -> bool:
	var shared:={}
	for id in marks:
		if _ids.has(id):shared[id]=true
	var local:=_private(marks,shots)
	var c:=films.current()
	var legacy:bool=not c.is_empty() and c.token==Films.LEGACY
	var old:Dictionary=local if legacy else _original
	var global_book:={"marks":old.marks.merged(shared),"times":times,"pending":pending,"photos":old.photos,"cast_v1":old.get("cast_v1",false)}
	# Global generations contain only trophies plus any historical unslotted record.
	# A new game cannot inherit unslotted photos or progress from another playthrough.
	var changed:bool=not c.is_empty() and not legacy and c.local!=local
	if _journal.future:return _report("journal",ERR_UNAVAILABLE)
	if changed and not c.notes.save(local):return _report("private",c.notes.error)
	if not _journal.save(global_book):
		if changed:c.notes.save(c.local)
		return _report("journal",_journal.error)
	if not c.is_empty():c.local=local
	if legacy:
		_original=local
		films.old_private=local
	_public=shared
	logbook = marks
	_times = times
	_pending = pending
	last_error = OK
	return true

func _collect(id:String="", key:String="", meta:Dictionary={},historical:Dictionary={}) -> bool:
	var marks := logbook.merged(historical)
	var pending := _pending.duplicate()
	var times := _times.duplicate()
	var shots := _album.records.duplicate()
	var gained:Array[String] = []
	if key != "":shots[key] = meta
	if id != "":marks[id] = true
	if (marks.has("pedal") or marks.has("dolly")) and marks.has("valve"):marks["ACH_GAG_01"] = true
	if marks.has("arcade_crown"):marks["ACH_GAG_03"]=true
	if CAST.keys().all(func(k):return marks.has(k)):marks["ACH_GAG_05"]=true
	if CATS.all(func(n):return marks.has(n)):marks["ACH_EXPLORE_01"] = true
	if _album.usable_count() + int(key in Album.SPOTS) >= 5:marks["ACH_EXPLORE_06"] = true
	for name in marks:
		if not _ids.has(name) or logbook.has(name):continue
		times[name] = Time.get_datetime_string_from_system(true)+"Z"
		pending.append(name)
		gained.append(name)
	if not _save_book(marks,times,pending,shots):return false
	if key != "":_album.commit(key,meta)
	for name in gained:unlocked.emit(name)
	return true

func mark(id:String) -> bool:
	if CAST.has(id) and (not started or card_number==0 or chapter not in CAST[id]):return false
	if logbook.has(id) or id in GROUPS or (id not in FLAGS and id not in MEMORIES and not CAST.has(id) and not _ids.has(id)):return false
	# A replay from the last metres is valid for pictures, never for a clean full run.
	if replay and FULL_RUN.has(id) and (chapter != FULL_RUN[id] or int(_slot().entry) != 1):return false
	return _collect(id)

func stamp(id:String) -> bool:
	return mark(id)

func _store_image(key:String,image:Image,subject:String="") -> bool:
	if _journal.future:return _report("journal",ERR_UNAVAILABLE)
	var meta := _album.prepare(key,image)
	if meta.is_empty():
		if _album.error != OK:_report("album",_album.error)
		return false
	# A portrait tag belongs to the same atomic write as the photograph.
	# Never advertise a subject when writing the negative failed.
	if not subject.is_empty():meta["subject"]=subject
	return _collect("",key,meta)

func free_print(ch:int,image:Image,cast_key:String="")->bool:
	if ch<1 or ch>8:return false
	return _store_image("snap-%02d-%08d"%[ch,_album.serial+1],image,cast_key)

func photo(key:String,image:Image) -> bool:
	if key not in Album.SPOTS:return false
	return _store_image(key,image)

func album_obj(key:String,image:Image) -> bool:
	if key not in Album.NEGATIVES and key not in Album.MEMENTOS:return false
	return _store_image(key,image)

func album_prints(limit:int=4) -> Array[Texture2D]:
	return _album.prints(limit)

func album_keys(include_old:bool=true) -> Array[String]:
	return _album.keys(include_old)

func album_selection(limit:int=18,through:int=8,souvenirs:bool=true) -> Array[String]:
	return _album.selection(limit,through,souvenirs)

func chapter_collection(ch:int)->Dictionary:
	if ch<1 or ch>8:return {}
	var keepsakes:=0
	var available:=0
	for i in MEMORIES.size():
		# Two independent memories in the sixth film. The pier recalls them.
		if ch!=8 and MEMORY_CHAPTERS[i]!=ch:continue
		available+=1
		if has_mark(MEMORIES[i]):keepsakes+=1
	var photographs:=0
	for id in _album.records:
		if Album.chapter_of(id)==ch and _album.has_photo(id):photographs+=1
	return {"guitar":bool(cats_bitmask&(1<<(ch-1))),"found":keepsakes,"total":available,"photos":photographs}

func story_print(id:String)->bool:
	if not has_mark(id):return false
	if id not in ["ACH_MAIN_05","ACH_MAIN_08"]:return true
	# Completion medals are global. Only a campaign that actually reached
	# these story beats can supply the corresponding photographic prints.
	if not card_number:return false
	if film_token==Films.LEGACY:return true
	if id=="ACH_MAIN_05":return int(_run.main.chapter)>5
	return int(_run.main.chapter)==8 and (not _run.main.active or _album.has_photo("08:selfie"))

func album_info(key:String) -> Dictionary:
	return _album.info(key)

func album_texture(key:String) -> Texture2D:
	return _album.texture(key)

static func _integer(value, low:int, high:int) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and value >= low and value <= high and int(value) == value

static func _plain(value, depth:int=0) -> bool:
	if depth > 18:return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:return true
		TYPE_INT:return value >= -9007199254740991 and value <= 9007199254740991
		TYPE_FLOAT:return is_finite(value)
		TYPE_ARRAY:
			for v in value:
				if not _plain(v,depth+1):return false
		TYPE_DICTIONARY:
			for key in value:
				if not key is String or not _plain(value[key],depth+1):return false
		_:return false
	return true

static func _valid_stop(slot:Dictionary) -> bool:
	if not _integer(slot.get("chapter"),1,8) or not _integer(slot.get("section"),1,4):return false
	if not _integer(slot.get("entry"),1,4) or not slot.get("active") is bool:return false
	return slot.get("data") is Dictionary and _plain(slot.data)

const REWIND_LIMIT:=4
static func _valid_slot(slot:Dictionary)->bool:
	if not _valid_stop(slot):return false
	if not slot.get("heard",{}) is Dictionary or not _plain(slot.get("heard",{})):return false
	var history=slot.get("past",[])
	if not history is Array or history.size()>REWIND_LIMIT:return false
	for stop in history:
		if not stop is Dictionary or stop.has("past") or not _valid_stop(stop) or not stop.active:return false
	return true

static func _valid_route(d:Dictionary) -> bool:
	if not d.get("main") is Dictionary or not _valid_slot(d.main) or not d.get("side") is Dictionary:return false
	return d.side.is_empty() or (_valid_slot(d.side) and d.side.active)

static func _empty_slot(active:bool, ch:int=1, part:int=1) -> Dictionary:
	return {"active":active,"chapter":ch,"section":part,"entry":part,"data":{}}

func _slot() -> Dictionary:
	return _run.side if replay else _run.get("main",{})

func _save_route(data:Dictionary,manual:=false) -> bool:
	if not card_number:
		var fresh:=data.duplicate()
		fresh.saved_at=Time.get_datetime_string_from_system(false,true)
		if not films.create(films.first_empty(),fresh,_private(logbook,_album.records)):return _report("reels",films.error)
		_load_card()
		return true
	if not manual and _run.main==data.main and _run.side==data.side:return true
	var record:=data.duplicate()
	record.saved_at=Time.get_datetime_string_from_system(false,true)
	if not _route.save(record):return _report("route",_route.error)
	_run=record
	films.cards[card_number].run=record
	last_error=OK
	return true

func new_game(number:=0) -> bool:
	if number==0:number=films.first_empty()
	if number==0:return _report("reels",ERR_ALREADY_IN_USE)
	var first:={"main":_empty_slot(true),"side":{},"saved_at":Time.get_datetime_string_from_system(false,true)}
	if not films.create(number,first,{"marks":{},"photos":{},"cast_v1":true}):return _report("reels",films.error)
	_load_card()
	return true

func start_replay(ch:int, part:int=1) -> bool:
	if not cleared or ch < 1 or ch > 8 or part < 1 or part > 4:return false
	return _save_route({"main":_run.main,"side":_empty_slot(true,ch,part)})

func leave_replay() -> bool:
	if not replay:return false
	return _save_route({"main":_run.main,"side":{}})

# Never move settings, permanent photographs, achievements, or another
# playthrough into the route history. Frequent autosaves at one stop replace
# its checkpoint without evicting the previous playable section.
func _remember(slot:Dictionary):
	var current:=_slot().duplicate()
	if not current.get("active",false):return
	var history:Array=current.get("past",[]).duplicate()
	current.erase("past")
	history.push_front(current)
	if history.size()>REWIND_LIMIT:history.pop_back()
	slot.past=history

func previous_stop()->Vector2i:
	var stops:Array=_slot().get("past",[])
	if not started or stops.is_empty():return Vector2i.ZERO
	return Vector2i(int(stops[0].chapter),int(stops[0].section))

func step_back()->bool:
	if previous_stop()==Vector2i.ZERO:return false
	var stops:Array=_slot().past.duplicate()
	var slot:Dictionary=stops.pop_front().duplicate()
	slot.heard=_slot().get("heard",{}).duplicate()
	if not stops.is_empty():slot.past=stops
	var trial:=_run.duplicate()
	trial["side" if replay else "main"]=slot
	return _save_route(trial)

func checkpoint(part:int, data:Dictionary={}) -> bool:
	if part < 1 or part > 4 or not _plain(data):return false
	if not started and chapter == 8 and cleared:return false
	var slot := _slot().duplicate()
	if int(slot.section)!=part:_remember(slot)
	slot.active = true
	slot.section = part
	slot.data = data.duplicate(true)
	var trial := _run.duplicate()
	trial["side" if replay else "main"] = slot
	return _save_route(trial)

func resume_state() -> Dictionary:
	return _slot().get("data",{}).duplicate(true)

func advance() -> int:
	# Stamp before moving the break. If interrupted, the old chapter can finish again safely.
	if not started:return 0
	var award := "ACH_MAIN_%02d" % chapter
	if not has_mark(award) and not mark(award):return -1
	if replay:return 0 if leave_replay() else -1
	var next := chapter + 1
	var slot := _empty_slot(next <= 8,mini(8,next),4 if next > 8 else 1)
	slot.heard=_run.main.get("heard",{}).duplicate()
	if next<=8:_remember(slot)
	if not _save_route({"main":slot,"side":{}}):return -1
	return 0 if next > 8 else next

static func _valid_options(d:Dictionary) -> bool:
	if not d.get("prefs") is Dictionary or not d.get("keys") is Dictionary:return false
	var baseline := Controls.new()
	for name in baseline.prefs:
		if not d.prefs.has(name):continue
		var v = d.prefs[name]
		match typeof(baseline.prefs[name]):
			TYPE_BOOL:
				if not v is bool:return false
			TYPE_INT:
				if not _integer(v,0,4):return false
			TYPE_FLOAT:
				if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or v < 0 or v > 10:return false
				if name == "speed" and v <= 0:return false
	var used := {}
	for action in Controls.DEFAULTS:
		var k = Controls.config_key(d.keys,action)
		if not _integer(k,-9,0x01ffffff) or k == 0 or k == KEY_F11:return false
		if (action == "pause") != (k == KEY_ESCAPE) or used.has(int(k)):return false
		used[int(k)] = true
	return true

func save_settings(settings:Dictionary, layout:Dictionary={}) -> bool:
	var merged := prefs.duplicate()
	var bindings := keys.duplicate()
	for name in settings:
		if merged.has(name):merged[name] = settings[name]
	for action in layout:
		if bindings.has(action):bindings[action] = layout[action]
	if not _options.save({"prefs":merged,"keys":bindings,"layout_version":2}):return _report("options",_options.error)
	keys = bindings
	prefs = merged
	last_error = OK
	return true

func assist() -> bool:
	return prefs.get("assist",false)

func set_assist(enabled:bool) -> bool:
	return save_settings({"assist":enabled})

