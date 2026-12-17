extends Node
const REVIEW=preload("res://set/review.gd")

# Surface is an authored contact, never guessed from a random sample name.
# An untagged footstep remains visible to the sound editor as unresolved.
static func _surface(key:String,supplied:String="")->String:
	if supplied!="":return supplied
	if key.begins_with("step"):return "unassigned-footfall"
	if key in ["click","hover","medal"]:return "ui"
	if key.begins_with("card_") and key!="card_impact":return "card-stock"
	if key.begins_with("note") or key.begins_with("piano"):return "upright-piano"
	if key.begins_with("tray_plate"):return "porcelain"
	if key.begins_with("tape_"):return "cassette"
	if key in ["booth_knock","booth_panic"]:return "glass"
	if key in ["bell","chime","smallbell","rail","roll"]:return "mechanism"
	if key in ["lamp","ch6_studio_fan"]:return "stage-equipment"
	if key.begins_with("sword_"):return "metal"
	if key.begins_with("horror_heartbeat_"):return "heartbeat"
	if key in ["door_creak_horror","door_heavy","door"]:return "door"
	if key in ["paper","page0","page1","page2","page3"]:return "paper"
	if key in ["booth_glass","glass","ch5_glass_shatter"]:return "glass"
	if key in ["chalk","pencil"]:return key
	if key in ["ch5_metal_chain_shell"]:return "metal"
	return "non-contact"

static func _trace(player:Node,event:String,source:String,surface:String="",music:=false):
	if REVIEW.enabled():
		REVIEW.track(player,event,("res://score/library/" if music else "res://score/field/")+source+".ogg",_surface(event,surface))

var _absent:Dictionary={}
func _failed(path:String,why:String):
	if not _absent.has(path):
		_absent[path]=true
		push_warning("SCORE_NO_SOURCE "+path+" ("+why+")")
	REVIEW.sound(path.get_file().get_basename(),path,"non-contact","","failed",why)

# One transport owns the music, room beds, actor cues and all positional sounds.
# The only signal allowed across a hard cut is the prop that caused it.
const STEMS={
	0:["title","title","title","title"],1:["","","voyage","voyage"],
	2:["skywalk","","departure",""],3:["train","train","machine","machine"],
	4:["nest","ch4_garden_octopath","ch4_garden_octopath","ch4_garden_octopath"],5:["coast","heist","heist","coast"],
	6:["nocturne","nocturne","storm","storm"],7:["","","stalk","deep"],
	8:["rush","rush","finale",""]}
const ALIAS={"step":"step0","camera":"snap","shutter":"snap","cut":"clapper","flash":"snap","fold":"paper","rush":"swoop","plum":"g64","whoosh":"dash","alarm":"warn","shut":"slam","turn":"page1","end":"success","ice":"hiss","bird_low":"g60","bird_mid":"g64","bird_high":"g69","note0":"piano_note0","note1":"piano_note1","note2":"piano_note2","note3":"piano_note3","note4":"piano_note4","note5":"piano_note5","note6":"piano_note6","note7":"piano_note7","beat1":"g60","beat2":"g64","beat3":"g69","bird":"g69","open":"door"}
const CAB_TRACKS:=["cab_flight","cab_rush","cab_boss"]
# RMS-calibrated per-track music trim (dB) so Suno 6-stem masters and dynamic
# acoustic masters all play at a full, punchy, balanced level without clipping.
const SCORE_TRIM:={
	"train":0.8,"machine":0.6,"hearing":2.0,"ch4_garden_octopath":1.8,"heist":1.8,
	"ch5_gunfight_007":2.0,"concert":2.2,"storm":1.5,"rush":1.5,"finale":1.6,
	"cab_flight":1.8,"cab_rush":1.5,"cab_boss":1.5,
	"coast":5.8,"title":4.5,"voyage":3.2,"skywalk":3.0,"departure":4.5,
	"deep":4.5,"stalk":3.5,"nest":2.0,"nocturne":2.0,"dawn":4.5
}
const LEVEL={"cab_coin":-11.,"cab_mode":-15.,"cab_fire":-20.,"cab_hit":-11.,"cab_pop":-17.,"cab_plate":-13.,"cab_burst":-14.,"cab_prize":-21.,"cab_alarm":-16.,"cab_win":-11.,"cab_lose":-12.,"cab_leave":-15.,"cab_rank":-12.,"cab_jump":-15.,"cab_entry":-15.,"booth_panic":-5.5,"booth_glass":-8.,"booth_knock":-5.8,"step":-21,"chalk":-19,"hover":-25,"click":-18,"tick":-22,"bell":-15,"chime":-16,"success":-16,"star":-17,"fail":-13,"motor":-18,"paper":-16,"gull":-21,"drop":-18,"whistle":-20,"warn":-17,"slide":-18,"glass":-14,"horn":-7,"pencil":-6,"snap":-12,"lock":-15,"dash":-16}
var game
var _data:={}
var _last:={}
var _players:Array[AudioStreamPlayer]=[]
var _beds:Dictionary={}
var _spots:Array[WeakRef]=[]
var _muted:=false
var _rest:=0.
var _age:=0.
var _chapter:=-1
var _bar:=0
var _opening:=0.
var _score:=""
var _change:=0.
var _seed:=0
var _voice:=0
var chapter_gate:=false
var mix_gain:=1.
var played:={}
var cut_count:=0
var dry:=false

