extends "res://episodes/rail/changeover.gd"
const Deck=preload("res://episodes/rail/deck.gd")
var d=Deck.new()
var lesson_tip=preload("reminder.gd").new()
var hearing=preload("inquest.gd").new()
var badges=preload("badges.gd").new()
var folio=preload("folio.gd").new()
var rail_camera:=preload("lens_rail.gd").new()
var phase:=""
var section:=1
var age:=0.0
var step:=0
const ORDER=[0,1,2,4]
var crossing:=false
var hit_at:=.0
var drop_at:=.0
var held_slot:=-1
const Review=preload("res://set/review.gd")
var staged:={}
var won_at_hit:=false
var pointer0:=Vector2.ZERO
var drag:=false
var spoken:={}
var speak_to:=.0
var emergency:=false
var tag_t:=0.0
var tag_amount:=0
var tag_at:=Vector2.ZERO
var seen:=false
var at_roof:=false
var talked:=false
var thrower:Node3D
var hit_flash:=0.0
var cooldown:=0.0
var clicked:=""
var signaled:=false
var clock_left:=30.0
var rx:=0.0
var ry:=1.34
var vy:=0.0
var recent:=0.0
var hook:=false
var wall:=false
var caught:=false
var tumble:=0.0
var run_index:=0
var jump_buf:=0.0
var yell:=false
var velx:=0.0
var high_hook:=false
var linked:=false
var swinging_from:=Vector2.ZERO
var boost:=0.0
var onset:=0.0
var departure:=Transform3D.IDENTITY
var requested:=""
var crash_point:=Transform3D.IDENTITY
var crash_sound:=false
var struck:=false
var landing_fx:=false
var bag_page:=0
var gifted:Node3D
var picks:=[]
var doors_open:=false
var door_travel:=0.
var waiting_stage:=-1
var waiting_deck=Deck.new()
var reveal_seen:=false
var view_origin:=Transform3D.IDENTITY
var view_angle:=64.
var journey:=0.
var fresh:=true
var wait_cam:=0.
var tutorial_done:=false
var arm_flash:=0.
var previous_held:=""
var chosen_at:=Vector2.ZERO
var turn_active:=false
var input_delay:=0.
var action_sign:OmniLight3D
var focus_delay:=0.
var hit_times:=[]
var twinned:=false
var boss_hit:=false
var clean_rest:=false
var stored_turn:={}
var arc_origin:=Transform3D.IDENTITY
var turn_count:=0
var progress_snap:=0.
var shadow_umiri:Node3D
var exit_blink:=0.
var show_door:=false
var hold_reveal:=false
var old_inventory:={}
var walk_phase:=""
var choice:=0
var trim:=-1
var handbook=preload("handbook.gd").new()
var assisted:=false

func begin(h:Node,part:int):
	init_world(h,3119,true)
	process_priority=17
	reduced=host.get("controls")!=null and host.controls.prefs.get("reduced",false)
	await preload("res://set/reel_stock.gd").next_frame(12.0/100.)
	await scenery()
	await preload("res://set/reel_stock.gd").next_frame(45.0/100.)
	await house()
	await preload("res://set/reel_stock.gd").next_frame(52.0/100.)
	badges.mount(self,dessert)
	await preload("res://set/reel_stock.gd").next_frame(53.0/100.)
	build_crane()
	var detail=preload("res://actors/trail.gd").new()
	cabins[2][0].add_child(detail)
	_flight_case(cabins[2][0],V(-1.657,.337,1.463),V(.723,.646,.754),3)
	detail.dress(3,V(-1.594,.668,1.423),.257)
	await preload("res://set/reel_stock.gd").next_frame(67.0/100.)
	hud=preload("res://episodes/rail/overlay.gd").new()
	hud.use(self)
	handbook.prepare()
	await preload("res://set/reel_stock.gd").next_frame(76.0/100.)
	fx.prepare(self)
	if DisplayServer.get_name()!="headless":folio.mount(self)
	await preload("res://set/reel_stock.gd").next_frame(87.0/100.)
	section=clampi(part,1,4)
	var saved:Dictionary=host.resume_state()
	hearing.setup(self,saved.get("hearing",{}))
	var place:=str(saved.get("place","exit" if part==4 else "intro"))
	fresh=saved.is_empty()
	signaled=host.has_mark("valve")
	seen=host.has_mark("raana:03")
	host.cat_song(3,cat)
	var version:=int(saved.get("rail_v",0))
	if version in [2,3]:
		ambient_car=clampi(int(saved.get("car",0)),0,3)
		cleared=clampi(int(saved.get("cleared",0)),0,15)
		received=clampi(int(saved.get("gift",0)),0,15)
		panorama_seen=clampi(int(saved.get("window",0)),0,15)
		talked=saved.get("talk",false)
		reveal_seen=saved.get("reveal",false)
		meet_seen=saved.get("meet",false)
		won=str(saved.get("won",""))
		crane_used=won in prize_names
		if crane_used:prizes[prize_names.find(won)].visible=false
		tutorial_done=saved.get("tutorial",false)
		old_inventory=saved.get("legacy",{}).duplicate(true)
		stored_turn=saved.get("turn",{})
		journey=float(saved.get("journey",0.))
		spoken=saved.get("spoken",{}).duplicate()
	else:
		# Older saves used a rolling challenge count. Bring their deck,
		# optional loot and cross-chapter flags forward without reopening a desk.
		var slot:=int(saved.get("battle",[0,0,2,3,3][part]))
		ambient_car=clampi(part-1,0,2) if fresh else (0 if slot==0 else 1 if slot<3 else 2)
		cleared=(1<<ambient_car)-1
		if place in ["cabinet","walk","vestibule"]:
			cleared|=1<<ambient_car
			if ambient_car==2:cleared&=3
			place="walk"
		if place in ["dispatch","parcel"]:place="intro"
		if place=="fight" and slot==3:place="fight"
		if not fresh:
			var inventory:Dictionary=saved.get("dispatch",{})
			for k in ["tokens","reserve","module","inserts","sockets","cache_seed","tickets"]:
				if inventory.has(k):old_inventory[k]=inventory[k]
			talked=ambient_car>0 or place!="intro"
			tutorial_done=talked
	if not fresh and version<3 and ambient_car==2 and place in ["roof","fight","exit","safe"]:
		ambient_car=3
		cleared|=15
	if saved.get("deck") is Array and saved.deck.size()>=8 and saved.deck.size()<=15:
		d.deck=saved.deck.duplicate()
		if d.deck.any(func(card):return not d.DATA.has(card) or card in Deck.Route.DIRTY):d.deck=Deck.START.duplicate()
	elif part>=2:
		# Chapter select grants the same number of draft picks as walking here.
		d.deck=Deck.START.duplicate()
		d.deck[0]="stool"
		if part>=3:d.deck[1]="heavy"
	handbook.restore(d,saved.get("sleeve",[]))
	step=ORDER[ambient_car]
	if place=="exit":
		escape()
		return
	if place=="safe":
		safe()
		return
	if place=="fight":
		start_walk(ambient_car,ambient_car==3 and (version<3 or int(saved.get("battle",4))==3),false)
		encounter(true)
		return
	start_walk(ambient_car,place=="roof",false)
	if version in [2,3] and saved.get("eye") is Array and saved.eye.size()==4:
		var pose:Array=saved.eye
		pos=V(clampf(float(pose[0]),-2.057,2.057),.028,clampf(float(pose[1]),-5.91,5.91))
		yaw=float(pose[2])
		pitch=clampf(float(pose[3]),-1.47,1.32)
		doors_open=saved.get("opened",false) and cleared_here()
		if doors_open:_slide_open(true)
		cam.position=pos+V(0,1.53,0)
		cam.rotation=V(pitch,yaw,0.)
	save(phase)

