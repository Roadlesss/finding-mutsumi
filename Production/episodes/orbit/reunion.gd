extends "res://episodes/orbit/duel.gd"

var exit_mesh:Node3D
var door_tap:=0.
var cargo:Array[Node3D]=[]
var rider:Node3D
var motor:Node3D
var cycle_grip=preload("res://episodes/rail/digits.gd").new()
var head_light:Node3D
var taki:Node3D
var moonstage:=preload("res://episodes/orbit/dark_side.gd").new()
var walkway:Node3D
var depot:Node3D
var epilogue:=0
var take_t:=0.
var skip_hold:=0.
var stage_cut:={}
var doll_from:=Vector3.ZERO
var start_walk:=Vector3.ZERO
var stand_point:=Vector3.ZERO
var bikes:=[]
const MARK_S:=Vector3(-1.126,0.,-6.297)
const MARK_U:=Vector3(-.18,.0,-6.05)
const MARK_N:=Vector3(-1.243,0.,-4.684)
const LEFT_WALL:=Vector3(-10.682,1.453,-6.28)
const HANDOVER:=Vector3(-4.49,1.448,-6.26)
const DOOR_AT:=Vector3(-12.61,1.452,-6.318)

const GANGWAY=preload("res://episodes/orbit/gangway.gd")
const EXPRESS=preload("res://episodes/rail/express.gd")
func _courier():
	walkway=group(arena)
	FLEET.dockyard()
	moonstage.install(self)

	var opening:=group(walkway,LEFT_WALL)
	opening.rotation.y=PI*.5
	FLEET.make(opening,"Portal",Vector3.ZERO,Vector3.ONE,0)
	for v in [-1.,1.]:
		var door:=group(opening,V(-1.333*v,0,0))
		FLEET.make(door,"Bulkhead",V(v*.662,0,0),V(1.188,.991,.863),0)
		cargo.append(door)
	rider=group(arena,LEFT_WALL+Vector3.LEFT*3.41)
	motor=group(rider)
	EXPRESS.dress(self,motor,"Courser",[Transform3D.IDENTITY],1)
	for v in [-1.,1.]:
		var wheel:=group(motor,V(v*.613,.342,.0))
		EXPRESS.dress(self,wheel,"Cyclewheel",[Transform3D.IDENTITY],3)
		bikes.append(wheel)
	head_light=group(motor,V(.731,.917,0))
	var light:=lamp(head_light,V(.233,0,0),GLOW,3.66,1.71)
	light.light_specular=.089
	taki=actor(rider,"taki",V(.117,.316,-.026),PI*.5)
	motion(taki,"drive",28.)
	cycle_grip.fit(taki,true)
	if "portrait_pose" in taki:taki.portrait_pose=_visor
	if "portrait_pose" in sakiko:sakiko.portrait_pose=_comfort
	if "portrait_pose" in uika:uika.portrait_pose=_pin
const P=preload("res://episodes/wheat/pose.gd")
func _visor(a):
	var on_board:=epilogue in [0,1,5] or epilogue==2 and take_t<12.051
	a.set_meta("contact_wrists",on_board)
	if not on_board:
		cycle_grip.relax()
		return
	var strength:=1.-smoothstep(11.688,11.968,take_t)
	var release:=smoothstep(11.793,12.056,take_t)
	var frame:=motor.global_basis.orthonormalized()
	for side in [-1.,1.]:
		var bar_tip:=motor.to_global(V(.298,1.177,-.273*side))
		var leaving:Vector3=frame*V(-.043,.106,-side*.031+.154)
		cycle_grip.lock_grip(side>0.,bar_tip+leaving*release,frame.z*side,frame.x-frame.y*.593,strength)

