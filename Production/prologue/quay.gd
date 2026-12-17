extends "res://prologue/atelier.gd"
const COPYBOOK=preload("res://wording.gd")
# Timed business in the mirror never owns the doorway. The only irreversible
# action in the studio is reaching for the wrist on the other side of the glass.
const HAND=preload("res://prologue/holding.gd")
const WATERFRONT=preload("res://prologue/harbor.gd")
const POINT=Vector3(0.,.065,-7.33)
const MARK=Vector3(-1.405,.031,1.073)
var harbor
var talent
var room:Node3D
var mutsumi:Node3D
var sakiko:Node3D
var actor_shadow:Node3D
var sakiko_shadow:Node3D
var board:Node3D
var cap:Node3D
var panel_hand:Node3D
var arm:Node3D
var door:Node3D
var mirror:Node3D
var lamp:Node3D
var alley
var midway=preload("res://prologue/arcade.gd").new()
var sea
var time:=0.
var act:=1
var cover:=0.
var shade:=0.
var take:=0.
var horn:=false
var shooting:=false
var reach_visible:=0.
var with_sun:=false
var palm:=Vector3.ZERO
var meter:=0.
var catching:=false
var focus:=0.
var frame_time:=-1.
var parting:=-1.
var follow:=-1.
var left:=false
var poses:=0
var caster:=preload("res://prologue/salon_chair.gd").new()
var just_bumped:=0.
var door_lift:=0.
var actual:={}
var extras
var skip_open:=false
var saved_pos:=MARK
var carpet:=preload("res://prologue/carpet_path.gd").new()
var turn_from:Vector3
var chair:Node3D
var tail:Node3D

func begin(stage):
	g=stage
	room=g.room
	harbor=WATERFRONT.new()
	room.add_child(harbor)
	harbor.begin(stage)
	preload("res://set/lighting.gd").zone(room,Vector3(0.,1.95,-.39),Vector3(10.64,4.2,12.81),true,.683,Vector3(-.67,-.16,1.43))
	await preload("res://set/reel_stock.gd").next_frame(51.0/100.)
	talent=HAND.new()
	room.add_child(talent)
	talent.begin(stage)
	mirror=talent.subject
	g.player.position=MARK
	g.checkpoint=MARK
	g.cam.rotation.x=-.182
	g.facing=-2.903
	g.player.rotation.y=g.facing
	g.cam.fov=54.
	if g.host and g.host.has_method("prepare_film"):g.host.prepare_film("A1-01")
	cap=g.drawer.find_child("Snapcap",true,false)
	if cap:
		# Radial cover has the same diameter as the finder barrel.
		cap.scale=Vector3.ONE*.406
		g.drawer.seal(cap)
		ball(cap,Vector3(-.017,.037,.015),Vector3(.036,.0055,.011),"287445").rotation.y=.33
		for i in 3:ball(cap,Vector3(-.033+i*.017,.043,.017-i*.004),Vector3(.003,.002,.002),"acda59")
	await preload("res://set/reel_stock.gd").next_frame(57.0/100.)
	mutsumi=body(room,"mutsumi",Vector3(-.82,.018,2.48),-2.26)
	mutsumi.set_gel(Color("fff2ec"),.84,.33)
	mutsumi.gaze=g.cam.global_position
	mutsumi.portrait_pose=_hold
	actor_shadow=pool(room,mutsumi.position+Vector3.UP*.014,Vector2(.34,.195))
	board=group(mutsumi,Vector3(.296,.90,.23),"Bounce")
	var radial:=Vector3(.784,.62,0.).normalized()
	var tangent:=Vector3(-radial.y,radial.x,0.)
	var clasp:=radial*.459+Vector3.FORWARD*.096
	panel_hand=group(board,clasp,"LeatherGrip")
	panel_hand.basis=Basis(radial,tangent,Vector3.BACK)
	preload("res://prologue/portrait_hand.gd").attach(mutsumi,board)
	arm=group(mutsumi,Vector3(.28,1.39,.27),"Upturned")
	g.hot(mutsumi,Vector3(0,1.20,0),.58,_expose,6.8)
	await preload("res://set/reel_stock.gd").next_frame(62.0/100.)
	sakiko=body(room,"sakiko",Vector3(.14,.012,-6.46),0.)
	sakiko.set_gel(Color("edddff"),.98)
	sakiko.footwork=preload("res://prologue/door_stride.gd").new()
	sakiko.portrait_pose=sakiko.footwork.outfit
	sakiko.hide()
	sakiko_shadow=pool(room,sakiko.position+Vector3.UP*.004,Vector2(.32,.18))
	sakiko_shadow.hide()
	g.hot(sakiko,Vector3.UP*1.17,.56,_answer,4.2)
	_carpentry()
	_spill()
	await preload("res://set/reel_stock.gd").next_frame(66.0/100.)
	alley=preload("res://prologue/backlot.gd").new()
	room.add_child(alley)
	await alley.begin(self)
	await preload("res://set/reel_stock.gd").next_frame(92.0/100.)
	midway.mount(g,alley.walk,Vector3(-4.743,.002,-10.654),.635)
	var stock=preload("res://prologue/lido/film.gd").new()
	add_child(stock)
	await preload("res://set/reel_stock.gd").next_frame(94.0/100.)
	stock.install(g)
	await preload("res://set/reel_stock.gd").next_frame(95.0/100.)
	stock.rig(alley)
	preload("res://prologue/shadow_cast.gd").pack(alley.walk)
	alley.walk.hide()
	process_priority=85
	_rooms_ready=true
	g.sounds.chapter(1,1)
	g.sounds.bed("wind",-20.)
	g.sounds.bed("bay",-18.)
	g.sfx("puff")