func copy_line(id:String)->String:
	return T.t(id)

func objective_cue()->String:
	T.BOOK.ready()
	if hearing.active or handbook.opened or phase=="loadout":return ""
	if hearing.started and not hearing.solved and phase in ["intro","walk"]:
		if hearing.found==7 and T.BOOK._bank.has("3.prove_goal"):return "3.prove_goal"
		var need_here:bool=ambient_car<3 and not bool(hearing.found&(1<<[0,2,1][ambient_car]))
		if (need_here or focus in hearing.ITEMS) and T.BOOK._bank.has("3.proof_goal"):return "3.proof_goal"
	match phase:
		"intro","walk":
			if cleared_here():
				if ambient_car==3:return "3.roof_goal"
				return "3.tower_goal" if ambient_car==2 else "3.next"
			return ["3.train_first","3.train_second","3.train_second","3.train_third"][clampi(ambient_car,0,3)]
		"roof","climb":return "3.roof_goal"
		"run","fall","crash":return "3.gate_goal"
		"safe":return "3.depart_goal" if T.BOOK._bank.has("3.depart_goal") else ""
	return ""

func in_panel()->bool:
	return hearing.active or handbook.opened or phase in ["wind","fight","strike","victory","loss","list","collapse","loadout"]

func defer_awards()->bool:
	return in_panel()

func cleared_here()->bool:
	return not roofs and bool(cleared&(1<<ambient_car))

func lesson()->int:
	if phase!="fight" or not d.is_lesson() or tutorial_done or d.turn>1:return -1
	return mini(2,d.chain)

func mode(v:String):
	if phase=="fight" and v!="fight" and conductor!=null:conductor.aim(-1)
	phase=v
	if v not in ["walk","intro"] and hearing:
		for prop in hearing.slip:prop.hide()
	bag_page=0
	requested=""
	staged.clear()
	hud.grip_forms.clear()
	held_slot=-1
	drag=false
	age=0
	focus=""
	host.capture(v not in ["fight","list","strike","victory","loss","wind","collapse","loadout"])
	hud.hits.clear()
	if v!="fight":cue_t=0.
	if v in ["wind","run","roof","intro","walk","safe","climb","return"]:
		hop=0.
		hop_speed=0.
		jump_queue=0.
		lower=0.
	if is_instance_valid(cat):cat.visible=v=="roof"

func save(place:String):
	var data={"rail_v":3,"hearing":hearing.store(),"car":ambient_car,"battle":step,"deck":d.deck.duplicate(),"sleeve":handbook.sleeve.duplicate(),"place":place,
		"gift":received,"window":panorama_seen,"tutorial":tutorial_done,"reveal":reveal_seen,
		"cleared":cleared,"talk":talked,"meet":meet_seen,"won":won,"opened":doors_open,
		"spoken":spoken.duplicate(),"eye":[pos.x,pos.z,yaw,pitch],"journey":journey,"legacy":old_inventory}
	if place=="fight" and d.result==0:data["turn"]=d.pack_turn()
	host.checkpoint(section,data)

func start_walk(zone:int,roof:=false,at_threshold:=false):
	var prior_car:=ambient_car
	var old_position:Vector3=umi.position
	var old_facing:float=umi.rotation.y
	activate(zone,roof)
	rail_camera.enter(self,at_threshold,roof)
	signage.visible=true
	fx.reset_actor()
	roofs=roof
	at_roof=roof
	section=mini(3,zone+1)
	step=3 if roof else ORDER[zone]
	lens=false
	doors_open=false
	door_travel=0.
	input_delay=.18
	talked=talked or zone>0
	door.position.x=0.
	if zone>0:cabins[zone-1][1].position.x=1.49
	if is_instance_valid(base_robot):base_robot.visible=false
	if is_instance_valid(thrower):thrower.hide()
	if is_instance_valid(gifted):gifted.hide()
	yaw=0.
	pitch=-.115
	pos=V(.067,.028,4.53 if not at_threshold else 5.914)
	if roof:pos=V(.16,.021,3.26)
	umi.visible=true
	umi.position=V(-.487 if not roof else -.796,.024,2.14 if not roof else 1.675)
	if cleared_here():umi.position=V(-.486 if not roof else -.744,.024,-2.19 if zone==0 and hearing.found==7 else -2.64)
	umi.rotation=V(0.,.386 if not roof else .469,0.)
	if umi.has_method("replace_part"):umi.replace_part("idle")
	if umi.has_method("set_gel"):umi.set_gel(Color("ffe5cc"),1.054,.103 if not roof else .317)
	host.perform(umi,"idle",8.,pos+V(0,1.51,0))
	host.perform(cat,"sit",360.,V(.41,1.38,3.314))
	mode("roof" if roof else "walk" if cleared_here() else "intro")
	if not cleared_here():_queue_bot()
	else:
		_gifts()
		_prepare_next()
	if roof:
		spot("pipes",group(roof_room,V(1.03,.626,3.3)),.527,2.63,T.t("ub84be2d8fe"))
		spot("chat",group(umi,V(0,1.28,.01)),.597,2.56,T.t("3.talk"))
	valve.visible=zone==1 and not signaled and cleared_here()
	bass.visible=true
	companion_wait=0.
	companion_target=Vector3.INF
	person_walk=false
	crossing=at_threshold
	if crossing:
		# Rebase the companion by exactly the same translation as the train.
		# The camera may be facing either way; crossing the seam never warps her.
		umi.position=old_position+Vector3.BACK*(zone-prior_car)*PITCH_CAR
		umi.rotation.y=old_facing
		person_walk=true
		companion_target=V(-.53,.024,2.19 if zone>prior_car else -2.62)
		host.perform(umi,"walk",6.0,companion_target+V(0,1.31,0))
	if not at_threshold:
		cam.position=pos+V(0,1.53,0)
		cam.rotation=V(pitch,yaw,0.)
		cam.fov=64.

func _cast_guard(which:int):
	if waiting_stage==which and is_instance_valid(base_robot):return
	waiting_stage=which
	bots(which)
	var center:=group(base_robot,V(0.,1.085,-.861))
	spot("fight",center,1.325,4.821,T.t("3.fight"))
	action_sign=lamp(center,V(.271,.813 if which!=3 else 1.067,.367),"ffb571",2.128,.733)
	action_sign.light_specular=.267

func _queue_bot():
	d.start(step,host.assist())
	_cast_guard(step)
	base_robot.position.z=-1.064 if not roofs else -.683
	base_robot.show()

func _prepare_next():
	# Build the exact rig once, during clearing, behind the closed partition.
	# Preview intent is private: no changes to the player's hand, turn or RNG.
	if ambient_car>=ORDER.size()-1 or cleared&(1<<(ambient_car+1)):return
	var which:int=ORDER[ambient_car+1]
	_cast_guard(which)
	waiting_deck.start(which,host.assist())
	base_robot.position.z=-PITCH_CAR-1.064
	base_robot.hide()

func _slide_open(immediate:bool):
	doors_open=true
	door_travel=1. if immediate else .0
	door.position.x=1.499 if immediate else .0
	if ambient_car>=cabins.size()-1:return
	_see_room(cabins[ambient_car+1][0],true)
	if waiting_stage==ORDER[ambient_car+1] and is_instance_valid(base_robot) and not (cleared&(1<<(ambient_car+1))):
		base_robot.show()
		bots_tick(.0,waiting_deck,.0)

