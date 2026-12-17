extends RefCounted

# The singer has her own music branch. A spoken line has one owner and one
# route, never a head speaker plus a louder copy in the centre.
var centre:AudioStreamPlayer
var point:AudioStreamPlayer3D
var source:WeakRef
var booth:WeakRef
var mode:=&"direct"
var surface:=&"clear"
var room:=&"dry"
var distance:=.0
var loss:=.0
var local_head:=Vector3.ZERO
var head_bone:=-1
var skeleton:WeakRef
var channel:=&""
var hi:AudioEffectHighPassFilter
var lo:AudioEffectLowPassFilter
var vertical:AudioEffectNotchFilter
var space:AudioEffectReverb
var bass_slot:=-1
var treble_slot:=-1
var vertical_slot:=-1
var room_slot:=-1
var gated:=false
var position:=Vector3.ZERO

func install(bus:StringName):
	# Put all colour AFTER the common mouth analyser. A change of doorway
	# must never change the mechanical motion of the speaker's lips.
	channel=bus
	var i:=AudioServer.get_bus_index(channel)
	if i<1:return
	hi=AudioEffectHighPassFilter.new()
	lo=AudioEffectLowPassFilter.new()
	for f in [hi,lo]:
		f.resonance=.707
		f.db=AudioEffectFilter.FILTER_12DB
	hi.cutoff_hz=171.
	lo.cutoff_hz=17500.
	# Stereo panning alone cannot distinguish a high source from a low
	# one. A narrow moving notch supplies an extra elevation cue.
	vertical=AudioEffectNotchFilter.new()
	vertical.resonance=2.45
	vertical.cutoff_hz=17900.
	vertical.db=AudioEffectFilter.FILTER_6DB
	space=AudioEffectReverb.new()
	space.damping=.54
	space.spread=.79
	space.hipass=.25
	space.dry=.99
	bass_slot=AudioServer.get_bus_effect_count(i)
	treble_slot=bass_slot+1
	vertical_slot=bass_slot+2
	room_slot=bass_slot+3
	for fx in [hi,lo,vertical,space]:
		var k:=AudioServer.get_bus_effect_count(i)
		AudioServer.add_bus_effect(i,fx)
		AudioServer.set_bus_effect_enabled(i,k,false)

func _air(next:StringName):
	if next==room:return
	room=next
	var i:=AudioServer.get_bus_index(channel)
	if i<1:return
	if room==&"dry":
		AudioServer.set_bus_effect_enabled(i,room_slot,false)
		return
	# Approximate the short return from the woodwork or the high ceiling.
	# The open sky and booths have much less room sound than stone or glass.
	var shape:=Vector3(.33,9.,.042)
	match room:
		&"closet":shape=Vector3(.212,5.,.033)
		&"glass":shape=Vector3(.48,14.,.054)
		&"class":shape=Vector3(.46,11.,.047)
		&"palace":shape=Vector3(.733,23.,.074)
		&"open":shape=Vector3(.18,6.,.017)
	space.room_size=shape.x
	space.predelay_msec=shape.y
	space.wet=shape.z
	AudioServer.set_bus_effect_enabled(i,room_slot,true)

func _tone(next:StringName,hz:float,notch:=17900.):
	if surface!=next:
		surface=next
		var i:=AudioServer.get_bus_index(channel)
		if i>0:
			AudioServer.set_bus_effect_enabled(i,bass_slot,next==&"crt")
			AudioServer.set_bus_effect_enabled(i,treble_slot,next!=&"clear")
			AudioServer.set_bus_effect_enabled(i,vertical_slot,next==&"high" or next==&"low")
	if absf(lo.cutoff_hz-hz)>4.:lo.cutoff_hz=hz
	if absf(vertical.cutoff_hz-notch)>8.:vertical.cutoff_hz=notch

func clear():
	for p in [centre,point]:
		if not is_instance_valid(p) or p.stream==null:continue
		p.stop()
		p.stream=null
	_air(&"dry")
	if lo:_tone(&"clear",17500.)
	source=null
	booth=null
	skeleton=null
	head_bone=-1
	mode=&"direct"
	distance=.0
	loss=.0
	gated=false
	position=Vector3.ZERO

static func _here(n,cam:Camera3D)->bool:
	return is_instance_valid(n) and n is Node3D and n.is_inside_tree() and n.is_visible_in_tree() and not n.is_queued_for_deletion() and n.get_world_3d()==cam.get_world_3d()

static func _place(ch:int,live)->StringName:
	match ch:
		1:
			var q=live.get("port")
			if q:
				if q.get("sea"):return &"open"
				if q.get("act")==2:return &"glass"
			return &"closet"
		2:return &"class"
		3:return &"coach"
		5:return &"palace"
		4,6,7,8:return &"open"
	return &"coach"

