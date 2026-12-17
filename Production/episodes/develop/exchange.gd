extends Node3D
# One physical gate. The warm photograph is exposed from the front, the
# reverse from the far side, using exactly the normal album shutter.
const Shutter=preload("res://actors/shutter.gd")
const MARK:=Vector3(.069,.021,-84.921)
const OUT:=Vector3(.0,.021,-85.842)
const NEAR:=Vector3(.083,1.426,-84.534)
const EYE:=Vector3(-.067,1.481,-86.211)
const WAIT:=Vector3(1.726,.019,-82.044)
const HOME:=Vector3(-.621,.024,-88.183)
var g
var nyamu:Node3D
var phone:Node3D
var tin:Node3D
var key:OmniLight3D
var pin:OmniLight3D
var screen:Node3D
var left:Node3D
var right:Node3D
var front:Texture2D
var back:Texture2D
var first_id:=""
var last_id:=""
var waiting:=""
var next_tap:=.0
var light_time:=.0
var miss:=.0
var tapped:=0
var returning:=false
var shutters:=[]
var mark:=false

func build(game):
	g=game
	g.root.add_child(self)
	nyamu=g.actor(self,"nyamu",WAIT,PI)
	g.host.perform(nyamu,"phone",90.,EYE)
	nyamu.set_gel(Color("ffe8cf"),.988,.211)
	left=nyamu.socket("Hand.L")
	right=nyamu.socket("Hand.R")
	phone=g.group(self)
	g.optics.sheet(phone,Vector3.ZERO,Vector3(.072,.14,.009),"292535",4,.012)
	screen=g.panel(phone,Vector3(.0,.0,.0056),Vector3(.064,.132,.005),.009,"aedffc",1.231)
	g.optics.sheet(phone,Vector3(.0,.058,.009),Vector3(.027,.006,.003),"232633",4,.002)
	tin=g.group(self)
	for side in [-1.,1.]:
		var rim:MeshInstance3D=g.drum(tin,Vector3(.0,.017*side,.0),.058,.006,"ccba90",.0,1.,42)
		rim.material_override=g.Plate.coating(4,Color("c9a582"))
	var body:MeshInstance3D=g.drum(tin,Vector3.ZERO,.055,.029,"534447",.0,1.,42)
	body.material_override=g.Plate.coating(5,Color("4e2c32"))
	g.drum(tin,Vector3(.0,.021,.0),.042,.003,"cfb884",.0,1.,44)
	g.drum(tin,Vector3(.0,.024,.0),.015,.003,"37292a",.0,1.,32)
	key=g._pool(self,WAIT+Vector3(-.38,1.902,-1.134),"ffe8ce",3.942,1.377)
	pin=g._pool(phone,Vector3(.0,.015,.008),"b2e2ff",.831,.137)
	for i in [-1.,1.]:
		var leaf:Node3D=g.group(g.optics.window,Vector3.ZERO)
		g.optics.sheet(leaf,Vector3.ZERO,Vector3(1.439,3.019,.075),"2f1823",4,.041)
		g.optics.sheet(leaf,Vector3(-i*.677,.0,.0),Vector3(.032,2.98,.113),"c8a574",4,.014)
		g.optics.sheet(leaf,Vector3(i*.533,.0,.0),Vector3(.021,2.877,.132),"a57558",4,.008)
		for y in [-1.212,1.212]:
			g.optics.sheet(leaf,Vector3(.0,y,.0),Vector3(1.428,.021,.105),"c7aa77",4,.009)
		shutters.append(leaf)
	_door(.0)
	hide()

func restore(saved:Dictionary):
	first_id=String(saved.get("sun_first",""))
	last_id=String(saved.get("sun_last",""))
	front=g._picture(first_id)
	back=g._picture(last_id)
	if first_id!="" and front:
		_proof()
	if not g.rescued and g.last_safe=="negative":
		# If an album print has since been removed, the player can still
		# finish the second exposure without replaying or losing progress.
		g.mutsumi.visible=true
		g.mutsumi.position=OUT
		g.doll.hide()
		g.lifted=true
		g.cam.position=NEAR
		g.cam.look_at(OUT+Vector3.UP*1.344)
		_offer()
	elif g.rescued:reunited()
	else:_door(.0)