# The ambience transport keeps its place behind a muted bus. A prop's isolated
# strike goes straight to Master, even when it lands partway through a cut.
var _bed_bus:=StringName()
var _bus_closed:=false
var _cut_begin:=0.
var _trace_mix:=false
func _gate(closed:bool):
	if _bed_bus==&"":return
	var n:=AudioServer.get_bus_index(_bed_bus)
	if n<=0:return
	var was_closed:=_bus_closed
	AudioServer.set_bus_mute(n,closed)
	_bus_closed=closed
	if closed!=was_closed:REVIEW.sound("gate","","mix",_bed_bus,"mute" if closed else "unmute","cut")
	if not closed and was_closed and _trace_mix:
		print("MIX_OPEN ",JSON.stringify({"id":cut_count,"seconds":snappedf(_age-_cut_begin,.00001),"muted":AudioServer.is_bus_mute(n)}))

# Spatial cues (and the cut's isolated prop) go directly to Master. Guard
# the final stereo sum, without lowering the normal cue or music levels.
# Multiple campaign instances during a reload share one effect.
static var _master_guard:AudioEffectHardLimiter
static var _guard_users:=0
var _guard_claimed:=false

func _claim_guard():
	if _guard_claimed:return
	if _master_guard==null:
		_master_guard=AudioEffectHardLimiter.new()
		_master_guard.resource_name="MasterPeakGuard"
		_master_guard.pre_gain_db=.0
		_master_guard.ceiling_db=-1.
		_master_guard.release=.074
		AudioServer.add_bus_effect(0,_master_guard)
	_guard_claimed=true
	_guard_users+=1

func _release_guard():
	if not _guard_claimed:return
	_guard_claimed=false
	_guard_users-=1
	if _guard_users!=0 or _master_guard==null:return
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i)==_master_guard:
			AudioServer.remove_bus_effect(0,i)
			break
	_master_guard=null

func _exit_tree():
	close_room()
	end_ballroom()
	speech_field.clear()
	_speech_fft=null
	_release_guard()
	if _bed_bus==&"":return
	var n:=AudioServer.get_bus_index(_bed_bus)
	for child in [_solo_bus,_score_bus,_speech_bus,_bed_bus]:
		if child==&"":continue
		n=AudioServer.get_bus_index(child)
		if n>0:AudioServer.remove_bus(n)


func setup(g):
	game=g
	dry=DisplayServer.get_name()=="headless" and not "--soundcheck" in OS.get_cmdline_user_args()
	_muted=game.automated and not "--soundcheck" in OS.get_cmdline_user_args()
	if _muted or dry:return
	_claim_guard()
	_trace_mix=game.automated and "--soundcheck" in OS.get_cmdline_user_args()
	_bed_bus=StringName("PictureBed_"+str(get_instance_id()))
	var n:=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(n,_bed_bus)
	AudioServer.set_bus_send(n,&"Master")
	_install_solo_mix()
	for i in 20:
		var p:=AudioStreamPlayer.new()
		add_child(p)
		p.process_mode=Node.PROCESS_MODE_PAUSABLE
		_players.append(p)
	for key in ["snap","fail","click","hover","g64","chalk","pencil"]:_load(key)

func _load(k:String,score:=false,loop:=false)->AudioStreamOggVorbis:
	var path:=("res://score/library/" if score else "res://score/field/")+k+".ogg"
	var tag:=path+str(loop)
	if _data.has(tag):return _data[tag]
	if not FileAccess.file_exists(path):
		_failed(path,"missing")
		return null
	var s:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
	if not s:
		_failed(path,"decode")
		return null
	s.loop=loop
	_data[tag]=s
	return s

func volume(music:bool)->float:
	var prefs=game.controls.prefs
	return linear_to_db(maxf(.00005,float(prefs.music if music else prefs.fx)))

func _beds_quiet(music:bool):
	for k in _beds:
		if _beds[k][2]==music:_beds[k][1]=-86.

func bed(key:String,db:float,music:=false):
	if _muted or dry or key=="":return
	var k:=("M/" if music else "F/")+key
	var target_db:float=db+(float(SCORE_TRIM.get(key,0.)) if music and db>-75. else 0.)
	if _beds.has(k):
		_beds[k][1]=target_db
		return
	if target_db<=-80.:return
	var stream:=_load(key,music,true)
	if not stream:return
	var p:=AudioStreamPlayer.new()
	add_child(p)
	p.bus=_score_bus if music else _bed_bus
	p.stream=stream
	p.volume_db=-80.
	p.play()
	_trace(p,k,key,"music" if music else "ambience",music)
	_beds[k]=[p,target_db,music,-80.]

func underscore(key:String,db:=-8.0):
	if key!=_score:_beds_quiet(true)
	_score=key
	bed(key,db,true)

# A credit uses the same pausable music bus and volume setting as the score.
# The studio's ambient loops keep their place. Pausing, scene changes and restarts
# cannot leave a second transport playing behind the cabinet.
func arcade_track(choice:String=""):
	if dry or _muted:return
	if choice.is_empty():
		if _score in CAB_TRACKS:_choose()
		return
	if choice not in CAB_TRACKS or _chapter!=1 or _bar!=2:return
	var tag:="M/"+choice
	underscore(choice,-7.6 if choice!="cab_boss" else -7.0)
	if _beds.has(tag):
		var take:AudioStreamPlayer=_beds[tag][0]
		take.process_mode=Node.PROCESS_MODE_PAUSABLE
		take.play(.0)
		_trace(take,"arcade/"+choice,choice,"cabinet",true)
		played[choice]=int(played.get(choice,0))+1

func clear_tail():
	close_room()
	end_ballroom()
	_cut_trial()
	end_concert()
	stop_guitar()
	_change=.0
	_beds_quiet(true)
	_beds_quiet(false)
	_score=""