# A sealed door excludes the whole service lane from every view including
# shadow submissions. After crossing, test the rear wall against both live
# camera frusta. Leave the collision world, shared room and player untouched.
var _rooms_ready:=false
var _greenroom:=true
const RETURN_WALL:=AABB(Vector3(-5.29,-.55,-6.48),Vector3(10.58,5.65,1.13))

func _open_lot():
	if not alley.walk.visible:
		alley.walk.show()
		if g.host and g.host.get("film_light"):g.host.film_light.room_opened(alley.walk)

func _can_return(cam:Camera3D)->bool:
	if not is_instance_valid(cam) or not cam.is_inside_tree():return false
	for plane:Plane in cam.get_frustum():
		if (plane as Plane).distance_to(RETURN_WALL.get_support(-plane.normal))>.18:return false
	return true

func _process(_dt:float):
	if not _rooms_ready or act>=3 or not is_instance_valid(g.cam) or not g.cam.current or not room.is_visible_in_tree():return
	if parting<0. and act==1 and not shot_film:return
	_open_lot()
	var p:float=g.cam.global_position.z
	var visible_back:bool=p> -6.91 or _can_return(g.cam) or (not g.lens and _can_return(talent.face))
	# A zero-energy sun still schedules four cascades in each viewport.
	var sun:DirectionalLight3D=harbor.key_light
	if sun.visible!=(sun.light_energy>.0):sun.visible=sun.light_energy>.0
	if visible_back==_greenroom:return
	_greenroom=visible_back
	g.drawer.visible=visible_back
	door_pool.visible=visible_back
	harbor.harbor.visible=visible_back
	chair.visible=visible_back
	if is_instance_valid(board) and board.get_parent()==room:board.visible=visible_back

func _locked():
	if parting<0.:
		g.sounds.point(door,"lock",-10.)
		shot_hint=3.

func _carpentry():
	door=group(room,Vector3(-1.47,0,-6.025),"PropsDoor")
	g.drawer.hatch(door)
	g.hot(door,Vector3(1.645,1.152,-.024),.70,_locked,3.04)
	chair=group(room,MARK+Vector3(.06,0,.46),"Stool")
	caster.assemble(chair,preload("res://dressing.gd").pieces["Stool"])
	g.hot(chair,Vector3.UP*.515,.325,push_chair,2.77)
	light(room,Vector3(.65,3.17,-5.16),"ffd089",1.69,3.8)

func push_chair():
	if not caster.push(g.player,g.cam):return
	just_bumped=.48
	poses+=1
	g.sounds.point(chair,"chair",-15.,1.28)
	if poses==3 and parting<0 and not horn and time>2.:
		harbor.shuttered=true
		g.sounds.bed("wind",-63.)
		g.sfx("slam")
		voice("opening_window_shut",2.38)

func _hold(who):
	if not is_instance_valid(board) or not board.visible or parting>=0. or frame_time>=0.:return
	board.position.x=-.533
	preload("res://prologue/portrait_hand.gd").cradle(who,panel_hand)
	if shooting:preload("res://prologue/portrait_hand.gd").sunset(who,arm)
	palm=arm_end(who,"L")

func voice(id:String,d:=2.3)->bool:
	if actual.has(id):return false
	if g.host and not g.host.voice(id,d):return false
	actual[id]=true
	return true

func reciting(id:String)->bool:
	return g.host!=null and g.host.signs.speaking(id)

var answer_id:=""
var skip_print:=false
var print_tex:ImageTexture
var falling_from:Transform3D
var print_ready:=false
var sakiko_pause:=0.
var turn_grace:=0.
var entrance_wait:=0.
var last_footfall:=0
var approach:=1.45
var turn_yaw:=0.
var spoken_wait:=0.
var door_pool:SpotLight3D
var door_echo:Node3D
var door_slip:MeshInstance3D
var level_start:=0.
var pending_flash:=false
var photo_at:=Vector3.ZERO

func compose():
	if parting>=0 or frame_time>=0 or shooting:return
	shooting=true
	mutsumi.play("nod",.58,g.cam.global_position)
	shade=.8

