extends Node
## Review telemetry only. In regular play the recorder isn't installed.
const ROOT := "e:/paint/运行缓存/finding_mutsumi/phase0_16/"
static var _active:Node = null
var _origin:=0
var _last:=0
var _view:RID
var _game:Node
var _files:=[]
var _lines:=[[],[],[]]
var _gpu:=false
var _last_flush:=0
var _events:=0
var _playing:Dictionary={}

static func enabled()->bool:
	return is_instance_valid(_active)

static func attach(game:Node)->void:
	var args:=OS.get_cmdline_user_args()
	if not "--trace16" in args or enabled():return
	var dest:=""
	for a in args:
		if a.begins_with("--out="):dest=a.trim_prefix("--out=").replace("\\","/").simplify_path()
	if not dest.to_lower().begins_with(ROOT) or not OS.get_user_data_dir().replace("\\","/").simplify_path().to_lower().begins_with(ROOT):
		push_error("Review path outside the isolated profile")
		return
	var obj:=new()
	obj._game=game
	obj.process_mode=Node.PROCESS_MODE_ALWAYS
	obj.process_priority=-900
	game.add_child(obj)
	obj._open(dest)

func _open(dest:String)->void:
	_origin=Time.get_ticks_usec()
	for f in ["frames.csv","events.tsv","audio.tsv"]:
		var handle=FileAccess.open(dest+"/"+f,FileAccess.WRITE)
		if not handle:
			push_error("Unable to open telemetry "+f)
			return
		_files.append(handle)
	_files[0].store_line("frame,draw,physics,us,wall_ms,delta_ms,chapter,loading,cpu_setup_ms,cpu_view_ms,gpu_view_ms,draws,objects,primitives,nodes,vram_mb,canvas,mesh,surface,draw_pso,specialization,events")
	_files[1].store_line("us\tframe\tdraw\tphysics\tevent\tdetail")
	_files[2].store_line("us\tframe\tdraw\tevent\tfile\tsurface\tbus\tstate\treason\tplayer")
	_view=get_viewport().get_viewport_rid()
	_gpu=DisplayServer.get_name()!="headless"
	if _gpu:RenderingServer.viewport_set_measure_render_time(_view,true)
	_active=self
	mark("trace.begin",{"wall_us":_origin,"fps":Engine.max_fps,"viewport":str(get_viewport().size),"display":DisplayServer.get_name(),"audio":AudioServer.get_driver_name(),"rate":AudioServer.get_mix_rate(),"params":OS.get_cmdline_user_args()})

static func _clean(value:Variant)->String:
	return str(value).replace("\t"," ").replace("\r"," ").replace("\n"," ")

static func mark(event:String,detail:Variant="")->void:
	if not enabled():return
	var now:=Time.get_ticks_usec()
	_active._events+=1
	_active._lines[1].append("%d\t%d\t%d\t%d\t%s\t%s"%[now-_active._origin,Engine.get_process_frames(),Engine.get_frames_drawn(),Engine.get_physics_frames(),_clean(event),_clean(detail)])

static func sound(event:String,path:String,surface:String,bus:String,state:String,reason:String="",player:int=0)->void:
	if not enabled():return
	_active._lines[2].append("%d\t%d\t%d\t%s\t%s\t%s\t%s\t%s\t%s\t%d"%[Time.get_ticks_usec()-_active._origin,Engine.get_process_frames(),Engine.get_frames_drawn(),_clean(event),_clean(path),_clean(surface),_clean(bus),_clean(state),_clean(reason),player])

static func track(player:Node,key:String,path:String,surface:String)->void:
	if not enabled() or not is_instance_valid(player):return
	var id:=player.get_instance_id()
	stop(player,"replaced")
	var on_end:Callable=_active._ended.bind(id,"finished")
	var on_exit:Callable=_active._ended.bind(id,"node_exit")
	if not player.is_connected("finished",on_end):player.connect("finished",on_end)
	if not player.tree_exiting.is_connected(on_exit):player.tree_exiting.connect(on_exit)
	_active._playing[id]=[key,path,surface,str(player.get("bus"))]
	sound(key,path,surface,str(player.get("bus")),"play","",id)

static func stop(player:Node,why:String)->void:
	if enabled() and is_instance_valid(player):_active._ended(player.get_instance_id(),why)

func _ended(id:int,why:String)->void:
	if not _playing.has(id):return
	var item:Array=_playing[id]
	_playing.erase(id)
	sound(item[0],item[1],item[2],item[3],"stop",why,id)

func _process(dt:float)->void:
	if _active!=self:return
	var now:=Time.get_ticks_usec()
	var elapsed:=now-_origin
	var diff:=0 if not _last else now-_last
	_last=now
	var cpu:=0.
	var gpu:=0.
	var setup:=0.
	if _gpu:
		cpu=RenderingServer.viewport_get_measured_render_time_cpu(_view)
		gpu=RenderingServer.viewport_get_measured_render_time_gpu(_view)
		setup=RenderingServer.get_frame_setup_time_cpu()
	_lines[0].append("%d,%d,%d,%d,%.3f,%.3f,%d,%d,%.3f,%.3f,%.3f,%d,%d,%d,%d,%.2f,%d,%d,%d,%d,%d,%d"%[
		Engine.get_process_frames(),Engine.get_frames_drawn(),Engine.get_physics_frames(),elapsed,diff*.001,dt*1000.,_game.chapter,int(_game.changing),setup,cpu,gpu,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),get_tree().get_node_count(),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION),_events])
	if elapsed-_last_flush>20000000:
		_last_flush=elapsed
		_flush()

func _flush()->void:
	for i in _files.size():
		if not _lines[i].is_empty():
			_files[i].store_line("\n".join(_lines[i]))
			_lines[i].clear()
			_files[i].flush()

func _exit_tree()->void:
	if _active==self:
		for id in _playing.keys():_ended(id,"trace_end")
		mark("trace.end")
		_flush()
		for f in _files:f.close()
		_active=null