func _cross_seam(next:int):
	# Save the physical view including the hand-held roll and offsets from
	# the current stride, jump and crouch. Only the coordinate origin moves.
	var shift:=Vector3.BACK*((next-ambient_car)*PITCH_CAR)
	var body:=pos+shift
	var view:=cam.transform
	view.origin+=shift
	var look:=Vector2(yaw,pitch)
	var stride:=Vector4(hop,hop_speed,jump_queue,lower)
	var close:=lens
	start_walk(next,false,true)
	if shift.z<0.:_slide_open(true)
	pos=body
	yaw=look.x
	pitch=look.y
	lens=close
	hop=stride.x
	hop_speed=stride.y
	jump_queue=stride.z
	lower=stride.w
	cam.transform=view
	rail_pulse=1.
	progress_snap=2.77
	sfx("rail")
	save(phase)

func _gifts():
	if received&(1<<ambient_car) or roofs:return
	if is_instance_valid(gifted):gifted.queue_free()
	gifted=group(carriage,V(1.497,.031,-3.343))
	_flight_case(gifted,V(0,.329,0),V(.728,.639,1.09),0)
	gifted.rotation.y=-.409
	picks.clear()
	for j in 2:
		var id:String=d.GIFTS[step][j]
		var p:=group(gifted,V((j-.5)*.403,.94,0))
		p.rotation.y=-.389
		EXPRESS.dress(self,p,"Receipt",[Transform3D.IDENTITY],1-j)
		spot("gift"+str(j),p,.214,2.714,T.t("3.choose")+"  "+d.DATA[id][0]+"   "+d.DATA[id][2])
		picks.append(p)
	lamp(gifted,V(0,1.217,.415),"ffcc76",1.573,.73)

func guide_walk(dt:float):
	if not umi.visible:return
	if loggia.guide(self,dt):return
	var toward:=pos-umi.position
	var z:=pos.z
	var available:=cleared_here()
	if not available:
		toward.z=maxf(toward.z,.33)
		if z<1.35:toward=V(.21,0,-1.)
	else:
		var should_lead:=z<1.74 or cleared_here()
		if should_lead and not person_walk and umi.position.z>-.32:
			person_walk=true
			companion_target=V(-.479 if not at_roof else -.713,.024,-3.27)
			host.perform(umi,"walk",4.,companion_target+V(0,1.31,0))
	if person_walk:
		var waypoint:Vector3=companion_target
		if crossing and absf(umi.position.z)>4.52:
			if absf(umi.position.z)>7.7:
				waypoint=V(-.283,.024,signf(umi.position.z)*7.61)
			else:waypoint=V(-.21,.024,signf(umi.position.z)*4.46)
		else:crossing=false
		toward=waypoint-umi.position
		var diff:=angle_difference(umi.rotation.y,atan2(toward.x,toward.z))
		if absf(diff)<.34:
			var dest:=umi.position.move_toward(waypoint,dt*(2.98 if crossing else 1.693))
			if crossing or Vector2(dest.x-pos.x,dest.z-pos.z).length()>.503:umi.position=dest
		if umi.position.distance_to(companion_target)<.078 or (not crossing and absf(umi.position.z-z)<.519 and absf(umi.position.x-pos.x)<.617):
			person_walk=false
			host.perform(umi,"idle",6.,cam.position)
	if toward.length()>.091:umi.rotation.y=rotate_toward(umi.rotation.y,atan2(toward.x,toward.z),dt*4.27)
	if umi.get("gaze")!=null:umi.gaze=cam.position if not person_walk else companion_target+V(0,1.374,0)

func umiri_line(keyname:String,time:=2.76):
	host.perform(umi,"talk",minf(time,2.7),cam.position)
	host.say(T.t("u9f52fb1147"),T.line_key(keyname),time,true)
	companion_wait=time

func vista(automatic:=false):
	if rail_camera.view_left>0.:return
	var first:=not bool(panorama_seen&(1<<ambient_car))
	if not automatic:
		sfx("camera")
		lens=false
	if not first and (automatic or companion_wait>.38):return
	rail_camera.pane(self,first)
	if ambient_car==0:
		reveal_seen=true
		shake=.072
		if host.has_method("line") and host.line("3.ride_one")!="":host.voice("3.ride_one",3.47,[],true)
	elif first and ambient_car<3 and host.has_method("aside"):
		host.aside("3.ride_two" if ambient_car==1 else "3.ride_three",4.01)
		host.perform(umi,"talk",2.12,cam.position)
	panorama_seen|=1<<ambient_car
	companion_wait=4.13
	save(phase)

func interact():
	if input_delay>0:return
	if focus!="":lesson_tip.confirmed()
	if focus=="badges":
		badges.inspect(self)
		return
	if hearing.use(focus):return
	match focus:
		"fight":encounter()
		"window":vista()
		"cake":
			rail_pulse=1.
			sfx("bell")
		"door":
			if not doors_open and cleared_here():
				_slide_open(false)
				sfx("rail")
				save("walk")
		"chat":
			if companion_wait>.7:return
			folio.leaf()
			if not meet_seen and ambient_car==0:
				umiri_line("hello",3.03)
				meet_seen=true
			elif ambient_car and not roofs:
				vista()
			elif cleared_here() and ambient_car<3 and not (received&(1<<ambient_car)):umiri_line("reward")
			elif not cleared_here():umiri_line("assist" if not roofs else "warn")
			else:host.perform(umi,"nod",.692,cam.position)
			talked=true
			save(phase)
		"valve":
			signaled=true
			valve.visible=false
			sfx("snap")
			host.mark("valve")
			host.perform(umi,"nod",.674,cam.position)
			save(phase)
		"crane":
			if cleared_here() and not handbook.collecting and d.deck.size()<15:drop_claw()
		"gift0","gift1":
			if received&(1<<ambient_car) or handbook.collecting or grab_age>=.0:return
			choice=int(focus.right(1))
			trim=-1
			lens=false
			fx.sample("card_draw",-3.3,1.,"card-stock")
			mode("loadout")
		"roof":
			if not cleared_here():return
			view_origin=cam.global_transform
			lens=false
			mode("climb")
			sfx("rail")
		"pipes":
			sfx("bell")
			host.perform(cat,"nod",.7)
			# A chime can attract attention, discovery still requires sight of the performer.
		"down":back()
		"photo":
			if host.journal._album.has_photo("03-4"):
				if preload("res://actors/shutter.gd").take(host):sfx("snap")
			else:
				host.photo("03-4")
				host.perform(pilot,"idle",1.4,cam.position)
				sfx("snap")
		"exit":
			departure=cam.global_transform
			mode("leaving")
			sfx("rail")

func back():
	start_walk(3,false)
	pos=V(.08,.028,-3.348)
	pitch=-.097
	yaw=PI
	skylight.position.x=-.051
	sfx("drop")
	save(phase)

