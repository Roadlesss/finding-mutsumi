extends RefCounted
# Only these actual camera triggers count. Story frames never enter the active reel.
const Store := preload("res://profile/store.gd")
const SPOTS := ["01-1","01-3","03-4","04-1","04-3","05-4","02-1","08-1","08-2","08:selfie"]
# These scene prints live in the journal without counting as free shutters or old strips.
const MEMENTOS := {"anon_memento":1,"tea:04":4,"taki_portrait":7}
const NEGATIVES := ["08:old:dressing","08:old:window","08:old:school","08:old:cucumber"]
const LIMIT := 64 * 1024 * 1024
var folder := ""
var sim := true
var records := {}
var memory := {}
var error := OK
var serial := 0
var missing:Array[String] = []
var textures := {}

static func candid(key:String)->bool:
	if key.length()!=16 or not key.begins_with("snap-") or key[7]!="-":return false
	var ch=key.substr(5,2)
	var serial_text=key.substr(8)
	return ch in ["01","02","03","04","05","06","07","08"] and serial_text.is_valid_int() and int(serial_text)>0 and serial_text=="%08d"%int(serial_text)

static func valid_metadata(data:Dictionary) -> bool:
	for key in data:
		if key not in SPOTS and key not in NEGATIVES and key not in MEMENTOS and not candid(key):return false
		var m = data[key]
		if not m is Dictionary or not m.get("utc") is String or not m.get("digest") is String:return false
		if m.digest.length() != 64 or not m.digest.is_valid_hex_number(false):return false
		for k in ["width","height","n"]:
			if typeof(m.get(k)) not in [TYPE_FLOAT,TYPE_INT] or m[k] <= 0 or m[k] != int(m[k]):return false
		if m.width > 16384 or m.height > 16384 or m.width*m.height > 36000000:return false
	return true

func _init(location:String, memory_only:bool, index:Dictionary):
	folder = location
	sim = memory_only
	records = index.duplicate(true)
	for key in records:
		var m:Dictionary = records[key]
		for k in ["width","height","n"]:m[k] = int(m[k])
		serial = maxi(serial,m.n)
		# A missing shot is retakable. Never revoke an earned award.
		if not sim and _file_bytes(m.digest).is_empty():missing.append(key)

func _file(digest:String) -> String:
	return folder.path_join(digest+".jpg")

