extends RefCounted
# A collision belongs to the travelling couple that caused it. Use their
# pre-avoidance footprint, not a fixed point on the ballroom floor.
const WINDOW:=1.30
const LEAD:=.783
const ANSWER:=1.106
var coupes=preload("res://episodes/gala/coupes.gd").new()
var origin:=Transform3D.IDENTITY
var rise:=.0
var arc:=.0
var answer:=.0
var sink:=.0
var missed:=false
var tossed:=false
var on_palm:=.0
var apex:=.0
const REST:=34.
const CLIP:="res://episodes/gala/palace/Counterturn.json"
var g
var actor
var plate:MeshInstance3D
var pin:OmniLight3D
var visitor:Node3D
var clip:Dictionary
var tracks:PackedInt32Array
var feet:=Vector3.ZERO
var side:=1.
var focus:=Vector3.ZERO
var axis:=0.
var yaw:=0.
var pitch:=0.
var first:=Transform3D.IDENTITY
var lens:=0.
var ready:=0.
var age:=0.
var result:=0
var at:=.0
var wins:=0
var slips:=0
var stir:=0.
var active:=false
var queued:Node3D
var pass_by:Vector2
var contact_id:=-1
var marker:=0.
var contact_frame:=1.
var total:=0
var pressed:=false
var interest:=Vector3.ZERO
var gong:=false
var stage_right:=Vector3.RIGHT

func mount(play):
	g=play
	clip=JSON.parse_string(FileAccess.get_file_as_string(CLIP))
	if clip.is_empty() or clip.rig!="nyamu" or clip["keys"].size()!=178:push_error("Bad counterturn");return
	actor=g._actor(g.root,"nyamu",Vector3.ZERO)
	actor.set_meta("contact_wrists",true)
	actor._process(.0001)
	actor.portrait_pose=_dress
	actor.set_process(false)
	actor.hide()
	for label in clip.tracks:tracks.append(actor.ids[label])
	plate=g._art(g.root,"Service",Vector3.ZERO,.0,.0)
	coupes.arrange(plate)
	plate.hide()
	pin=g._lamp(g.root,Vector3.ZERO,"ffd1a2",2.82,1.2)
	pin.hide()

func reset():
	active=false
	pressed=false
	queued=null
	stir=.0
	actor.set_process(false)
	actor.hide()
	plate.hide()
	pin.hide()
	visitor=null

func approach(n:Node3D,k:int,offset:Vector2):
	if g.phase!="ballroom" or active or g.clock<ready or g.age<.82:return
	if g.costume!="vest" or g.hidden or g.has_cover or not g.standing or g.gone or g.pos.y>.118 or g.duck>.29:return
	if g.pos.z> -89.36 or g.pos.z< -126.5 or g.stride_fade<.34:return
	if offset.length_squared()>.263 or absf(offset.y)>.354:return
	if g.focus!="" or g.clock-g.weary_since<2.0:return
	var motion=Vector2(g.body.velocity.x,g.body.velocity.z)
	if motion.length_squared()<2.4 or motion.dot(offset)<-.057:return
	if queued!=null and pass_by.length_squared()<=offset.length_squared():return
	queued=n
	contact_id=k
	pass_by=offset

func launch():
	if not queued:return
	var n=queued
	queued=null
	if g.phase!="ballroom" or active or g.clock<ready:return
	active=true
	total+=1
	result=0
	at=.0
	pressed=false
	age=.0
	rise=.0
	arc=.0
	answer=.0
	sink=.0
	missed=false
	tossed=false
	on_palm=.0
	apex=.0
	visitor=n
	ready=g.clock+REST
	feet=g.pos
	yaw=g.yaw
	pitch=g.pitch
	axis=atan2(g.body.velocity.x,g.body.velocity.z)
	# At impact leave a shoulder width for the guest, with the tray
	# on the near side. Never pan the lens through a bystander.
	stage_right=Vector3(cos(axis),0,-sin(axis))
	var bearing=visitor.global_position-feet
	side=1. if bearing.dot(stage_right)<0. else -1.
	first=g.cam.transform
	lens=g.cam.fov
	visitor.set_meta("brush",true)
	g._enter("balance")
	g.focus=""
	g.body.velocity=Vector3.ZERO
	g.lens=false
	g.cautious=false
	g.jump_queue=.0
	g.warm_cone.hide()
	g.reflection.hide()
	g.tray.hide()
	actor.position=feet
	actor.rotation=Vector3(.0,axis,.0)
	actor.show()
	plate.show()
	actor.set_process(true)
	actor.blink=1.997
	g.host.perform(actor,"shock",2.45,feet+Vector3.UP*1.037)
	pin.show()
	pin.position=feet+Vector3.UP*2.239+Vector3(.421,0,1.272).rotated(Vector3.UP,axis)
	g.host.foley.point(plate,"cloth",-.3,1.16,14.)
	g.host.foley.play_cue("tray_plate",-3.4,1.)
	advance(.0)
	actor._process(.001)
	if g.host.automated:print("COUNTERTURN visitor=",contact_id," start=",feet," side=",side)