func _found_musician()->bool:
	if not cat.is_visible_in_tree():return false
	var aim:Vector3=cat.face.global_position if cat.has_method("in_shot") else cat.global_position+Vector3.UP*.726
	if not cam.is_position_in_frustum(aim):return false
	var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,aim,1)
	return cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _roam(dt:float):
	companion_wait=maxf(0.,companion_wait-dt)
	if phase=="safe":
		promenading(dt,46.13,53.52,1.883)
		choose_spot(["exit","photo"])
		return
	if is_instance_valid(action_sign):
		action_sign.visible=not cleared_here() or (doors_open and base_robot.visible)
		action_sign.light_energy=.73+.132*cos(clock*2.198)+(.381 if focus=="fight" else 0.)
	if roofs:
		promenading(dt,.502,4.909,1.73)
		choose_spot(["fight","chat","down","pipes"])
		if not seen and pos.z>3.986 and pos.distance_to(cat.global_position)<2.47 and _found_musician():
			host.mark("raana:03")
			seen=true
			if host.has_method("aside"):host.aside("3.raana_quest",2.48)
	else:
		if doors_open and door_travel<1.:
			door_travel=minf(1.,door_travel+dt/.591)
			door.position.x=1.499*smoothstep(.0,1.,door_travel)
		var freely:=cleared_here()
		var limit:float=(-6.19 if doors_open and door.position.x>=1.37 else -4.337) if freely else .439
		promenading(dt,limit,6.163 if ambient_car>0 else 4.789,2.058)
		if pos.z>6. and ambient_car>0 and bool(cleared&(1<<(ambient_car-1))):
			_cross_seam(ambient_car-1)
			return
		if pos.z< -6.0 and doors_open and ambient_car<3:
			_cross_seam(ambient_car+1)
			return
		var options:=["chat","window"]
		if ambient_car==2:
			options.erase("window")
			if pos.x< -2.725 and not (panorama_seen&4):
				if host.has_method("aside") and host.aside("3.ride_three",4.01):panorama_seen|=4
		if ambient_car==0:options.append_array(["cake","badges"])
		if ambient_car==1:
			if freely and not crane_used and d.deck.size()<15 and grab_age<0 and not handbook.collecting:options.append("crane")
			if not signaled:options.append("valve")
		if not cleared_here():options.append("fight")
		else:
			if ambient_car==3:options.append("roof")
			elif not doors_open:options.append("door")
			if not (received&(1<<ambient_car)) and grab_age<.0 and not handbook.collecting:options.append_array(["gift0","gift1"])
		hearing.input(options)
		# The pause at the rail is also a photo stop. Talk remains
		# available on the return to the aisle.
		if loggia.occupied:options.erase("chat")
		choose_spot(options)
		if focus=="window" and companion_wait<=0.:vista(true)
		if not meet_seen and ambient_car==0 and age>.88 and not cleared_here() and cam.is_position_in_frustum(umi.global_position+V(0,1.31,0)) and pos.distance_to(umi.position)<2.73:
			meet_seen=true
			talked=true
			umiri_line("hello",3.24)
	if is_instance_valid(base_robot) and base_robot.visible:
		if not cleared_here():bots_tick(dt,d,.0)
		elif doors_open:bots_tick(dt,waiting_deck,.0)
	guide_walk(dt)
	hearing.roam(dt)
	progress_snap-=dt
	if progress_snap<0. and Input.get_vector("left","right","forward","back").length()>.3:
		progress_snap=2.77
		save(phase)

func encounter(restoring:=false):
	if host.has_method("cancel_voice"):host.cancel_voice("")
	var keep:Dictionary=stored_turn if restoring else {}
	stored_turn={}
	view_origin=cam.global_transform
	view_angle=cam.fov
	wait_cam=0.
	lens=false
	d.start(step,host.assist(),121,old_inventory.get("inserts",{}))
	var restart:=not keep.is_empty() and d.resume_turn(keep)
	if is_instance_valid(thrower):thrower.queue_free()
	thrower=actor(carriage,"nyamu",V(-.799,.028,1.29),PI-.526)
	fx.arm_actor(thrower)
	if thrower.has_method("set_gel"):thrower.set_gel(Color("ffe2de"),1.04,.117)
	umi.visible=true
	umi.position=V(.764,.025,1.186)
	umi.rotation.y=PI+.636
	if umi.has_method("set_gel"):umi.set_gel(Color("fff1de"),1.051,.095)
	host.perform(umi,"guard",8.5,V(.113,.86,-.617))
	host.perform(thrower,"guard",8.221,V(.01,.91,-1.))
	valve.visible=false
	carriage.get_node("Ladder").visible=false
	signage.visible=ambient_car!=1
	if not is_instance_valid(base_robot) or not base_robot.visible or phase in ["loss","fight","list"]:
		bots(step)
	if is_instance_valid(action_sign):action_sign.visible=false
	conductor.start(self)
	fx.armed()
	won_at_hit=false
	tag_t=0.
	cooldown=0.
	input_delay=.27
	arm_flash=0.
	attacking=false
	if not restart:
		fx.sample("card_shuffle",-4.8,1.,"card-stock")
	mode("wind")
	save("fight")

func play_slot(i:int,aimed:=-1,source:=Vector2.INF):
	if phase=="list":
		var bag:=d.inventory()
		i+=bag_page*10
		if i<0 or i>=bag.size():return
		var item=bag[i]
		if d.found_spare or item[0] in Deck.Route.DIRTY or (item[1]=="hand" and d.sealed==item[2]):
			sfx("lock")
			return
		if item[1]=="stack":
			requested=item[0]
			bag_page=0
			fx.sample("card_draw",-3.3,1.,"card-stock")
		elif item[1]=="hand" and requested!="" and d.exchange(requested,item[2]):
			hint(d.DATA[requested][0],.9)
			sfx("pickup")
			mode("fight")
			save("fight")
		else:sfx("lock")
		return
	if phase!="fight" or not staged.is_empty() or d.result!=0 or i<0 or i>=d.hand.size():return
	var count:int=d.hand.size()
	var thing:String=d.hand[i]
	var idx:int=aimed if aimed>=0 and d.aims(thing) else d.target
	if idx<0 or idx>=d.enemies.size() or d.enemies[idx].hp<=0:return
	var prev:int=d.enemies[idx].hp
	var launch_point:Vector2=hud.source_slot(i,count) if source==Vector2.INF else source
	if cooldown>0. and d.sealed!=i and d.ap>=d.cost(thing):
		if requested=="pass" or fx.downbeat or fx.age<fx.cut_time:return
		staged={"slot":i,"card":thing,"turn":d.turn,"played":d.history.size(),"aimed":idx,"source":launch_point}
		Review.mark("rail.buffer",[thing,i,idx,cooldown])
		return
	var raw_force:int=d.power(thing,idx)
	var had_shield:bool=d.dome>0
	var past_crack:bool=d.cracked
	var guard:int=d.armor
	var prior:Array=d.enemies.map(func(m):return m.hp)
	if d.sealed==i:
		sfx("lock")
		hint(T.option("3.seal_help",T.t("3.hold")),.87)
		return
	var before:int=d.hp
	var old_target:int=d.target
	if d.aims(thing):d.aim(idx)
	if not d.play(i):
		d.aim(old_target)
		sfx("lock")
		hint(T.t("empty"),.81)
		return
	if before>d.hp:hit_flash=.299
	hud.release_fan(i)
	fx.sample("card_play",.4,1.,"card-stock")
	Review.mark("rail.commit",[thing,i,idx if d.aims(thing) else -1,d.chain,d.ap,count,launch_point])
	if d.result==1:_record_win()
	var dmg:int=prev-d.enemies[idx].hp
	var ally:Node3D=umi if d.last_chain>=0 and thing!="powder" else thrower
	fx.cast(thing,ally,idx,launch_point,d.result==1,d.bot==3 and d.cracked and not past_crack and d.result>=0)
	var second:=0
	fx.projected={idx:prev} if d.aims(thing) else {}
	for j in d.enemies.size():
		if j!=idx and prior[j]>d.enemies[j].hp:
			second+=prior[j]-d.enemies[j].hp
			fx.projected[j]=prior[j]
	show_item(d.visual(thing),ally,idx,dmg,maxi(0,d.armor-guard),second)
	flung.back()["force"]=raw_force
	arm_flash=.487 if guard<d.armor else arm_flash
	cue_t=.0
	if d.last_chain>=0 and ally==umi:conductor.awake=.742
	if d.cracked and not past_crack:coach("3.umiri_boss_p2",2.68)
	elif had_shield and d.dome==0:coach("3.umiri_break",2.71)
	elif d.chain>=3 and step==2:coach("3.umiri_combo",2.57)
	if d.result!=1:save("fight")