func _kneel(a,t:float):
	# The supplied clip includes both descent and rising. Hold its breathing
	# centre between beats so it cannot stand up mid-transfer on a loop.
	if not a.motions or not a.motions.tracks.has("kneel"):return
	var phase:=smoothstep(.0,.691,t)*(.948+.063*sin(t*2.71)+.157*fmod(t,11.92))
	a.motions.apply("kneel",phase,.0,false,.0)
	a.joint("Spine",V(-.331+.016*sin(3.14*t),.0,.0))
	a.joint("Head",V(-.18,.0,.0))
func _face(a,pitch:float,yaw:float,roll:float,weight:=1.):
	if not a.ids.has("Head"):return
	var sk:Skeleton3D=a.joints
	var h:int=a.ids.Head
	var base:=sk.get_bone_global_pose(sk.get_bone_parent(h)).basis.orthonormalized()
	var look:=Basis.from_euler(V(pitch,yaw,roll))*sk.get_bone_global_rest(h).basis.orthonormalized()
	var local:=base.inverse()*sk.global_basis.orthonormalized().inverse()*look
	var q:=sk.get_bone_pose_rotation(h)
	sk.set_bone_pose_rotation(h,q.slerp(local.get_rotation_quaternion(),clampf(weight,0.,1.)).normalized())
func _comfort(a):
	if epilogue!=2:return
	var t:=take_t
	_kneel(a,t)
	if t<8.4 and "mode" in a:
		a.mode="worried"
		if a.has_method("phrasing"):a.phrasing("panic",nyamu.global_position+Vector3.UP*1.1)
	var w:=smoothstep(1.301,2.28,t)*(1.-smoothstep(12.191,12.914,t))
	var bend:=smoothstep(2.17,3.124,t)
	var pass_on:=smoothstep(12.136,12.933,t)
	var p:=MARK_S+V(.06,.132+.348*bend,.484-.106*bend)+V(-.032,.146,.288)*pass_on
	var f:=V(0,.267,.91)
	for side in [-1.,1.]:
		P.grip(a,side,p+V((.094+.015*(1.-bend))*side,.006,-.014),f,w,V(-side,0,0))
		if a.has_method("gesture"):a.gesture(".L" if side>0. else ".R","hold_prop",w*.66)
	var turn:=smoothstep(4.169,6.18,t)*(1.-smoothstep(10.28,10.929,t))
	a.joint("Neck",V(.128*w-.257*turn,.25*turn,.02))
	_face(a,.374-.279*turn+.022*sin(t*3.15),.127+.656*turn-.737*smoothstep(10.321,10.812,t),-.037,w)
func _hairpin()->Vector3:
	if sakiko.has_method("socket"):
		var head:Node3D=sakiko.socket("Head")
		if head!=sakiko:return head.to_global(V(.098,.148,.051))
	return MARK_S+V(.142,.931,.217)
func _pin(a):
	if epilogue!=2 or take_t<4.192:return
	_kneel(a,take_t-4.192)
	var x:=smoothstep(4.389,5.071,take_t)*(1.-smoothstep(5.48,6.019,take_t))
	var rest:=smoothstep(4.192,4.72,take_t)*(1.-x)
	var end:=_hairpin()
	if a.has_method("gesture"):
		a.gesture(".L","point_gesture" if x>.25 else "clasp_shy",maxf(x*.761,rest*.62))
		a.gesture(".R","clasp_shy",smoothstep(4.192,4.72,take_t)*.62)
	if x>.01:
		P.grip(a,1.,end+V(.119+.047*(1.-x),.032,.024),Vector3.LEFT,x,Vector3.DOWN)
	if rest>.01:
		# Natural local-space kneeling lap rest: both hands gently cupped on knees/lap, zero wrist twist
		P.arm(a,true,V(.24,-.86,.22),V(-.36,-.58,.58),rest*.82)
	P.arm(a,false,V(-.24,-.86,.22),V(.36,-.58,.58),smoothstep(4.192,4.72,take_t)*.82)
	a.joint("Neck",V(-.172,-.21,.03))
	_face(a,.076+.141*(1.-x),-.847-.084*x,.058,smoothstep(4.31,4.831,take_t))

