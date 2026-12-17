extends RefCounted
const REVIEW=preload("res://set/review.gd")
# Source plates in this project are packed verbatim rather than using the
# editor's .import folder. Decode them once, on worker threads. The live
# tree, nodes already on screen and all caches are owned by the main thread.
static var warm:Dictionary={}
static var retained:Dictionary={}
static var curtain:Control
static func next_frame(share:float):
	if is_instance_valid(curtain) and curtain.is_inside_tree():
		REVIEW.mark("assemble.yield",share)
		curtain.goal=maxf(curtain.goal,.76+.20*clampf(share,.0,1.))
		await curtain.get_tree().process_frame
		REVIEW.mark("assemble.resume",share)

static var trace:bool="--trace-assets" in OS.get_cmdline_user_args()
var batch:=-1
var slots:Array=[]
var stopped:=false

static func _model(path:String,embedded:bool)->Node3D:
	var reader:=GLTFDocument.new()
	var state:=GLTFState.new()
	if embedded:state.handle_binary_image=GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	var err:=reader.append_from_buffer(FileAccess.get_file_as_bytes(path),"",state)
	if err!=OK:
		push_error("Cannot open model %s (%s)"%[path,error_string(err)])
		return null
	return reader.generate_scene(state) as Node3D

static func _texture(path:String,normal:bool,mips:bool,rgb:bool,print_cut:=false)->ImageTexture:
	var pixels:=Image.new()
	var data:=FileAccess.get_file_as_bytes(path)
	var err:Error
	match path.get_extension().to_lower():
		"png":err=pixels.load_png_from_buffer(data)
		"webp":err=pixels.load_webp_from_buffer(data)
		_:err=pixels.load_jpg_from_buffer(data)
	if err!=OK:
		push_error("Cannot read texture %s (%s)"%[path,error_string(err)])
		return null
	if rgb and pixels.get_format()==Image.FORMAT_L8:pixels.convert(Image.FORMAT_RGB8)
	if print_cut:
		if path.get_file().begins_with("standee_"):
			var rect:=pixels.get_used_rect()
			if rect.has_area():
				while rect.size.y>1:
					var bottom:=false
					for x in range(rect.position.x,rect.end.x):
						if pixels.get_pixel(x,rect.end.y-1).a>=.273:
							bottom=true
							break
					if bottom:break
					rect.size.y-=1
				pixels=pixels.get_region(rect)
		if pixels.detect_alpha()!=Image.ALPHA_NONE:pixels.fix_alpha_edges()
	if mips:pixels.generate_mipmaps(normal)
	return ImageTexture.create_from_image(pixels)

static func model(path:String,embedded:=false)->Node3D:
	var code:="e" if embedded else "m"
	if trace:print("STOCK ",code," ",path)
	var id:=code+path
	var pack:PackedScene=warm.get(id)
	if pack:
		if not REVIEW.enabled():return pack.instantiate() as Node3D
		var tic:=Time.get_ticks_usec()
		var instance:=pack.instantiate() as Node3D
		REVIEW.mark("asset.instantiate",[path,Time.get_ticks_usec()-tic])
		return instance
	if not REVIEW.enabled():return _model(path,embedded)
	var start_us:=Time.get_ticks_usec()
	var item:=_model(path,embedded)
	REVIEW.mark("asset.sync_model",[path,Time.get_ticks_usec()-start_us])
	return item

static func texture(path:String,normal:=false,mips:=true,rgb:=false,print_cut:=false)->ImageTexture:
	var code:="p" if print_cut else str(int(normal)+int(mips)*2+int(rgb)*4)
	if trace:print("STOCK ",code," ",path)
	var id:=code+path
	var t:ImageTexture=warm.get(id)
	if t:warm.erase(id)
	elif retained.has(id):t=retained[id].get_ref()
	if not t:
		var start_us:=Time.get_ticks_usec()
		t=_texture(path,normal,mips,rgb,print_cut)
		if REVIEW.enabled():REVIEW.mark("asset.sync_image",[path,Time.get_ticks_usec()-start_us])
	if t:retained[id]=weakref(t)
	return t

# Each job has exclusive ownership of one slot. Publish only after joining
# the group. Unconsumed resources are released at the end of the dissolve.
func _decode(index:int):
	if stopped:return
	var job:Array=slots[index]
	var code:String=job[0]
	var path:String=job[1]
	if code in ["m","e"]:
		var obj:=_model(path,code=="e")
		if not obj:return
		var scene:=PackedScene.new()
		var ok:=scene.pack(obj)
		obj.free()
		if ok==OK:job[2]=scene
	elif code=="p":job[2]=_texture(path,false,true,false,true)
	else:
		var bits:=code.to_int()
		job[2]=_texture(path,bool(bits&1),bool(bits&2),bool(bits&4))

func start(manifest:Array,cast_files:Dictionary):
	assert(batch==-1)
	stopped=false
	var seen:={}
	for spec:String in manifest:
		var path:="res://"+spec.substr(1)
		var id:=spec.left(1)+path
		if seen.has(id) or cast_files.has(path):continue
		seen[id]=true
		if retained.has(id) and retained[id].get_ref()!=null:continue
		slots.append([spec.left(1),path,null])
	if not slots.is_empty():
		batch=WorkerThreadPool.add_group_task(_decode,slots.size(),mini(3,slots.size()),false,"Develop plates")

func progress()->float:
	if batch<0 or WorkerThreadPool.is_group_task_completed(batch):return 1.
	return float(WorkerThreadPool.get_group_processed_element_count(batch))/float(slots.size())

func finish(cancel:=false)->bool:
	stopped=cancel
	if batch>=0:
		WorkerThreadPool.wait_for_group_task_completion(batch)
		batch=-1
	var ok:=true
	if not cancel:
		for job:Array in slots:
			if job[2]==null:
				push_error("Failed to develop "+str(job[1]))
				ok=false
			else:warm[job[0]+job[1]]=job[2]
	slots.clear()
	if not ok or cancel:warm.clear()
	return ok
