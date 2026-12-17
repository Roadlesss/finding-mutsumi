extends "res://episodes/wheat/print.gd"
var handprints:={}
var soles:={}
var visiting=preload("daybreak.gd").new()
var echoes=preload("aftertide.gd").new()
var scene_step:=0
var stray=preload("harbour_cat.gd").new()
var step_t:=0.
var shutter=preload('last_shot.gd').new()
var press_t:=0.
var wait_cap_release:=false
var resting:=false
var framing:=false
var sea_focus:=Vector3.ZERO
var assembled:=false
var snap_started:=false
var player_ran:=false
var exposed_angle:=38.42
var port_cut:=false
var print_cut:=false
var takeaway:Node3D
var mark_n:=Vector3.ZERO
var mark_m:=Vector3.ZERO

func _in_world(n:Node3D)->bool:
	return is_instance_valid(n) and n.is_inside_tree() and not (n is Marker3D) and ("figure" in n and n.figure!=null or n.get_child_count()>0)
func _shoot(eye:Vector3,target:Vector3,angle:float,dt:float,speed:=5.1,roll_angle:=.0):
	var f:=1.-exp(-dt*speed)
	cam.position=cam.position.lerp(eye,f)
	sea_focus=sea_focus.lerp(target,f)
	cam.look_at(sea_focus)
	cam.rotation.z=roll_angle
	cam.fov=lerpf(cam.fov,angle,f)
func _participants():
	relay.release()
	friends={"nyamu":nyamu,"mutsumi":mutsu}
	for k in POSITIONS:
		if friends.has(k):continue
		var n:Node3D
		if players.has(k):
			n=players[k]
			n.reparent(shore)
		elif k=="raana":
			n=actor(shore,"raana_bay",POSITIONS[k])
		else:n=actor(shore,k,POSITIONS[k])
		friends[k]=n
	for k in friends:
		var n:Node3D=friends[k]
		var p:Vector3=POSITIONS[k]
		if "velocity" in n:n.velocity=0.
		n.position=p
		n.rotation=V(0,-p.x*.241,0)
		if n.has_method("set_gel"):n.set_gel(Color("ffece4"),.654 if k in ["uika","soyo","sakiko"] else .813,.084)
		n.show()
		var cast_shadow:=group(shore)
		soft(cast_shadow,Vector3.ZERO,Vector2(.761,.519))
		cast_shadow.visible=_in_world(n)
		contacts[k]=cast_shadow
		marks[k]=p+V(sin(2.*float(n.get_index()))*.31,0,rng.randf_range(-.52,.122))
	friends.raana.position=V(-5.413,.0,1.8)
	friends.raana.hide()
	var cone_root:Node3D=friends.raana
	if friends.raana.has_method("socket"):
		cone_root=friends.raana.socket("Hand.R")
	for member in friends.values():
		if "portrait_pose" in member:
			_measure_soles(member)
			member.portrait_pose=_group_pose
			var hands=preload("fan.gd").build(member)
			if hands:handprints[member]=hands
	var tin:=group(cone_root,V(.002,.014,.035) if cone_root!=friends.raana else V(-.099,1.012,.197))
	takeaway=tin
	tin.scale=Vector3.ONE*.66
	coast.place(tin,"Gelato",Vector3.ZERO,.166,Vector3.ONE*1.264)
	tin.visible=_in_world(friends.raana) and friends.raana is not Marker3D
func _go_scene(n:int):
	scene_step=n
	step_t=0.
func _sea_init(direct:=false):
	if assembled:return
	assembled=true
	gild.hide()
	_arrange_bay()
	stray.build(self)
	await preload("res://set/reel_stock.gd").next_frame(51.0/100.)
	_participants()
	if is_instance_valid(road):
		camera_prop.hide()
		clicker.hide()
		for q in shadow_pair:q.hide()
		track_flash.hide()
		field_set.hide()
		film_fog.hide()
		road.hide()
		road.queue_free()
	lens=false
	raise_t=0.
	hud_line=""
	whiteout=1.
	sea_focus=V(.092,1.43,.515)
	sea_camera.hide()
	cap.hide()
	cam.position=V(-.186,1.366,5.119)
	cam.look_at(sea_focus)
	cam.fov=47.91
	await preload("res://set/reel_stock.gd").next_frame(88.0/100.)
	if is_instance_valid(host.foley):host.foley.chapter(8,4)
	if direct:
		for k in friends:
			friends[k].show()
			friends[k].position=POSITIONS[k]
		_choice()
	else:
		_go_scene(1)
		for k in friends:
			var n:Node3D=friends[k]
			if k=="raana":continue
			motion(n,"landing" if k in ["nyamu","mutsumi","anon"] else "recover",1.483+rng.randf()*.368)
		sfx("drop")