func _darkroom():
	depot=group(arena,DOOR_AT)
	depot.rotation.y=PI*.5
	FLEET.make(depot,"Portal",Vector3.ZERO,Vector3.ONE,1)
	FLEET.make(depot,"TransitTube")
	var channel:=[]
	var covers:=[]
	for i in 10:
		var frame:=Basis.from_euler(V(0,PI*.5,0))*Basis.from_scale(V(1.,.916,1.916))
		channel.append(Transform3D(frame,V(0,-.004,3.271-i*1.018)))
	for s in [-1.,1.]:
		for i in 3:
			covers.append(Transform3D(Basis.from_euler(V(0,-s*PI*.5,0)),V(s*1.49,0,-1.281-i*2.322)))
	FLEET.linked(depot,"Coupler",channel,1)
	FLEET.linked(depot,"Ridge",covers,1)
	exit_mesh=group(depot,V(-1.327,0,0))
	for side in [-1.,1.]:
		FLEET.make(exit_mesh,"Bulkhead",V(1.327+.663*side,0.,0),V(1.196,.991,1.019),1)
	FLEET.make(exit_mesh,"Tractor",V(1.326,1.571,.269),Vector3.ONE*.531,1)
	FLEET.make(exit_mesh,"Beacon",V(1.326,1.571,.321),Vector3.ONE*.596,1)
	FLEET.make(depot,"Airlock",V(0,-.029,-5.923),Vector3.ONE,1)
	var beacon:=lamp(depot,V(0,1.556,-1.768),HOT,4.82,1.67)
	beacon.light_specular=.171

func _new_epilogue(stage:int):
	epilogue=stage
	take_t=0.
	stage_cut.clear()
func _beat(n:String,t:float)->bool:
	if take_t<t or stage_cut.has(n):return false
	stage_cut[n]=true
	return true
func _mark(line:String,token:String,t:float,person:Node3D,who:String,span:float):
	if _beat(token,t):
		host.say(who,line,span)
		if person.has_method("speak"):person.speak(span)
func _room_view(eye:Vector3,focusat:Vector3,angle:float,dt:float,speed:=5.866):
	var f:=1.-exp(-speed*dt)
	cam.position=cam.position.lerp(eye,f)
	camera_focus=camera_focus.lerp(focusat,f)
	if cam.position.distance_to(camera_focus)>.037:cam.look_at(camera_focus)
	cam.fov=lerpf(cam.fov,angle,f)
func enter_reunion():
	section=4
	if not is_instance_valid(arena):
		_paint_arena()
		rig.position=V(8.43,0.,-10.87)
		cam.position=V(.578,3.769,6.463)
		camera_focus=V(-.818,2.81,-4.846)
		pos=V(-1.68,0.,-.561)
		cam.look_at(camera_focus)
	for n in [hotspot,blade_shot,cord,reflection,wire_box,hook,crate,plate]:n.hide()
	tempest.rest()
	floor_halo.hide()
	stage_roof.show()
	crown_line.hide()
	upper.position=LIFTED
	upper.show()
	davit.show()
	gallow.show()
	for p in poles:p.show()
	floor_mark.hide()
	air=0.
	for lamp0 in deck_lamps:lamp0.light_specular=.036
	sheet.visible=sakiko.get_child_count()>1
	clip.visible=uika.get_child_count()>1
	upper.rotation=Vector3.ZERO
	nyamu.position=pos
	nyamu.rotation.y=PI
	rig.position.y=0.
	pos=planar(pos)
	if planar(rig.position-pos).length()<1.32:pos+=Vector3.BACK*1.433
	start_walk=pos
	stand_point=rig.position
	grounded=true
	stride_v=Vector3.ZERO
	act("recover",1.28,true)
	motion(sakiko,"fold",2.819)
	_courier()
	_darkroom()
	_new_epilogue(0)
	sfx("drop")
	host.checkpoint(4,{})