func in_frame()->bool:
	if parting>=0. or frame_time>=0. or not mutsumi.visible:return false
	var eye:Vector3=g.cam.global_position
	var center:=mutsumi.global_position
	var v:Vector3=-g.cam.global_basis.z
	for at in [center+Vector3.UP*1.39,center+Vector3.UP*.941,center+Vector3.UP*.50,palm,board.global_position]:
		if at==Vector3.ZERO:continue
		var d:Vector3=at-eye
		var z:=d.dot(v)
		if z<.055 or z>8.65 or (d-v*z).length()>.38+.097*z:continue
		var ray=PhysicsRayQueryParameters3D.create(eye,at,1,[g.player.get_rid()])
		var hit=get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or hit.position.distance_to(at)<.22:return true
	return false

func _detach():
	if board.get_parent()!=room:board.reparent(room,true)
	falling_from=board.transform
	mutsumi.hide()
	actor_shadow.hide()
	mutsumi.portrait_pose=Callable()

func _expose():
	if frame_time>=0. or parting>=0.:return
	with_sun=shooting and meter<.068 and glance(palm,.956,6.2)
	frame_time=0.
	if g.overlay and g.overlay.guidance:g.overlay.guidance.finish_portrait()
	photo_at=g.cam.global_position
	shooting=true
	g.kick=.55
	g.flash=1.
	g.sfx("snap")
	g.lens=false
	g.player.velocity=Vector3.ZERO
	g.buffer=0.
	# Use the same instant of the real 3D scene, without the viewmodel or overlays.
	_detach()
	g.record("release_shutter")
	if DisplayServer.get_name()=="headless":
		_ready_print()
		return
	var negative:=SubViewport.new()
	var dims:Vector2=get_viewport().get_visible_rect().size
	negative.size=Vector2i(1600,clampi(roundi(1600.*dims.y/dims.x),600,1300))
	negative.world_3d=g.get_world_3d()
	negative.disable_3d=false
	negative.msaa_3d=g.get_viewport().msaa_3d
	negative.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(negative)
	var eye:=Camera3D.new()
	negative.add_child(eye)
	eye.global_transform=g.cam.global_transform
	eye.near=g.cam.near
	eye.far=g.cam.far
	eye.fov=g.cam.fov
	eye.keep_aspect=g.cam.keep_aspect
	eye.cull_mask=1
	eye.current=true
	# For a tight portrait, the negative pulls back to keep the reflector in frame.
	var focus3:=board.global_position.lerp(mutsumi.global_position+Vector3.UP*1.21,.51)
	if eye.global_position.distance_to(focus3)<1.19:
		var ray:Vector3=eye.global_position-focus3
		eye.global_position=focus3+ray.normalized()*1.42
		eye.look_at(focus3,Vector3.UP)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(negative):return
	var still:Image=negative.get_texture().get_image()
	negative.queue_free()
	if not is_inside_tree():return
	if still and not still.is_empty():
		print_tex=ImageTexture.create_from_image(still)
		if g.host:
			g.host.album_obj("08:old:window",still)
			if g.journal.photo("01-3",still):pending_flash=true
	_ready_print()

func _ready_print():
	print_ready=true
	g.flag("sun_pose" if with_sun else "portrait")
	g.record("photo_missing")

var shot_film:=false
var shot_cut:=false
var silver_focus:=.0
var opt_shift:=Vector3.ZERO
var opt_roll:=.0
var opt_lens:=.0
var flash_focus:=.0

func _reveal_room():
	# With no clip the gate returns its callback on this very stack.
	# In that path the negative, dropped reflector and door play in 3D.
	if not shot_film or not is_inside_tree() or parting>=.0:return
	shot_film=false
	frame_time=4.61
	g.flash=.0
	actual.thud=true
	depart()
	# The film has already covered the dropped reflector and the pullback.
	# Return at the settled lens so we don't replay a second 74° lurch.
	_undo_framing()
	parting=1.414
	_march(.0)
	g.cam.fov=54.

func _undo_framing():
	var c:Camera3D=g.cam
	if opt_shift!=Vector3.ZERO:
		c.position-=opt_shift
		opt_shift=Vector3.ZERO
	if opt_roll!=.0:
		c.rotation.z-=opt_roll
		opt_roll=.0
	if opt_lens!=.0:
		c.fov+=opt_lens
		opt_lens=.0