func command(e:InputEvent):
	if not active or result!=0 or e.is_echo():return
	if e.is_action_pressed("jump") and age<=LEAD+WINDOW:pressed=true

func _resolve(success:bool):
	at=age
	contact_frame=marker
	result=1 if success else -1
	if success:
		wins+=1
		g.alert=.0
		g.host.foley.play_cue("whoosh",-3.6,.871)
		g.host.perform(actor,"smile",.98,g.cam.position)
	else:
		slips+=1
		g.host.perform(actor,"worried",1.14,g.cam.position)

	gong=false

func _finish():
	var safe=result>0
	visitor.remove_meta("brush")
	visitor=null
	active=false
	pin.hide()
	actor.hide()
	actor.set_process(false)
	plate.hide()
	g._enter("ballroom")
	g.yaw=yaw
	g.pitch=pitch
	g.cam.transform=first
	g.cam.fov=lens
	g.grace=1.68 if safe else 1.42
	g.alert=.0 if safe else .492
	g.stride_fade=.0
	g.stride=.0
	g.lifted=0.
	g.balancing=false
	g.body.velocity=Vector3.ZERO
	if not safe:
		stir=g.clock+2.173
		interest=feet
		for row in g.guards:
			var guard0:Node3D=row[0]
			if not guard0.get_meta("tier",false) and guard0.global_position.distance_to(interest)<7.63:
				guard0.set_meta("track",.86)
		g.host.foley.play_cue("tray_plate_2",-3.5,.92)
	if g.host.automated:print("COUNTERTURN end=",result," elapsed=",age," warning=",g.alert," player=",g.pos)

func _dress(a):
	if not active:return
	# Blender-baked samples in cast space. No live IK, no changes to
	# segment length or to the shared motion bank.
	var f=clampf(marker-1.,.0,176.999)
	var k=floori(f)
	var v=f-k
	var first0:Array=clip["keys"][k]
	var next0:Array=clip["keys"][k+1]
	var carry=1.-smoothstep(.0,.139,age-at) if result!=0 else .0
	var start0:Array=clip["keys"][clampi(roundi(contact_frame)-1,0,177)]
	var sk:Skeleton3D=a.sk
	var root0:=tracks[0]
	var offset=Vector3.ZERO
	for j in 3:offset[j]=lerpf(lerpf(first0[j],next0[j],v),start0[j],carry)
	# Borrow the deeper knee flexion from the low recovery in the same
	# baked performance. Pelvis translation and both legs remain a set.
	var low:Array=clip["keys"][156]
	offset=offset.lerp(Vector3(low[0],low[1],low[2]),sink)
	sk.set_bone_pose_position(root0,sk.get_bone_rest(root0).origin+offset)
	for j in tracks.size():
		var i=j*4+3
		var q1=Quaternion(first0[i],first0[i+1],first0[i+2],first0[i+3]).normalized()
		var q2=Quaternion(next0[i],next0[i+1],next0[i+2],next0[i+3]).normalized()
		var pose=q1.slerp(q2,v)
		if carry>.0:
			var prev=Quaternion(start0[i],start0[i+1],start0[i+2],start0[i+3]).normalized()
			pose=pose.slerp(prev,carry)
		if sink>.0 and j in [0,11,12,13,20,21,22]:
			var crouch=Quaternion(low[i],low[i+1],low[i+2],low[i+3]).normalized()
			pose=pose.slerp(crouch,sink)
		sk.set_bone_pose_rotation(tracks[j],pose.normalized())
	a.gesture(".L","flat_support")
	a.gesture(".R","wave_cheer" if result>0 and answer>.644 else "relaxed")
	var hand=sk.global_transform*sk.get_bone_global_pose(a.ids["Hand.L"])
	var palm:Basis=(hand.basis*a.motions.articulation.frame.get(".L",Basis.IDENTITY)).orthonormalized()
	var pos=hand.origin+palm*Vector3(.067,-.004,-.0156)
	var plate_frame=Basis(-palm.y,-palm.z,palm.x)
	var landed:=Transform3D(plate_frame.orthonormalized(),pos)
	if age<.116 or not tossed:
		origin=landed
		tossed=true
	# Airborne trajectory is independent from the catching wrist. The light
	# pin and three glasses continue to travel when the performer dips.
	var offset0:=Vector3(side*.199,.0,.126).rotated(Vector3.UP,axis)
	var top:=origin.origin+offset0+Vector3.UP*.436
	var release:=top.lerp(origin.origin+offset0*.784,.204*arc)
	var airborne:=origin.origin.lerp(release,1.-pow(1.-rise,2.))
	var turning:=rise*(1.-smoothstep(.0,.456,answer))
	var spin:=Basis.from_euler(Vector3(.167*turning,-.621*side*turning,.249*side*turning))
	var moving:=Transform3D(spin*origin.basis,airborne)
	var pose0:=moving
	if result>0:
		var contact:=smoothstep(.014,.44,answer)
		pose0=moving.interpolate_with(landed,contact)
	elif result<0:
		var drop:=smoothstep(.0,.624,answer)
		var floor0:=feet+Vector3(.558*side,.061,.598).rotated(Vector3.UP,axis)
		var fallen:=Transform3D(Basis(Vector3.UP,axis+.664*side),floor0)
		pose0=moving.interpolate_with(fallen,drop*drop)
	pose0.basis=pose0.basis.scaled_local(Vector3.ONE*.722)
	plate.global_transform=pose0
	coupes.tip(rise,arc,answer,result>0)
	apex=maxf(apex,airborne.y-origin.origin.y)
	on_palm=plate.global_position.distance_to(pos)
	focus=sk.to_global(sk.get_bone_global_pose(a.ids.Head).origin)+Vector3.UP*.054

