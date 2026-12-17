extends RefCounted
# A tripod is a place to return to, not a timer. The player can change
# height, distance, angle and lens at any point until they accept the print.
var yaw:=.0
var height:=1.57
var reach:=4.82
var incline:=.0
var iris:=.0
var opening:=false
var neutral:=false
var notice:=-1.
var pending:=false
var confirmed:=false
var seated:=false
var home_near:=.038
var wind_left:=6.38
var banked:=false

func lens_in(g):
	if g.scene_step!=3:return
	yaw=.0
	height=1.57
	reach=4.82
	iris=.0
	incline=.0
	pending=false
	confirmed=false
	banked=false
	notice=-1.
	neutral=false
	home_near=g.cam.near
	seated=false
	g.wait_cap_release=true
	g.did_snap=false
	g.snap_started=false
	g.sea_camera.hide()
	g.cap.hide()
	g.cam.near=maxf(home_near,.285)
	g.mark_n=g.nyamu.position
	g.mark_m=g.mutsu.position
	g.motion(g.nyamu,"jog",1.56)
	g.motion(g.mutsu,"jog",1.39)
	g._go_scene(4)

func _place(g):
	for k in g.friends:
		var n:Node3D=g.friends[k]
		n.position=g.POSITIONS[k]
		n.rotation=Vector3(.0,-n.position.x*.241,.0)
		if "velocity" in n:n.velocity=.0
		if "portrait_pose" in n:n.portrait_pose=g._group_pose
		g.motion(n,"wink" if k=="nyamu" else ("relief" if k=="soyo" else "smile"),1.62,g.CAMERA_POINT)
	seated=true
	notice=.0

func _walk_back(g):
	if g.snap_started:return
	pending=false
	g.cam.near=home_near
	g.whiteout=.16 if g.steady else .36
	g._choice()

func _read(id:String,fallback:String,g)->String:
	var word:String=g.host.line(id)
	return word if not word.is_empty() else g.chart.text(fallback)

func review(g):
	if g.scene_step!=5 or g.self_print==null or confirmed:return
	var still:Image=g.self_print.get_image()
	if not still or still.is_empty():return
	# A discarded attempt never touches the previous campaign photograph.
	if not banked:
		banked=g.host.journal.photo("08:selfie",still)
		if banked:g.host.photo_saved()
	confirmed=true
	g.did_snap=true
	if g.host.has_method("prepare_film"):g.host.prepare_film("A8-02")
	g._go_scene(10)

func finish(g,cap:bool):
	if not confirmed or g.scene_step!=10 or opening:return
	opening=true
	g.cam.near=home_near
	if cap:
		g.whiteout=.21 if g.steady else .66
		g._choice()
		g._lid()
		g.did_snap=true
		return
	# Only a confirmed exposure can trigger the bridge. Missing media and
	# held-to-skip playback both resolve to the same single continuation.
	g.print_cut=true
	var done:=func():
		if not is_instance_valid(g) or not g.is_inside_tree() or not g.print_cut:return
		g.print_cut=false
		g.whiteout=.0
		g._go_scene(8)
	if g.host.has_method("insert_film"):g.host.insert_film("A8-02",done)
	else:done.call()

func take(g):
	if g.snap_started or g.scene_step!=4:return
	if not seated:
		pending=true
		return
	pending=false
	g.snap_started=true
	g.exposed_angle=g.cam.fov
	g.banner.queue_redraw()
	if DisplayServer.get_name()=="headless":
		g._go_scene(5)
		return
	# Keep the live watercolour pass, but exclude captions and interface
	# from the permanent exposure. Restore the exact visibility on abort.
	var captions=g.host.signs
	var restore:bool=is_instance_valid(captions) and captions.visible
	if restore:captions.hide()
	await RenderingServer.frame_post_draw
	if restore and is_instance_valid(captions):captions.show()
	if not is_instance_valid(g) or not g.is_inside_tree() or g.gone:return
	if g.scene_step!=4 or g.host.changing:return
	var shot:Image=g.get_viewport().get_texture().get_image()
	if not shot or shot.is_empty():
		g.snap_started=false
		return
	g.self_print=ImageTexture.create_from_image(shot)
	g.whiteout=.26 if g.steady else .87
	g.sfx("camera")
	g._go_scene(5)