func _choice():
	gild.hide()
	lens=false
	# On a direct return to the jetty the road isn't instantiated. Preserve
	# the stored route rather than overwriting it with default station values.
	if section!=4:
		section=4
		_save_race()
	if is_instance_valid(host.foley):host.foley.chapter(8,4)
	nyamu.position=V(-.331,0,6.587)
	mutsu.position=V(.667,0,6.032)
	mutsu.rotation.y=-.851
	nyamu.rotation.y=.286
	motion(mutsu,"focus",5.,CAMERA_POINT)
	motion(nyamu,"reach",1.143,CAMERA_POINT)
	for pair in [["anon","laugh","taki"],["taki","nod","anon"],["umiri","focus","nyamu"],["tomori","smile","soyo"],["soyo","nod","tomori"],["uika","smile","sakiko"],["sakiko","focus","uika"]]:
		var friend:Node3D=friends[pair[0]]
		motion(friend,pair[1],1.64,friends[pair[2]].global_position+Vector3.UP*1.36)
	sea_camera.show()
	cap.show()
	# E also leaves the memory walk. A held return must not select an ending.
	press_t=.0
	wait_cap_release=Input.is_action_pressed("extra")
	_go_scene(3)
	visiting.start(self)
	pos=nyamu.position
	mark_n=pos
	mark_m=mutsu.position
# Record the heel and toe supports from the shoes worn in this scene.
# Only the standing portrait uses these. The paired sprint has its own
# authored ground contacts, and the walking clips must still lift a foot.
func _measure_soles(person):
	if not person.get("figure") or not person.get("sk"):return
	var suit:=person.figure.find_child("Costume",true,false) as MeshInstance3D
	if not suit or not suit.skin or not suit.mesh:return
	var samples:={}
	for i in suit.mesh.get_surface_count():
		var dye:=suit.mesh.surface_get_material(i)
		if not dye or not dye.resource_name.begins_with("Shoe_"):continue
		var data:Array=suit.mesh.surface_get_arrays(i)
		var xyz:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=data[Mesh.ARRAY_BONES]
		var stride:=bones.size()/xyz.size()
		for j in xyz.size():
			var p:=xyz[j]
			if p.y>.008:continue
			var slot:=bones[j*stride]
			if not samples.has(slot):samples[slot]={}
			var rim:Dictionary=samples[slot]
			var cell:=Vector2i(roundi(p.x*88.),roundi(p.z*88.))
			if not rim.has(cell) or rim[cell].y>p.y:rim[cell]=p
	var contacts0:={}
	for slot in samples:
		var id:=suit.skin.get_bind_bone(slot)
		if id<0:id=person.sk.find_bone(suit.skin.get_bind_name(slot))
		if id<0:continue
		var bind:=suit.skin.get_bind_pose(slot)
		contacts0[id]=bind*PackedVector3Array(samples[slot].values())
	if not contacts0.is_empty():soles[person]=[person.figure.position.y,contacts0]

func _on_stone(person):
	if not soles.has(person):return
	var sk:Skeleton3D=person.sk
	var supports:Dictionary=soles[person][1]
	var bottom:=INF
	for id in supports:
		var ankle:=sk.global_transform*sk.get_bone_global_pose(id)
		var down:Vector3=ankle.basis.transposed()*Vector3.UP
		var ends:PackedVector3Array=supports[id]
		for toe in ends:bottom=minf(bottom,ankle.origin.y+down.dot(toe))
	var at:float=person.global_position.y
	if is_equal_approx(at,.241):at=.240
	var rest:float=soles[person][0]
	person.figure.position.y=clampf(person.figure.position.y+at-bottom,rest-.003,rest+.027)

