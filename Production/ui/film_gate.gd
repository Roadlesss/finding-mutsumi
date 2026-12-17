extends CanvasLayer

# One decoder per campaign. The cue code is also the filename under cinema/.
# The sidecar carries frame count and duration. Godot's Theora stream can
# report a zero length even for a valid file. No media is required for play.
const FLASH={"A1-01":0,"A1-02":0,"A2-01":1,"A6-01":2,"A6-02":0}
const TINT=[Color("fff5df"),Color("050608"),Color("ceefff")]
const HOLD=.6
const TRAIL=.15
var host
var screen:=Control.new()
var wash:=ColorRect.new()
var label:=Label.new()
var progress:=ColorRect.new()
var video:VideoStreamPlayer
var slot:=""
var active:=false
var primed:=false
var prepared_at:=0.
var length:=0.
var frame:=0.
var skip_age:=.0
var skip_key:=0
var waiting:=.0
var stalled:=.0
var previous:=.0
var finish_age:=-1.
var finished_image:TextureRect
var done:=Callable()
var modes:=[]
var resume_pause:=false
var book:Dictionary={}

func install(game):
	host=game
	layer=116
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(screen)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.resized.connect(_layout)
	screen.hide()
	screen.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(label)
	label.add_theme_font_override("font",host.signs.font)
	label.text=host.line("key.cinema.skip")
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_color_override("font_color",Color(1.,1.,1.,.87))
	label.add_theme_color_override("font_outline_color",Color(.01,.02,.04,.73))
	label.add_theme_constant_override("outline_size",4)
	screen.add_child(progress)
	progress.color=Color(.93,.96,1.,.84)
	set_process(false)
	_layout()

func _layout():
	var size:=screen.size
	# Cover 21:9, 16:10 and portrait ports without stretching the frame.
	var span:=Vector2(1920,1080)*maxf(size.x/1920.,size.y/1080.)
	for item in [video,finished_image]:
		if is_instance_valid(item):
			item.size=span.ceil()
			item.position=((size-span)*.5).floor()
	label.add_theme_font_size_override("font_size",maxi(13,roundi(size.y*.021)))
	label.size=Vector2(size.x*.29,ceil(size.y*.037))
	label.position=Vector2(size.x*.96-label.size.x,size.y*.92)
	progress.position=Vector2(size.x*.96-label.get_minimum_size().x,size.y*.962)

func _path(code:String)->String:
	if code.length()!=5 or code[0]!="A" or not code[1] in "12345678" or not code.right(3) in ["-01","-02"]:return ""
	return "res://cinema/"+code+".ogv"

func prepare(code:String)->bool:
	if active:return slot==code
	if slot==code and is_instance_valid(video):return true
	var path:=_path(code)
	if path=="":return false
	if not book.has(code):book[code]=FileAccess.file_exists(path)
	if not book[code]:return false
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<128 or f.get_buffer(4).get_string_from_ascii()!="OggS":
		book[code]=false
		return false
	f.close()
	_retire()
	var stream:=VideoStreamTheora.new()
	stream.file=path
	video=VideoStreamPlayer.new()
	video.mouse_filter=Control.MOUSE_FILTER_IGNORE
	video.expand=true
	video.loop=false
	video.volume_db=-80.
	screen.add_child(video)
	screen.move_child(video,0)
	video.stream=stream
	video.finished.connect(_eof)
	slot=code
	_layout()
	video.play()
	length=video.get_stream_length()
	var stats:=path.get_basename()+".json"
	if FileAccess.file_exists(stats):
		var data=JSON.parse_string(FileAccess.get_file_as_string(stats))
		if data is Dictionary and data.get("duration",0.) is float and float(data.duration)>.30:
			length=float(data.duration)
	prepared_at=0.
	set_process(true)
	return true

func _retire():
	if is_instance_valid(video):
		video.stop()
		video.queue_free()
		video=null
	if is_instance_valid(finished_image):
		finished_image.queue_free()
		finished_image=null
	primed=false
	slot=""
	set_process(false)

func _override_audio(parent:Node):
	for node in parent.get_children():
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D or node is AudioStreamPlayer2D:
			if node.playing and node.process_mode!=Node.PROCESS_MODE_ALWAYS:
				modes.append([weakref(node),node.process_mode])
				node.process_mode=Node.PROCESS_MODE_ALWAYS
		else:_override_audio(node)

