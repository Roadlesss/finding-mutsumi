extends RefCounted

# An opaque, static shell only needs one depth submission for a given light.
# Its visible mesh still owns all of its material slots. There is one local
# child per shell: the rack downstairs and the rack behind glass can share
# immutable vertex data, but no transform, visibility or culling boundary.
const FIXED=["CabinetTV","Bandstand","Marconi","Orpheum","Console","Replay",
	"Transit","Tulip","Gate","OneSheet","Drape","FogPlant","Pedal"]
const PLATES=[preload("res://prologue/millwork.gdshader"),
	preload("res://set/fittings.gdshader"),preload("res://prologue/lido/lacquer.gdshader")]
const TAG=&"_stationary_cast"
const LINK=&"_stationary_shell"
const MODE=&"_stationary_mode"
const WAIT=&"_stationary_pending"
const FILE="res://prologue/StageDepth.bin"
const EXPANDED:=22650576
const DIGEST="c6505cf0ad2fb35a18c80fc9c84cc8fd302650227aae43e0ae5fe03cd23f210b"
const SOURCES={
	"res://actors/wardrobe/lot15.cast":"0ae359f8987de25ee17d371e5838425cc6c9613273988ed9f949a919d307f645",
	"res://set/maritime.case":"d9e545272aafe6aecc95912bee54d6473f8b4f3df938d0f699dd480108e71cb0"}
static var ink:StandardMaterial3D
static var worker:=-1
static var baked:Dictionary={}
static var source_ok:=false
static var warm_ms:=.0

# Verification and decompression start on a worker, never on a camera tick.
# No scene nodes or rendering resources are accessed by the worker. A stale
# cache leaves every original shadow intact, including during a late load.
static func _static_init():
	if "--no-shadow-cast" in OS.get_cmdline_user_args():return
	worker=WorkerThreadPool.add_task(_check_file,false,"Stage depth")

static func _check_file():
	var began:=Time.get_ticks_usec()
	if not FileAccess.file_exists(FILE):return
	for path in SOURCES:
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=SOURCES[path]:return
	var data:=FileAccess.get_file_as_bytes(FILE)
	if data.size()!=6530407 or data.decode_u32(0)!=EXPANDED:return
	var checksum:=HashingContext.new()
	checksum.start(HashingContext.HASH_SHA256)
	checksum.update(data)
	if checksum.finish().hex_encode()!=DIGEST:return
	var bytes:=data.slice(4).decompress(EXPANDED,FileAccess.COMPRESSION_ZSTD)
	if bytes.size()!=EXPANDED:return
	var records=bytes_to_var(bytes)
	if not records is Dictionary or records.size()!=FIXED.size():return
	for k in FIXED:
		if not records.has(k) or not (records[k] is Array and records[k].size()==2):return
	baked=records
	source_ok=true
	warm_ms=(Time.get_ticks_usec()-began)*.001

static func _resume(pending:WeakRef):
	var room:=pending.get_ref() as Node3D
	if not room or not room.has_meta(WAIT):return
	room.remove_meta(WAIT)
	if room.is_inside_tree() and not room.is_queued_for_deletion():pack(room)

static func _available()->bool:
	if worker>=0:
		if not WorkerThreadPool.is_task_completed(worker):return false
		WorkerThreadPool.wait_for_task_completion(worker)
		worker=-1
	return true

static func _cached(kind:String,plate:ArrayMesh)->ArrayMesh:
	if not source_ok or not baked.has(kind):return null
	var info:Array=baked[kind]
	var sizes:PackedInt32Array=info[0]
	if sizes.size()!=plate.get_surface_count()*2:return null
	for i in plate.get_surface_count():
		if plate.surface_get_array_len(i)!=sizes[i*2] or plate.surface_get_array_index_len(i)!=sizes[i*2+1]:return null
	if info[1] is ArrayMesh:
		return info[1] if info[1].get_aabb().is_equal_approx(plate.get_aabb()) else null
	var record:Dictionary=info[1]
	if not record.aabb.is_equal_approx(plate.get_aabb()):return null
	var model:=ArrayMesh.new()
	model.set("_surfaces",[record])
	if model.get_surface_count()!=1:return null
	if not ink:
		ink=StandardMaterial3D.new()
		ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	model.surface_set_material(0,ink)
	info[1]=model
	return model

static func _opaque(m:Material)->bool:
	if not m or m.next_pass:return false
	if m is ShaderMaterial:
		# These three finishes only sample stock and perturb fragment normals.
		# Reject any other shader, including fabric, video and moving flags.
		return m.shader in PLATES
	if not m is StandardMaterial3D:return false
	if m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or m.cull_mode!=BaseMaterial3D.CULL_DISABLED:return false
	if m.albedo_color.a<.999 or m.no_depth_test or m.proximity_fade_enabled or m.grow:return false
	return m.distance_fade_mode==BaseMaterial3D.DISTANCE_FADE_DISABLED and m.billboard_mode==BaseMaterial3D.BILLBOARD_DISABLED