func silence(duration:=.8,solo:=""):
	if duration<=0.:return
	end_ballroom()
	_cut_trial()
	end_concert()
	stop_guitar()
	cut_count+=1
	_rest=duration
	_cut_begin=_age
	_gate(true)
	if _trace_mix and _bus_closed:
		var levels:={}
		for k in _beds:
			var track:AudioStreamPlayer=_beds[k][0]
			if track.playing:levels[k]=snappedf(track.volume_db,.01)
		print("MIX_CLOSE ",JSON.stringify({"id":cut_count,"chapter":_chapter,"part":_bar,"seconds":duration,"muted":AudioServer.is_bus_mute(AudioServer.get_bus_index(_bed_bus)),"outgoing_db":levels,"solo":solo}))
	for k in _beds:
		var r:Array=_beds[k]
		r[0].volume_db=-84.
		r[3]=-84.
	for p in _players:
		REVIEW.stop(p,"silence")
		p.stop()
	for w in _spots:
		var source=w.get_ref()
		if source:
			REVIEW.stop(source,"silence")
			source.stop()
			source.queue_free()
	_spots.clear()
	if solo!="":play_cue(solo,0.,1.,true)
	if game.automated:print("SCORE_CUT ",duration," ",solo)

func _pool()->AudioStreamPlayer:
	for p in _players:
		if not p.playing:return p
	_voice=(_voice+1)%_players.size()
	REVIEW.stop(_players[_voice],"pool_reuse")
	return _players[_voice]

# A single, dedicated recording follows the trophy's reveal even over a
# quiet cut. It never consumes an effects-pool slot or interrupts dialogue.
var _medal:AudioStreamPlayer
const MEDAL_DB:=-10.
func medal()->bool:
	if _muted or dry:return false
	var clip:=_load("medal")
	if not clip:return false
	if not is_instance_valid(_medal):
		_medal=AudioStreamPlayer.new()
		_medal.name="Medal"
		_medal.process_mode=Node.PROCESS_MODE_PAUSABLE
		_medal.bus=&"Master"
		add_child(_medal)
	_medal.stream=clip
	_medal.volume_db=MEDAL_DB+volume(false)
	_medal.play()
	_trace(_medal,"medal","medal")
	played["medal"]=int(played.get("medal",0))+1
	return true

func play_cue(key:String,gain:=0.,pitch:=1.,solo:=false,surface:="",offset:=0.):
	if (_rest>0. and not solo) or _muted or dry:
		if REVIEW.enabled():REVIEW.sound(key,"",_surface(key,surface),_bed_bus,"skip","cut" if _rest>0. else "muted")
		return
	var now:=Time.get_ticks_msec()
	if not solo and now-int(_last.get(key,-10000))<(129 if key=="chalk" else 72 if key in ["click","rail","step"] else 39):
		if REVIEW.enabled():REVIEW.sound(key,"",_surface(key,surface),_bed_bus,"skip","cooldown")
		return
	_last[key]=now
	_seed+=1
	var ref:String=ALIAS.get(key,key)
	if key in ["paper","step"]:ref=("page" if key=="paper" else "step")+str((_seed+now%5)%4)
	var stream:=_load(ref)
	if stream==null:
		REVIEW.sound(key,"res://score/field/"+ref+".ogg",_surface(key,surface),_bed_bus if not solo else &"Master","skip","unavailable")
		return
	var p:=_pool()
	p.process_mode=Node.PROCESS_MODE_ALWAYS if key in ["hover","click"] else Node.PROCESS_MODE_PAUSABLE
	p.bus=_bed_bus if not solo else &"Master"
	p.stream=stream
	p.pitch_scale=pitch*(1.+sin(float(_seed)*7.1)*.048 if key in ["step","drop","paper","click","chalk","rope","knock"] else 1.)
	p.volume_db=float(LEVEL.get(key,-11.))+gain+volume(false)
	p.play(offset if offset>0. and offset<stream.get_length() else 0.)
	_trace(p,key,ref,surface)
	played[key]=int(played.get(key,0))+1
	if _trace_mix and solo and _bus_closed:print("MIX_PROP ",cut_count," ",key," ",snappedf(_age-_cut_begin,.0001))

# Twelve individual upright recordings ordered by pitch. Keep the physical
# attack/tail on every key and use the recorded accidental, never retune a
# neighbouring sample. Also used by the four tiles in the hidden tea room.
const FELT:=["piano_C4","piano_note0","piano_E4","piano_note1","piano_G4","piano_note2","piano_note3","piano_Cs5","piano_note4","piano_note5","piano_note6","piano_note7"]
func mallet(index:int,gain:=-1.,semitone:=false):
	var pos:=posmod(index,FELT.size())
	if semitone and pos==6:pos=7
	play_cue(FELT[pos],gain,1.,false,"upright-piano")

func point(at:Node3D,key:String,gain:=-12.,pitch:=1.,range_m:=17.,music:=false,surface:="",behind_glass:=false):
	if _muted or dry or not is_instance_valid(at) or _rest>0.:
		if REVIEW.enabled():REVIEW.sound(key,"",_surface(key,surface),"Master","skip","cut" if _rest>0. else ("no_source_node" if not is_instance_valid(at) else "muted"))
		return
	var stream:=_load(ALIAS.get(key,key))
	if not stream:return
	var source:=AudioStreamPlayer3D.new()
	at.add_child(source)
	source.stream=stream
	source.pitch_scale=pitch
	source.unit_size=3.2
	source.max_distance=range_m
	source.volume_db=gain+volume(music)
	source.panning_strength=1.38
	if behind_glass and _room_bus!=&"" and AudioServer.get_bus_index(_room_bus)>0:
		source.bus=_room_bus
	source.finished.connect(source.queue_free)
	_spots.append(weakref(source))
	source.play()
	_trace(source,key,ALIAS.get(key,key),surface)
	played[key]=int(played.get(key,0))+1
	if _spots.size()>45:_spots=_spots.filter(func(w):return is_instance_valid(w.get_ref()))

