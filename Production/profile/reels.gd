extends RefCounted
# A catalogue switches between immutable *identities*, never between file names supplied by a save.
# Route and private marks each retain their own pair of good generations. The public collection
# and preferences stay outside these four bins. On overwrite the catalogue pointer moves last.
const Store:=preload("res://profile/store.gd")
const Album:=preload("res://profile/album.gd")
const COUNT:=4
const LEGACY:="legacy"
const SIZE:=Vector2i(480,270)

var catalog:Store
var cards:={}
var selected:=0
var error:=OK
var path:String
var sim:bool
var check_route:Callable
var old_private:={}
var memory:={}
var legacy_card:Dictionary

static func _index_ok(data:Dictionary)->bool:
	var selected_index=data.get("selected")
	var slots=data.get("slots")
	if typeof(selected_index) not in [TYPE_FLOAT,TYPE_INT] or int(selected_index)!=selected_index or not slots is Dictionary:return false
	if (selected_index!=0 and not slots.has(str(int(selected_index)))) or slots.size()>COUNT:return false
	var seen:={}
	for key in slots:
		var token=slots[key]
		if not key in ["1","2","3","4"] or not token is String or seen.has(token):return false
		if token!=LEGACY and (token.length()!=32 or not token.is_valid_hex_number(false) or token.begins_with("+") or token.begins_with("-")):return false
		seen[token]=true
	return true

static func _private_ok(data:Dictionary)->bool:
	if not data.get("marks") is Dictionary or not data.get("photos") is Dictionary:return false
	for key in data.marks:
		if not key is String or not data.marks[key] is bool or not data.marks[key]:return false
	return Album.valid_metadata(data.photos)

static func _still_ok(data:Dictionary)->bool:
	return data.get("jpeg") is String and data.jpeg.length()<512000 and data.get("where") is String

static func _stop(run:Dictionary)->Dictionary:
	if run.is_empty():return {}
	return run.main if run.side.is_empty() else run.side

static func _place(run:Dictionary)->String:
	var stop:=_stop(run)
	return "%d.%d"%[int(stop.get("chapter",0)),int(stop.get("section",0))]

func _open(token:String,read:bool)->Dictionary:
	var legacy:=token==LEGACY
	var dir:=path if legacy else path.path_join("reels").path_join(token)
	var route:=Store.new(dir.path_join("route"),"route",sim,check_route)
	var notes:=Store.new(dir.path_join("private"),"private",sim,_private_ok)
	var slides:=Store.new(dir.path_join("still"),"still",sim,_still_ok)
	var run:=route.load_best() if read else {}
	var local:=old_private if legacy else (notes.load_best() if read else {})
	var slide:=slides.load_best() if read else {}
	var corrupt:bool=read and ((not legacy and (run.is_empty() or local.is_empty())) or (legacy and run.is_empty() and route.recovered))
	return {"token":token,"route":route,"notes":notes,"slides":slides,"run":run,"local":local,"slide":slide,"corrupt":corrupt}

func _init(root:String,memory_only:bool,valid:Callable,archive:Dictionary):
	path=root
	sim=memory_only
	check_route=valid
	old_private=archive
	catalog=Store.new(path.path_join("reels/index"),"reels",sim,_index_ok)
	var idx:=catalog.load_best()
	legacy_card=_open(LEGACY,true)
	if idx.is_empty():
		# Never silently walk back into a retired slot when both catalogue copies fail.
		if catalog.future or catalog.recovered:
			error=ERR_FILE_CORRUPT
			return
		if not legacy_card.run.is_empty() or not old_private.marks.is_empty() or not old_private.photos.is_empty() or legacy_card.route.future or legacy_card.corrupt:
			cards[1]=legacy_card
			selected=1
		return
	for key in idx.slots:
		var token:String=idx.slots[key]
		cards[int(key)]=legacy_card if token==LEGACY else _open(token,true)
	selected=int(idx.selected)

func current()->Dictionary:
	if selected:return cards[selected]
	if cards.is_empty() and catalog.generation==0 and not catalog.recovered and not catalog.future:return legacy_card
	return {}

func first_empty()->int:
	for i in range(1,COUNT+1):
		if not cards.has(i):return i
	return 0