func _crossing(dt:float,goal:Vector3):
	var dir:=Input.get_vector("left","right","forward","back")
	var walking:=6.04 if Input.is_action_pressed("sprint") else 4.21
	if Input.is_action_pressed("crouch") and grounded:
		act("crouch",.161)
		walking=1.913
	stride_v=stride_v.move_toward(V(dir.x,0,dir.y)*walking,dt*29.612)
	if grounded and jump_hold>0.:
		air=7.263
		jump_hold=0.
		grounded=false
		act("jump",.421,true)
		sfx("dash")
	if not grounded:air-=20.33*dt
	var wish:=pos+stride_v*dt
	wish.x=clampf(wish.x,DOOR_AT.x+.461 if moonstage.locked else GANGWAY.TOE+.077,4.747)
	wish.z=clampf(wish.z,-10.793,6.181)
	var parked:=epilogue==3 and take_t<1.67
	if epilogue==3:wish=GANGWAY.around_bike(pos,wish,rider.position)
	var deck:=GANGWAY.follow(pos,wish,parked)
	var lifted:=pos.y+air*dt
	if not grounded and air>0. and lifted<deck.y:
		# A rising jump can meet the steepest part before its apex.
		wish.x=pos.x
		deck=GANGWAY.follow(pos,wish,parked)
		stride_v.x=0.
	if not is_equal_approx(deck.x,wish.x):stride_v.x=0.
	if not is_equal_approx(deck.z,wish.z):stride_v.z=0.
	pos=deck
	if grounded or (air<=0. and lifted<=deck.y+.016):
		if not grounded:act("land",.172,true)
		air=0.
		grounded=true
	else:
		pos.y=maxf(lifted,deck.y)

	nyamu.position=pos
	if dir.length()>.1:nyamu.rotation.y=rotate_toward(nyamu.rotation.y,atan2(dir.x,dir.y),dt*11.1)
	var centre:=pos+pos.direction_to(goal)*minf(pos.distance_to(goal)*.359,1.529)
	_room_view(pos+V(.729,2.433,4.213),centre+Vector3.UP*1.027,56.,dt)