func insert(code:String,ending:Callable)->bool:
	if active:return false
	if get_tree().paused or not prepare(code):
		if ending.is_valid():ending.call()
		return false
	done=ending
	active=true
	resume_pause=false
	skip_key=0
	skip_age=0.
	frame=0.
	waiting=0.
	previous=0.
	stalled=0.
	finish_age=-1.
	label.hide()
	progress.hide()
	_override_audio(host.foley)
	if is_instance_valid(host.live):_override_audio(host.live)
	modes.append([weakref(host.foley),host.foley.process_mode])
	host.foley.process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().paused=true
	if not host.automated:Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	if primed:_reveal()
	set_process(true)
	return true

func _reveal():
	video.paused=false
	frame=video.stream_position
	screen.show()
	_mix(0.)
	if host.automated:print("FILM PLAY ",slot," T=",frame," duration=",length)

func _mix(age:float):
	var hard:bool=FLASH.has(slot) and not host.controls.prefs.reduced
	var entering:=1.-smoothstep(.0,.10,age)
	var ending:=smoothstep(.0,TRAIL,maxf(0.,finish_age))
	var opacity:=minf(1.-entering,1.-ending)
	if hard:
		var tone:Color=TINT[FLASH[slot]]
		tone.a=maxf(1.-smoothstep(.0,.12,age),1.-smoothstep(.0,.12,absf(finish_age-.058)*2.))
		wash.color=tone
		opacity=1. if finish_age<.058 else .0
	else:wash.color=Color.TRANSPARENT
	video.modulate.a=opacity
	if is_instance_valid(finished_image):finished_image.modulate.a=opacity
	if opacity>.99:host.signs.hide()

func _conclude():
	if not active or finish_age>=0.:return
	finish_age=.0
	var end_hook:=done
	done=Callable()
	if end_hook.is_valid():end_hook.call()
	if host.automated:print("FILM JOIN ",slot," at ",frame)

func _restore():
	if not active:return
	_conclude()
	active=false
	screen.hide()
	for item in modes:
		var node=item[0].get_ref()
		if node:node.process_mode=item[1]
	modes.clear()
	get_tree().paused=false
	host.signs.show()
	host._mouse()
	if host.automated:print("FILM END ",slot)
	_retire()
	if resume_pause:host.set_paused(true)

func _eof():
	if not active:
		book[slot]=false
		_retire()
		return
	if not primed:
		_restore()
		return
	_conclude()
	# Do not expose the decoder's reset buffer on an early end-of-stream.
	if not is_instance_valid(finished_image):
		finished_image=TextureRect.new()
		finished_image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		finished_image.texture=video.get_video_texture()
		screen.add_child(finished_image)
		screen.move_child(finished_image,1)
		video.hide()
		_layout()

func accept(event:InputEvent):
	if not active:return
	if event is InputEventKey and not event.echo:
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_ESCAPE,KEY_SPACE]:
			if event.pressed and skip_key==0:
				skip_key=k
				skip_age=.0
			elif not event.pressed and skip_key==k:
				skip_key=0
				skip_age=0.
	get_viewport().set_input_as_handled()

func _process(dt:float):
	if not is_instance_valid(video):return
	if not primed:
		prepared_at+=dt
		var tx:=video.get_video_texture()
		if tx and tx.get_width()>0 and video.stream_position>0.:
			primed=true
			video.paused=true
			if active:_reveal()
			else:set_process(false)
		elif prepared_at>2.:
			book[slot]=false
			if active:_restore()
			else:_retire()
		return
	if not active:return
	frame=maxf(frame,video.stream_position)
	waiting+=dt
	stalled=stalled+dt if previous==frame else 0.
	previous=frame
	if finish_age>=0.:
		finish_age+=dt
		if finish_age>=TRAIL:
			_restore()
			return
	else:
		skip_age=skip_age+dt if skip_key else 0.
		if skip_age>=HOLD or (length>0. and frame>=length-TRAIL) or stalled>1.25:_conclude()
	label.visible=skip_key!=0 and finish_age<0.
	progress.visible=label.visible
	if label.visible:progress.size=Vector2(label.get_minimum_size().x*minf(1.,skip_age/HOLD),2.)
	_mix(waiting)