# A dry, directional invitation at the bend, then a single complete performance.
# Dedicated buses leave the score's playhead running and never attenuate footsteps.
var _score_bus:=StringName()
var _parry_left:=0.
var _parry_db:=0.
var _speech_bus:=StringName()
var speech_field=preload("res://actors/voice_field.gd").new()
var _solo_bus:=StringName()
var _muffle:AudioEffectLowPassFilter
var guitar:AudioStreamPlayer3D
var guitar_gain:=0.
var guitar_plays:=0
var guitar_age:=0.
var guitar_chapter:=0
var guitar_clear:=false
var guitar_distance:=0.
var guitar_user_paused:=false
var solo_target:=0.
var score_gain:=1.
var _score_target:=1.
var _rise:=1.
var _delay:=0.
var _lowpass:=19000.
var _start_at:=0.
var _tail:=0.
var _clear_at:=0.
var _start_wait:=0.
var _serial:=0

func _new_bus(kind:String)->StringName:
	var i:=AudioServer.bus_count
	var id:=StringName(kind+str(get_instance_id()))
	AudioServer.add_bus()
	AudioServer.set_bus_name(i,id)
	AudioServer.set_bus_send(i,_bed_bus)
	return id

# Analyse dry recorded speech before music or reverberation reaches it.
# Only call this for the live speaker or active singer.
var _speech_fft:AudioEffectSpectrumAnalyzerInstance
var _vocal_fft:AudioEffectSpectrumAnalyzerInstance
var hall_vocal_bus:=StringName()

func _spectrometer(bus:StringName)->AudioEffectSpectrumAnalyzerInstance:
	var n:=AudioServer.get_bus_index(bus)
	if n<1:return null
	var analyser:=AudioEffectSpectrumAnalyzer.new()
	analyser.fft_size=AudioEffectSpectrumAnalyzer.FFT_SIZE_512
	analyser.buffer_length=.16
	AudioServer.add_bus_effect(n,analyser)
	return AudioServer.get_bus_effect_instance(n,AudioServer.get_bus_effect_count(n)-1) as AudioEffectSpectrumAnalyzerInstance

static func _mouth_peak(a:AudioEffectSpectrumAnalyzerInstance,lo:float,hi:float)->float:
	var power:=a.get_magnitude_for_frequency_range(lo,hi,AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX)
	return maxf(power.x,power.y)

func mouth_bands(singing:bool=false)->Vector4:
	if _bus_closed or (is_inside_tree() and get_tree().paused):return Vector4.ZERO
	# Changing the insert chain replaces Godot's effect instances. Fetch
	# the pre-filter analyser currently receiving PCM, never an old ring.
	var i:=AudioServer.get_bus_index(hall_vocal_bus if singing else _speech_bus)
	if i<1 or AudioServer.get_bus_effect_count(i)==0:return Vector4.ZERO
	var a:=AudioServer.get_bus_effect_instance(i,0) as AudioEffectSpectrumAnalyzerInstance
	if not a:return Vector4.ZERO
	if singing:_vocal_fft=a
	else:_speech_fft=a
	if singing and (not is_instance_valid(hall_voice) or not hall_voice.playing or hall_voice.stream_paused or hall_voice.volume_linear<.00001):return Vector4.ZERO
	return Vector4(_mouth_peak(a,200.,650.),_mouth_peak(a,650.,1250.),_mouth_peak(a,1400.,3200.),_mouth_peak(a,3500.,7000.))


func _install_solo_mix():
	_speech_bus=_new_bus("Dialogue_")
	_speech_fft=_spectrometer(_speech_bus)
	speech_field.install(_speech_bus)
	_score_bus=_new_bus("Underscore_")
	_solo_bus=_new_bus("Alcove_")
	_muffle=AudioEffectLowPassFilter.new()
	_muffle.cutoff_hz=19000.
	_muffle.resonance=.2
	_muffle.db=AudioEffectFilter.FILTER_12DB
	AudioServer.add_bus_effect(AudioServer.get_bus_index(_solo_bus),_muffle)

# Keep the transient in dB, separate from the solo envelope and sustained cues.
func parry_duck():
	if _score_bus==&"":return
	_parry_left=.15
	_parry_db=-9.
	_set_score_gain(score_gain)
	if _trace_mix:print("DEFLECT_DUCK ",_parry_db," ",_parry_left)

func _set_score_gain(value:float):
	score_gain=clampf(value,0.,1.)
	if _score_bus==&"":return
	var b:=AudioServer.get_bus_index(_score_bus)
	if b<1:return
	AudioServer.set_bus_volume_db(b,linear_to_db(maxf(.00001,score_gain))+_parry_db)
	AudioServer.set_bus_mute(b,score_gain<.0001)

func stop_guitar():
	if is_instance_valid(guitar):
		guitar.volume_linear=0.
		REVIEW.stop(guitar,"guitar_cut" if guitar.playing else "finished")
		guitar.stop()
		guitar.queue_free()
		if _trace_mix:print("RIFF_STOP ",guitar_chapter," ",snappedf(guitar_age,.01),"s gain=0")
	guitar=null
	guitar_gain=0.
	guitar_age=0.
	guitar_chapter=0
	guitar_clear=false
	guitar_user_paused=false
	solo_target=0.
	_score_target=1.
	if _solo_bus!=&"":
		var b:=AudioServer.get_bus_index(_solo_bus)
		if b>0:AudioServer.set_bus_mute(b,true)