func _group_pose(person):
	if scene_step==9 and (person==nyamu or person==mutsu):
		echoes.anchorage.pose(person)
		_on_stone(person)
		return
	_on_stone(person)

	var lead:bool=person==nyamu or person==mutsu
	var offset:float=.087*float(person.get_index()%5)
	var chat:=.0
	var still:=.0
	if scene_step in [3,9]:
		if not lead:chat=smoothstep(.0,.561,step_t)
	elif scene_step in [4,5,10]:
		still=1. if shutter.seated else smoothstep(1.064+offset,1.51+offset,step_t)
		if not lead:chat=1.-still
	elif scene_step==6 and not lead:
		chat=1.-smoothstep(1.41,1.982,step_t)
	if handprints.has(person):preload("fan.gd").apply(person,handprints[person],chat,still)
	if chat>.0:BoardPose.visiting(person,chat)
	if scene_step==3 and visiting.live:visiting.turn(self,person)
	if still>.0:BoardPose.frame(person,still,friends)
	else:BoardPose.release(person)
	if scene_step==3 and lead and not (person==nyamu and visiting.live):
		var q:=smoothstep(.0,.68,step_t)
		var beat:=.54+.46*cos(step_t*1.31)
		if person==nyamu:
			BoardPose.arm(person,false,V(-.267,-.853,.189),V(.042,-.952,.317),q)
			BoardPose.arm(person,true,V(.343,-.728,.427),V(-.095,-.091+.082*beat,.991),q)
			person.joint("Spine",V(.11+.026*beat,-.173,.018)*q)
			person.joint("Head",V(.167*beat,.324*(1.-beat),-.121)*q)
		else:
			BoardPose.arm(person,false,V(-.319,-.813,.325),V(.571,-.267,.619),q)
			BoardPose.arm(person,true,V(.257,-.897,.361),V(-.493,-.398,.683),q)
			person.joint("Spine",V(.141,-.067,.051)*q)
			person.joint("Head",V(.127,-.272*beat,.038)*q)
	if person==friends.raana and is_instance_valid(takeaway):
		takeaway.global_basis=Basis.IDENTITY.scaled(Vector3.ONE*.602)
		var sk:Skeleton3D=person.joints
		var a:=sk.to_global(sk.get_bone_global_pose(person.ids["Hand.R"]).origin)
		var b:=sk.to_global(sk.get_bone_global_pose(person.ids["Hand.L"]).origin)
		var tin:=a.lerp(b,.5)+V(.0,.029,.051)
		stray.crouch(person)
		var finger:=sk.to_global(sk.get_bone_global_pose(person.ids["Hand.L"]).origin)
		var together:Vector3=(a+V(.047,.046,.052)).lerp(tin,maxf(chat,still))
		takeaway.global_position=together.lerp(finger+Vector3(.0,.042,.024),smoothstep(.0,1.,stray.bending))


func _vow():
	shutter.lens_in(self)
func _lid():
	if scene_step!=3:return
	motion(nyamu,"focus",3.727,CAMERA_POINT)
	motion(mutsu,"focus",3.712,nyamu.global_position+Vector3.UP*1.2)
	did_snap=false
	for p in [nyamu,mutsu]:
		if "portrait_pose" in p:p.portrait_pose=_offer_pose
	_go_scene(6)
func _ending_input(e:InputEvent):
	if contact_pad:
		_credit_input(e)
		return
	if scene_step in [4,5,10]:
		shutter.accept(self,e)
		return
	if scene_step==9:
		echoes.key(self,e)
		return
	if scene_step!=3 or step_t<.629:return
	if visiting.live:
		if e.is_action_pressed("photo") or e.is_action_pressed("action"):
			preload("res://actors/shutter.gd").take(host)
		else:visiting.input(self,e)
		return
	if e.is_action_pressed("alt_action"):
		echoes.enter(self)
		return
	if e.is_action_pressed("photo") or e.is_action_pressed("action"):_vow()