func _record_win():
	# Atomic with the final card. Loading during the visual tail may not
	# replay the same boss break, redeal the hand or issue rewards twice.
	if won_at_hit:return
	won_at_hit=true
	cleared|=1<<ambient_car
	tutorial_done=true
	if step==3:
		if d.hp==10:host.mark("ACH_SKILL_03")
		section=4
	save("exit" if step==3 else "walk")

func win():
	if phase in ["victory","collapse"]:return
	if host.has_method("cancel_voice"):host.cancel_voice("")
	_record_win()
	if step==3:
		sfx("electric")
		crash_point=cam.global_transform
		clock_left=30.
		crash_sound=false
		mode("collapse")
		shake=.256
	else:
		mode("victory")
		coach("3.umiri_win",2.21)
		fx.sample("timpani",.5,1.,"brass-drum")
		fx.sample("card_fan",-2.5,1.08,"card-stock")
		host.perform(thrower,"relief",.74)

func clear_aisle():
	start_walk(ambient_car)
	pos=V(.0,.028,.411)
	cam.position=pos+V(0,1.53,0)
	pitch=-.156
	yaw=.0
	person_walk=false
	umi.position=V(-.487 if not at_roof else -.759,.024,-2.717)
	rail_pulse=1.
	save("walk")

func command(id:String):
	if id=="":return
	if id=="pack":
		handbook.enter(self)
		return
	if id.begins_with("p") and id.substr(1).is_valid_int():play_slot(int(id.substr(1)))
	elif id=="back" and phase=="list":mode("fight")
	elif phase=="list" and id in ["previous","more"]:
		bag_page=clampi(bag_page+(1 if id=="more" else -1),0,int((d.inventory().size()-1)/10.))
		fx.sample("card_draw",-3.3,1.,"card-stock")
	elif phase=="fight":
		if id=="pass":
			if cooldown>0.:
				requested="pass"
				return
			if lesson() in [0,1]:
				sfx("lock")
				arm_flash=.613
				return
			tutorial_done=true
			mode("strike")
			sfx("electric")
			attacking=false
			twinned=d.double_attack
			hit_at=.404
			drop_at=.0
			boss_hit=false
			return
		if lesson()>=0 or cooldown>0:return
		if id=="list":mode("list")
		elif id.begins_with("enemy"):
			d.aim(int(id.substr(5)))
			sfx("click")
			save("fight")
		elif id=="heal":
			if d.steady():
				sfx("chime")
				arm_flash=.441
				save("fight")
			else:sfx("lock")

func cancel_drag():
	if held_slot>=0:
		hud.release_fan()
		fx.sample("card_hover",-6.2,1.,"card-stock")
		Review.mark("rail.cancel",[held_slot,d.chain,d.ap])
	held_slot=-1
	drag=false
	conductor.aim(-1)

func resolve_drag(at:Vector2):
	var i:=held_slot
	if i<0 or phase!="fight" or i>=d.hand.size():
		cancel_drag()
		return
	var who:=-1
	if drag or pointer0.distance_to(at)>9.:
		if at.y>554. or at.y<0. or at.x<0. or at.x>1600.:
			cancel_drag()
			return
		if d.aims(d.hand[i]):
			who=hud.target_at(at)
			if who<0:
				cancel_drag()
				return
	Review.mark("rail.release",[d.hand[i],i,who,at])
	var previous:int=d.history.size()
	play_slot(i,who)
	if previous==d.history.size() and staged.is_empty():
		cancel_drag()
		return
	if not staged.is_empty():hud.release_fan()
	held_slot=-1
	drag=false
	conductor.aim(-1)

func _flush_play():
	if staged.is_empty() or cooldown>0.:return
	var command_data:=staged
	staged={}
	var i:int=command_data.slot
	var idx:int=command_data.aimed
	if d.result!=0 or d.turn!=command_data.turn or d.history.size()!=command_data.played:return
	if i<0 or i>=d.hand.size() or d.hand[i]!=command_data.card or i==d.sealed:return
	if idx<0 or idx>=d.enemies.size() or d.enemies[idx].hp<=0:return
	play_slot(i,idx,command_data.source)

func case_action(id:String):
	if id.begins_with("gift"):
		var j:=int(id.substr(4))
		if j<0 or j>=d.GIFTS[step].size():return
		choice=j
		fx.sample("card_draw",-3.3,1.,"card-stock")
	elif id.begins_with("trim"):
		var i:=int(id.substr(4))
		if i<0 or i>=d.deck.size():return
		trim=i if trim!=i else -1
		sfx("click")
	elif id=="remove":
		if trim<0 or d.deck.size()<=8:return
		handbook.detach(d,trim)
		trim=-1
		fx.sample("card_draw",.0,1.,"card-stock")
		save("walk")
	elif id=="add":
		if trim<0 and d.deck.size()>=15:
			sfx("lock")
			return
		var equipment:String=d.GIFTS[step][choice]
		if trim>=0 and d.deck[trim]==equipment:
			sfx("lock")
			return
		if trim>=0:handbook.detach(d,trim)
		d.deck.append(equipment)
		handbook.receive(self,equipment,Vector2(211.5+choice*294.,246.5))
		received|=1<<ambient_car
		gifted.visible=false
		mode("walk")
		save(phase)
	elif id=="leave":
		mode("walk")
		fx.sample("card_draw",-3.3,1.,"card-stock")
		save(phase)

func case_input(e:InputEvent):
	if e is InputEventMouse:hud.pointer=e.position
	if e.is_action_pressed("lens"):case_action("leave")
	elif e.is_action_pressed("jump"):case_action("add")
	elif e.is_action_pressed("action"):
		var point:Vector2=e.position if e is InputEventMouse else get_viewport().get_mouse_position()
		var item:String=hud.at(point)
		hud._press(point,item)
		case_action(item)
	elif e.is_action_pressed("left") or e.is_action_pressed("right"):
		case_action("gift"+str(posmod(choice+(1 if e.is_action_pressed("right") else -1),d.GIFTS[step].size())))
	elif e.is_action_pressed("forward") or e.is_action_pressed("back"):
		trim=posmod(trim+1+(1 if e.is_action_pressed("back") else -1),d.deck.size()+1)-1
		fx.sample("card_draw",-3.3,1.,"card-stock")
	elif e is InputEventKey and e.pressed and not e.echo:
		var number:=int(e.physical_keycode if e.physical_keycode else e.keycode)
		if number>=KEY_1 and number<=KEY_9 and hud.can_use_number(number-KEY_0):case_action("gift"+str(number-KEY_1))