# Access the same take for animation and playback, including silent rehearsal.
# The waiting period while the score fades is not part of the measured take.
func riff_seconds(ch:int)->float:
	if ch<1 or ch>8:return 0.
	var take:=_load("riff"+str(ch),true)
	return take.get_length() if take!=null else 0.

func phrase(at:Node3D,ch:int,clear:bool)->bool:
	if hall_bus!=&"" or dry or _muted or _rest>0. or is_instance_valid(trial) or is_instance_valid(concert) or not is_instance_valid(at) or is_instance_valid(guitar):return false
	var key:="riff"+str(ch)
	var s:=_load(key,true)
	if s==null or game.controls.prefs.music<=0.:return false
	guitar=AudioStreamPlayer3D.new()
	guitar.bus=_solo_bus
	guitar.stream=s
	guitar.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	guitar.max_distance=0.
	guitar.max_db=-1. if ch==2 else -4.
	guitar.volume_linear=0.
	guitar.panning_strength=1.28
	guitar.process_mode=Node.PROCESS_MODE_PAUSABLE
	at.add_child(guitar)
	guitar.position=Vector3.UP*.74
	_lowpass=17000. if clear else 1220.
	_muffle.cutoff_hz=_lowpass
	var bus:=AudioServer.get_bus_index(_solo_bus)
	if bus>0:AudioServer.set_bus_mute(bus,false)
	guitar_clear=clear
	guitar_age=0.
	guitar_chapter=ch
	guitar_plays+=1
	_start_at=.32 if clear else .44
	_tail=s.get_length()
	_delay=_start_at
	_score_target=.0
	_serial+=1
	guitar.finished.connect(_phrase_ended.bind(_serial),CONNECT_ONE_SHOT)
	played[key]=int(played.get(key,0))+1
	if _trace_mix:print("RIFF_START ",key," full=",clear," duration=",_tail," loop=",s.loop)
	return true

func _phrase_ended(serial:int):
	if serial==_serial and guitar_chapter>0:stop_guitar()

func guitar_state(at:Node3D,ch:int)->String:
	if is_instance_valid(guitar) and guitar_chapter==ch and (at==null or guitar.get_parent()==at):
		return "paused" if guitar_user_paused else "playing"
	return "idle"

func toggle_guitar(at:Node3D,ch:int)->String:
	if not is_instance_valid(at):return "idle"
	if is_instance_valid(guitar) and guitar_chapter==ch:
		guitar_user_paused=not guitar_user_paused
		guitar.stream_paused=guitar_user_paused
		_score_target=1. if guitar_user_paused else .0
		return "paused" if guitar_user_paused else "playing"
	stop_guitar()
	guitar_user_paused=false
	if phrase(at,ch,true):return "playing"
	return "idle"

func within_earshot(distance:float,clear:bool,behind:bool):
	if not is_instance_valid(guitar):
		stop_guitar()
		return
	guitar_distance=distance
	if clear and not guitar_clear:
		guitar_clear=true
		_clear_at=guitar_age
		# Continue on the same downbeat when the player steps around the wall.
		if _trace_mix:print("RIFF_REVEAL ",guitar_chapter," ",snappedf(guitar_age,.01))
	var school:=guitar_chapter==2
	var audible:=15.4 if school else 11.8
	var gain:=.43 if guitar_clear else lerpf(.205,.075,smoothstep(3.,audible,distance))
	if school:gain*=db_to_linear(6.)
	solo_target=gain*(1.-smoothstep(audible-2.4,audible,distance))
	var hz:=17600. if guitar_clear else (1430. if behind else 3800.)
	_muffle.cutoff_hz=lerpf(_muffle.cutoff_hz,hz,.47 if guitar_clear else .125)

# The playable fourteen-bar take owns the music mix. Do not restart the
# background cue or the hidden 3D cue as the player steps into or out of it.
# Two synchronously queued performances. The lead is a music stem. Dialogue_
# stays independent so a spoken cue can still duck the full stage mix.
var hall_voice:AudioStreamPlayer3D
var hall_strings:AudioStreamPlayer3D
var hall_bus:=StringName()
var hall_filter:AudioEffectLowPassFilter
var hall_return:AudioEffectReverb
var hall_clock:=.0
var hall_duration:=.0
var hall_veil:=.0
var hall_behind:=.0
var hall_drift:=.0
var _hall_fade:=.0
var _hall_leaving:=false
var _hall_headroom:=.0
var _hall_age:=.0
var _hall_grace:=.0

func _hall_emit(mount:Node3D,take:AudioStreamOggVorbis,label:String)->AudioStreamPlayer3D:
	var p:=AudioStreamPlayer3D.new()
	p.name=label
	p.process_mode=Node.PROCESS_MODE_PAUSABLE
	p.bus=hall_bus
	p.stream=take
	# A unit of seven metres at the edge of the circular carpet, with a
	# close-up ceiling, keeps a walk up to either performer comfortable.
	p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size=7.3
	p.max_db=-1.
	p.max_distance=46.
	p.panning_strength=1.22
	p.volume_linear=.0
	mount.add_child(p)
	return p