func _framing(dt:float):
	var c:Camera3D=g.cam
	var still:bool=g.controls.prefs.reduced
	var at:Vector3=c.global_position
	var silver:=Vector3(-2.,1.559,-.075)
	var facing0:=at.direction_to(silver).dot(-c.global_basis.z)
	var near0:=smoothstep(.751,.992,facing0)*(1.-smoothstep(1.926,2.26,at.z-silver.z))
	if g.lens or g.low or at.z<.11 or parting>=.0:near0=.0
	silver_focus=lerpf(silver_focus,near0,1.-exp(-dt*6.))
	var old:=c.fov
	var flash_pull:float=.0
	if parting>=.0 and parting<1.413:
		var open:=smoothstep(.0,.651,parting)
		flash_pull=open*(1.-smoothstep(.641,1.346,parting))
		if not still and not g.lens:
			# Only optical offsets, no change to the physical capsule,
			# player yaw, mouse aim or the direction of travel.
			var z:float=minf(.378,at.distance_to(board.global_position)*.279)
			var ray:=PhysicsRayQueryParameters3D.create(at,at-c.global_basis.z*(z+.104),1,[g.player.get_rid()])
			var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():z=clampf(at.distance_to(hit.position)-.104,.0,z)
			opt_shift=Vector3(.0,-.058*flash_pull,-z*flash_pull)
			opt_roll=.035*flash_pull
			c.fov=lerpf(lerpf(40.,74.,open),54.,smoothstep(.692,1.368,parting))
	elif not still:
		if time<1.19 and not g.lens:
			opt_shift.z=.137*(1.-smoothstep(.0,1.19,time))
		if not g.lens:
			opt_shift.z-=.047*silver_focus
			c.fov=lerpf(old,46.,silver_focus)
		elif shooting and parting<.0:
			c.fov-=.682*sin(PI*smoothstep(.058,.811,focus))
	opt_lens=old-c.fov
	c.position+=opt_shift
	c.rotation.z+=opt_roll
	flash_focus=.0 if still else flash_pull

func _review(dt:float):
	if not print_ready:return
	frame_time+=dt
	g.flash=maxf(0.,1.-frame_time*4.6)
	g.kick=0.
	if frame_time>=.15 and not shot_cut:
		shot_cut=true
		if g.host and g.host.has_method("insert_film"):
			shot_film=g.host.insert_film("A1-01",_reveal_room)
	if shot_film:return
	if frame_time>.43:voice("sun_photo_vanished",2.34)
	if frame_time>4.6 and (skip_print or not reciting("sun_photo_vanished")):depart()

func dismiss_print():
	if not print_ready or frame_time<.83:return
	skip_print=true
	frame_time=maxf(frame_time,4.22)
	
func depart():
	if parting>=0. or frame_time<.8 or not print_ready:return
	_open_lot()
	parting=0.
	shot_hint=0.
	g.lens=false
	g.flag("left_set")
	if cap and cap.visible:cap.set_meta("pickup_key","cap")
	print_tex=null
	voice("sun_photo_room_empty",2.52)
	if pending_flash and g.host:
		g.host.photo_saved()
		pending_flash=false
	g.record("room_empty")

func _answer():
	if answer_id!="" or not sakiko.visible or left or follow<1.45:return
	# Looking at a cap never acquires it. Keep the two speakers on the same
	# branch even if the bag changes between the question and the answer.
	if reciting("sakiko_enter") or reciting("sakiko_photo"):return
	var reply:="sakiko_reply_nyamu" if g.flags.has("cap") else "sakiko_reply_nyamu_nocap"
	if not voice(reply):return
	answer_id=reply
	sakiko.play("nod",.88,g.cam.global_position)
	follow=maxf(follow,1.75)

var shot_hint:=0.
func try_lens()->bool:
	if sea:return sea.try_lens()
	if act<3 and not busy():
		g.lens=not g.lens
		g.sfx("focus" if g.lens else "unfocus")
		if g.lens and parting<0 and glance(mutsumi.global_position+Vector3.UP*1.2,.68,8.65):compose()
	return true
func lens_changed():
	if sea:sea.lens_changed()

# Framing the face, shoulders or body is enough. No photos through the
# walls; the moment ends at the doorway, not at the first frame of her turn.
func sakiko_framed()->bool:
	if not is_instance_valid(sakiko) or not sakiko.is_visible_in_tree() or not talent.want:return false
	if left and (sakiko.position.z< -7.28 or act>1):return false
	var origin:Vector3=g.cam.global_position
	for h in [1.485,1.273,1.055]:
		var aim:Vector3=sakiko.global_position+Vector3.UP*h
		if origin.distance_squared_to(aim)>100. or not g.cam.is_position_in_frustum(aim):continue
		var ray:=PhysicsRayQueryParameters3D.create(origin,aim,1,[g.player.get_rid()])
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or hit.position.distance_to(aim)<.13 or sakiko.is_ancestor_of(hit.collider):return true
	return false

func _saki_shutter():
	if g.host:g.host.photo("01-1")
	if actual.has("sakiko_photo") or g.flags.has("sakiko_shot"):return
	if not voice("sakiko_photo",2.05):return
	sakiko_pause=1.48
	sakiko.play("angry",sakiko_pause,g.cam.global_position)
	g.flags["sakiko_shot"]=true
	g.record("sakiko_shot")
	g.request_save()