static func _checksum(buffer:PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(buffer)
	return hash.finish().hex_encode()

func _file_bytes(digest:String) -> PackedByteArray:
	if sim:return memory.get(digest,PackedByteArray())
	var f := FileAccess.open(_file(digest),FileAccess.READ)
	if not f or f.get_length() == 0 or f.get_length() > LIMIT:return PackedByteArray()
	var bytes := f.get_buffer(f.get_length())
	f.close()
	return bytes if _checksum(bytes) == digest else PackedByteArray()

func has_photo(key:String) -> bool:
	return records.has(key) and key not in missing

func usable_count() -> int:
	var n := 0
	for key in SPOTS:
		if has_photo(key):n += 1
	return n

func keys(include_old:bool=true) -> Array[String]:
	var ordered:Array[String] = []
	for k in SPOTS:
		if has_photo(k):ordered.append(k)
	if include_old:
		var snaps:Array[String]=[]
		for k in records:
			if candid(k) and has_photo(k):snaps.append(k)
		snaps.sort_custom(func(a,b):return records[a].n>records[b].n)
		ordered.append_array(snaps)
		for k in MEMENTOS:
			if has_photo(k):ordered.append(k)
		for k in NEGATIVES:
			if has_photo(k):ordered.append(k)
	return ordered

# The public film roll, reward counter and montage have distinct inclusion rules.
# Pick identifiers first, then load only the chosen textures in the scene.
static func chapter_of(key:String)->int:
	if MEMENTOS.has(key):return int(MEMENTOS[key])
	if key in SPOTS:return int(key.left(2))
	if candid(key):return int(key.substr(5,2))
	return 0

func _newer(a:String,b:String)->bool:
	var x:int=records[a].n
	var y:int=records[b].n
	return x>y if x!=y else a<b

func _pick(candidates:Array,digests:Dictionary,chosen:Array[String])->bool:
	while not candidates.is_empty():
		var key:String=candidates.pop_back()
		var digest:String=records[key].digest
		if digests.has(digest):continue
		digests[digest]=true
		chosen.append(key)
		return true
	return false

func selection(limit:int,through:int,souvenirs:bool)->Array[String]:
	var result:Array[String]=[]
	if limit<1 or through<1:return result
	var last:=mini(through,8)
	var digests:={}
	var rolls:={}
	var fixed:=[]
	var memories:=[]
	for key in records:
		var chapter:=chapter_of(key)
		if not chapter or chapter>last or key=="08:selfie" or not has_photo(key):continue
		if MEMENTOS.has(key):
			if souvenirs:memories.append(key)
		elif key in SPOTS:fixed.append(key)
		else:
			if not rolls.has(chapter):rolls[chapter]=[]
			rolls[chapter].append(key)
	# The gallery owns old negatives and the previous ending. Neither is a fresh shot.
	for group in [memories,fixed]:
		group.sort_custom(_newer)
		group.reverse()
	for bin0 in rolls.values():
		bin0.sort_custom(_newer)
		bin0.reverse()
	while result.size()<limit and _pick(memories,digests,result):pass
	# Recent chapters get a turn first on a short clothesline. On a long credits
	# reel keep one candid per visited chapter before filling with story prints.
	while result.size()<limit:
		var before:=result.size()
		for ch in range(last,0,-1):
			if rolls.has(ch):_pick(rolls[ch],digests,result)
			if result.size()>=limit:break
		if souvenirs or result.size()==before:
			while result.size()<limit and _pick(fixed,digests,result):pass
		if before==result.size():break
	result.sort_custom(_newer)
	result.reverse()
	return result

func info(key:String) -> Dictionary:
	if not has_photo(key):return {}
	var m:Dictionary = records[key]
	var info0:={"key":key,"old":key in NEGATIVES,"width":m.width,"height":m.height,"utc":m.utc}
	if m.get("subject") is String:info0["subject"]=m.subject
	return info0

func texture(key:String) -> Texture2D:
	if not has_photo(key):return null
	if textures.has(key):
		var cached = textures[key].get_ref()
		if cached:return cached
	var m:Dictionary = records[key]
	var bytes := _file_bytes(m.digest)
	var img := Image.new()
	if bytes.is_empty() or img.load_jpg_from_buffer(bytes) != OK or img.get_size() != Vector2i(m.width,m.height):
		missing.append(key)
		return null
	var tex := ImageTexture.create_from_image(img)
	textures[key] = weakref(tex)
	return tex

func prints(limit:int=4) -> Array[Texture2D]:
	var ordered := keys(false)
	ordered.sort_custom(func(a,b):return records[a].n > records[b].n)
	var result:Array[Texture2D] = []
	for key in ordered:
		if result.size() >= limit:break
		var tex := texture(key)
		if tex:result.append(tex)
	return result

func prepare(key:String, source:Image) -> Dictionary:
	error = OK
	if has_photo(key) or not source or source.is_empty() or source.is_compressed():return {}
	if key not in SPOTS and key not in NEGATIVES and key not in MEMENTOS and not candid(key):return {}
	var w := source.get_width()
	var h := source.get_height()
	if w > 16384 or h > 16384 or w*h > 36000000:return {}
	var img := source
	if source.get_format() != Image.FORMAT_RGB8:
		img = source.duplicate()
		var linear := img.get_format() in [Image.FORMAT_RGBAH, Image.FORMAT_RGBAF, Image.FORMAT_RGBF, Image.FORMAT_RGBH]
		img.convert(Image.FORMAT_RGB8)
		if linear:img.linear_to_srgb()
	var bytes := img.save_jpg_to_buffer(.98)
	if bytes.is_empty() or bytes.size() > LIMIT:
		error = ERR_CANT_CREATE
		return {}
	var digest := _checksum(bytes)
	if sim:memory[digest] = bytes
	elif _file_bytes(digest).is_empty():
		error = Store.write_file(_file(digest),bytes)
		if error != OK:return {}
	return {"utc":Time.get_datetime_string_from_system(true)+"Z","width":w,"height":h,"digest":digest,"n":serial+1}

func commit(key:String, metadata:Dictionary):
	records[key] = metadata
	serial = int(metadata.n)
	missing.erase(key)
	textures.erase(key)