func _catch(dt:float):
	var t:=take_t
	var sh:Vector3=perch.home()
	var aside:=smoothstep(1.514,2.955,t)*(1.-smoothstep(10.592,12.171,t))
	nyamu.position=MARK_N+V(-.486,0,.083)*aside
	var Palm:=sakiko.global_position+V(.03,.554,.388)
	if sakiko.has_method("socket"):
		var a:Node3D=sakiko.socket("Hand.R")
		var b1:Node3D=sakiko.socket("Hand.L")
		if a!=sakiko and b1!=sakiko:Palm=(a.global_position+b1.global_position)*.5+Vector3.UP*.013
	var ground:=Vector3(-1.39,.046,-5.57)
	var drop:=smoothstep(.053,.676,t)
	var dst:=doll_from.lerp(ground,drop)
	dst.y+=sin(drop*PI)*.263
	dst=dst.lerp(ground+V(.229,0,-.298),smoothstep(.68,1.554,t))
	dst=dst.lerp(Palm,smoothstep(1.561,2.69,t))
	var back:=smoothstep(12.294,13.272,t)
	doll.position=nyamu.to_local(dst).lerp(sh,back)
	doll.rotation.y=lerp_angle(doll.rotation.y,(PI-.153)*(1.-back),dt*6.)
	if _beat("approach",.543):motion(plush,"run",.92)
	if _beat("settle",1.441):
		motion(plush,"reach",.77,sakiko.global_position+Vector3.UP)
		motion(sakiko,"kneel",13.2,ground)
		sfx("paper")
	if _beat("open",2.519):motion(sakiko,"kneel",11.231,Palm)
	if _beat("edge",1.62):motion(nyamu,"walk",1.223,MARK_S)
	if _beat("back",10.729):motion(nyamu,"walk",1.227,MARK_S)
	sheet.position=sheet.position.lerp(V(-.436,.097,.105),smoothstep(1.826,2.421,t))
	sheet.rotation.x=PI*.5*smoothstep(1.74,2.387,t)
	_mark(BOOK.text("dfaf406be2048"),"sorry",2.71,sakiko,BOOK.text("u4278603e40"),2.522)
	if _beat("down",.56):
		uika.reparent(arena)
		motion(uika,"climb",1.556)
	if t>=.56:
		var a:=V(7.139,0,-2.271)
		uika.position=(gallow.position+V(-.341,0,-.012)).lerp(a,smoothstep(.56,2.133,t))
		uika.position=uika.position.lerp(MARK_U,smoothstep(2.132,4.811,t))
	if _beat("walk",2.139):
		uika.rotation.y=-.857
		motion(uika,"run",2.37)
	if _beat("hands",4.192):motion(uika,"kneel",9.4,sakiko.global_position+Vector3.UP*.964)


	if _beat("hair",5.041):
		clip.reparent(sakiko.socket("Head") if sakiko.has_method("socket") else sakiko)
		sfx("chime")
	if t>5.041 and t<5.317:clip.rotation=Vector3.ZERO

	_mark(BOOK.text("d1263dfc8deb9"),"found",6.51,sakiko,BOOK.text("u4278603e40"),1.668)
	_mark(BOOK.text("dd551df27d5cb"),"answer",8.293,uika,BOOK.text("u7edd915fdb"),2.052)
	if t<2.98:_room_view(V(-.298,1.079,-4.721),V(-1.064,.562,-5.924),54.,dt,8.)
	elif t<10.341:
		var dolly:=smoothstep(5.961,9.329,t)
		_room_view(V(-.611,.828,-4.212-.267*dolly),V(-.833,.718,-5.981),34.438-2.1*dolly,dt,3.934)
	else:
		if _beat("bang",10.373):
			sfx("motor")
			motion(sakiko,"shock",.96,LEFT_WALL)
		_arrive(t-10.381)
		if t<12.593:_room_view(V(-3.33,2.646,-3.559),V(-6.612,2.429,-6.369),47.,dt,6.5)
		else:_room_view(V(.753,2.297,-2.66),V(-2.07,1.002,-6.014),56.,dt,5.)
		_mark(BOOK.text("da39977a7d30d"),"out",11.575,taki,BOOK.text("ufd799e535f"),2.211)
		if _beat("pass",12.28):
			motion(sakiko,"reach",.957,nyamu.global_position+Vector3.UP)
			act("carry",1.311,true)
		if _beat("leave",13.46):
			doll.position=sh
			taki.reparent(arena)
			sakiko.reparent(arena)
			motion(uika,"rise",.611)
			motion(sakiko,"rise",.611)
			_new_epilogue(3)
func _arrive(t:float):
	var v:=smoothstep(.22,.626,t)
	cargo[0].rotation.y=v*1.949
	cargo[1].rotation.y=-v*1.949
	var move:=1.-pow(1.-clampf(t/1.51,0.,1.),2.)
	rider.position=LEFT_WALL.lerp(HANDOVER,move)+Vector3.LEFT*(1.-move)*3.412
	rider.position.x-=1.021
	for wh in bikes:wh.rotation.z=-move*29.911
	head_light.visible=t<1.1 or (t>1.27 and t<1.369)
	if _beat("gate",10.695):
		sfx("lock")
		spark(LEFT_WALL+Vector3.UP*1.41,GLOW,26)
	if _beat("brake",11.76):
		motion(taki,"rise",.513)
		sfx("electric")
	taki.position=V(.117,.316,-.026).lerp(V(.608,.054,.653),smoothstep(1.322,1.867,t))