func shoot():
	if sea:sea.shoot();return
	if alley.pulling:return
	if frame_time>=0. and parting<0.:
		dismiss_print()
		return
	if in_frame():
		_expose()
		return
	if talent.want:talent.touch()
	if sakiko_framed():_saki_shutter()
	elif g.host and DisplayServer.get_name()!="headless" and g.cam.global_basis.z.z>.76 and g.player.position.z>=.59:
		g.host.album_obj("08:old:dressing",get_viewport().get_texture().get_image())
	g.flash=.94
	g.kick=.55
	g.sfx("snap")

func nearby()->bool:
	if sea:return sea.nearby()
	if alley.pulling or busy():return false
	return in_frame() or sakiko_framed()

func handle(e)->bool:
	if sea:return sea.handle(e)
	if act==2 and midway.input(e):return true
	if act==2 and alley.portrait_job and alley.portrait_job.take_key(e):return true
	if alley.pulling:return true
	if frame_time>=0. and parting<0.:
		if e.is_action_pressed("action") or e.is_action_pressed("extra") or e.is_action_pressed("lens") or e.is_action_pressed("photo"):
			dismiss_print()
		return true
	if e.is_action_pressed("extra") and not g.lens:
		if sakiko.visible and g.player.position.distance_to(sakiko.position)<4. and not left:_answer();return true
		if g.player.position.distance_to(chair.global_position)<1.75 and glance(chair.global_position+Vector3.UP*.55,.75,2.2):push_chair();return true
		g.interact()
		return true
	return false

func interact()->bool:
	if sea:return sea.interact()
	if alley.pulling:return true
	if alley.grabbable():alley.pull();return true
	if in_frame():
		_expose()
		return true
	# E still talks to her. A click on another focused object must stay
	# with that object, even if a portion of her is in the corner of the shot.
	if (g.lens and g.target<0) or ((g.target<0 or g.targets[g.target][0]==sakiko) and sakiko_framed()):
		g.release_shutter()
		return true
	if g.target>=0:
		var ob:Node3D=g.targets[g.target][0]
		if ob.name in ["Rouge","Lamp","Snapcap","CallBoard"]:
			talent.use(ob.name,ob.to_global(g.targets[g.target][1]),.63)
			if ob.name=="Rouge":g.sfx("puff")
		return false
	return false

func pace()->float:
	if sea:return sea.pace()
	return .52 if g.player.position.z> -6. else .71

func modify(vel:Vector3,dt:float)->Vector3:
	if sea:return sea.modify(vel,dt)
	if is_instance_valid(sakiko) and sakiko.visible and absf(g.player.position.y-sakiko.position.y)<1.6:
		# Don't run through a turning performer. Only cancel relative motion
		# into her space. Sidestepping, taking a different route and looking
		# around all remain free, including if we arrived early at the door.
		var sep:Vector3=sakiko.global_position-g.player.global_position
		sep.y=0.
		var away:=sep.length()
		if away>.001 and away<1.15:
			var ahead:=sep/away
			vel-=ahead*maxf(vel.dot(ahead)-maxf(0.,away-.691)*14.5,.0)
	return vel

func before(dt)->bool:
	_undo_framing()
	if sea:return sea.before(dt)
	if act==2 and midway.tick(dt):return true
	if frame_time>=0. and parting<0.:
		_review(dt)
		return true
	if alley.pulling:
		alley.fall(dt)
		return true
	return false

func _film(dt:float):
	just_bumped-=dt
	shade=maxf(0.,shade-dt)
	if time>1.8:voice_start()
	if frame_time<0. and take==0. and (not g.host or not g.host.changing):
		if voice("opening_take1",1.68):
			if g.host:g.host.mark("met:mutsumi")
			take=1.
			mirror.play("wink",.72)
	if not shooting:
		var nudge:=sin(time*2.94)*.018
		var up:=smoothstep(7.1,10.21,time)
		var dip:=smoothstep(11.02,11.38,time)-smoothstep(12.21,13.12,time)
		board.position.y=.866+up*.117+nudge-dip*.076
		board.position.z=.286
		board.rotation=Vector3(.037+dip*.13,-.14,.08+.04*sin(time))
		mutsumi.wind=.35-up*.26
		mutsumi.gaze=g.cam.global_position
		if time>10. and take==1.:
			take=2.
			g.sounds.bed("wind",-68.)
			g.sounds.thread(1)
		if take>=2. and time>10.81 and not horn:
			horn=true
			g.sounds.play_cue("horn",-.85)
			mirror.play("worried",1.5)
		if horn and time>12.02:
			voice("opening_horn_cut",1.69)
			if time>14.10:compose()
	else:
		var desired:=Vector3(board.position.x,.815,.289)
		board.position=board.position.lerp(desired,1.-exp(-dt*4.7))
		board.rotation=board.rotation.lerp(Vector3(-.031,.12,-.074),1.-exp(-dt*5.))
		mutsumi.rotation.y=lerp_angle(mutsumi.rotation.y,PI,1.-exp(-dt*3.7))
		mutsumi.gaze=g.cam.global_position
		var hand_target:Vector3=g.cam.global_position-g.cam.global_basis.z*maxf(1.11,g.cam.global_position.distance_to(mutsumi.position))
		var local:Vector3=mutsumi.to_local(hand_target)
		arm.position=arm.position.lerp(Vector3(clampf(local.x,.345,.372),1.364+clampf((g.cam.global_position.y-1.34)*.776,.0,.19),.217),1.-exp(-dt*6.))
		var aimpt=(palm+Vector3.UP*.052-g.cam.global_position).normalized()
		var sunline:Vector3=(harbor.SUN-g.cam.global_position).normalized()
		meter=aimpt.distance_to(sunline)
		# A cue may fire only after the live hand bone has actually cleared
		# her shoulder and is visible in the player's shot.
		if frame_time<0. and palm.y>mutsumi.global_position.y+1.185 and g.cam.is_position_in_frustum(palm):
			reach_visible+=dt
			if reach_visible>.22 and not actual.has("opening_board_tease") and actual.has("opening_take1") and not reciting("opening_take1") and not reciting("opening_horn_cut"):
				voice("opening_board_tease")
		else:reach_visible=0.
		if glance(palm,.969,5.67) and meter<.135:
			focus+=dt
			if frame_time<0. and g.lens and focus>.065 and actual.has("opening_board_tease") and not reciting("opening_board_tease"):voice("opening_sun_aha")
		else:focus=0.