func accept(g,e:InputEvent):
	if e.is_echo() or opening:return
	var release:=e.is_action_pressed("photo") or e.is_action_pressed("action")
	if g.scene_step==5:
		if g.step_t<.254:return
		if e.is_action_pressed("extra") or e.is_action_pressed("alt_action") or e.is_action_pressed("lens"):
			g.self_print=null
			g.snap_started=false
			g._go_scene(4)
			notice=.0
		elif release:review(g)
		return
	if g.scene_step==10:
		if g.step_t<.27:return
		if release:finish(g,false)
		elif e.is_action_pressed("extra"):finish(g,true)
		return
	if g.scene_step!=4 or g.snap_started:return
	if e is InputEventMouseMotion:
		var scale0:float=g.host.sensitivity()
		yaw=clampf(yaw+e.relative.x*scale0,-.582,.582)
		incline=clampf(incline-e.relative.y*scale0,-.238,.316)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		height=clampf(height+(.109 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -.109),1.055,2.316)
	elif e.is_action_pressed("extra"):_walk_back(g)
	elif e.is_action_pressed("alt_action"):
		yaw=.0
		height=1.57
		reach=4.82
		incline=.0
	elif release:take(g)

func orbit(g,dt:float):
	if g.snap_started:return
	if not seated:
		var t:=smoothstep(.0,1.489,g.step_t)
		for i in 2:
			var a:Node3D=[g.nyamu,g.mutsu][i]
			var begin:Vector3=[g.mark_n,g.mark_m][i]
			var goal:Vector3=[g.POSITIONS.nyamu,g.POSITIONS.mutsumi][i]
			a.position=begin.lerp(goal,t)
			a.position.x+=(-.194 if not i else .237)*sin(t*PI)
			a.rotation.y=lerp_angle(PI,-goal.x*.241,smoothstep(.723,1.,t))
			if "velocity" in a:a.velocity=3.49*sin(PI*t)
		g.pos=g.nyamu.position
		if t>=.999:_place(g)
	var v:=Input.get_vector("left","right","forward","back")
	if not neutral and v.length()<.03:neutral=true
	if neutral:
		yaw=clampf(yaw+v.x*dt*.498,-.582,.582)
		reach=clampf(reach+v.y*dt*1.926,3.817,5.989)
		height=clampf(height+dt*(Input.get_action_strength("jump")-Input.get_action_strength("crouch"))*.954,1.055,2.316)
	iris=move_toward(iris,1. if Input.is_action_pressed("lens") else .0,dt*2.97)
	var look:=Vector3(-.006,1.173+incline,1.041)
	var eye:=Vector3(reach*sin(yaw),height,1.041+reach*cos(yaw))
	var aspect:float=g.get_viewport().get_visible_rect().size.aspect()
	var fov:=maxf(38.42-iris*7.4,rad_to_deg(2.*atan((1.89+absf(sin(yaw))*.332)/(maxf(.56,aspect)*(reach-.63)))))
	var settle:=1. if seated else smoothstep(.27,1.486,g.step_t)
	g._shoot(g.CAMERA_POINT.lerp(eye,settle),look,fov,dt,10.4)
	if seated:
		# Maintain composition at every aspect ratio, also from low angles.
		# Front toes and the highest raised hand share the safety margin.
		var tangent:=.0
		for id in g.friends:
			var p:Vector3=g.cam.to_local(g.friends[id].global_position)
			var z:=maxf(.41,-p.z-.248)
			tangent=maxf(tangent,(absf(p.x)+.506)/(z*aspect))
			tangent=maxf(tangent,absf(g.cam.to_local(g.friends[id].global_position+Vector3(.0,-.054,.212)).y)/z)
			tangent=maxf(tangent,absf(g.cam.to_local(g.friends[id].global_position+Vector3(.0,2.108,.08)).y)/z)
		g.cam.fov=maxf(g.cam.fov,rad_to_deg(2.*atan(tangent*1.066)))
		notice+=dt
		if pending and notice>.313:take(g)

func wind(g,dt:float):
	wind_left-=dt
	if wind_left>.0 or g.contact_pad or g.print_cut:return
	wind_left=g.rng.randf_range(12.71,22.19)
	if is_instance_valid(g.host.foley):g.host.foley.play_cue("gull",-12.83,g.rng.randf_range(.948,1.033))

func labels(g)->String:
	if g.scene_step==5:
		return g.key("photo")+" "+g.chart.text("key.u2d151a09b6")+"      "+g.key("extra")+" "+_read("key.8.reframe","key.7.erase",g)
	if g.scene_step==10:
		return g.key("photo")+" "+_read("key.8.last_shot","u332baa17ac",g)+"      "+g.key("extra")+" "+g.chart.text("key.u9759de3ff1")
	return ""
