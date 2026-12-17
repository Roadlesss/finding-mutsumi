extends RefCounted
# Animation accents measured in the delivered Kawai performance. Samples
# are played unpitched. No timer tries to recreate a second backing track.
const TRACK="ch2_piano_haruhikage_motif"
const TAPS:=[
	Vector2(0.029,30),Vector2(0.349,21),Vector2(0.677,23),Vector2(1.029,30),Vector2(1.357,23),
	Vector2(1.701,33),Vector2(2.029,32),Vector2(2.389,21),Vector2(2.733,23),Vector2(3.069,30),
	Vector2(3.381,23),Vector2(3.749,29),Vector2(4.229,29),Vector2(4.757,22),Vector2(5.101,28),
	Vector2(5.429,29),Vector2(5.781,30),Vector2(6.461,23),Vector2(6.813,19),Vector2(7.141,28),
	Vector2(7.469,23),Vector2(7.813,21),Vector2(8.173,29),Vector2(8.493,30),Vector2(9.165,33),
	Vector2(9.525,30),Vector2(9.853,32),Vector2(10.197,19),Vector2(10.533,30),Vector2(10.885,19),
	Vector2(11.205,28),Vector2(11.565,23),Vector2(11.917,29),Vector2(12.389,22),Vector2(12.917,30),
	Vector2(13.253,32),Vector2(13.597,22),Vector2(13.949,19),Vector2(14.285,30),Vector2(14.621,25),
	Vector2(14.965,21),Vector2(15.317,30),Vector2(15.645,23),Vector2(15.981,21),Vector2(16.317,33),
	Vector2(16.653,23),Vector2(17.021,19),Vector2(17.325,32),Vector2(17.669,33),Vector2(18.021,35),
	Vector2(18.357,33),Vector2(18.693,25),Vector2(19.037,33),Vector2(19.373,32),Vector2(19.717,25),
	Vector2(20.053,23),Vector2(20.397,32),Vector2(20.733,30),Vector2(21.101,26),Vector2(21.413,30),
	Vector2(21.949,30),Vector2(22.429,22),Vector2(22.781,26),Vector2(23.109,22),Vector2(23.477,29),
	Vector2(23.789,26),Vector2(24.149,23),Vector2(24.501,29),Vector2(24.829,22),Vector2(25.173,30),
	Vector2(25.653,30),Vector2(26.173,32),Vector2(26.749,25),Vector2(27.325,21),Vector2(27.749,30),
	Vector2(28.173,25),Vector2(28.621,28),Vector2(29.173,26),Vector2(29.525,25),Vector2(29.989,16),
	Vector2(30.445,33),Vector2(30.709,26),Vector2(31.405,23),
]
var corner
var g
var desk:Node3D
var keyboard:Node3D
var sheets:Node3D
var solo:AudioStreamPlayer
var elapsed:=-1.
var cursor:=0
var span:=35.1
var key_tweens:={}
var last:=-2.
var phrase:=0
var wait:=-1.
var clock:=.0
var played:=false

func install(room,stand:Node3D):
	corner=room
	g=room.g
	desk=stand
	keyboard=room.group(desk,Vector3(.0,.868,.384),"KeyBed")
	g.hot(keyboard,Vector3.ZERO,.203,press_key,2.63)
	g.targets.back().append(closest)
	sheets=room.group(desk,Vector3(.0,1.147,.227),"OpenScore")
	g.hot(sheets,Vector3.ZERO,.241,listen,2.739)

func closest(eye:Vector3,axis:Vector3)->Vector3:
	var src:=desk.to_local(eye)
	var look:=desk.global_basis.transposed()*axis
	var x:=src.x
	if look.z<-.009:x+=look.x*maxf(.0,(.377-src.z)/look.z)
	return desk.to_global(Vector3(clampf(x,-.786,.786),.858,.377))

func key_number()->int:
	var hit:=desk.to_local(closest(g.cam.global_position,-g.cam.global_basis.z))
	return clampi(roundi(hit.x/.031+25.5),0,51)

func _tap(index:int,hold:float):
	var key:MeshInstance3D=corner.keys[index]
	if key_tweens.has(index) and key_tweens[index].is_valid():key_tweens[index].kill()
	var tw:=key.create_tween()
	key_tweens[index]=tw
	tw.tween_property(key,"rotation:x",.089,.046).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(hold)
	tw.tween_property(key,"rotation:x",.0,.141).set_trans(Tween.TRANS_SINE)
	if corner.school.company:
		corner.school.company.turn_to_sound(key.global_position)
		corner.school.company.nod=maxf(corner.school.company.nod,.446)

func selected(ob)->bool:
	return ob==keyboard or ob==sheets

func press_key():
	if corner.garden.open or g.school_lights.countdown>=.0 or clock-last<.056:return
	if elapsed>=.0:stop()
	var index:=key_number()
	_tap(index,.084)
	var k:=clampi(floori(index*8./52.),0,7)
	g.sounds.point(corner.keys[index],"note"+str(k),-6.7,1.,10.4,false,"piano")
	g.record("piano:key:"+str(k))
	if clock-last>2.17:phrase=0
	last=clock
	phrase+=1
	# One touch introduces the recital. Repeated touches leave time to play
	# any keys instead. Either an eight-note phrase or the coda calls her.
	wait=.914 if phrase==1 else (.326 if phrase>=8 else -1.)

func listen():
	if corner.garden.open or g.school_lights.countdown>=.0:return
	if elapsed>=.0:
		stop()
		return
	wait=-1.
	cursor=0
	phrase=0
	elapsed=.0
	solo=g.sounds.begin_concert(TRACK,.66)
	if is_instance_valid(solo):span=solo.stream.get_length()
	g.record("piano:recital")

func stop():
	wait=-1.
	elapsed=-1.
	phrase=0
	if is_instance_valid(solo) and is_instance_valid(g) and is_instance_valid(g.sounds) and g.sounds.concert==solo:g.sounds.end_concert()
	solo=null

func _finish():
	stop()
	if not corner.school.company or g.player.position.distance_to(corner.school.company.root.global_position)>3.73:return
	played=true
	g.record("piano:complete")
	g.school_lights.meet()

func tick(dt:float):
	clock+=dt
	if wait<.0 and elapsed<.0:return
	if g.rewinding or g.host.changing or g.school_lights.countdown>=.0 or desk.global_position.distance_to(g.player.position)>4.91:
		stop()
		return
	if wait>=.0:
		wait-=dt
		if wait<=.0:
			if phrase>=8:_finish()
			elif phrase==1:listen()
		return
	if is_instance_valid(solo):
		if g.sounds.concert!=solo:
			stop()
			return
		if not solo.playing:
			_finish()
			return
		elapsed=clampf(solo.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency(),.0,span)
	else:elapsed+=dt
	while cursor<TAPS.size() and TAPS[cursor].x<=elapsed:
		if elapsed-TAPS[cursor].x<.19:_tap(int(TAPS[cursor].y),.09)
		cursor+=1
	if elapsed>=span:_finish()