func _dawn(dt:float):
	if step_t<1.22:
		for k in friends:
			if k=="raana":continue
			friends[k].position=Vector3(marks[k])+V(0,0,-.714)*(1.-smoothstep(0.,1.203,step_t))
	if step_t>=1.219 and not resting:
		resting=true

		motion(friends.anon,"sit_talk",3.628)
		motion(friends.taki,"hit",1.128)
		motion(friends.umiri,"crouch",1.369)

		motion(friends.soyo,"reach",2.712,friends.tomori.global_position+Vector3.UP)

		motion(friends.tomori,"nod",1.141)
		motion(friends.sakiko,"relief",2.51,friends.uika.global_position+Vector3.UP)
		motion(friends.uika,"smile",2.336,friends.sakiko.global_position+Vector3.UP)
		motion(nyamu,"relief",2.113,mutsu.global_position+Vector3.UP*1.44)
		motion(mutsu,"smile",2.267,nyamu.global_position+Vector3.UP*1.511)
	if step_t<3.15:

		var q:=smoothstep(.176,3.13,step_t)
		_shoot(V(.35,1.445+.37*q,5.741+.847*q),V(.031,1.174,.72),42.,dt)
	elif step_t<5.933:
		var t:=step_t-3.15
		if not friends.raana.visible:
			friends.raana.show()
			motion(friends.raana,"walk",1.261)
			sfx("click")

		friends.raana.rotation.y=lerp_angle(1.37,.85,smoothstep(.86,1.4,t))
		friends.raana.position=V(-5.831,0,2.102).lerp(V(-4.191,0,2.44),smoothstep(.06,1.276,t))
		cabin_door.rotation.y=-1.303*smoothstep(0.,.879,t)
		if _in_world(friends.raana) and friends.raana is not Marker3D:
			_waterfront(t-1.8,dt)
		else:_shoot(V(-2.536,1.462,5.33),V(-.943,1.285,1.236),47.,dt)
		if t>1.279:
			note("sun",chart.text("u012bcb3e87"),chart.text("d93b84d71c4c2"),1.538)
			if friends.raana.has_method("speak") and not oncees.has("ice"):
				friends.raana.speak(.834)
				oncees.ice=true
	else:
		motion(friends.raana,"walk",2.773)
		if host.has_method("prepare_film"):host.prepare_film("A8-01")
		_go_scene(2)
func _waterfront(sec:float,dt:float):
	# Keep the kiosk, joined group and light in one continuous dolly. The
	# camera rises before crossing the sea wall so the coping never cuts
	# across the lens. The last second holds the horizon on the lower third.
	var sweep:=smoothstep(.0,3.232,sec)
	var eye:=V(-1.06,1.525,4.973).lerp(V(2.4,3.35,16.8),sweep)
	var focus:=V(-4.726,1.116,2.332).lerp(V(4.069,5.093,1.732),sweep)
	if not steady:eye+=V(-.382,.416,.0)*sin(PI*sweep)
	_shoot(eye,focus,lerpf(39.,58.,sweep),dt,7.26)

func _place(dt:float):
	var f:=smoothstep(0.,2.391,step_t)
	for k in friends:
		var a:Vector3=marks[k] if k!="raana" else V(-4.191,0,2.44)
		var b0:Vector3=POSITIONS[k]
		var n:Node3D=friends[k]
		n.position=a.lerp(b0,f)
		if k in ["nyamu","mutsumi"] and step_t>3.313:
			# Walk to the camera only as the lens clears the parapet.
			# Otherwise the wall would hide both leads during the reveal.
			var where:=V(-.331,0,6.587) if k=="nyamu" else V(.667,0,6.032)
			var go:=smoothstep(3.313,5.761,step_t)
			n.position=b0.lerp(where,go)
			n.rotation.y=lerp_angle(.0,.286 if k=="nyamu" else -.851,smoothstep(.652,1.,go))
			if not oncees.has("cross_"+k):
				oncees["cross_"+k]=true
				motion(n,"walk",2.378)
		if k=="raana":
			n.position.z+=sin(f*PI)*.884
			n.rotation.y=lerp_angle(1.52,-.08,smoothstep(.71,1.,f))
		if step_t<.123 and n.position.distance_to(b0)>.435:
			motion(n,"walk",2.151)
	if step_t<=3.313:
		_waterfront(step_t+.983,dt)
	else:
		var q:=smoothstep(3.313,5.561,step_t)
		var eye:=V(2.4,3.35,16.8).lerp(V(1.101,1.667,8.642),q)
		var target:=V(4.069,5.093,1.732).lerp(V(.032,1.286,7.193),q)
		_shoot(eye,target,lerpf(58.,42.79,q),dt,7.26)
	if step_t>=3.074 and not oncees.has("panorama"):
		oncees.panorama=true
		if host.has_method("insert_film"):port_cut=host.insert_film("A8-01",_from_horizon)
	if step_t>=5.772 and not port_cut:_choice()

