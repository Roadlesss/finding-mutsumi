extends RefCounted

# Store transform samples, never viewport images. 4.4 s at 25 Hz also
# works at uneven frame rates; pause, loading and menus add no samples.
const N:=111
const SAMPLE:=.04
const STOP:=.63
const CLICK:=1.105
const RUN:=1.225
const RESTORE:=2.486
const LIVE:=3.312
var marks:Array=[]
var cursor:=0
var clock:=.0
var next:=.0
var counter:=.0
var written:=0
var channels:Array[Node3D]=[]
var bulbs:Array=[]
var lights:Array[Light3D]=[]
var photo:Node3D
var release:=Transform3D()
var wake:=Transform3D()
var wake_fov:=54.
var arm:=-1.
var recovering:=false
var saved:Array=[]
var take_off:=-1.
var stopped:=false

func _wire(q):
	var s=q.s
	channels=[s.shadow,s.company.root,q.ghost,q.door,q.intro.hatch,s.warning,s.pursuit.moving_lamp,q.beamlight,s.props.spool,s.props.strip]
	for part in s.silhouette.joints.values():channels.append(part)
	var gallery=s.garden.annex.hurdles
	for leaf in gallery.hinges:channels.append(leaf)
	channels.append(gallery.gate)
	var loose:=Node3D.new()
	loose.name="FallingPrint"
	q.night.add_child(loose)
	var paper:MeshInstance3D=q.bezel(loose,Vector3.ZERO,Vector3(.146,.104,.0019),.001,"eee1c4")
	paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var still:=MeshInstance3D.new()
	var face:=QuadMesh.new()
	face.size=Vector2(.133,.086)
	var ink:=StandardMaterial3D.new()
	ink.albedo_texture=s.props.keepsakes.shot.albedo_texture
	ink.roughness=.667
	face.material=ink
	still.mesh=face
	still.position=Vector3(.0,.003,.00114)
	still.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loose.add_child(still)
	loose.hide()
	photo=loose
	channels.append(photo)
	lights=[q.beamlight,q.fringe,s.warning,s.pursuit.moving_lamp]
	for kit in q.lamps:
		lights.append(kit[0])
		bulbs.append(kit[1])

func discard():
	marks.clear()
	saved.clear()
	written=0
	next=.0
	cursor=0
	clock=.0
	arm=-1.
	if is_instance_valid(photo):photo.hide()

func _state(q)->Array:
	var poses:Array[Transform3D]=[]
	var energy:=PackedFloat32Array()
	for src in channels:poses.append(src.transform)
	for src in lights:energy.append(src.light_energy)
	for mat in bulbs:energy.append(mat.emission_energy_multiplier)
	return [clock,q.g.cam.global_transform,q.g.cam.fov,poses,energy,photo.visible]

func sample(q,dt:float,force:=false):
	if not q.blackout or q.s.trapped:return
	if channels.is_empty():_wire(q)
	clock+=dt
	if not force and clock<next:return
	next=clock+SAMPLE
	var mark:=_state(q)
	if marks.size()<N:marks.append(mark)
	else:marks[cursor]=mark
	cursor=(cursor+1)%N
	written+=1

func _mark(index:int)->Array:
	return marks[(cursor+index-marks.size()+N)%N]

func _pose(q,a:Array,b:Array,t:float):
	q.g.cam.global_transform=a[1].interpolate_with(b[1],t)
	q.g.cam.fov=lerpf(a[2],b[2],t)
	for i in channels.size():channels[i].transform=a[3][i].interpolate_with(b[3][i],t)
	for i in lights.size():
		var intensity:=lerpf(a[4][i],b[4][i],t)
		lights[i].light_energy=intensity
		if i>=4:lights[i].visible=intensity>.005
	for i in bulbs.size():
		var j:=i+lights.size()
		bulbs[i].emission_energy_multiplier=lerpf(a[4][j],b[4][j],t)
	photo.visible=b[5] if t>.5 else a[5]

func reverse(q,amount:float):
	if marks.is_empty():return
	var from:float=_mark(0)[0]
	var to:float=_mark(marks.size()-1)[0]
	var at:=lerpf(to,from,amount)
	counter=maxf(.0,take_off-(to-at))
	while arm>0 and _mark(arm)[0]>at:arm-=1
	var a:=_mark(arm)
	var b:=_mark(mini(arm+1,marks.size()-1))
	var local:=clampf((at-float(a[0]))/maxf(.0001,b[0]-a[0]),.0,1.)
	_pose(q,a,b,local)
	if q.image_mat:q.image_mat.set_shader_parameter("clock",counter)

func kill(q):
	sample(q,.0,true)
	saved=_state(q)
	release=q.g.cam.global_transform
	take_off=q.since+STOP
	counter=q.since
	recovering=false
	stopped=false
	photo.show()
	photo.global_transform=release.translated_local(Vector3(.196,-.148,-.537))