func _move(next:Dictionary,to:int)->bool:
	if catalog.future or (catalog.recovered and not catalog.generation):return _fail(ERR_UNAVAILABLE)
	var slots:={}
	for i in next:slots[str(i)]=next[i].token
	if not catalog.save({"selected":to,"slots":slots}):return _fail(catalog.error)
	selected=to
	cards=next
	error=OK
	return true

func _fail(code:int)->bool:
	error=code
	return false

func _protected(card:Dictionary)->bool:
	return card.route.future or card.notes.future or card.slides.future

func writable(i:int)->bool:
	return i>=1 and i<=COUNT and not (catalog.future or (catalog.recovered and not catalog.generation)) and (not cards.has(i) or not _protected(cards[i]))

func activate(i:int)->bool:
	if not cards.has(i) or cards[i].corrupt or _protected(cards[i]):return _fail(ERR_UNAVAILABLE)
	return _move(cards,i)

func remove(i:int)->bool:
	if not cards.has(i) or not writable(i):return _fail(ERR_UNAVAILABLE)
	var next:=cards.duplicate()
	next.erase(i)
	# Keep the retired payload intact behind the previous, checksummed catalogue for recovery.
	return _move(next,0 if selected==i else selected)

func create(i:int,route_data:Dictionary,local:Dictionary,still:Dictionary={})->bool:
	if not writable(i):return _fail(ERR_UNAVAILABLE)
	var next:=cards.duplicate()
	var id:=Crypto.new().generate_random_bytes(16).hex_encode()
	if id.length()!=32:return _fail(ERR_CANT_CREATE)
	var card:=_open(id,false)
	card.run=route_data.duplicate(true)
	card.local=local.duplicate(true)
	card.slide=still.duplicate()
	if not card.route.save(card.run):return _fail(card.route.error)
	if not card.notes.save(card.local):return _fail(card.notes.error)
	if not still.is_empty() and not card.slides.save(still):return _fail(card.slides.error)
	next[i]=card
	return _move(next,i)

func label(i:int)->Dictionary:
	if not cards.has(i):return {}
	var c:Dictionary=cards[i]
	var stop:=_stop(c.run)
	var stamp:String=c.run.get("saved_at","")
	if stamp=="" and not sim:
		var file:String=c.route.prefix+".%d.json"%(c.route.generation%2)
		if FileAccess.file_exists(file):
			stamp=Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(file)+Time.get_time_zone_from_system().bias*60,true)
	return {"id":i,"active":i==selected,"chapter":int(stop.get("chapter",1)),"section":int(stop.get("section",1)),
			"time":stamp,"valid":not c.corrupt and not _protected(c),"finished":not stop.get("active",false) and int(stop.get("chapter",0))==8}

func cover(i:int)->Texture2D:
	if not cards.has(i):return null
	var c:Dictionary=cards[i]
	if c.slide.get("where","")!=_place(c.run):return null
	var img:=Image.new()
	if img.load_jpg_from_buffer(Marshalls.base64_to_raw(c.slide.jpeg))!=OK or img.get_size()!=SIZE:return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func prepare(img:Image)->Image:
	if img==null or img.is_empty() or img.get_width()<16 or img.get_height()<9:return null
	var w:=mini(img.get_width(),roundi(img.get_height()*16./9.))
	var h:=mini(img.get_height(),roundi(img.get_width()*9./16.))
	var small:=img.get_region(Rect2i((img.get_size()-Vector2i(w,h))/2,Vector2i(w,h)))
	small.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_BILINEAR)
	small.convert(Image.FORMAT_RGB8)
	return small

func photograph(token:String,img:Image)->bool:
	if not selected or cards[selected].token!=token or not writable(selected):return false
	if img==null or img.get_size()!=SIZE:return false
	var card:Dictionary=cards[selected]
	var bytes:=img.save_jpg_to_buffer(.928)
	if bytes.is_empty():return _fail(ERR_CANT_CREATE)
	var still:={"where":_place(card.run),"jpeg":Marshalls.raw_to_base64(bytes)}
	if not card.slides.save(still):return _fail(card.slides.error)
	card.slide=still
	return true