func _proof():
	if front:
		g.shade.material_override.set_shader_parameter("frame",front)
		g.shade.material_override.set_shader_parameter("sepia",.96)

func _door(space:float):
	var gap:=lerpf(.728,2.204,clampf(space,.0,1.))
	for i in 2:
		shutters[i].position=Vector3((-1. if i==0 else 1.)*gap,.0,-.126)
		shutters[i].visible=space<.991

func _print_site(point:Vector3,angle:float)->bool:
	return g.cam.is_position_in_frustum(point) and (point-g.cam.global_position).normalized().dot(-g.cam.global_basis.z)>angle

func aim_good()->bool:
	if g.phase=="frame":
		return _print_site(g.mutsumi.position+Vector3.UP*1.254,.938) and _print_site(g.mutsumi.position+Vector3.UP*1.539,.841) and _print_site(g.mutsumi.position+Vector3.UP*.567,.844)
	if g.phase=="listen":
		return _print_site(phone.global_position,.973 if g.assist else .991) and _print_site(nyamu.position+Vector3.UP*1.377,.873)
	return false

func _shoot():
	if not waiting.is_empty() or g.host.developing or miss>.0:return
	if not aim_good():
		miss=.42
		g.host.foley.play_cue("focus",-8.,.88,false,"lens-ring")
		return
	waiting=g.phase
	var who:="mutsumi" if waiting=="frame" else "nyamu"
	g.cam.set_meta("portrait_subject",who)
	if not Shutter.take(g.host):
		waiting=""
		g.cam.remove_meta("portrait_subject")
		return
	g.handheld.kick=1.
	g.host.foley.play_cue("snap",-1.243,1.,false,"rangefinder")
	g.dark_pulse=.311
	g.camera_shot_count+=1

func expose(still:Image,id:String):
	if waiting.is_empty():return
	g.cam.remove_meta("portrait_subject")
	var entry:=waiting
	waiting=""
	if g.phase!=entry or not still or still.is_empty():return
	still.generate_mipmaps(false)
	if entry=="frame":
		front=ImageTexture.create_from_image(still)
		first_id=id
		_proof()
		g._change("through")
		g.host.perform(g.mutsumi,"run",.806,OUT)
		g.blink=.46
	elif entry=="listen":
		back=ImageTexture.create_from_image(still)
		last_id=id
		g._change("redevelop")
		g.blink=.57
		g.host.prepare_film("A7-01")
		g.host.perform(nyamu,"relief",1.636,EYE)
	if g.host.automated:print("SILVER TRANSFER shutter ",entry," ",id," size=",still.get_size())

func input(e:InputEvent):
	if g.phase=="offer":
		if e.is_action_pressed("extra") or e.is_action_pressed("action"):
			g._change("return")
			# Start on the physical handover. A quick second shutter carries the
			# spoken line through the print, ahead of the replies on the one bus.
			g._speak("7.room4_mutsumi_pick_cam",5.34,g.mutsumi)
			g.camera_loop.show()
			g.handoff.update(g,true)
			g.host.foley.play_cue("focus",-2.,1.,false,"camera-body")
		return
	if e is InputEventMouseMotion:
		g.look_input(e)
		g.pitch=clampf(g.pitch,-.822,.627)
	elif e.is_action_pressed("photo") or e.is_action_pressed("action"):_shoot()

func begin():
	_door(.0)
	g._change("approach")
	g.host.perform(g.mutsumi,"run",2.239,MARK)
	g.pos=Vector3(1.756,.028,-80.447)
	g.host.foley.point(g.optics.faced,"door",-8.,.823,13.,false,"sliding-frame")

