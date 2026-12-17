extends "res://episodes/develop/pursuit.gd"
const Fit=preload("res://actors/hands.gd")
const ANGEL=Vector3(.751,.021,-79.761)
var gesture
var palm
var palm_point
var reach_back
var reveal_card
var shade
var old_view:=Transform3D.IDENTITY
var old_fov:=56.
var old_feet:=Vector3.ZERO
var old_doll:=Transform3D.IDENTITY
var turn_over:=.0
var blink:=.0
var inked:=false
var usher:=false
var settled:=false
var exit_requested:=false
var sent:=false
var shutter_silence:=false
var words:={}
var look_awake:=false
var seal:=false
var keeper:=0
var before_leave:=Vector3.ZERO
var previous_heading:=.0
func _prepare_reveal():
	gesture=group(cam)
	palm=Fit.install(gesture,"support")
	gesture.hide()
	gesture.scale=Vector3(.776,.776,.776)
	palm_point=group(gesture,V(-.007,.005,-.019))
	reach_back=group(cam)
	var fit=Fit.install(reach_back,"support")
	if fit and fit.get_blend_shape_count()>0:fit.set_blend_shape_value(0,.585)
	reach_back.scale=V(-.712,.712,.712)
	reveal_card=group(reach_back,V(.016,.019,-.037))
	shade=Plate.photo(reveal_card,Vector3.ZERO,Plate.archive(9),Vector2(.211,.119),1.,.005)
	shade.material_override.set_shader_parameter("glow",.539)
	reveal_card.scale.x=-1.
	var back=_metal(reveal_card,"Frame",V(.0,.0,-.002))
	back.scale=V(.255,.275,.157)
	back.layers=1<<19
	shade.layers=1<<19
	reach_back.hide()
	_for_lamp(doll,Color("f6d6d2"),.866)
	_for_lamp(girl,Color("ce9a9e"),.732)
	_for_lamp(cat,Color("ddc9bf"),.882)
	_for_lamp(mutsumi,Color("edc7bf"),.948)

func _for_lamp(who:Node3D,tint:Color,level:float):
	if who and who.has_method("set_gel"):who.set_gel(tint,level)
func _speak(id:String,duration:=2.477,for_whom=null):
	if words.has(id) or host.line(id)=="":return
	words[id]=true
	host.voice(id,duration)
	if for_whom and for_whom.has_method("speak"):for_whom.speak(duration)

func _change(where:String):
	phase=where
	timer=.0
	lens=false
	focus=""
	old_view=cam.global_transform
	old_fov=cam.fov
	old_feet=pos
	jump_queue=.0

func _camera_track(at:Vector3,look:Vector3,fov:float,t:float):
	var dest=Transform3D(Basis.looking_at(look-at,Vector3.UP),at)
	cam.global_transform=old_view.interpolate_with(dest,t)
	cam.fov=lerpf(old_fov,fov,t)

func _begin_lift():
	old_doll=doll.global_transform
	_change("lift")
	gesture.visible=true
	gesture.scale=Vector3.ONE*.776
	gesture.position=V(.138,-.359,-.286)
	gesture.rotation=V(.115,.269,-.165)
	sfx("motor")
	host.foley.point(desk,"paper",-14.,.818,5.)
	host.say(preload("res://wording.gd").text("ub6aee22c47"),"那是……暗房的照片放大机！把小睦放进光圈下重新放大显影，就能把她带回来了！",3.6)
	look_awake=false

func _focus_lens(progress:float):
	var delta=.105*progress
	carriage.position.y=1.653+delta
	projection.scale.y=.386+delta
	projection.position.y=1.127+delta*.5
	lightpool.position.y=1.279+delta
	lightpool.light_color=Color("ff4128").lerp(Color("ffdfbb"),progress)
	lightpool.light_energy=.423+progress*.687
	projection.material_override.set_shader_parameter("hue",lightpool.light_color)
	projection.material_override.set_shader_parameter("strength",.216+progress*.081)
	paper.material_override.set_shader_parameter("glow",.296+.707*progress)

func _lift(dt:float):
	var reach_t=smoothstep(.0,1.05,timer)
	var cup=smoothstep(.65,1.45,timer)
	var sweep=smoothstep(2.45,3.75,timer)
	var grow=smoothstep(2.25,3.85,timer)
	var holder=V(.049,-.074,-.336)
	var turn_t=smoothstep(1.95,3.45,timer)
	var start=REVIVE+V(.054,1.233,1.092)
	var finish=REVIVE+V(.244,1.419,2.123)
	var look=ALTAR+V(.0,.146,.047)
	var target=look.lerp(ANGEL+V(.0,1.258,.0),turn_t)
	_camera_track(start.lerp(finish,turn_t),target,55.6,reach_t)
	_focus_lens(smoothstep(.0,2.15,timer))
	gesture.position=V(.157,-.354,-.276).lerp(holder,smoothstep(.19,1.05,timer))+V(-.178,-.19,-.08)*sweep
	gesture.rotation=V(.217,.258,-.121+.192*cup)
	if palm and palm.get_blend_shape_count()>0:palm.set_blend_shape_value(0,.219+.557*cup)
	var doll_target=palm_point.global_transform
	var sec=old_doll.origin.bezier_interpolate(old_doll.origin+V(-.031,.201,.11),doll_target.origin+V(-.021,.11,-.074),doll_target.origin,cup)
	doll.position=sec
	doll.rotation=V(.087*cup,-.136-.257*cup,-.047+sin(PI*cup)*.12)
	if timer>2.05 and not look_awake:
		look_awake=true
		host.foley.silence(.287)
	blink=sin(PI*smoothstep(1.90,2.65,timer))*.54
	if timer>=2.30 and not lifted:
		lifted=true
		doll.hide()
		mutsumi.show()
		host.perform(mutsumi,"rise",1.493,cam.global_position)
	if timer>2.55 and lifted and not shutter_silence:
		shutter_silence=true
		host.foley.point(desk,"glass",-13.,.596,7.)
		sfx("paper")
	if lifted:
		gesture.visible=sweep<.928
		var hand_start=cam.to_global(V(.042,-.061,-.367))
		mutsumi.position=hand_start.lerp(ANGEL,grow)+Vector3.UP*.109*sin(PI*grow)
		mutsumi.scale=Vector3.ONE*lerpf(.079,1.,grow)
		var a=cam.global_position-mutsumi.position
		mutsumi.rotation.y=atan2(a.x,a.z)
	if timer>3.95:
		gesture.hide()
		mutsumi.position=ANGEL
		mutsumi.scale=Vector3.ONE
		exchange.begin()

