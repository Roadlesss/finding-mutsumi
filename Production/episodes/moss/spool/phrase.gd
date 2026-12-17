extends RefCounted

# The two original Ogg takes share one continuous beat map. The refrain is
# exactly 31.7 s into the master, including the fraction of an opening beat.
# The supplied 130.81 BPM is the editing grid. Match the recording every
# sixteen kicks (32, 64 and 78 kick correlations: 14.76943, 29.53887, 36 s).
const NOMINAL:=60./130.81
const ANCHOR:=7.384615384615
const FIRST:=.064
const CUT:=31.7
const FULL:=82.2
const SHORT:=50.5
const MASTER:="ch4_friends_wine_dj"
const REFRAIN:="ch4_friends_wine_dj_drop"
const INTRO:=0
const LIVE:=1
const BOW:=2
const STEPS:=["left","jump","right"]
const VERSE:=[1,1,0,1,2,1,0,2,1,0,2,1,2,0,1,1]
const CHORUS:=[1,0,1,2,1,2,0,1,1,2,1,0,1,0,2,1]
var mode:=INTRO
var reprise:=false
var assisted:=false
var elapsed:=.0
var duration:=FULL
var offset:=.0
var playhead:AudioStreamPlayer
var song:String
var mix
var latency:=.0
var chart:=PackedVector2Array()
var next:=0
var hits:=0
var strong:=0
var combo:=0
var run:=0
var lead:=2
var accent:=.0
var miss:=.0
var label:=-1
var flare:=.0
var best:=0
var stars:=0
var silence:=false
var settled:=false
var transport:=.0
var ended:=false
var underrun:=.0
var last_tap:=-1.
var last_error:=.0
var timecode:=.0

static func bar_time(index:float)->float:
	var section:=floorf(index/16.)
	var part:=index-section*16.
	var correction:=(ANCHOR-16.*NOMINAL)*part/16.
	return FIRST+section*ANCHOR+part*NOMINAL+correction

static func beat(s:float)->float:
	return (s-FIRST)*16./ANCHOR

static func doubled(i:float)->bool:
	# Hit the second spring on the fills and final choruses. The kick
	# remains the floor contact. A rest in the score lets the cloth settle.
	return (i>=8. and i<16.) or (i>=78. and i<94.) or (i>=104. and i<120.) or (i>=138. and i<168.)

func _chart():
	chart.clear()
	var start:=4 if offset<1. else 72
	for i in range(start,175):
		var d:=doubled(i)
		var k:=i-start
		if k<12 and k%2:continue
		if not d and k>=12 and i%4==3:continue
		var motion:=1 if k<6 else int((CHORUS if d else VERSE)[k%16])
		chart.append(Vector2(bar_time(i)-offset,motion))
		if d and k>13 and i%8==6:
			chart.append(Vector2(bar_time(i+.5)-offset,1))

func begin(audio,short_take:bool,help:bool):
	stop()
	mix=audio
	mode=LIVE
	reprise=short_take
	assisted=help
	song=REFRAIN if short_take else MASTER
	duration=SHORT if short_take else FULL
	offset=CUT if short_take else .0
	elapsed=.0
	timecode=.0
	lead=2
	hits=0
	combo=0
	next=0
	run=0
	strong=0
	accent=.0
	miss=.0
	flare=.0
	label=-1
	transport=.0
	ended=false
	underrun=.0
	last_tap=-1.
	if is_instance_valid(mix) and mix.has_method("begin_concert"):
		playhead=mix.begin_concert(song,.42)
	if is_instance_valid(playhead):
		duration=playhead.stream.get_length()
		latency=clampf(AudioServer.get_output_latency(),.0,.2)
		playhead.finished.connect(_finish,CONNECT_ONE_SHOT)
	silence=not is_instance_valid(playhead)
	_chart()

func stop():
	if is_instance_valid(playhead):
		if playhead.finished.is_connected(_finish):playhead.finished.disconnect(_finish)
		if is_instance_valid(mix) and mix.concert==playhead:mix.end_concert()
		else:playhead.stop()
	playhead=null

func _finish():
	if mode!=LIVE:return
	ended=true
	transport=duration
	elapsed=duration

func position()->float:
	if silence:return maxf(elapsed,transport)
	if not is_instance_valid(playhead) or playhead.stream_paused:return transport
	# Correct for a mix buffer and the device latency. While paused both the
	# player and owning level are pausable. No wall clock enters this sum.
	if not playhead.playing:return transport
	var head:=playhead.get_playback_position()+AudioServer.get_time_since_last_mix()-latency
	# One input event may sample just before the mixer starts a new
	# buffer. Keep the same monotonic time for input, cloth and the HUD.
	transport=clampf(head,transport,duration)
	return transport

func _window(index:int)->float:
	var radius:=.194 if assisted else .14
	if index+1<chart.size():radius=minf(radius,(chart[index+1].x-chart[index].x)*.49)
	if index>0:radius=minf(radius,(chart[index].x-chart[index-1].x)*.49)
	return radius

func _advance_past(now:float):
	while next<chart.size() and now>chart[next].x+_window(next):
		combo=0
		miss=.32
		next+=1

func tap(action:String,when:float)->bool:
	if mode!=LIVE or when-last_tap<.064:return false
	last_tap=when
	_advance_past(when)
	if next>=chart.size():return false
	var lane:=int(chart[next].y)
	var difference:=when-chart[next].x
	var finger:=1 if action=="action" else STEPS.find(action)
	label=finger
	flare=.24
	if absf(difference)>_window(next) or (not assisted and lane!=finger):
		miss=.21
		combo=0
		return false
	next+=1
	hits+=1
	combo+=1
	strong+=int(absf(difference)<=.07)
	run=maxi(combo,run)
	lead=2 if lane==1 else (1 if lane==0 else 3)
	if combo>0 and combo%4==0:lead=(hits/4+5)%10
	accent=.347
	miss=.0
	last_error=difference
	label=lane
	return true

func award()->int:
	var ratio:=float(hits+strong*.25)/maxf(1.,chart.size()*1.25)
	return int(ratio>.12)+int(ratio>.46)+int(ratio>.79)

func advance(dt:float,help:bool):
	assisted=help
	flare=maxf(.0,flare-dt)
	accent=maxf(.0,accent-dt)
	miss=maxf(.0,miss-dt)
	if mode!=LIVE:return
	if not ended and not silence:
		if not is_instance_valid(playhead):silence=true
		elif not playhead.playing and not playhead.stream_paused:
			# Godot clears playing before dispatching finished in the idle
			# pass. Let the driver announce the last sample before releasing it.
			underrun+=dt
			silence=underrun>=.18
		else:underrun=.0
	elapsed=minf(duration,maxf(transport,elapsed)+dt) if silence else position()
	timecode=offset+elapsed
	_advance_past(elapsed)
	if ended or (silence and elapsed>=duration):
		stars=award()
		best=maxi(best,hits)
		settled=true
		mode=BOW
		stop()