func _pick(game,who:String,key:String,people:Array):
	# Never re-spatialise a radio edit, the trial's announcement, the
	# player's viewpoint, or an uncast narrator.
	if who=="" or who=="nyamu" or key.begins_with("6.saki_radio_"):return
	if not is_instance_valid(game.live):return
	var cam:=game.get_viewport().get_camera_3d() as Camera3D
	if not cam:return
	if game.chapter==1:
		var port=game.live.get("port")
		var area=port.get("alley") if port else null
		if area and key=="monitor_mutsumi_call":
			var panel=area.get("screen")
			if _here(panel,cam):
				source=weakref(panel)
				mode=&"crt"
			return
		if area and who=="anon":booth=weakref(area)
	var nearest:=INF
	var chosen:Node3D
	# Reflections, cut-in doubles and backstage groups do not add volume.
	for ref in people:
		var actor=ref.get_ref()
		if not _here(actor,cam):continue
		var d:=cam.global_position.distance_squared_to(actor.global_position)
		if d<nearest:
			chosen=actor
			nearest=d
	if not chosen and who=="raana_bay" and game.get("cat_positions") is Array:
		for item in game.cat_positions:
			if game.chapter!=item[1] or not _here(item[0],cam):continue
			var singer=item[0]
			if not singer.has_meta("tour_collectible") or not _here(singer.get("face"),cam):continue
			var d:=cam.global_position.distance_squared_to(singer.face.global_position)
			if d<nearest:
				chosen=singer.face
				nearest=d
				mode=&"doll"
	if not chosen:return
	source=weakref(chosen)
	if mode==&"doll":return
	mode=&"head"
	var rig:=chosen.get("sk") as Skeleton3D
	if rig:
		head_bone=rig.find_bone("Head")
		if head_bone>=0:
			skeleton=weakref(rig)
			var centre_of_face=chosen.get("head_local")
			local_head=centre_of_face if centre_of_face is Vector3 else rig.get_bone_global_rest(head_bone).affine_inverse()*Vector3(.0,1.45,.0)

func begin(owner,game,who:String,key:String,people:Array)->Node:
	clear()
	_pick(game,who,key,people)
	if mode==&"direct":
		if not is_instance_valid(centre):
			centre=AudioStreamPlayer.new()
			centre.name="Dialogue"
			centre.process_mode=Node.PROCESS_MODE_PAUSABLE
			centre.bus=channel
			owner.add_child(centre)
		return centre
	if not is_instance_valid(point):
		point=AudioStreamPlayer3D.new()
		point.name="DialoguePoint"
		point.process_mode=Node.PROCESS_MODE_PAUSABLE
		point.bus=channel
		point.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		point.max_distance=.0
		point.attenuation_filter_db=.0
		point.panning_strength=1.39
		point.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		owner.add_child(point)
	# Each new owner starts with empty delay lines. Bypassing a reverb
	# alone freezes the previous voice in its comb filters until unmuted.
	var i:=AudioServer.get_bus_index(channel)
	if i>0:
		AudioServer.remove_bus_effect(i,room_slot)
		AudioServer.add_bus_effect(i,space,room_slot)
	follow(game,owner.volume(false))
	return point

func _mouth(actor:Node3D)->Vector3:
	if mode!=&"head":return actor.global_position
	if skeleton:
		var rig=skeleton.get_ref()
		if is_instance_valid(rig) and rig.is_inside_tree():
			return rig.to_global(rig.get_bone_global_pose(head_bone)*local_head)
	return actor.to_global(Vector3(.0,1.45,.0))

func _pane(actor:Node3D,eye:Vector3)->bool:
	if not booth:return false
	var area=booth.get_ref()
	if not is_instance_valid(area) or area.get("anon")!=actor:return false
	var door:=area.get("cab_door") as Node3D
	if not door or not door.is_visible_in_tree() or not door.is_inside_tree():return false
	# A rattle turns the jammed latch at most .048 rad. Only a real swing,
	# walking out, or moving the listener behind the pane should clear it.
	if absf(wrapf(door.rotation.y,-PI,PI))>.12:return false
	var hinge:=door.get_parent() as Node3D
	if not hinge:return false
	var p:=hinge.to_local(actor.global_position)-door.position
	var q:=hinge.to_local(eye)-door.position
	return _inside(p) and not _inside(q)

static func _inside(p:Vector3)->bool:
	return p.x> -3.85 and p.x<.24 and p.z<-.028 and p.z> -2.62 and p.y>=-.095 and p.y<2.72

func follow(game,db:float):
	if mode==&"direct" or not is_instance_valid(point):return
	var cam:=game.get_viewport().get_camera_3d() as Camera3D
	if not cam:return
	var eye:=cam.global_position
	var actor=source.get_ref() if source else null
	var onstage:=_here(actor,cam)
	position=_mouth(actor) if onstage else eye-cam.global_basis.z*.42
	point.global_position=position
	distance=eye.distance_to(position)
	# Native inverse distance, with a moving speech radius to keep words
	# legible across a hall. The close ceiling follows the same single gain.
	point.unit_size=maxf(.001,minf(distance,1.74+.32*maxf(2.56,distance)))
	point.max_db=clampf(db,-80.,.0)
	loss=linear_to_db(minf(1.,point.unit_size/maxf(.001,distance)))
	gated=onstage and _pane(actor,eye)
	if not onstage:
		_air(&"dry")
		_tone(&"clear",17500.)
		return
	_air(_place(game.chapter,game.live))
	if gated:_tone(&"glass",4460.)
	elif mode==&"crt":_tone(&"crt",6470.)
	else:
		# A modest pinna cue differentiates front from rear on stereo
		# headphones without fading out sources behind the camera.
		var direction:=eye.direction_to(position)
		var rear:=smoothstep(.06,.94,direction.dot(cam.global_basis.z))
		var up:=direction.dot(cam.global_basis.y)
		var below:=smoothstep(.15,.95,-up)
		var above:=smoothstep(.18,.95,up)
		var colour:=maxf(rear,maxf(.83*below,.45*above))
		var level:=maxf(above,below)
		var side:=&"rear" if level<=.012 else (&"high" if up>0. else &"low")
		var notch:=lerpf(17900.,9760. if up>0. else 6650.,level)
		_tone(side if colour>.012 else &"clear",lerpf(17500.,8200.,colour),notch)

