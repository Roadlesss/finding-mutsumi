extends RefCounted
# A transaction replaces only the older generation, after a readback of the new file.
# The envelope hashes the exact payload bytes, so decoding JSON numbers as doubles
# or changing dictionary order in a later engine release cannot invalidate a save.
const SCHEMA := 3
const LIMIT := 2097152
const LEGACY_IDS := ["ACH_MAIN_01","ACH_SKILL_01","ACH_SKILL_02","ACH_GAG_02","pedal"]
var prefix := ""
var kind := ""
var sim := true
var generation := 0
var error := OK
var future := false
var recovered := false
var legacy := false
var check: Callable
var previous := ""

func _init(location:String, slot:String, memory_only:bool, validate:Callable):
	prefix = location
	kind = slot
	sim = memory_only
	check = validate

static func json_value(text:String):
	var json := JSON.new()
	if json.parse(text) != OK:return null
	return json.data

static func write_file(dest:String, bytes:PackedByteArray) -> Error:
	var final := ProjectSettings.globalize_path(dest)
	var parent := final.get_base_dir()
	while not DirAccess.dir_exists_absolute(parent):
		if FileAccess.file_exists(parent):return ERR_FILE_BAD_PATH
		var higher := parent.get_base_dir()
		if higher == parent:return ERR_FILE_BAD_PATH
		parent = higher
	var e := DirAccess.make_dir_recursive_absolute(final.get_base_dir())
	if e != OK:return e
	var temp := final + ".writing"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if not f:return FileAccess.get_open_error()
	f.store_buffer(bytes)
	f.flush()
	e = f.get_error()
	f.close()
	if e != OK:return e
	if FileAccess.get_file_as_bytes(temp) != bytes:return ERR_FILE_CORRUPT
	return DirAccess.rename_absolute(temp,final)

func _hash(index:int, text:String) -> String:
	return ("%s|%d|%d|" % [kind,SCHEMA,index] + text).sha256_text()

func _decode(file:String) -> Dictionary:
	var f := FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length() > LIMIT:return {}
	var d = json_value(f.get_as_text())
	f.close()
	if not d is Dictionary or typeof(d.get("generation")) not in [TYPE_INT,TYPE_FLOAT]:return {}
	if not is_finite(d.generation) or d.generation < 1 or d.generation > 9e15 or d.generation != int(d.generation):return {}
	var index := int(d.generation)
	if kind == "journal" and d.get("schema") is String and d.schema == "M1.1":
		if not d.get("items") is Array or JSON.stringify([index,d.items]).sha256_text() != d.get("hash"):return {}
		var marks := {}
		for id in d.items:
			if id in LEGACY_IDS:marks[id] = true
		return {"generation":index,"body":{"marks":marks,"pending":[],"photos":{},"times":{}},"legacy":true}
	if typeof(d.get("schema")) not in [TYPE_FLOAT,TYPE_INT] or d.get("source") != kind:return {}
	if d.schema > SCHEMA:
		future = true
		return {}
	if d.schema != SCHEMA or not d.get("payload") is String:return {}
	if _hash(index,d.payload) != d.get("hash"):return {}
	var payload = json_value(d.payload)
	if not payload is Dictionary or not check.call(payload):return {}
	return {"generation":index,"body":payload,"legacy":false}

func load_best() -> Dictionary:
	if sim:return {}
	var data := {}
	for i in 2:
		var file := "%s.%d.json" % [prefix,i]
		if not FileAccess.file_exists(file):continue
		var d := _decode(file)
		if d.is_empty() or int(d.generation)%2 != i:
			recovered = true
			continue
		if d.generation > generation:
			generation = d.generation
			legacy = d.legacy
			data = d.body
	if generation and not legacy:previous = JSON.stringify(data,"",true,true)
	return data

func save(body:Dictionary) -> bool:
	error = OK
	if future:
		error = ERR_UNAVAILABLE
		return false
	if not check.call(body):
		error = ERR_INVALID_DATA
		return false
	var text := JSON.stringify(body,"",true,true)
	if text == previous:return true
	var idx := generation + 1
	if not sim:
		var payload := {"schema":SCHEMA,"source":kind,"generation":idx,"payload":text,"hash":_hash(idx,text)}
		var bytes := JSON.stringify(payload).to_utf8_buffer()
		if bytes.size() > LIMIT:
			error = ERR_OUT_OF_MEMORY
			return false
		error = write_file("%s.%d.json" % [prefix,idx%2],bytes)
		if error != OK:return false
	generation = idx
	previous = text
	legacy = false
	return true