func voice_start():
	if not actual.has("chair_turn"):
		actual.chair_turn=true
		g.sounds.point(chair,"chair",-18.,1.1)
	if time>4.31 and not actual.has("gull"):
		actual.gull=true
		g.sfx("gull")

func _spill():
	door_echo=group(room,Vector3(.42,1.1,-6.32),"Playback")
	door_pool=SpotLight3D.new()
	room.add_child(door_pool)
	door_pool.position=Vector3(.2,2.1,-6.4)
	door_pool.look_at(Vector3(-.32,.15,-1.07))
	door_pool.light_color=Color("88e2ff")
	door_pool.spot_angle=31.
	door_pool.spot_attenuation=.71
	door_pool.light_energy=0.
	door_pool.spot_range=9.17
	door_pool.shadow_enabled=true
	var shape:=QuadMesh.new()
	shape.size=Vector2(4.15,5.43)
	door_slip=mesh(room,shape,Vector3(0,.043,-3.23),IVORY)
	door_slip.rotation.x=-PI*.5
	door_slip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://prologue/door_light.gdshader")
	door_slip.material_override=mat
	door_slip.hide()

func _arrive():
	follow=0.
	sakiko.show()
	sakiko_shadow.show()
	carpet.plan(g.player.position)
	sakiko.position=carpet.ENTRY
	saved_pos=carpet.destination
	sakiko.footwork.approach=carpet.length
	approach=clampf(.29+sakiko.footwork.approach/4.72,.665,2.29)
	sakiko.play("jog",approach+.03,g.cam.global_position)
	voice("sakiko_enter",1.93)
	if g.host:g.host.mark("met:sakiko")
	g.record("seen_entrance")

func _walk(to:Vector3,dt:float):
	var delta:=to-sakiko.position
	if delta.length()>.0001:
		sakiko.rotation.y=lerp_angle(sakiko.rotation.y,atan2(delta.x,delta.z),1.-exp(-dt*22.))
		if sakiko.footwork.beats!=last_footfall:
			last_footfall=sakiko.footwork.beats
			g.sounds.point(sakiko,"step"+str(last_footfall%4),-17.-11.*smoothstep(4.6,7.84,-to.x),1.,9.)
	sakiko.position=to
	sakiko_shadow.position=to+Vector3.UP*.021

func _exit_path(t:float)->Vector3:
	var a:=Vector3(0.,.012,-6.515)
	var b:=Vector3(.0,.012,alley.SIDE_Z)
	var c:=Vector3(-1.008,.012,alley.SIDE_Z)
	var l:=carpet.length-carpet.landing_at
	var s:=t*6.02
	if s<l:return carpet.at(carpet.length-s)
	var arc:=clampf((s-l)/1.401,.0,1.)
	if arc<1.:return a.lerp(b,arc).lerp(b.lerp(c,arc),arc)
	# Accelerate along the straight section. Footwork is distance driven.
	return c.move_toward(Vector3(-7.847,.012,alley.SIDE_Z),(s-l-1.401)*1.118)