func _approach():
	var f:=smoothstep(.0,2.343,g.timer)
	var p:=g.ANGEL as Vector3
	# Go around the bench, then follow the optical axis into the light.
	g.mutsumi.position=p.bezier_interpolate(Vector3(2.573,.025,-79.454),Vector3(1.636,.025,-83.447),MARK,f)
	var tangent:Vector3=p.bezier_derivative(Vector3(2.573,.025,-79.454),Vector3(1.636,.025,-83.447),MARK,f)
	var heading:=atan2(tangent.x,tangent.z)
	g.mutsumi.rotation.y=lerp_angle(heading,.0,smoothstep(1.84,2.367,g.timer))
	var shot:=Vector3(.0,1.328,-81.932)
	var eye:Vector3=g.old_view.origin.bezier_interpolate(Vector3(2.642,1.547,-78.397),Vector3(2.507,1.469,-81.332),shot,f)
	var target:Vector3=g.mutsumi.position+Vector3.UP*lerpf(1.285,1.089,f)
	g._camera_track(eye,target,46.,smoothstep(.0,.392,g.timer))
	if g.timer>=2.356:
		g.host.perform(g.mutsumi,"fold",90.,shot)
		g._change("frame")
		g._aim_at(target)

func _through():
	var span:=smoothstep(.794,1.487,g.timer)
	g.blink=.54*(1.-smoothstep(.0,.256,g.timer))
	var part:=smoothstep(.177,.913,g.timer)
	var close:=smoothstep(1.441,1.952,g.timer)
	_door(part-.879*close)
	g.optics.faced.position.x=3.015*part
	g.optics.faced.visible=part<.99
	g.mutsumi.position=MARK.lerp(OUT,span)
	g.mutsumi.rotation.y=PI*(smoothstep(.092,.658,g.timer)-smoothstep(1.501,1.971,g.timer))
	var eye:Vector3=g.old_view.origin.lerp(NEAR,smoothstep(.194,1.995,g.timer))
	g._camera_track(eye,g.mutsumi.position+Vector3.UP*1.326,47.,smoothstep(.0,.379,g.timer))
	if g.timer>=2.114:
		g.host.foley.point(g.optics.window,"lock",-4.31,.781,14.,false,"double-exposure")
		_offer()
		g._save("negative")

func _offer():
	_door(.164)
	g.optics.faced.hide()
	g.cam.position=NEAR
	g.cam.look_at(OUT+Vector3.UP*1.29)
	g.cam.fov=51.
	g.mutsumi.rotation.y=.0
	g.host.perform(g.mutsumi,"reach",60.,NEAR)
	g._change("offer")
	g.host.prepare_film("A7-01")

func _returning():
	var toward:=smoothstep(.0,.711,g.timer)
	var at:=NEAR+Vector3(.063,-.144,.041)*toward
	g._camera_track(at,OUT+Vector3.UP*1.211,49.6,toward)
	g.handoff.update(g,true)
	if g.timer>.603 and not mark:
		mark=true
		g.host.foley.point(g.camera_loop,"clicker",-4.,.83,7.,false,"camera-latch")
		g.host.perform(g.mutsumi,"focus",1.184,g.cam.position)
	g.vanishing=smoothstep(1.251,1.697,g.timer)
	if g.timer<=1.746:return
	# The aperture closes, then reverse the eye: the second photograph is
	# composed by the player, never fired by this camera move.
	g.gesture.hide()
	g.camera_loop.hide()
	g.mutsumi.hide()
	g._change("listen")
	_door(1.)
	g.cam.position=EYE
	g.yaw=PI-.442
	g.pitch=-.097
	g.cam.rotation=Vector3(g.pitch,g.yaw,.0)
	g.cam.fov=56.
	g.optics.faced.hide()
	show()
	g.host.perform(nyamu,"phone",90.,EYE)
	nyamu.set("portrait_pose",_signal_pose)
	nyamu.rotation.y=atan2(EYE.x-WAIT.x,EYE.z-WAIT.z)
	next_tap=.441
	g.host.foley.silence(.209)