func hit(q,dt:float):
	var s=q.s
	var g=q.g
	var t:float=q.caught
	var reduced:bool=g.controls.prefs.reduced
	var hold:=smoothstep(.0,.339,t)
	var fall:=smoothstep(.325,STOP,t)
	var from_eye:Vector3=release.origin-s.shadow.global_position
	var heading:=atan2(from_eye.x,from_eye.z)
	s.shadow.rotation.y=lerp_angle(s.shadow.rotation.y,heading,1.-exp(-dt*22.))
	s.silhouette.gaze_yaw=s.shadow.rotation.y
	s.silhouette.stepping=.0
	s.silhouette.inspection=.0
	s.strike=smoothstep(.031,.361,t)
	s.silhouette.pose(s.clock+t,false)
	var eye:Vector3=s.silhouette.joints.Pupil.global_position
	var forward:=Vector3(sin(heading),.0,cos(heading))
	var end:=eye+forward*(.654 if reduced else .348)-Vector3.UP*.056
	var face:=Transform3D(Basis(),end).looking_at(eye,Vector3.UP)
	var reached:=release.interpolate_with(face,hold)
	# Fall above the player's actual walking surface, never below a stair.
	var landing:=release
	landing.origin=g.player.global_position+Vector3.UP*(.824 if reduced else .245)
	landing.basis=Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,-.323)*Basis(Vector3.BACK,-.127 if reduced else -1.175)
	g.cam.global_transform=reached.interpolate_with(landing,fall)
	g.cam.fov=lerpf(lerpf(q.film_start,46.,hold),56.,fall)
	s.warning.position=eye+forward*.193+Vector3.UP*.152
	s.warning.light_energy=1.576+.714*hold
	s.pursuit.moving_lamp.light_energy=.176
	q.fringe.light_energy=.669
	q.beamlight.light_energy=2.45*(1.-fall)
	var slip:=smoothstep(.307,.625,t)
	photo.global_transform=g.cam.global_transform*Transform3D(Basis.from_euler(Vector3(.17+slip*.687,-.37,.199-slip*1.886)),Vector3(.228-slip*.165,.014-.168*slip*slip,-.643+.221*slip))
	if t>=.345 and t-dt<.345:
		g.sounds.play_cue("snap",-2.99,.654)
		g.sounds.point(photo,"paper",-8.,.714,5.)
		g.record("prefect:shutter")
	counter=q.since+t
	sample(q,dt)
	q.claws=hold

func _restore(q):
	var g=q.g
	if not saved.is_empty():_pose(q,saved,saved,.0)
	photo.hide()
	g.cam.position=Vector3(.0,1.61,.0)
	g.cam.rotation=Vector3.ZERO
	q.repositioned=true
	g.from_point=q.captured_from
	g.checkpoint_reason="ruler"
	g.record("retry:ruler")
	g.restore()
	g.checkpoint_reason=""
	wake=g.cam.global_transform
	wake_fov=q.film_start
	g.record("prefect:rewound")
	q.s.pursuit.safe=maxf(q.s.pursuit.safe,4.51)
	q._fixtures(.016,g.player.global_position)
	counter=q.since
	g.sounds.play_cue("puff",-7.7,.911)
	if g.host and preload("res://wording.gd")._bank.has("2.rewind_breath"):g.host.aside("2.rewind_breath",2.74)
	q.hand.hands.show()
	q.hand.held=.0
	q.hand.want=true
	recovering=true

func tick(q,dt:float):
	var g=q.g
	q.caught+=dt
	var t:float=q.caught
	var reduced:bool=g.controls.prefs.reduced
	var replay:=smoothstep(CLICK+.099,RUN+.125,t)*(1.-smoothstep(RESTORE-.094,RESTORE+.006,t))
	var dark:=smoothstep(.469,.626,t)*(1.-smoothstep(RUN,RUN+.117,t))
	var sting:float=1.-smoothstep(.017,.427,t)
	var jolt:=.0
	if t<=STOP:
		hit(q,dt)
	elif not stopped:
		stopped=true
		arm=marks.size()-1
		g.record("prefect:flatline")
	if t>=CLICK and t-dt<CLICK:
		g.sounds.play_cue("tape_eject_click",-6.81,.923)
	if t>=RUN and t-dt<RUN:
		g.record("prefect:reverse:"+str(marks.size()))
		g.sounds.play_cue("tape_rewind_click",-6.22,1.)
	if t>=RUN and t<RESTORE:
		reverse(q,smoothstep(.0,1.,(t-RUN)/(RESTORE-RUN)))
	elif t>=RESTORE:
		if not recovering:_restore(q)
		var u:=t-RESTORE
		jolt=(1.-smoothstep(.0,LIVE-RESTORE,u))*(.177 if reduced else 1.)
		g.cam.global_transform=wake*Transform3D(Basis.from_euler(Vector3(.109*cos(19.*u),.012*sin(21.*u),.038*sin(18.*u))*jolt),Vector3.UP*(-.18*jolt))
		g.cam.fov=lerpf(wake_fov,60.,jolt)
		q.claws=.0
	if q.image_mat:
		q.image_mat.set_shader_parameter("rewind",replay*(.371 if reduced else 1.))
		q.image_mat.set_shader_parameter("grab",q.claws*(1.-replay))
		q.image_mat.set_shader_parameter("tear",(.186 if reduced else .738)*(sting+.227*replay))
		q.image_mat.set_shader_parameter("black",dark)
		q.image_mat.set_shader_parameter("wake",jolt)
		q.image_mat.set_shader_parameter("clock",counter)
	if t<LIVE:return
	q.caught=-1.
	q.repositioned=false
	g.player.velocity=Vector3.ZERO
	q.since=counter
	if q.image_mat:
		for key in ["grab","tear","wake","rewind","black"]:q.image_mat.set_shader_parameter(key,.0)
	g.record("prefect:awake")
	discard()