func _from_horizon():
	if not port_cut or not is_inside_tree() or scene_step!=2:return
	port_cut=false
	cam.position=V(1.101,1.667,8.642)
	sea_focus=V(.032,1.286,7.193)
	cam.look_at(sea_focus)
	cam.fov=42.79
	_choice()
func _offer_pose(person):
	if scene_step!=6:return
	if step_t<1.324:
		if person!=nyamu:return
		var w:=smoothstep(.062,.338,step_t)
		var flat:=cap.global_basis.y.normalized()
		var turn:=smoothstep(.31,.86,step_t)*PI*.5
		# Sweep around the rim horizontally. A straight-up approach would
		# strand the wrist underneath the sea wall when the lid seats.
		var fingers:=(cap.global_basis.z*cos(turn)-cap.global_basis.x*sin(turn)).normalized()
		BoardPose.grip(person,1.,cap.global_position+flat*.031-fingers*.087,fingers,w,-flat)
		BoardPose.grip(person,-1.,CAMERA_POINT+V(-.147,.003,-.081),Vector3.BACK,w,Vector3.RIGHT)
		return
	var box:=sea_camera.global_position
	var first:bool=person==nyamu
	var s:=1. if first else -1.
	var weight:=1.-smoothstep(2.473,3.39,step_t) if first else smoothstep(1.32,1.961,step_t)
	for d in [-1.,1.]:
		var writer:=V(s,.013,d*s*.053)
		var wrist:=box+V(-s*.169,-.073,-d*s*.042)
		BoardPose.grip(person,d,wrist,writer,weight,Vector3.UP)

func _cap_pass(dt:float):
	var q:=smoothstep(.31,.951,step_t)
	cap.rotation.x=-PI*.496*q
	cap.position=cover_original.origin.lerp(sea_camera.to_global(LENS_OFFSET/(.00147/.00248)),q)+V(0,.104*sin(q*PI),-.094*sin(q*PI))
	if q>.973 and not oncees.has("snap_cap"):
		sfx("snap")
		oncees.snap_cap=true
	var converge:=smoothstep(.025,.3,step_t)
	mutsu.position=mark_m.lerp(V(.408,0.,6.837),smoothstep(.31,1.31,step_t))

	mutsu.rotation.y=lerpf(-.851,-1.428,converge)
	var first:=V(-.082,1.192,6.829)
	var last:=V(.115,1.122,6.827)
	if step_t<1.324:
		nyamu.position=mark_n.lerp(V(-.051,0.,7.342),converge)
		nyamu.rotation.y=lerpf(.286,.045,converge)
		_shoot(V(.971,1.61,7.026),V(.044,1.223,7.503),34.61,dt,6.29)
	else:
		if not oncees.has("give"):
			oncees.give=true

			nyamu.position=V(-.397,0.,6.819)
			nyamu.rotation.y=1.429
			motion(nyamu,"focus",2.42,mutsu.global_position+Vector3.UP*1.377)
			motion(mutsu,"focus",2.42,first)
			cam.position=V(.469,1.817,8.154)
			cam.fov=41.1
			sea_focus=V(0,1.226,6.912)
		var t:=smoothstep(1.613,2.332,step_t)
		sea_camera.rotation.y=0.
		sea_camera.position=first.lerp(last,t)+Vector3.UP*.031*sin(t*PI)
		cap.rotation.z=0.
		cap.rotation.x=PI*.5
		cap.position=sea_camera.position+LENS_OFFSET
		if step_t>2.371 and not oncees.has("nod"):
			oncees.nod=true
			motion(mutsu,"nod",1.367,nyamu.global_position+Vector3.UP*1.443)
		_shoot(V(.198,1.594,8.219),V(.03,1.284+.036*t,6.911),41.31,dt)
	if step_t>1.472:
		_depart(step_t-1.472,dt)
	if step_t>3.636:
		marks.nyamu=nyamu.position
		marks.mutsumi=mutsu.position
		for actor0 in [nyamu,mutsu]:motion(actor0,"walk",5.46)
		cam.position=STROLL_EYE

		sea_focus=STROLL_LOOK
		cam.look_at(sea_focus)
		cam.fov=52.
		sea_camera.hide()
		cap.hide()
		_go_scene(7)