func _exit_route(dt:float):
	var t:=take_t
	if t>1.12:
		# Clear the landing before reaching the top of the ramp.
		var off:=smoothstep(1.12,2.97,t)
		rider.position.z=lerpf(HANDOVER.z,GANGWAY.MID-.706,off)
		rider.position.x=HANDOVER.x-1.021-2.067*off
		for wh in bikes:wh.rotation.z=-29.911+off*7.46
	if _beat("split",.586):
		uika.rotation.y=PI*.5
		taki.rotation.y=-PI*.5
		sakiko.rotation.y=-PI*.5
		motion(sakiko,"run",4.88)
		motion(taki,"run",4.923)
		motion(uika,"run",5.213)
	if t>.58:
		sakiko.position.x=move_toward(sakiko.position.x,-14.72,dt*2.684)
		sakiko.position.y=GANGWAY.elevation(sakiko.position.x)
		sakiko.position.z=GANGWAY.MID+.344*smoothstep(.58,1.33,t)
		taki.position.x-=dt*2.587
		uika.position=uika.position.move_toward(V(7.136,0.,-2.289),3.953*dt)
		if uika.position.x>7.11:
			if _beat("climb",1.):motion(uika,"climb",1.777)
			uika.position.y=3.*smoothstep(2.788,4.941,t)
			if t>5.:uika.hide()
		if t>5.941:
			taki.hide()
			sakiko.hide()
	if _beat("call",.413):host.say(BOOK.text("ufd799e535f"),BOOK.text("d2d017ff83956"),2.99)
	_crossing(dt,DOOR_AT if pos.x< -2.701 else Vector3(-2.83,.0,-6.318))
	if pos.distance_to(DOOR_AT)<1.532 and grounded:
		hud_line=key("extra")+BOOK.text("u739e2fecbc")
		if door_tap>0. or Input.is_action_just_pressed("extra") or Input.is_action_just_pressed("action"):
			start_walk=pos
			act("push",.871,true)
			sfx("lock")
			_new_epilogue(4)
	door_tap=maxf(0.,door_tap-dt)
func reunion_tick(dt:float):
	take_t+=dt
	moonstage.step(self,dt)
	var t:=take_t
	if epilogue==0:
		var u:=smoothstep(.086,2.623,t)
		var a:=smoothstep(.023,1.312,t)
		# The original flow and a load at 6.4 must both leave a clear route
		# to the waiting pair, including the whole camera-to-actor segment.
		var escape:Vector3=-tempest.berth.global_basis.z.normalized()
		var end_point:=stand_point+escape*32.1+Vector3.DOWN*13.8
		rig.position=stand_point.lerp(end_point,a)
		spine.rotation.x=-.111*a
		spine.position.y=1.369-.819*a
		spine.rotation.z=-.136*a

		upper.position=LIFTED.lerp(V(PLATFORM.x,.007,PLATFORM.z),u)
		cable_release=smoothstep(2.216,2.872,t)
		sakiko.rotation.y=lerp_angle(-.92,.092,smoothstep(1.247,2.427,t))
		pos=start_walk.lerp(V(-1.32,0,-1.648),u)
		nyamu.position=pos
		if _beat("landing",2.436):
			sfx("drop")
			motion(sakiko,"idle",3.,nyamu.global_position)
		_room_view(V(1.283,3.617,3.81),upper.position+V(.43,.97,.643),57.,dt,3.167)
		if t>2.896:_new_epilogue(1)
	elif epilogue==1:
		_crossing(dt,MARK_S)
		if pos.distance_to(MARK_S)<2.023 and grounded:
			start_walk=pos
			stride_v=Vector3.ZERO
			_new_epilogue(5)
			moonstage.begin(self)
	elif epilogue==5:
		pos=start_walk.lerp(MARK_N,smoothstep(.0,.49,t))
		nyamu.position=pos
		if moonstage.exchange(self,dt):
			doll_from=doll.global_position
			perch.release()
			motion(nyamu,"crouch",3.22,MARK_S)
			motion(sakiko,"kneel",13.5,doll_from)
			_new_epilogue(2)
	elif epilogue==2:_catch(dt)
	elif epilogue==3:_exit_route(dt)
	else:
		exit_mesh.rotation.y=1.654*smoothstep(0.,.651,t)
		pos=start_walk.lerp(DOOR_AT+V(-2.13,0,.0),smoothstep(.323,1.894,t))
		nyamu.position=pos
		nyamu.rotation.y=rotate_toward(nyamu.rotation.y,-PI*.5,dt*8.)
		_room_view(pos+V(1.916,1.65,.022),pos+V(-1.876,1.232,0),60.,dt)
		if t>1.918 and not gone:
			gone=true
			host.foley.close_room()
			sfx("lock")
			host.advance()
	if epilogue in [0,2,5]:
		hud_note="按住 "+key("jump")+" 跳过过场"
		if Input.is_action_pressed("jump"):
			skip_hold+=dt
			if skip_hold>=.55:
				skip_hold=0.
				_skip_epilogue()
		else:skip_hold=0.
	_mist(dt,false)