func _march(dt:float):
	parting+=dt
	var fall:=clampf(parting/.48,0.,1.)
	board.position=falling_from.origin.lerp(Vector3(-.29,.461,2.87),fall*fall)
	board.position.y+=.078*absf(sin((parting-.48)*15.))*exp(-maxf(parting-.48,0.)*9.)*fall
	board.quaternion=falling_from.basis.get_rotation_quaternion().slerp(Quaternion.from_euler(Vector3(.09,.11,-1.63)),fall)
	if parting>.48 and not actual.has("thud"):
		actual.thud=true
		g.sounds.point(board,"cloth",-9.)
	if parting>.68 and not actual.has("hiss"):
		actual.hiss=true
		g.sounds.point(door_echo,"door",-8.,.95,12.)
		g.sounds.point(door_echo,"lamp",-8.,.91,14.)
		door.set_meta("spent",true)
		g.record("open_lot")
	if parting>.71:door_lift=move_toward(door_lift,1.,dt*1.12)
	var spread:=smoothstep(0.,1.,door_lift)
	g.drawer.open_hatch(spread)
	door_slip.visible=spread>0.
	door_slip.material_override.set_shader_parameter("open",spread)
	door_pool.light_energy=spread*(4.8+.51*sin(36.*parting)+.42*sin(13.*parting))
	if follow<0.:
		var opening:=Vector3(0.,1.54,-6.18)
		var watching:=glance(opening,.74,14.)
		if watching:entrance_wait+=dt
		if door_lift>.61 and ((watching and entrance_wait>.12) or g.player.position.z< -5.55):_arrive()
		return
	if sakiko_pause>0.:
		sakiko_pause-=dt
		var yaw:=atan2(g.player.position.x-sakiko.position.x,g.player.position.z-sakiko.position.z)
		sakiko.rotation.y=lerp_angle(sakiko.rotation.y,yaw,1.-exp(-dt*8.))
		sakiko.gaze=g.cam.global_position
		if sakiko_pause<=0.:
			if left:
				sakiko.gaze=Vector3.INF
				turn_yaw=sakiko.rotation.y
				sakiko.play("run" if spoken_wait>=.378 else "worried",4.6)
			elif follow<1.45:sakiko.play("jog",(1.-follow/1.45)*approach+.03,g.cam.global_position)
			else:sakiko.play("worried",2.5,g.cam.global_position)
		return
	if not sakiko.visible:return
	var facing:=glance(sakiko.global_position+Vector3.UP*1.27,.67,11.)
	if follow<1.45:
		follow=minf(1.45,follow+dt*1.45/approach)
		var s:=follow/1.45
		var blend:=.144
		var travel:float=(s-.5*blend)/(1.-blend)
		if s<blend:travel=.5*s*s/(blend*(1.-blend))
		if s>1.-blend:travel=1.-.5*(1.-s)*(1.-s)/(blend*(1.-blend))
		_walk(carpet.at(carpet.length*travel),dt)
		if follow>=1.45:sakiko.play("worried",3.5,g.cam.global_position)
		return
	if not left:
		sakiko.gaze=g.cam.global_position
		sakiko.rotation.y=lerp_angle(sakiko.rotation.y,atan2(g.player.position.x-sakiko.position.x,g.player.position.z-sakiko.position.z),1.-exp(-dt*5.6))
		var moving_on:bool=g.player.position.z<minf(saved_pos.z-.35,-3.3)
		if not facing and not moving_on and answer_id=="":return
		follow+=dt
		if follow>2.02 and answer_id=="":_answer()
		if answer_id=="" or reciting(answer_id) or reciting("sakiko_photo"):return
		var confirm:="sakiko_cap_confirm_nocap" if answer_id.ends_with("_nocap") else "sakiko_cap_confirm"
		if not actual.has(confirm):voice(confirm)
		if not actual.has(confirm) or reciting(confirm):return
		# Leave time to lift the finder when her reply has just finished.
		if not g.flags.has("sakiko_shot") and facing and not moving_on:
			turn_grace+=dt
			if turn_grace<.92:return
		turn_yaw=sakiko.rotation.y
		left=true
		sakiko.gaze=Vector3.INF
		g.flags["sakiko_left"]=true
		g.request_save()
		g.record("sakiko_return")
	if spoken_wait<.378:
		spoken_wait+=dt
		var first:=_exit_path(.04)-saved_pos
		sakiko.footwork.pivot=minf(1.,spoken_wait/.378)
		sakiko.rotation.y=lerp_angle(turn_yaw,atan2(first.x,first.z),smoothstep(0.,.378,spoken_wait))
		if spoken_wait>=.378:sakiko.play("run",4.6)
		return
	spoken_wait+=dt
	follow+=dt
	var exit_time:=spoken_wait-.378
	_walk(_exit_path(exit_time*exit_time/.46 if exit_time<.23 else exit_time-.115),dt)
	if alley.staff_passage(sakiko.global_position,dt):
		sakiko.hide()
		sakiko_shadow.hide()