func begin_ballroom(mouth:Node3D,pickup:Node3D,from_seconds:float=.0)->bool:
	if dry or _muted or _rest>0.:return false
	if not is_instance_valid(mouth) or not is_instance_valid(pickup):return false
	if not mouth.is_inside_tree() or not pickup.is_inside_tree():return false
	if is_instance_valid(hall_voice) and hall_voice.get_parent()==mouth and not _hall_leaving:return true
	var lead:=_load("uika_imprisoned_lead",true)
	var guitarist:=_load("uika_imprisoned_guitar",true)
	if not lead or not guitarist or absf(lead.get_length()-guitarist.get_length())>.005:return false
	end_ballroom()
	_cut_trial()
	end_concert()
	stop_guitar()
	hall_duration=minf(lead.get_length(),guitarist.get_length())
	hall_bus=_new_bus("BallroomHall_")
	var n:=AudioServer.get_bus_index(hall_bus)
	hall_filter=AudioEffectLowPassFilter.new()
	hall_filter.cutoff_hz=19700.
	hall_filter.resonance=.15
	hall_filter.db=AudioEffectFilter.FILTER_12DB
	AudioServer.add_bus_effect(n,hall_filter)
	hall_return=AudioEffectReverb.new()
	hall_return.room_size=.86
	hall_return.damping=.42
	hall_return.spread=.88
	hall_return.hipass=.12
	hall_return.dry=.72
	hall_return.wet=.38
	hall_return.predelay_msec=28.
	AudioServer.add_bus_effect(n,hall_return)
	hall_vocal_bus=_new_bus("BallroomVocal_")
	AudioServer.set_bus_send(AudioServer.get_bus_index(hall_vocal_bus),hall_bus)
	_vocal_fft=_spectrometer(hall_vocal_bus)
	_hall_fade=.0
	_hall_leaving=false
	_hall_age=.0
	_hall_grace=.0
	hall_veil=.0
	hall_behind=.0
	hall_drift=.0
	hall_clock=clampf(from_seconds,.0,maxf(.0,hall_duration-.1))
	_hall_headroom=AudioServer.get_output_latency()
	hall_voice=_hall_emit(mouth,lead,"UikaLead")
	hall_voice.bus=hall_vocal_bus
	hall_strings=_hall_emit(pickup,guitarist,"UikaStrings")
	# Queue both 3D starts before the next spatial mix block.
	hall_voice.play(hall_clock)
	hall_strings.play(hall_clock)
	_trace(hall_voice,"hall/lead","uika_imprisoned_lead","voice",true)
	_trace(hall_strings,"hall/guitar","uika_imprisoned_guitar","guitar",true)
	_score_target=.0
	if _trace_mix:print("HALL_BEGIN ",hall_bus," at=",hall_clock," end=",hall_duration," plates=",AudioServer.get_bus_effect_count(n))
	return true

func end_ballroom(seconds:float=.0):
	if hall_bus==&"":return
	if seconds>.0 and is_instance_valid(hall_voice):
		_hall_leaving=true
		_hall_grace=maxf(.03,seconds)
		return
	for p in [hall_voice,hall_strings]:
		if not is_instance_valid(p):continue
		REVIEW.stop(p,"ballroom_end")
		p.stop()
		p.queue_free()
	if _trace_mix:print("HALL_END ",hall_bus," at=",hall_clock," peak_skew_s=",hall_drift)
	hall_voice=null
	hall_strings=null
	_vocal_fft=null
	var stem:=AudioServer.get_bus_index(hall_vocal_bus)
	if stem>0:AudioServer.remove_bus(stem)
	hall_vocal_bus=&""
	var n:=AudioServer.get_bus_index(hall_bus)
	if n>0:AudioServer.remove_bus(n)
	hall_bus=&""
	hall_filter=null
	hall_return=null
	_score_target=1.

func _hall_mix(dt:float):
	if not is_instance_valid(hall_voice) or not is_instance_valid(hall_strings):
		end_ballroom()
		return
	if hall_voice.stream_paused or hall_strings.stream_paused:return
	_score_target=.0
	_hall_age+=dt
	var left:=hall_voice.get_playback_position()
	var right:=hall_strings.get_playback_position()
	if hall_voice.playing and hall_strings.playing:
		# Reading either side across a mix boundary can differ by a single
		# hardware block. Do not seek the music in response to such jitter.
		hall_drift=maxf(hall_drift,absf(left-right))
		hall_clock=maxf(hall_clock,minf(hall_duration,left+AudioServer.get_time_since_last_mix()-_hall_headroom))
	elif _hall_age>.22 and not _hall_leaving:
		if hall_clock>hall_duration-.25:hall_clock=hall_duration
		end_ballroom(1.12)
	hall_veil=lerpf(hall_veil,clampf(hall_behind,.0,1.),1.-exp(-dt*8.6))
	hall_filter.cutoff_hz=lerpf(19700.,4150.,hall_veil)
	_hall_fade=move_toward(_hall_fade,.0 if _hall_leaving else 1.,dt/maxf(.03,_hall_grace if _hall_leaving else .26))
	var volume:=float(game.controls.prefs.music)*smoothstep(.0,1.,_hall_fade)*mix_gain*lerpf(1.,.69,hall_veil)
	hall_voice.volume_linear=.54*volume
	hall_strings.volume_linear=.58*volume
	if _hall_leaving and _hall_fade<=.0:end_ballroom()


# One physical source outside a closed door or inside the display bell.
# Its dry feed has its own filter. Speech, nearby keys and ambient footsteps
# never pass through this bus. Ownership survives the 4.3 -> 4.4 room swap.
var room_take:AudioStreamPlayer
var _room_bus:=StringName()
var _room_filter:AudioEffectLowPassFilter
var _room_db:=-80.
var _room_duck:=1.
var _room_key:=""
var _room_music:=true

func room_track(title:String,music:=true,loop:=true,offset:=.0)->AudioStreamPlayer:
	if is_instance_valid(room_take) and _room_key==title:return room_take
	close_room()
	if dry or _muted or _rest>.0:return null
	var source:=_load(title,music,loop)
	if source==null:return null
	_room_music=music
	_room_key=title
	_room_bus=_new_bus("ThroughGlass_")
	_room_filter=AudioEffectLowPassFilter.new()
	_room_filter.resonance=.28
	_room_filter.cutoff_hz=480.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(_room_bus),_room_filter)
	room_take=AudioStreamPlayer.new()
	room_take.name="ThroughGlass"
	room_take.process_mode=Node.PROCESS_MODE_PAUSABLE
	room_take.bus=_room_bus
	room_take.stream=source
	room_take.volume_db=-80.
	add_child(room_take)
	room_take.play(clampf(offset,.0,maxf(.0,source.get_length()-.04)))
	_trace(room_take,"room/"+title,title,"stage-equipment",music)
	return room_take