static func _rigid(item:MeshInstance3D)->bool:
	if item.skin or item.get_script() or item.material_overlay or item.material_override:return false
	if item.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON or item.transparency>0.:return false
	if item.visibility_range_begin>0. or item.visibility_range_end>0. or not item.visibility_parent.is_empty():return false
	var stock:=item.mesh as ArrayMesh
	if not stock or stock.get_surface_count()<2 or stock.get_blend_shape_count():return false
	for n in stock.get_surface_count():
		if item.get_surface_override_material(n) or not _opaque(stock.surface_get_material(n)):return false
		if stock.surface_get_primitive_type(n)!=Mesh.PRIMITIVE_TRIANGLES:return false
		var flags:=stock.surface_get_format(n)
		if flags&(Mesh.ARRAY_FORMAT_BONES|Mesh.ARRAY_FORMAT_WEIGHTS):return false
		if not (flags&Mesh.ARRAY_FORMAT_NORMAL) or not (flags&Mesh.ARRAY_FORMAT_INDEX):return false
	return true

# Offline builder only. The shipping path never reads vertex buffers back.
static func _depth(plate:ArrayMesh)->ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	for n in plate.get_surface_count():
		var part:=plate.surface_get_arrays(n)
		var base:=vertices.size()
		var local:PackedInt32Array=part[Mesh.ARRAY_INDEX]
		if base:
			for k in local.size():local[k]+=base
		vertices.append_array(part[Mesh.ARRAY_VERTEX])
		normals.append_array(part[Mesh.ARRAY_NORMAL])
		indices.append_array(local)
	if vertices.is_empty() or indices.is_empty() or normals.size()!=vertices.size():return null
	var joined:=[]
	joined.resize(Mesh.ARRAY_MAX)
	joined[Mesh.ARRAY_VERTEX]=vertices
	joined[Mesh.ARRAY_NORMAL]=normals
	joined[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,joined)
	if result.get_surface_count()!=1 or not result.get_aabb().is_equal_approx(plate.get_aabb()):return null
	if ink==null:
		ink=StandardMaterial3D.new()
		ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	result.surface_set_material(0,ink)
	return result

static func unpack(room:Node3D)->Dictionary:
	var removed:=0
	if is_instance_valid(room):
		if room.has_meta(WAIT):room.remove_meta(WAIT)
		for shell in room.find_children("*","MeshInstance3D",true,false):
			if not is_instance_valid(shell) or not shell.has_meta(TAG):continue
			var proxy:=instance_from_id(shell.get_meta(TAG)) as MeshInstance3D
			if proxy and proxy.get_parent()==shell and proxy.has_meta(LINK):
				shell.cast_shadow=proxy.get_meta(MODE)
				proxy.free()
			else:shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			shell.remove_meta(TAG)
			removed+=1
	return {"active":false,"removed":removed}

static func pack(room:Node3D,enabled:=true)->Dictionary:
	if not enabled or "--no-shadow-cast" in OS.get_cmdline_user_args():return unpack(room)
	var began:=Time.get_ticks_usec()
	var report:={"active":false,"built":0,"reused":0,"skipped":0,"existing":0,"before":0,"after":0,"triangles":0,"ms":0.}
	if not is_instance_valid(room) or not is_instance_valid(room.get_parent()):return report
	if not _available():
		if room.is_inside_tree() and not room.has_meta(WAIT):
			room.set_meta(WAIT,true)
			room.get_tree().process_frame.connect(_resume.bind(weakref(room)),Object.CONNECT_ONE_SHOT)
		report.pending=true
		return report
	report.verified=source_ok
	report.worker_ms=warm_ms
	if not source_ok:return report
	var atelier:=room.get_parent()
	if not ("gear" in atelier and "walk" in atelier) or atelier.walk!=room:return report
	var shelf:={}
	for kind in FIXED:
		var stock:=atelier.gear.get(kind) as ArrayMesh
		if stock:shelf[stock]=kind
	var copies:={}
	for piece in room.find_children("*","MeshInstance3D",true,false):
		var shell:=piece as MeshInstance3D
		if shell.has_meta(TAG):
			report.existing+=1
			continue
		var plate:=shell.mesh as ArrayMesh
		if not plate or not shelf.has(plate):continue
		if not _rigid(shell):
			report.skipped+=1
			continue
		var stock:=copies.get(plate) as ArrayMesh
		if not stock:
			stock=_cached(shelf[plate],plate)
			if not stock:
				report.skipped+=1
				continue
			copies[plate]=stock
			report.built+=1
		else:report.reused+=1
		var proxy:=MeshInstance3D.new()
		proxy.name="Silhouette"+str(shelf[plate])
		proxy.mesh=stock
		proxy.layers=shell.layers
		proxy.gi_mode=shell.gi_mode
		proxy.extra_cull_margin=shell.extra_cull_margin
		proxy.ignore_occlusion_culling=shell.ignore_occlusion_culling
		proxy.custom_aabb=shell.custom_aabb
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		proxy.set_meta(LINK,true)
		proxy.set_meta(MODE,shell.cast_shadow)
		shell.add_child(proxy,false,Node.INTERNAL_MODE_BACK)
		shell.set_meta(TAG,proxy.get_instance_id())
		shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		report.before+=plate.get_surface_count()
		report.after+=1
		report.triangles+=int(stock.surface_get_array_index_len(0)/3)
	report.active=report.after+report.existing>0
	report.ms=float(Time.get_ticks_usec()-began)*.001
	return report