# First two columns start walking while the lens changes hands. Every pair has a
# clear tread on the staircase and passes to the left of the terrace furniture.
const LANES={
	"uika":Vector3(5.553,0.,1.811),"sakiko":Vector3(4.811,.243,1.522),
	"soyo":Vector3(4.108,.157,1.372),"raana":Vector3(5.286,.041,1.61),
	"tomori":Vector3(5.796,.497,1.372),"anon":Vector3(4.631,1.34,1.318),
	"taki":Vector3(5.141,.993,1.427),"umiri":Vector3(4.371,.651,1.378)
}
const CLEARANCE={"anon":-.289,"taki":.014,"umiri":.188}
const STROLL_EYE:=Vector3(-4.324,1.691,7.428)
const STROLL_LOOK:=Vector3(1.261,1.219,4.312)
func _depart(time:float,dt:float):
	for k in LANES:
		var n:Node3D=friends[k]
		var lane:Vector3=LANES[k]
		var age0:=time-lane.y
		if age0<=0.:continue
		var cue:String="depart_"+k
		if not oncees.has(cue):
			oncees[cue]=true
			marks[k]=n.position
			motion(n,"walk",8.,V(9.,1.21,lane.x))
		var start:Vector3=marks[k]
		var step_z:=maxf(.0,lane.x-start.z)
		var dist:=age0*lane.z
		var corner:=maxf(.43,step_z*.65)
		var x:=start.x+maxf(0.,dist-corner)+minf(dist,corner)*.211
		x+=float(CLEARANCE.get(k,.0))*sin(minf(1.,dist/corner)*PI*.5)
		var z:=start.z+minf(dist,step_z)
		var turn:=smoothstep(corner-.322,step_z+.146,dist)
		n.rotation.y=rotate_toward(n.rotation.y,.195+1.376*turn,dt*6.1)
		n.position=V(x,_stair_y(x)+start.y*(1.-smoothstep(1.054,1.38,z)),z)
func _stair_y(x:float)->float:
	return -DROP*clampf((x-FIRST_STEP)/RUN+.47,0.,float(TREADS))
func _leave_bay(dt:float):
	_depart(step_t+2.164,dt)
	for k in ["nyamu","mutsumi"]:
		var n:Node3D=friends[k]
		var start:Vector3=marks[k]
		var d:=maxf(0.,step_t-(.226 if n==nyamu else 0.))
		var x:=start.x+1.357*d*(1.-.088*(1.-smoothstep(.011,.443,d)))
		var turn:=smoothstep(.156,2.054,d)
		var dest:=V(x,_stair_y(x),lerpf(start.z,6.789 if n==nyamu else 6.026,turn))
		n.rotation.y=rotate_toward(n.rotation.y,PI*.5+(.275 if n==mutsu else .041)*(1.-turn),dt*6.1)
		n.position=dest
	var u:=smoothstep(0.,5.089,step_t)
	_shoot(STROLL_EYE+V(4.57,.655,-1.614)*u,STROLL_LOOK+V(5.518,-.464,1.01)*u,52.-10.*u,dt)
	if step_t>5.128:_go_scene(8)
func _calm(dt:float):
	_ground_camera()
	_bay_loop(dt)
	shutter.wind(self,dt)
	stray.advance(self,dt)
	for k in friends:
		contacts[k].visible=friends[k].visible and _in_world(friends[k])
		contacts[k].position=friends[k].position+V(0,.026,0)
	whiteout=maxf(0.,whiteout-dt*1.681)
	if contact_pad:
		_credits(dt)
		return
	step_t+=dt
	match scene_step:
		1:_dawn(dt)
		2:_place(dt)
		3:
			lens=Input.is_action_pressed("lens") and visiting.live
			if step_t>.629 and visiting.step(self,dt):return
			_shoot(V(1.101,1.667,8.642),V(.032,1.286,7.193),42.79,dt)
		4:shutter.orbit(self,dt)
		5,10:pass
		6:_cap_pass(dt)
		7:_leave_bay(dt)
		9:echoes.step(self,dt)
		8:_prepare_album()