func room_mix(db:float,hz:float,duck:float):
	if not is_instance_valid(room_take):return
	_room_db=clampf(db,-80.,-1.)
	_room_filter.cutoff_hz=clampf(hz,90.,19400.)
	_room_duck=clampf(duck,.0,1.) if not room_take.stream_paused and room_take.playing else 1.

func close_room():
	if is_instance_valid(room_take):
		REVIEW.stop(room_take,"left_room")
		room_take.stop()
		room_take.queue_free()
	room_take=null
	if _room_bus!=&"":
		var bi:=AudioServer.get_bus_index(_room_bus)
		if bi>0:AudioServer.remove_bus(bi)
	_room_bus=&""
	_room_filter=null
	_room_key=""
	_room_db=-80.
	_room_duck=1.

var concert:AudioStreamPlayer
var _concert_gain:=.78
func begin_concert(key:String="concert",gain:float=.78)->AudioStreamPlayer:
	close_room()
	end_ballroom()
	_cut_trial()
	end_concert()
	stop_guitar()
	if dry or _muted:return null
	var title:=key.trim_prefix("library/")
	if title.is_empty() or title.get_file()!=title or title.contains(":") or title.contains(".."):return null
	var music:=_load(title,true)
	if not music:return null
	_concert_gain=clampf(gain,.0,1.)
	_rise=0.
	_set_score_gain(0.)
	concert=AudioStreamPlayer.new()
	concert.name="Bells" if title=="concert" else "DanceFloor"
	concert.process_mode=Node.PROCESS_MODE_PAUSABLE
	concert.bus=_bed_bus
	concert.stream=music
	concert.volume_linear=_concert_gain*float(game.controls.prefs.music)
	add_child(concert)
	concert.play()
	_trace(concert,"concert",title,"music",true)
	return concert

func end_concert():
	if not is_instance_valid(concert):return
	REVIEW.stop(concert,"concert_end")
	concert.stop()
	concert.queue_free()
	concert=null
	_score_target=1.

# Separate debate transport. The carriage score keeps its playhead, not its level.
var trial:AudioStreamPlayer
var _bench:=0.
var _lowering:=false
func begin_trial():
	if dry or _muted or _rest>0.:return
	if is_instance_valid(trial) and not _lowering:return
	end_ballroom()
	_cut_trial()
	end_concert()
	var music:=_load("hearing",true,true)
	if music==null:return
	stop_guitar()
	_rise=0.
	_set_score_gain(0.)
	trial=AudioStreamPlayer.new()
	trial.name="Witness"
	trial.bus=_bed_bus
	trial.process_mode=Node.PROCESS_MODE_PAUSABLE
	trial.stream=music
	trial.volume_linear=.0
	add_child(trial)
	trial.play()
	_trace(trial,"trial","hearing","music",true)
	played["hearing"]=1

func end_trial():
	if is_instance_valid(trial):_lowering=true

func _cut_trial():
	_bench=0.
	_lowering=false
	if not is_instance_valid(trial):return
	REVIEW.stop(trial,"trial_end")
	trial.stop()
	trial.queue_free()
	trial=null
	_score_target=1.

func _trial_mix(dt:float):
	_bench=move_toward(_bench,0. if _lowering else 1.,dt*(4.6 if _lowering else 15.))
	trial.volume_linear=.58*float(game.controls.prefs.music)*smoothstep(0.,1.,_bench)*mix_gain
	if _lowering and _bench<=.0:_cut_trial()

func _solo_mix(dt:float):
	if hall_bus!=&"":_hall_mix(dt)
	if is_instance_valid(trial):
		_trial_mix(dt)
		return
	if is_instance_valid(concert):
		concert.volume_linear=_concert_gain*float(game.controls.prefs.music)
		return
	if not is_instance_valid(guitar) and guitar_chapter>0:stop_guitar()
	var speed:=dt*(3.1 if _score_target<.5 else 1.26)
	_rise=move_toward(_rise,_score_target,speed)
	var curve:=smoothstep(0.,1.,_rise)
	if absf(score_gain-curve)>.000001:_set_score_gain(curve)
	if not is_instance_valid(guitar):return
	if guitar_user_paused or guitar.stream_paused:return
	if _delay>0.:
		_delay=maxf(0.,_delay-dt)
		if _delay>0. or score_gain>.0001:
			if _delay<=0.:_delay=.0001
			return
		_start_wait=.0
		guitar.play()
		_trace(guitar,"riff","riff"+str(guitar_chapter),"guitar",true)
		return
	if guitar.stream_paused:return
	# A 3D voice joins on the next physics block. Use the stream playhead
	# after that, so a slow frame or fast rehearsal cannot truncate a take.
	if not guitar.playing:
		_start_wait+=dt
		if _start_wait>.42:stop_guitar()
		return
	_start_wait=.0
	guitar_age=maxf(guitar_age,guitar.get_playback_position())
	var after:=guitar_age
	var fade_in:=smoothstep(0.,.24,after)
	var end:=_tail if guitar_clear else minf(_tail,2.63)
	var fade_out:=1.-smoothstep(end-(.25 if guitar_clear else .52),end,after)
	if after>=end and not guitar_clear:
		stop_guitar()
		return
	var target:=solo_target*fade_in*fade_out*float(game.controls.prefs.music)
	guitar_gain=lerpf(guitar_gain,target,1.-exp(-dt*(28. if guitar_clear else 17.)))
	guitar.volume_linear=clampf(guitar_gain,0.,.86 if guitar_chapter==2 else .56)