func _sun_lands():
	host.perform(mutsumi,"nod",1.8,cam.global_position)
	_speak("7.room4_reunion_mutsumi",3.804,mutsumi)
	host.foley.point(mutsumi,"page1",-18.7,.946,8.)

func _examine(dt:float):
	blink=move_toward(blink,.0,dt*2.689)
	var e=smoothstep(.0,.79,timer)
	var active=turn_over>.0
	if active:turn_over+=dt
	var turn=smoothstep(.0,.633,turn_over)
	var down=smoothstep(1.644,2.241,turn_over)
	# Keep the paper inside the narrow gate as it rolls over.
	var open=smoothstep(.405,1.704,turn_over)
	var field=48. if host.controls.prefs.reduced else 36.
	cam.fov=lerpf(lerpf(56.1,field,e),58.,open)
	reach_back.position=V(-.291,-.328,-.228).lerp(V(.021,-.063,-.227),e)+V(-.068,-.029,-.032)*open+V(-.041,-.27,.039)*down
	reach_back.rotation=V(-.018,.087,.049)
	reveal_card.rotation=V(-1.309+1.168*e,PI*(1.-turn),-.067+.1*turn)
	reveal_card.position=V(.017,.013,-.031)+V(.0,.061,.0)*e
	shade.material_override.set_shader_parameter("develop",smoothstep(.0,.764,turn_over))
	shade.material_override.set_shader_parameter("sepia",smoothstep(.216,.717,turn_over))
	screen_gate.material_override.set_shader_parameter("sepia",smoothstep(.372,1.146,turn_over))
	if active and turn>.58 and not paper_seen:
		paper_seen=true
		host.insert_film("A7-01",_sun_lands)
	screen_gate.material_override.set_shader_parameter("develop",.31+.69*turn)
	handoff.update(self)
	if timer>2.9 and not active:turn_over=.01
	if turn_over>1.894:_speak("7.room4_reunion_nyamu",5.971)
	if turn_over>=2.241:
		checked=true
		reach_back.hide()
		host.perform(mutsumi,"wave",1.173,cam.global_position)
		_change("walk")
		_locate(V(.26,.026,-86.218))
		_aim_at(exchange.HOME+V(.0,1.263,.0))
		keeper=1
		if not seal:seal=true
func _follow(dt:float):
	if not rescued:return
	if exit_requested:
		if pos.z> -88.391 or absf(pos.x)>3.35:exit_requested=false
		elif not _reuniting():
			_leave()
			return
	if not usher and pos.z< -87.211:
		host.perform(mutsumi,"run",.907,SUNSET)
		usher=true
	if usher:
		var goal=V(.259,.027,-90.892)
		var delta=goal-mutsumi.position
		if delta.length()>.092 and not settled:
			mutsumi.position=mutsumi.position.move_toward(goal,dt*3.316)
			mutsumi.rotation.y=lerp_angle(mutsumi.rotation.y,atan2(delta.x,delta.z),1.-exp(-dt*9.883))
		elif not settled and goal.z< -89.:
			settled=true
			host.perform(mutsumi,"relief",2.671,cam.global_position)
	if settled or not usher:
		var v=cam.position-mutsumi.position
		mutsumi.rotation.y=lerp_angle(mutsumi.rotation.y,atan2(v.x,v.z),1.-exp(-dt*5.934))
	handoff.update(self)

func _reuniting()->bool:
	return host.signs.speaking("7.room4_mutsumi_pick_cam") or host.signs.speaking("7.room4_reunion_mutsumi") or host.signs.speaking("7.room4_reunion_nyamu")

func _leave():
	# A single press can be buffered through the last line. Turning back
	# from the doorway cancels it without taking control away.
	if _reuniting():
		exit_requested=true
		return
	exit_requested=false
	before_leave=mutsumi.position
	previous_heading=mutsumi.rotation.y
	_change("leave")
	host.prepare_film("A7-02")
	sfx("paper")
	host.perform(mutsumi,"relief",1.912,cam.global_position)
func _together(dt:float):
	var approach=smoothstep(.0,.735,timer)
	var follow=smoothstep(1.215,2.091,timer)
	var sit=V(.259,.027,-90.892)
	mutsumi.position=before_leave.lerp(sit,approach)+V(-.021,.0,-.331)*follow
	mutsumi.rotation.y=lerp_angle(previous_heading,-.281,approach)
	var eye=V(-.135,1.293,-90.031).lerp(SUNSET+V(-.136,.058,.42),follow)
	var look=V(.082,1.171,-90.531).lerp(SUNSET+V(.0,.046,.0),follow)
	_camera_track(eye,look,lerpf(52.72,47.62,follow),approach)
	handoff.update(self)
	blink=.0 if host.prepare_film("A7-02") else smoothstep(1.305,1.877,timer)
	if timer>1.922 and not gone:
		gone=true
		host.insert_film("A7-02",host.advance)