func _signal_pose(n):
	# The metal lid is played with the thumb. Both forearms lift before
	# the downbeat, settle on the impulse and recoil into a new grip.
	if not visible or not n.sk:return
	var strength:float=1.-smoothstep(.221,.832,g.timer) if g.phase=="redevelop" else 1.
	if strength<=.001:return
	var sk:Skeleton3D=n.sk
	var lift:=smoothstep(.18,.0,next_tap)+.324*light_time
	var crush:=.5+.5*cos(minf(PI,(1.-light_time)*15.231))
	for sign_x in [-1.,1.]:
		var side:=".L" if sign_x>.0 else ".R"
		var phone_hand:=side==".L"
		n.gesture(side,"hold_prop",.914 if phone_hand else .672+.308*crush)
		var arm:int=n.ids["Arm"+side]
		var elbow:int=n.ids["Forearm"+side]
		var wrist:int=n.ids["Hand"+side]
		var a:=sk.get_bone_global_pose(arm)
		var b:=sk.get_bone_global_pose(elbow)
		var c:=sk.get_bone_global_pose(wrist)
		var present:=Vector3(.152,1.132+.025*light_time,.232)
		if not phone_hand:present=Vector3(-.197,1.063+.089*lift-.017*crush,.252+.046*lift)
		var destination:=sk.to_local(n.to_global(present))
		var line:=a.origin.direction_to(destination)
		var u:=a.origin.distance_to(b.origin)
		var v:=b.origin.distance_to(c.origin)
		var d:=clampf(a.origin.distance_to(destination),absf(u-v)+.004,u+v-.003)
		var advance:float=(d*d+u*u-v*v)/(2.*d)
		var fold:Vector3=sk.global_basis.inverse()*n.global_basis*Vector3(.537*sign_x,-.749,-.347)
		var mid:=line*advance+fold.slide(line).normalized()*sqrt(maxf(.0,u*u-advance*advance))
		var upper:=Basis(Quaternion(a.origin.direction_to(b.origin),mid.normalized()))*a.basis
		var lower:=Basis(Quaternion(b.origin.direction_to(c.origin),(line*d-mid).normalized()))*b.basis
		a.basis=a.basis.slerp(upper,strength)
		sk.set_bone_global_pose(arm,a)
		b=sk.get_bone_global_pose(elbow)
		b.basis=b.basis.slerp(lower,strength)
		sk.set_bone_global_pose(elbow,b)

func _hand(hook:Node3D)->Vector3:
	if hook is BoneAttachment3D and hook.get_parent() is Skeleton3D and hook.bone_idx>=0:
		var sk:Skeleton3D=hook.get_parent()
		var pose:=sk.get_bone_global_pose(hook.bone_idx)
		var s:=1. if hook==left else -1.
		var palm:Basis=preload("res://episodes/develop/argent/measure.gd").rest(s)
		return sk.to_global(pose*(palm.x*s*.069))
	return hook.global_position

func props():
	if not visible:return
	var lhand:=_hand(left)
	var rhand:=_hand(right)
	phone.global_position=lhand+(g.cam.position-lhand).normalized()*.025
	phone.look_at(g.cam.position,Vector3.UP,true)
	phone.rotate_object_local(Vector3.FORWARD,-.17)
	tin.global_position=rhand+(g.cam.position-rhand).normalized()*.022
	tin.rotation.z=.852+.176*sin(g.clock*2.312)
	tin.rotation.x=.341-.421*light_time
	pin.light_energy=.043+.394*light_time

func _finder(dt:float):
	g.lens=Input.is_action_pressed("lens")
	if g.host.get("developing")==false and waiting!="" and g.cam.has_meta("portrait_subject"):
		waiting=""
		g.cam.remove_meta("portrait_subject")
	g.cam.rotation=Vector3(g.pitch,g.yaw,.0)
	g.cam.fov=lerpf(g.cam.fov,39. if g.lens else 53.,1.-exp(-dt*11.76))
	if g.phase!="listen":return
	next_tap-=dt
	light_time=move_toward(light_time,.0,dt*1.963)
	if next_tap<=.0:
		# CC0 microphone recording of a metal box lid, spatially attached
		# to the tin. No synthetic tone and no extra non-positional copy.
		g.host.foley.point(tin,"cap",-5.27,1.014,12.,false,"film-tin")
		tapped+=1
		light_time=1.
		next_tap=.691 if tapped%2 else 1.833