func thread(ch:int):
	if ch==2:return
	if _muted or dry or _rest>0.:return
	var stem:=_load("thread"+str(ch),true)
	if not stem:return
	var p:=_pool()
	p.bus=_score_bus
	p.stream=stem
	p.process_mode=Node.PROCESS_MODE_PAUSABLE
	p.pitch_scale=1.
	p.volume_db=volume(true)-9.
	p.play()
	_trace(p,"thread","thread"+str(ch),"music",true)
	_change=stem.get_length()*.81
	played["thread"+str(ch)]=1

# The lamp switch on the dark side and the last cut to the pier both
# remove the orchestra on that beat. Let dialogue, hands and footsteps
# keep their independent transports, including during a checkpoint load.
func cut_score(at:String):
	_change=0.
	_score=""
	for k in _beds.keys():
		var mix:Array=_beds[k]
		if not mix[2]:continue
		var take:AudioStreamPlayer=mix[0]
		REVIEW.stop(take,at)
		take.stop()
		take.queue_free()
		_beds.erase(k)
	for take in _players:
		if take.playing and take.bus==_score_bus:
			REVIEW.stop(take,at)
			take.stop()

func chapter(ch:int,part:int=1):
	if ch!=4 and not (ch==6 and part==4 and _room_key=="ch6_studio_fan"):close_room()
	if ch!=5 or part!=4:end_ballroom()
	if _chapter==ch and _bar==part:return
	_cut_trial()
	var arrival:=ch!=_chapter
	_chapter=ch
	_bar=part
	if arrival:
		_parry_left=0.
		_parry_db=0.
		stop_guitar()
		_rise=1.
		_set_score_gain(1.)
		if _bus_closed:_gate(false)
		_rest=0.
		_opening=0.
		_change=0.
		_beds_quiet(false)
		_beds_quiet(true)
		_score=""
		chapter_gate=false
		for p in _players:
			REVIEW.stop(p,"chapter_change")
			p.stop()
		if ch==1:
			for k in _beds.keys():
				REVIEW.stop(_beds[k][0],"chapter_reset")
				_beds[k][0].stop()
				_beds[k][0].queue_free()
			_beds.clear()
			if part<3:
				bed("bay",-19.)
				bed("wind",-26.)
		# A terrace checkpoint already chose its own score during enter().
		# A late chapter sting must not silence it then restore the foyer.
		elif ch>2 and not _terrace() and not (ch==8 and part==4):thread(ch)
	if ch==1 and (part<3 or not chapter_gate):return
	if ch==7:
		bed("projector",-39.)
		bed("wash",-37.)
	if _change<=0.:_choose()

func _terrace()->bool:
	return _chapter==5 and _bar==4 and is_instance_valid(game.live) and game.live.get("phase")=="terrazza" and game.live.get("breakout")!=null

func _choose():
	if _chapter<0:return
	if _chapter==8 and _bar==4:
		cut_score("landfall")
		bed("bay",-19.)
		return
	if _chapter==6 and _bar==4 and _room_key=="ch6_studio_fan":return
	if _terrace():
		underscore("coast" if game.live.breakout.finale else "ch5_gunfight_007",-7.8)
		return
	var k:String=STEMS[_chapter][clampi(_bar-1,0,3)]
	if k.is_empty():
		underscore("")
		return
	underscore(k,-11.0 if _chapter in [0,2,7] else -8.0)

func _process(dt):
	if _muted or dry:return
	if is_instance_valid(_medal) and _medal.playing:_medal.volume_db=MEDAL_DB+volume(false)
	if _parry_left>0.:
		_parry_left=maxf(0.,_parry_left-dt)
		_parry_db=-9.*smoothstep(0.,.093,_parry_left)
		_set_score_gain(score_gain)
	_solo_mix(dt)
	_rest=maxf(0.,_rest-dt)
	if _rest<.000001:_rest=0.
	_age+=dt
	if _bus_closed and _rest<=0.:_gate(false)
	_opening+=dt
	if game.has_method("album_obj"):
		var ch:int=game.chapter if game.live else 0
		if ch!=_chapter or (_bar!=game.journal.section and ch>0):chapter(ch,game.journal.section if ch>0 else 1)
	if _change>0.:
		_change-=dt
		if _change<=0.:_choose()
	if _rest>0.:return
	var talking:bool=game.has_method("album_obj") and not game.signs.current.is_empty()
	mix_gain=lerpf(mix_gain,.54 if talking else 1.,1.-exp(-dt*(7.3 if talking else 2.2)))
	if is_instance_valid(room_take):
		var mix_db:=_room_db+volume(_room_music)+linear_to_db(mix_gain)
		room_take.volume_db=lerpf(room_take.volume_db,clampf(mix_db,-82.,-1.),1.-exp(-dt*11.))
	for k in _beds.keys():
		var r:Array=_beds[k]
		var p:AudioStreamPlayer=r[0]
		var db:=float(r[1])
		var f:=1.-exp(-dt*(5.8 if not r[2] or db<-79. else 1.63))
		r[3]=lerpf(float(r[3]),db,f)
		p.volume_db=clampf(r[3]+volume(r[2])+linear_to_db(mix_gain*maxf(.0001,_room_duck if r[2] else 1.)),-85.,-1.)
		if db<=-80. and r[3]<-78.:
			REVIEW.stop(p,"fade_out")
			p.stop()
			p.queue_free()
			_beds.erase(k)