func tick(dt):
	time+=dt
	if sea:
		sea.tick(dt)
		return
	if act==1 or caster.moving:caster.advance(dt,mutsumi)
	if act==1:_framing(dt)
	if parting<0.:
		_film(dt)
		shot_hint=move_toward(shot_hint,0.,dt)
	else:_march(dt)
	actor_shadow.position=mutsumi.position+Vector3.UP*.024
	if parting>=0. and g.player.position.z< -6.15 and act<2:
		act=2
		g.save_point(POINT,0.)
		g.sounds.bed("bay",-38.)
		g.sounds.bed("wind",-69.)
	alley.tick(dt)
	if g.player.position.y< -1.18:g.fail("fall")

func busy()->bool:
	return midway.active or (sea and sea.busy()) or (not sea and (alley.pulling or frame_time>=0. and parting<0.))

func notify(key:String):
	if key=="cap" and sakiko and sakiko.visible:_answer()

func launch():
	g.lens=false
	talent.hands.hide()
	talent.hands.process_mode=Node.PROCESS_MODE_DISABLED
	vanish(room)
	g.cam.cull_mask=1|(1<<19)
	g.active(room,false)
	act=3
	g.env.volumetric_fog_enabled=false
	sea=load("res://prologue/tidal.gd").new()
	add_child(sea)
	sea.begin(self)
	g.flags["camera"]=true
	g.prop.hide()
	g.sounds.bed("bay",-90.)
	g.sounds.bed("wind",-90.)
	g.sounds.bed("projector",-90.)
	g.save_point(sea.START,0.)

func section():return sea.section() if sea else act
func snapshot()->Dictionary:
	return {"flags":g.flags.duplicate(),"shoot":2,"act":section(),"portrait":with_sun,"extra":sea.snapshot() if sea else {}}

func recall(mem:Dictionary):
	if alley and alley.portrait_job:alley.portrait_job.restore()
	var part:int=clampi(mem.get("act",g.journal.section if g.host else 1),1,4)
	if g.flags.has("cap") and cap:cap.hide()
	if part>=2 or g.flags.has("left_set") or g.flags.has("sun_pose") or g.flags.has("portrait"):
		_detach()
		frame_time=4.6
		if part<3:_open_lot()
		parting=12.
		actual.hiss=true
		actual.thud=true
		left=part>=2 or g.flags.has("sakiko_left")
		follow=10. if left else -1.
		door.set_meta("spent",true)
		door_lift=1.
		g.drawer.open_hatch(1.)
		if part==2:
			act=2
			g.checkpoint=POINT
			g.player.position=POINT
			g.facing=0.
			g.player.rotation.y=.0
			g.sounds.bed("bay",-37.)
			g.sounds.bed("wind",-60.)
		if part>2:
			launch()
			sea.recall(part,mem.get("extra",{}))

func retry():
	if sea:sea.retry()
	elif alley:alley.retry()
func cancel():
	if sea:sea.cancel()
func draw(canvas,mid:Vector2,dim:Vector2,clock:float)->bool:
	if sea:return sea.draw(canvas,mid,dim,clock)
	if midway.active:return true
	if frame_time>=0. and parting<0.:
		_print_card(canvas,mid,dim)
		return true
	if alley and alley.draw(canvas,mid,dim,clock):return true
	if shooting and frame_time<0. and meter<.118 and not g.cam.is_position_behind(palm):
		var p=g.cam.unproject_position(palm)
		canvas.draw_arc(p,19.+3.*sin(clock*3.),.45,2.68,25,Color("ffdd98"),2.4,true)
	return false

func _print_card(canvas:Control,mid:Vector2,dim:Vector2):
	if print_tex==null:
		canvas.draw_rect(Rect2(Vector2.ZERO,dim),Color("fff8e7"))
		return
	var amt:=smoothstep(.02,.38,frame_time)*(1.-smoothstep(4.18,4.59,frame_time))
	var p:=mid+Vector2(-13.*(1.-amt),dim.y*(.482*(1.-amt)-.038))
	var size:=print_tex.get_size()
	size*=minf(.803*dim.x/size.x,.694*dim.y/size.y)*(.893+.107*amt)
	var capture:=Rect2(-size*.5,size)
	var paper:=capture.grow_individual(15.,16.,15.,37.)
	canvas.draw_rect(Rect2(Vector2.ZERO,dim),Color(.044,.021,.044,.65*amt))
	canvas.draw_set_transform(p,lerpf(.076,-.017,amt))
	for i in 4:canvas.draw_rect(paper.grow(4.+i*4.),Color(.013,.009,.032,.1*amt))
	canvas.draw_rect(paper,Color(Color("fff6e4"),amt))
	canvas.draw_texture_rect(print_tex,capture,false,Color(1,1,1,amt))
	canvas.draw_line(Vector2(paper.position.x+15,paper.end.y-17),Vector2(paper.position.x+71,paper.end.y-17),Color(Color("de6355"),amt),4.,true)
	canvas.draw_circle(Vector2(paper.end.x-24.,paper.end.y-17.),4.,Color(Color("5d9672"),amt),true,-1,true)
	canvas.draw_set_transform(Vector2.ZERO)