func _unhandled_input(e:InputEvent):
	if gone or not host:return
	if handbook.command(self,e):return
	if e is InputEventMouseMotion and e.relative.length_squared()>.0001:
		if rail_camera.view_left>0.:
			pitch=cam.rotation.x
			yaw=cam.rotation.y
			wait_cam=.0
		rail_camera.cancel()
		if host.get("signs") and host.signs.get("gal"):host.signs.gal.glance()
	if hearing.active:
		hearing.command(e)
		return
	if phase=="loadout":
		case_input(e)
		return
	# Consume the beat before the ordinary pass/hand shortcuts. A held
	# space from the previous turn must never strike or pass twice.
	if phase=="fight" and fx.downbeat:
		if e.is_action_pressed("jump",false):fx.strike_beat()
		return
	if phase=="fight" and (d.result!=0 or fx.age<fx.cut_time):return
	if e.is_action_pressed("retry"):
		if phase=="run":retry()
		elif phase in ["fight","list","loss"]:encounter()
		elif phase=="roof":back()
		return
	if phase in ["fight","list"]:
		if e is InputEventMouse:
			hud.pointer=e.position
			# Pointer events can arrive after the physics redraw has flushed.
			# Submit this transform in the same render pass, even at 144Hz.
			hud.queue_redraw()
		if not staged.is_empty():
			if e.is_action_pressed("lens"):
				Review.mark("rail.cancel_buffer",staged.card)
				staged.clear()
			return
		if e is InputEventMouseMotion:
			if held_slot>=0 and hud.local_pt(e.position).distance_to(pointer0)>9:
				drag=true
				cue_t=0.
			if held_slot>=0:return
			var id=hud.at(e.position)
			if id!=clicked and id!="":
				if id.begins_with("p") and id.substr(1).is_valid_int():fx.sample("card_hover",-7.6,1.,"card-stock")
				elif id in ["list","pass","heal","back","more","previous"]:sfx("hover")
			clicked=id
		var pointer:Vector2=e.position if e is InputEventMouse else get_viewport().get_mouse_position()
		var item:String=hud.at(pointer)
		var card_index:=int(item.substr(1)) if item.begins_with("p") and item.substr(1).is_valid_int() else -1
		if e.is_action_pressed("action"):
			hud._press(pointer,item)
			if phase=="fight" and card_index>=0 and card_index<d.hand.size() and e is InputEventMouseButton:
				hud.pin_fan()
				fx.sample("card_draw",-3.3,1.,"card-stock")
				held_slot=card_index
				Review.mark("rail.press",[d.hand[card_index],card_index,hud.local_pt(pointer)])
				pointer0=hud.local_pt(pointer)
				drag=false
			else:command(item)
		elif e.is_action_released("action") and held_slot>=0:resolve_drag(hud.local_pt(pointer))
		elif e.is_action_pressed("lens"):
			if held_slot>=0:
				cancel_drag()
			elif phase=="fight" and card_index>=0:
				if lesson()>=0 or cooldown>0:return
				if d.hold(card_index):
					hud.release_fan(card_index)
					save("fight")
					hint(T.t("3.hold")+"   "+str(d.DATA[d.kept][0]),.86)
					fx.sample("card_draw",-3.3,1.,"card-stock")
				else:sfx("lock")
			else:command("list" if phase=="fight" else "back")
		elif held_slot>=0:return
		elif e.is_action_pressed("jump"):command("pass")
		elif e.is_action_pressed("photo"):command("list")
		elif e.is_action_pressed("alt_action"):command("heal")
		elif e is InputEventKey and e.pressed and not e.echo:
			var number:=int(e.physical_keycode if e.physical_keycode else e.keycode)
			if number>=KEY_0 and number<=KEY_9 and hud.can_use_number(number-KEY_0):
				play_slot(0 if lesson()==1 and number in [KEY_1,KEY_2] else posmod(number-KEY_1,10))
		return
	if phase=="run":
		if e.is_action_pressed("jump",false):
			if run_index==3 and hatch.within(self):grab();return
			if run_index==1 and rx>10.8 and rx<=17.7 and not Input.is_action_pressed("crouch"):
				high_hook=not high_hook
				sfx("click")
			elif run_index==1 and Input.is_action_pressed("crouch") and rx>8.94 and rx<11.55:
				# Bank this single press only for the covered length of the slide.
				jump_buf=(11.55-rx)/maxf(.01,velx)+.08
			else:jump_buf=.207
		if e.is_action_pressed("action",false) or e.is_action_pressed("extra",false):grab()
		return

	if phase not in ["intro","walk","roof","safe"]:return
	if e is InputEventMouseButton and e.is_action_pressed("action") and hud.at(e.position)=="pack":
		handbook.enter(self)
		return
	look_input(e)
	if e.is_action_pressed("jump"):jump_queue=.174
	if e.is_action_pressed("lens"):
		lens=not lens
		sfx("focus" if lens else "unfocus")
	if e.is_action_pressed("photo") or (e.is_action_pressed("action") and focus.is_empty()):
		if input_delay>.0:return
		if phase=="safe" and focus=="photo":interact()
		elif preload("res://actors/shutter.gd").take(host):
			sfx("snap")
			shake=.092
	elif e.is_action_pressed("action") or e.is_action_pressed("extra"):
		interact()

func _battle(dt:float):
	fx.act.wide()
	d.easy=host.assist()
	fx.step(dt)
	prop_tick(dt)
	if phase=="fight" and d.result!=0 and fx.age>fx.cut_time+fx.lead+.706:
		if d.result==1:win()
		else:
			mode("loss")
			sfx("fail")
		return
	if phase=="fight":_flush_play()
	if phase=="fight" and requested=="pass" and cooldown<=0. and d.result==0:
		command("pass")
	var attack:=clampf((age-(.518 if twinned and age>=.518 else 0.))/.523,0,1) if phase=="strike" else 0.0
	var k:=smoothstep(0,.84,age) if phase=="wind" else 1.0
	if phase=="wind":
		base_robot.position.z=lerpf(-1.064,.0,k)
	bots_tick(dt,d,attack)
	fx.compose(dt)
	deck_light.light_energy=.65+4*sin(PI*attack)

	if phase=="wind" and age>.846:
		mode("fight")
		if d.is_lesson() and d.turn==1:coach("3.umiri_turn1",2.877)
		elif d.pending()>=4 and d.turn==1:coach("3.umiri_shield",2.474)
		fx.sample("card_fan",-4.,1.,"card-stock")
	if phase=="victory" and age>.728:clear_aisle()
	if phase=="loss" and age>1.275:encounter()
	if phase!="strike":return
	if age>=hit_at and (not attacking or not d.reel.is_empty()):
		var count:int=d.moves.size() if attacking else 0
		if not attacking:
			attacking=true
			d.finish(true)
		else:d.second_shot()
		if d.moves.size()>count:_impact([d.moves.back()])
		var volley:bool=not d.moves.is_empty() and not d.reel.is_empty() and d.reel[0][0]==d.moves.back().idx
		hit_at=age+(.224 if volley else .574)
		drop_at=age+.416
	if attacking and d.reel.is_empty() and age>=drop_at:
		if d.result==1:win()
		elif d.result==-1:
			mode("loss")
			sfx("fail")
		else:
			var shuffle:bool=d.stack.size()<4-int(d.kept!="")
			d.deal()
			mode("fight")
			fx.sample("card_shuffle" if shuffle else "card_fan",-4.,1.,"card-stock")
			save("fight")

func _impact(events:Array):
	for m in events:
		if m.damage>0 or m.blocked>0 or m.out>0:
			burst(m.idx,m.damage==0)
			conductor.landing(m.idx,m.damage==0,m.out)
			if m.blocked:arm_flash=.476
			var injured:Node3D=thrower if d.turn%2 else umi
			fx.act.react(m.damage==0,injured,m.blocked)
			host.perform(injured,"stagger" if m.damage>0 else "block",.416)
			sfx("guard" if m.damage==0 else "hit")
			if m.damage>0:hit_flash=.31

func coach(id:String,time:=2.42):
	if spoken.has(id) or not host.has_method("voice"):return
	if id=="3.umiri_win" and step>0:return
	spoken[id]=true
	host.voice(id,time,[],true)
	speak_to=.814
	host.perform(umi,"talk",.666,thrower.global_position+Vector3.UP*1.378)

func breaking_glass(dt:float):
	prop_tick(dt)
	bots_tick(dt,d,.0)
	var t:=smoothstep(.0,.435,age)
	# Release the two-shot as the last wing shuts. The window view which
	# follows takes place at the rear of the same observation cabin.
	cam.global_transform=crash_point
	cam.translate_object_local(Vector3(.0,.042*t,.206*t))
	deck_light.light_energy=.76+2.313*sin(PI*t)
	if age>=.435:escape(true)

