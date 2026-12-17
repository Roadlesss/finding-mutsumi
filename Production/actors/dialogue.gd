extends RefCounted
const REVIEW=preload("res://set/review.gd")
# One spoken line owns the mouth, the subtitle clock and (when present) an
# independent Ogg player. No PCM, cue file or audible bus is required for text.
const COPY=preload("res://wording.gd")
const TRACK=preload("res://ui/line_track.gd")
const PEOPLE={"ub6aee22c47":"nyamu","ue0dca9e180":"anon","u28656d4702":"tomori",
	"u4278603e40":"sakiko","u7edd915fdb":"uika","u0c2c09b8a6":"soyo","u012bcb3e87":"raana_bay",
	"u229920a6b6":"mutsumi","u95ae2224c6":"mutsumi","ufd799e535f":"taki","u9f52fb1147":"umiri"}
var performer:Dictionary={}
var bodies:Array[WeakRef]=[]
var audio
var field
var channel:=&""
var track_id:=""
var role:=""
var peak:=0.
var stress:=0.
var at:=0.
var cursor:=-1
var timing:Array=[]
var tone_count:=0
var buffered:=false
var files:Dictionary={}
var phonemes:=PackedFloat32Array()
var formants:=preload("res://actors/vowels.gd").new()
var latency:=.0
var delivery:Dictionary={}

func _init():
	var notes=JSON.parse_string(FileAccess.get_file_as_string("res://actors/intonation.json"))
	if notes is Dictionary:delivery=notes
	for id in PEOPLE:performer[COPY.text(id)]=PEOPLE[id]

var fade_left:=.0
var fade_db:=.0

func fade_step(dt:float)->bool:
	if fade_left<=0.:return false
	fade_left=maxf(0.,fade_left-dt)
	if is_instance_valid(audio):
		var w:=smoothstep(0.,.15,fade_left)
		audio.volume_db=fade_db+linear_to_db(maxf(.0001,w))
		if audio is AudioStreamPlayer3D:audio.max_db=clampf(audio.volume_db,-80.,.0)
		if fade_left<=0.:
			REVIEW.stop(audio,"voice_fade")
			audio.stop()
			audio.stream=null
			if field:field.clear()
	return fade_left>0.

func dismiss(fade:=false):
	if fade and is_instance_valid(audio) and audio.playing and not audio.stream_paused:
		if fade_left<=0.:
			fade_db=audio.volume_db
			fade_left=.15
	elif is_instance_valid(audio):
		fade_left=.0
		REVIEW.stop(audio,"voice_dismiss")
		audio.stop()
		audio.stream=null
		if field:field.clear()
	for ref in bodies:
		var person=ref.get_ref()
		if person:person.clear_speech()
	bodies.clear()
	at=0.
	peak=0.
	stress=0.
	role=""
	track_id=""
	cursor=-1
	buffered=false
	timing=[]
	phonemes.clear()
	formants.reset()
	latency=.0

# The shot planner and playback share the same decoded timing, even after a
# pickup or re-record. Keep a small, scene-local cache, not a second player.
var takes:Dictionary={}

func _recorded(id:String)->AudioStreamOggVorbis:
	if id.is_empty() or id.contains("..") or id.get_file()!=id or id.contains(":"):return null
	if takes.has(id):return takes[id]
	var path:="res://voice/"+id+".ogg"
	if not FileAccess.file_exists(path):return null
	var stream:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
	if not stream:return null
	stream.loop=false
	if takes.size()>=4:takes.erase(takes.keys().front())
	takes[id]=stream
	return stream

func seconds(id:String,fallback:float)->float:
	var clip:=_recorded(id)
	return clip.get_length() if clip!=null else fallback

func _recording(game,row:Array):
	var path:="res://voice/"+track_id
	if track_id=="" or track_id.contains("..") or track_id.get_file()!=track_id or track_id.contains(":"):return
	if not files.has(path):
		files[path]=[FileAccess.file_exists(path+".ogg"),FileAccess.file_exists(path+".json")]
	var flags:Array=files[path]
	if timing.is_empty() and flags[1]:
		var block=JSON.parse_string(FileAccess.get_file_as_string(path+".json"))
		if block is Dictionary:block=block.get("voice_cues",[])
		if block is Array and TRACK.valid(row[1],block):
			timing=block
			row[3]=timing
			row[2]=maxf(row[2],timing[-1].end)
	if not flags[0] or not is_instance_valid(game.foley) or game.foley._speech_bus==&"":return
	var stream:=_recorded(track_id)
	if stream==null:return
	channel=game.foley._speech_bus
	field=game.foley.speech_field
	audio=field.begin(game.foley,game,role,track_id,bodies)
	stream.loop=false
	audio.stream=stream
	audio.stream_paused=false
	latency=AudioServer.get_output_latency()
	audio.volume_db=game.foley.volume(false)
	audio.play()
	if REVIEW.enabled():REVIEW.track(audio,track_id,path+".ogg","voice/"+str(field.mode))
	row[2]=stream.get_length()+.35
	if not timing.is_empty() and float(timing[-1].end)>float(row[2]):
		timing=[]
		row[3]=[]
	buffered=true