func advance(dt:float):
	if not active:return
	age+=dt
	if result==0 and age>=LEAD:
		if pressed:_resolve(true)
		elif age>=LEAD+WINDOW:_resolve(false)
	var duration=LEAD+WINDOW+ANSWER
	if result!=0:duration=at+ANSWER
	var t=clampf(age,0.,duration)
	answer=clampf((t-at)/ANSWER,.0,1.) if result!=0 else .0
	var finish=1.-smoothstep(duration-.141,duration-.013,t)
	var quiet:bool=g.host.controls.prefs.reduced
	rise=clampf((t-.116)/(LEAD-.116),.0,1.)
	arc=clampf(((t if result==0 else at)-LEAD)/WINDOW,.0,1.)
	var turn=smoothstep(.029,.887,answer)
	var bend0=smoothstep(.0,.559,t)
	var follow=sin(answer*PI)
	sink=clampf(.51*smoothstep(.102,.73,t)+.436*smoothstep(.0,.29,answer),.0,1.)*(1.-smoothstep(.336,.768,answer))
	var slide=smoothstep(.018,.428,answer)
	var transfer=.158*bend0+.382*slide-.154*turn
	var foot=Vector3(transfer*side,.0,.129*bend0+.217*slide-.195*turn).rotated(Vector3.UP,axis)
	actor.position=feet+foot
	actor.rotation.y=axis+side*(.216-.349*bend0-.278*slide+.893*turn)
	if result==0:
		marker=1.+32.*smoothstep(.0,LEAD,t)+45.*arc
	elif result>0:
		marker=91.+38.*smoothstep(.0,.846,answer)
	else:
		marker=140.+38.*smoothstep(.0,.83,answer)
	if answer>.44 and result>0 and not gong:
		gong=true
		g.host.foley.point(plate,"tray_plate_2",-5.2,1.,14.,false,"silver")
	if answer>.686 and result>0 and not missed:
		missed=true
		g.host.foley.point(plate,"chime",-10.3,1.26,14.)
	if answer>.62 and result<0 and not gong:
		gong=true
		g.host.foley.play_cue("tray_plate_2",-2.7,1.)
	if answer>.714 and result<0 and not missed:
		missed=true
		g.host.foley.play_cue("ch5_glass_shatter",-4.2,1.)
	g._patrol(dt*.23)
	g.recital.gallery(dt)
	var neck:Node3D=visitor.get_node("Visage")
	neck.rotation.x+=follow*(.123 if result>0 else -.196)
	var motion=.138 if quiet else 1.
	var sweep=(.694-.386*rise-.287*arc-.424*turn)*motion
	var drift_angle=.256+sweep
	var height=1.39+motion*(.171*rise-.526*sink+.086*turn)
	var best=Vector3((.152+.081*slide)*side,1.219+.057*rise-.198*sink-(.409 if result<0 else .0)*follow,.22)
	var center=feet+best.rotated(Vector3.UP,axis)
	var span=2.24-.17*turn+.15*sink
	var bearing=Vector3(side*sin(drift_angle)*span,height,cos(drift_angle)*span).rotated(Vector3.UP,axis)
	var place=feet+bearing
	var ray=PhysicsRayQueryParameters3D.create(center,place,1,[g.body.get_rid()])
	var wall=g.body.get_world_3d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():place=wall.position+wall.normal*.219
	g.cam.position=place
	if place.distance_squared_to(center)>.0004:g.cam.look_at(center)
	if not quiet:g.cam.rotation.z+=.028*bend0-.043*follow-.028*turn
	g.cam.fov=49.2 if quiet else 49.6-3.27*rise+3.64*sink-3.91*turn
	pin.light_energy=1.251+follow*.183
	g.fade=.19*(1.-finish)
	if age>=duration:
		g.fade=.033
		_finish()