func escape(in_progress:=false,replay:=false):
	section=4
	save("exit")
	if base_robot:base_robot.visible=false
	city.visible=false
	carriage.visible=false
	if is_instance_valid(hideaway):hideaway.collision_layer=0
	chase.visible=true
	landing.visible=false
	if not is_instance_valid(thrower):
		thrower=actor(chase,"nyamu",V(.65,1.34,0),PI*.5)
		fx.arm_actor(thrower)
	elif thrower.get_parent()!=chase:thrower.reparent(chase,false)
	thrower.visible=true
	thrower.velocity=.0
	umi.velocity=.0
	thrower.rotation=V(0.,PI*.5,.0)
	thrower.replace_part("idle")
	if thrower.has_method("set_gel"):thrower.set_gel(Color("ffd9eb"),.79,.38)
	if pilot.has_method("set_gel"):pilot.set_gel(Color("ffd9eb"),.79,.38)
	if umi.get_parent()!=chase:umi.reparent(chase,false)
	umi.replace_part("idle")
	umi.rotation=V(.0,PI*.5,.0)
	umi.position=V(1.26,1.34,-.31)
	umi.visible=true
	lens=false
	rx=.65
	ry=1.34
	vy=.0
	velx=.0
	run_index=0
	wall=false
	hook=false
	rope.visible=false
	jump_buf=.0
	high_hook=false
	linked=false
	boost=.0
	onset=.0
	struck=false
	landing_fx=false
	if not in_progress:clock_left=30.
	recent=.0
	tumble=.0
	mode("run")
	hatch.assemble(self)
	route.begin(self,replay)

func retry():
	if phase!="run":return
	mode("fall")
	sfx("fail")
	shake=.14
	host.perform(thrower,"shock",.68)

func grab():
	if run_index==0:
		if not route.ready:
			if route.END-route.time<.221:jump_buf=route.END-route.time+.124
			return
		route.launch(self)
		jump_buf=.0
		run_index=1
		age=0.
		rx=.65
		vy=4.77
		velx=5.88
		sfx("rail")
		if thrower.has_method("replace_part"):thrower.replace_part("run")
		host.perform(thrower,"jump",.72)
	elif run_index==1 and rx>=(12.14 if host.assist() else 13.8) and rx<=19.58:
		hook=true
		rope.visible=true
		run_index=2
		swinging_from=Vector2(rx,ry)
		high_hook=high_hook and rx<17.7
		vy=3.4
		velx=6.85
		host.perform(thrower,"jump",2.9)
		sfx("snap")
	elif run_index==2 and hook and high_hook and not linked and rx>=(17.1 if host.assist() else 17.93) and rx<=21.72:
		linked=true
		swinging_from=Vector2(rx,ry)
		velx=8.16
		sfx("chime")
		shake=.091
	elif run_index==3 and hatch.within(self):
		hatch.enter(self)
	else:sfx("lock")

func _takeoff(speed:float):
	vy=speed
	jump_buf=0.
	onset=0.
	host.perform(thrower,"jump",.68)
	sfx("dash")

func _runner(dt:float):
	if phase=="fall":
		thrower.position.y-=dt*7
		if age>.675:escape(false,true)
		return
	var easy:bool=host.assist()
	var speed:=.82 if easy else 1.0
	var step_dt:=dt*speed
	var low:=Input.is_action_pressed("crouch")
	if run_index>0:clock_left-=step_dt
	if clock_left<0:
		retry()
		return
	if phase=="crash":
		hatch.descend(self)
		return
	elif run_index==0:
		route.step(self,dt)
		if jump_buf>.0:
			if route.ready:grab()
			else:jump_buf=maxf(.0,jump_buf-dt)
		return
	elif wall:
		recent+=step_dt
		if jump_buf>0:
			jump_buf=0
			wall=false
			run_index=3
			host.perform(thrower,"run",3.6)
			vy=10.12
			velx=2.56
			ry=maxf(.72,ry)
			host.perform(thrower,"climb",.524)
			sfx("dash")
		elif recent>(1.7 if easy else .97):
			retry()
			return
	else:
		jump_buf=maxf(0,jump_buf-step_dt)
		var prev_y:=ry
		rx+=step_dt*velx
		var overhead:bool=rx>(9.68 if easy else 8.94) and rx<11.55
		if jump_buf>0. and not hook and vy<=.0:
			if run_index==1 and rx>=4.14 and rx<17. and ry<=.001 and not overhead:
				_takeoff(5.88)
			elif run_index==3 and rx>=26.9 and ry<=2.378:
				_takeoff(7.35)
		if hook:
			var release:=30.27 if linked else (21.72 if high_hook else 23.79)
			var to_height:=4.39 if high_hook else .91
			var f:=clampf((rx-swinging_from.x)/(release-swinging_from.x),0,1)
			ry=lerpf(swinging_from.y,to_height,f)+sin(f*PI)*(.578 if linked else 1.24)


			if rx>release:
				hook=false
				rope.visible=false
				vy=1.33
				if linked:
					run_index=3
					host.perform(thrower,"run",3.2)
				elif high_hook:
					retry()
					return
				sfx("click")
		else:
			vy-=step_dt*21.4
			ry+=step_dt*vy
		if rx>4.14 and rx<17 and ry<0:
			if prev_y>0. and vy< -1.32:_touchdown()
			ry=0
			vy=0
		if overhead and (not low or ry>.035):
			retry()
			return
		# The upper cable clears this wall. Only catch a low jump here.
		if run_index==2 and not linked and rx>25.61:
			rx=25.61
			ry=maxf(.625,ry)
			wall=true
			host.perform(thrower,"rail",1.7)
			recent=0
			sfx("guard")
		if run_index==3:
			if rx<26.4:velx=2.56
			else:velx=6.19+Input.get_axis("left","right")*1.92
			if rx>=32.0 and rx<32.29 and ry<(2.577 if easy else 2.907):
				retry()
				return
			if rx>26.0 and ry<2.26 and vy<0:
				if prev_y>2.26 and vy< -1.32:_touchdown()
				ry=2.26
				vy=0
			# Give the player the whole lit threshold, including a short
			# catch while hanging on the lip. There is no invisible finish.
			if rx>=hatch.X-.746:
				rx=hatch.X-.746
				velx=.0
				tumble+=step_dt
				if tumble>2.211 and not easy:retry();return
				if tumble<=step_dt*1.1:host.perform(thrower,"rail",2.47)
		if ry< -1.6:
			retry()
			return
	# Umiri clears the first interval, then travels along the other rail
	# to the service hatch. Keep her gait synced to roof contact.
	if umi.visible:
		var p:=minf(age*7.114+1.387,40.481)
		umi.velocity=7.114
		var fall:=smoothstep(2.021,4.78,p)
		var pass_span:=smoothstep(16.61,26.226,p)
		var rise:=1.34*(1.-fall)+.63*sin(PI*fall)+2.26*pass_span+1.941*sin(PI*pass_span)
		rise+=.982*sin(PI*smoothstep(30.18,33.85,p))
		umi.position=V(p,rise,-.579)
		if p>7.959 and not struck:
			struck=true
			host.perform(umi,"slide",.837)
		if p>16.179 and not landing_fx:
			landing_fx=true
			host.perform(umi,"jump",1.349)
		if p>38.476:
			umi.position.y-=3.713*smoothstep(38.476,40.476,p)
			if p>40.462:umi.visible=false
	thrower.velocity=absf(velx) if not wall and not hook else .0
	thrower.position=V(rx,ry,.03)
	route.chase(self)
	hatch.approach(self)
	if low and run_index==1 and onset<=0. and ry<=.001 and vy<=.0:
		host.perform(thrower,"slide",.83)
		onset=.62
	onset=maxf(0,onset-dt)
	thrower.rotation.x=lerpf(thrower.rotation.x,.26 if hook else 0,1-exp(-dt*10))
	rail_camera.roof(self,dt)
	pass_city(age,rx,ry)