func _redevelop():
	var t:float=g.timer
	light_time=move_toward(light_time,.0,.019)
	g.blink=.58*(1.-smoothstep(.0,.267,t))
	key.light_energy=1.817+smoothstep(.13,.392,t)*1.127
	var track_view:Vector3=EYE+Vector3(-.168,.034,-.132)
	g._camera_track(track_view,nyamu.position+Vector3.UP*1.153,49.,smoothstep(.0,.941,t))
	if t>=.916:
		if not returning:
			returning=true
			g.host.perform(nyamu,"run",1.269,EYE)
		var ahead:=smoothstep(.916,2.182,t)
		nyamu.position=WAIT.lerp(Vector3(.0,.024,-85.741),ahead)
		g.blink=smoothstep(1.673,2.091,t)
	if t<=2.126:return
	g.gesture.hide()
	g.mutsumi.show()
	g.mutsumi.position=HOME
	g.mutsumi.rotation.y=.355
	g.camera_loop.show()
	g.rescued=true
	g.doll.hide()
	g.reach_back.show()
	g.reach_back.position=Vector3(-.357,-.273,-.211)
	g.reveal_card.rotation.x=-PI*.5
	g.cam.position=Vector3(.269,1.371,-86.193)
	g.cam.look_at(HOME+Vector3.UP*1.161)
	g.cam.fov=56.1
	g._change("print")
	g.host.perform(g.mutsumi,"relief",3.41,g.cam.position)
	g.host.foley.play_cue("fold",-4.4,1.,false,"two-sided-negative")
	reunited()

func reunited():
	if nyamu:nyamu.set("portrait_pose",Callable())
	hide()
	g.optics.faced.hide()
	_door(1.)
	g.optics._latch(3,true)
	g.mutsumi.position=HOME
	g.mutsumi.rotation.y=.36
	g.camera_loop.show()
	g.mutsumi.show()
	g.doll.hide()
	if back:g.shade.material_override.set_shader_parameter("frame",back)
	if front:
		g.screen_gate.material_override.set_shader_parameter("frame",front)
		g.screen_gate.material_override.set_shader_parameter("frame_rect",Vector4(0.,.0,1.,1.))
		g.screen_gate.material_override.set_shader_parameter("sepia",.964)
	g.handoff.update(g)

func tick(dt:float):
	miss=move_toward(miss,.0,dt)
	match g.phase:
		"approach":_approach()
		"through":_through()
		"return":_returning()
		"frame","listen":_finder(dt)
		"redevelop":_redevelop()

func paint(h):
	var center:Vector2=h.size*.5
	var unit:float=h.u
	if g.phase=="listen":
		# Dark side of the negative. The glint is anchored to the actual
		# screen, not to the center of the player's monitor.
		h.draw_rect(Rect2(Vector2.ZERO,h.size),Color(.012,.008,.014,.993))
		var spot:Vector2=g.cam.unproject_position(phone.global_position)
		var visible_near:bool=g.cam.is_position_in_frustum(phone.global_position)
		var alpha:float=.254+light_time*.744
		if visible_near:
			for i in 12:
				h.draw_circle(spot,(13.+i*2.271)*unit,Color(.612,.796,1.,alpha*.024),true,-1,true)
			var dim:=Vector2(8.4,16.2)*unit
			h.draw_set_transform(spot,-.147)
			h.draw_rect(Rect2(-dim*.5,dim),Color(.912,.939,1.,alpha))
			h.draw_line(Vector2(0.,-10.)*unit,Vector2(0.,11.)*unit,Color(.782,.872,1.,.65*alpha),1.1*unit,true)
			h.draw_set_transform(Vector2.ZERO)
		else:
			var delta:Vector3=g.cam.to_local(phone.global_position)
			var edge:=center+Vector2(signf(delta.x)*center.x,.0)
			for j in 12:
				h.draw_circle(edge,unit*(93.+j*23.),Color(.487,.739,.971,.019*alpha),true,-1,true)
	if g.phase in ["frame","listen"]:
		var aura:=Color("fce4a1") if aim_good() else Color("ff796a") if miss>.0 else Color("fff2ddbf")
		var radius:float=(33.7+18.74*miss)*unit
		for j in 4:
			var a:=PI*.5*j
			h.draw_arc(center,radius,a+.18,a+1.373,18,aura,1.82*unit,true)
		h.draw_circle(center,1.65*unit,aura,true,-1,true)
		if aim_good():
			for i in [-1.,1.]:
				h.draw_line(center+Vector2(24.*i,.0)*unit,center+Vector2(47.*i,.0)*unit,aura,2.141*unit,true)