func start(game,row:Array):
	dismiss()
	role=performer.get(row[0],"")
	track_id=str(row[4]) if row.size()>4 else ""
	timing=row[3] if row.size()>3 else []
	_gather(game)
	_recording(game,row)
	# Deterministic, punctuation-aware syllables when the recording is pending.
	for c in str(row[1]):
		if c in TRACK.STICK+" \t\n":phonemes.append(0.)
		else:phonemes.append(.39+float(c.unicode_at(0)%7)*.047)

func _gather(game):
	if role=="" or not is_instance_valid(game.live):return
	for person in game.get_tree().get_nodes_in_group(&"dialogue_cast"):
		if person.role!=role or not game.live.is_ancestor_of(person):continue
		if not person.is_visible_in_tree():continue
		if person.has_method("phrasing"):
			var viewer:Camera3D=person.get_viewport().get_camera_3d()
			person.phrasing(str(delivery.get(track_id,"")),viewer.global_position if viewer else Vector3.INF)
		bodies.append(weakref(person))

func suspend(on:bool):
	if buffered and is_instance_valid(audio) and (audio.playing or audio.stream_paused) and audio.stream_paused!=on:audio.stream_paused=on

func _syllable(line:Array,elapsed:float)->float:
	var phase:=elapsed/maxf(.10,float(line[2]))*phonemes.size()
	if not timing.is_empty():
		phase=0.
		for span in timing:
			if elapsed<span.start:return 0.
			if elapsed<span.end:
				phase+=span.text.length()*(elapsed-span.start)/(span.end-span.start)
				break
			phase+=span.text.length()
	if phase>=phonemes.size():return 0.
	return phonemes[floori(phase)]*(.225+.775*sin(fmod(phase,1.)*PI))

func advance(game,row:Array,elapsed:float,dt:float)->float:
	suspend(false)
	at=elapsed
	var audible:bool=buffered and is_instance_valid(audio) and audio.playing
	var gain:=.0
	if audible:
		audio.volume_db=game.foley.volume(false)
		field.follow(game,audio.volume_db)
		# Audio time is authoritative when a clip is present; never backstep on
		# the first mix or the edge of the decoder buffer.
		var position:float=audio.get_playback_position()+AudioServer.get_time_since_last_mix()-latency
		at=clampf(position,maxf(0.,elapsed-dt),float(row[2]))
		var bus:=AudioServer.get_bus_index(channel)
		if bus>0:
			var db:=maxf(AudioServer.get_bus_peak_volume_left_db(bus,0),AudioServer.get_bus_peak_volume_right_db(bus,0))
			gain=smoothstep(-44.,-8.,db-audio.volume_db-field.loss)*.811
	var phrase:=-1
	if timing.is_empty():phrase=0
	else:
		for i in timing.size():
			if at>=timing[i].start and at<timing[i].end:
				phrase=i
				break
	var articulation:=PackedFloat32Array()
	if buffered:
		# One fresh sample for the speaking role, shared by reflections and
		# double casts. A stopped player must not inherit a prior bus tail.
		var level:float=audio.volume_db+field.loss if audible else -90.
		var spectrum:Vector4=game.foley.mouth_bands() if audible and at>.016 and phrase>=0 and level> -70. else Vector4.ZERO
		articulation=formants.advance(spectrum,dt,minf(.0,level))
		gain=maxf(formants.energy,gain*.5) if formants.energy>0. else .0
	else:gain=_syllable(row,at)
	if phrase<0:gain=0.
	peak=lerpf(peak,gain,1.-exp(-dt*(38. if gain>peak else 22.)))
	var changed:=phrase>=0 and cursor!=phrase
	cursor=phrase
	if changed:
		tone_count+=1
		stress=1.
	else:stress=maxf(.0,stress-dt*1.65)
	for ref in bodies:
		var person=ref.get_ref()
		if person:
			person.read_vowels(articulation)
			person.line_reading(peak,stress,changed,game.controls.prefs.reduced)
	return at