func _touchdown():
	if is_instance_valid(thrower):host.perform(thrower,"run",.18)
	fx.sample("drop",-1.75,.934,"iron-running-board")
	shake=.079 if not reduced else .0
	Review.mark("rail.roof.land",[rx,ry,vy])

func safe():
	lens=false
	section=4
	roofs=false
	if is_instance_valid(hideaway):hideaway.collision_layer=0
	if thrower:thrower.visible=false
	carriage.visible=false
	city.visible=false
	hatch.settle(self)
	save("safe")
	mode("safe")
	host.say(T.t("ufd799e535f"),T.line_key("after"),2.6)

func _physics_process(dt:float):
	if not host or gone:return
	if handbook.opened:
		hud.queue_redraw()
		return
	handbook.advance(self,dt)
	if hearing.active:
		hearing.tick(dt)
		hud.queue_redraw()
		return
	if in_panel() and fx.counting(dt):
		hud.queue_redraw()
		return
	cooldown=maxf(0.,cooldown-dt)
	if in_panel() and fx.freeze>.0:
		dt=fx.motion(dt)
		if dt<=.000001:
			hud.queue_redraw()
			return
	clock+=dt
	journey+=dt
	tag_t=maxf(0.,tag_t-dt)
	age+=dt
	cue_t=maxf(0.,cue_t-dt)
	input_delay=maxf(0.,input_delay-dt)
	arm_flash=maxf(0.,arm_flash-dt)
	speak_to=maxf(.0,speak_to-dt)
	hit_flash=maxf(.0,hit_flash-dt)
	shake=maxf(0.,shake-dt)
	if city.visible:
		sky_tick(dt,not lens)
		var old:=won
		film_motion(dt)
		if won!="" and old=="":
			d.deck.append(won)
			var point:Vector2=hud.local_pt(cam.unproject_position(prizes[grab_idx].global_position))
			prizes[grab_idx].hide()
			handbook.receive(self,won,point.clamp(Vector2(154.,196.),Vector2(1446.,662.)))
			save("fight" if phase in ["fight","strike","list","wind"] else "walk" if phase=="loadout" else phase)
	match phase:
		"intro","walk","roof","safe":
			_roam(dt)
			rail_camera.promenade(self,dt)
			if is_instance_valid(host) and host.get("signs") and host.signs.get("gal"):host.signs.gal.focus(self)
		"climb":
			var ascent:=smoothstep(0.,.846,age)
			cam.global_transform=view_origin.interpolate_with(Transform3D(Basis.from_euler(V(1.316,0.,0.)),V(0,3.242,-4.118)),ascent)
			skylight.position.x=-.051-1.294*smoothstep(.269,.627,age)
			if age>.849:
				start_walk(3,true)
				host.perform(cat,"sit",360.,cam.position)
				save("roof")
		"leaving":
			stage_door.position.x=-1.896*smoothstep(0,.43,age)
			cam.global_transform=departure.interpolate_with(Transform3D(Basis.IDENTITY,V(.137,1.57,44.063)),smoothstep(.072,.946,age))
			if age>.947:
				gone=true
				host.advance()
		"fight","wind","strike","victory","loss","list":_battle(dt)
		"collapse":breaking_glass(dt)
		"run","fall","crash":_runner(dt)
	lesson_tip.pulse(self,dt)
	hud.queue_redraw()

func draw_overlay(u):
	if handbook.opened:
		handbook.draw(self,u)
		return
	if hearing.active:
		hearing.draw(u)
		return
	if phase in ["fight","strike","victory","wind","loss"]:u.battle()
	elif phase=="list":u.cards()
	elif phase=="loadout":u.cargo()
	elif phase=="run" and route.ready:
		u.plate(Rect2(732,49,136,57),u.GLASS)
		u.txt("%04.1f"%maxf(0,clock_left),732,89,136,34,u.HOT if clock_left<9 else u.GOLD)
		u.footline(lesson_tip.dash,lesson_tip.dash_alpha,678.)

	elif phase in ["intro","walk","safe","roof"]:
		if phase in ["intro","walk"]:hearing.glimmer(u)
		if not lens:
			handbook.tab(self,u)
			handbook.fly(self,u)
		if rail_camera.view_left>0.:return
		if host.get("signs") and host.signs.get("gal") and host.signs.gal.active and (host.signs.gal.depth>.38 or focus=="window"):return
		u.cursor()
	elif phase=="climb":u.fade(smoothstep(.631,.819,age))

func _process(_dt:float):
	if not gone:
		folio.step(self,_dt)
		if folio.shown and is_instance_valid(folio.edition):
			var talking:bool=host.get("signs") and host.signs.get("gal") and host.signs.gal.active and not hearing.active
			folio.edition.visible=not loggia.resting and (not talking or host.signs.gal.weight*host.signs.gal.depth<.14)
	if not gone and hearing.active:hearing.present(_dt)
	if not gone:
		fx.final_pose()
		badges.step(self,_dt)
	if not gone and is_instance_valid(trapeze):trapeze.visible=phase=="run" and hook
	# Resolve the live cable grip after both changes of direction.
	if gone or phase!="run" or not hook or not is_instance_valid(thrower) or not thrower.has_method("socket"):return
	var rig:Skeleton3D=thrower.sk
	if not rig:return
	var idx:=2 if linked else (1 if high_hook else 0)
	var anchor:Vector3=cable_nodes[idx].global_position
	var A:=rig.find_bone("Arm.R")
	var B:=rig.find_bone("Forearm.R")
	var C:=rig.find_bone("Hand.R")
	if A<0 or B<0 or C<0:return
	var arm:=rig.get_bone_global_pose(A)
	var fore:=rig.get_bone_global_pose(B)
	var hand:=rig.get_bone_global_pose(C)
	var length1:=arm.origin.distance_to(fore.origin)
	var length2:=fore.origin.distance_to(hand.origin)
	var direction:=arm.origin.direction_to(rig.to_local(anchor))
	var inward:=(Vector3(0.,0.,-1.)-direction*direction.dot(Vector3(0.,0.,-1.))).normalized()
	if inward.length()<.01:inward=Vector3.LEFT
	var distance:=(length1+length2)*.952
	var along:=(length1*length1+distance*distance-length2*length2)/maxf(.01,2.*distance)
	var elbow:=arm.origin+direction*along+inward*sqrt(maxf(0.,length1*length1-along*along))
	var end:=arm.origin+direction*distance
	arm.basis=Basis(Quaternion(arm.origin.direction_to(fore.origin),arm.origin.direction_to(elbow)))*arm.basis
	rig.set_bone_global_pose(A,arm)
	fore=rig.get_bone_global_pose(B)
	hand=rig.get_bone_global_pose(C)
	fore.basis=Basis(Quaternion(fore.origin.direction_to(hand.origin),fore.origin.direction_to(end)))*fore.basis
	rig.set_bone_global_pose(B,fore)
	var up:Vector3=rig.global_basis*direction
	var tangent:Vector3=rig.global_basis.x.slide(up).normalized()
	if tangent.length_squared()<.01:tangent=rig.global_basis.z.slide(up).normalized()
	fx.shutter.hand(false,"bar")
	var hand_frame:Transform3D=fx.shutter.palm(false,tangent,up)
	var grip:Vector3=fx.shutter.world_contact[0]
	var normal:=hand_frame.basis.x.normalized()
	var pull:=grip.direction_to(anchor).slide(normal).normalized()
	trapeze.global_transform=Transform3D(Basis(normal,pull,normal.cross(pull)),grip)
	var top:=trapeze.to_global(V(.0,.187,.0))
	rope.global_position=(top+anchor)*.5
	rope.global_basis=Basis(Quaternion(Vector3.UP,top.direction_to(anchor))).scaled(V(1.,top.distance_to(anchor),1.))