func _skip_epilogue():
	if host.get("signs") and host.signs.has_method("cancel_voice"):host.signs.cancel_voice("")
	upper.position=V(PLATFORM.x,.007,PLATFORM.z)
	rig.position=stand_point+Vector3.DOWN*14.
	doll.position=perch.home()
	doll.rotation.y=0.
	if is_instance_valid(uika) and uika.get_parent()!=arena:uika.reparent(arena)
	if is_instance_valid(sakiko) and sakiko.get_parent()!=arena:sakiko.reparent(arena)
	if is_instance_valid(taki) and taki.get_parent()!=arena:taki.reparent(arena)
	sakiko.position=MARK_S
	uika.position=MARK_U
	rider.position=HANDOVER-Vector3.RIGHT*1.021
	cargo[0].rotation.y=1.949
	cargo[1].rotation.y=-1.949
	# Ensure the backstage moon flats and gangway are fully lowered so skipping NEVER softlocks exit!
	moonstage.started=true
	moonstage.time=10.0
	moonstage.locked=true
	if is_instance_valid(moonstage.hinge):moonstage.hinge.rotation.z=0.0
	if is_instance_valid(moonstage.lever):moonstage.lever.rotation.x=.257
	if is_instance_valid(moonstage.lamps):moonstage.lamps.show()
	for i in moonstage.leaves.size():
		var side:float=-1. if i==0 else 1.
		moonstage.leaves[i].rotation.y=side*1.882
		moonstage.leaves[i].position.x=moonstage.MOON.x+side*15.36
	pos=MARK_N
	nyamu.position=pos
	motion(uika,"rise",.4)
	motion(sakiko,"rise",.4)
	_new_epilogue(3)

# Constraint is evaluated after articulation, so the glint moves with the
# fingertips even during the last two frames of the reach.
func _process(dt:float):
	super._process(dt)
	if section!=4 or epilogue!=2 or take_t<4.186 or take_t>5.395:return
	if not is_instance_valid(uika) or not is_instance_valid(clip) or not uika.get("sk"):return
	var hand:Skeleton3D=uika.sk
	var index:=hand.find_bone("Index3.L")
	var thumb:=hand.find_bone("Thumb3.L")
	if index<0 or thumb<0:return
	var fore:=hand.to_global(hand.get_bone_global_pose(index).origin)
	var back:=hand.to_global(hand.get_bone_global_pose(thumb).origin)
	var pinch:=fore.lerp(back,.178)+Vector3.LEFT*.009
	var settled:=smoothstep(4.991,5.122,take_t)
	clip.global_position=pinch.lerp(_hairpin(),settled)
