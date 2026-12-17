extends RefCounted
# Real-time interceptions between decks. The ship exposes a target lane at
# the start of each bank. Red salvos can be dodged or returned from any lane.
# Gold gates pay extra only when the rider actually crosses their aperture.
const Fleet=preload("res://episodes/orbit/fleet.gd")
# The wing uses the regular articulated actor. Only the live grip solver is
# borrowed; no replaceable skin or custom sword animation is attached.
var yoke=preload("res://episodes/rail/digits.gd").new()
var sail:Node3D
const HANDLE=Vector3(.243,1.26,-.428)
const RISER=Vector3(1.,1.171,.642)
var flight_weight:=.0
const ORIGIN=Vector3(0.,23.,-.8)
const APPROACH:=1.253
const LANDING:=1.316
var root:Node3D
var board:Node3D
var glider:Node3D
var flare:Node3D
var missile:Node3D
var return_ray:Node3D
var lock_on:Node3D
var trailing:Node3D
var escorts:Array[Node3D]=[]
var launches:Array[Vector2]=[]
var ticks:=0.
var pace:=1.25
var index:=0
var offset:=Vector2.ZERO
var velocity:=Vector2.ZERO
var boost:=0.
var cooldown:=0.
var bank:=0.
var entering:=false
var count:=0
var bonus:=0
var missed:=0
var dodged:=0
var target:=Vector2.ZERO
var ready:=false
var fired:=false
var reflected:=false
var age:=0.
var source:=Vector3.ZERO
var course:=Vector3.ZERO
var from_ship:=Vector3.ZERO
var from_hull:=Vector3.ZERO
var from_eye:=Vector3.ZERO
var from_focus:=Vector3.ZERO
var from_yaw:=0.
var from_rider:=0.
var force:=0.
var fired_at:=-1
var hits:=0
var overshoot:=0.
var times:=0
var eligible:=false
var results:Array[int]=[]

func prepare(g):
	if is_instance_valid(root):return
	root=g.group(g.arena)
	glider=g.group(root)
	# Extend the uprights around the fixed grip axis. A shorter trailing fairing
	# leaves the silhouette readable even when the camera drops behind the wing.
	var pivot:=Vector3(0,HANDLE.y,HANDLE.z)
	sail=Fleet.make(glider,"Glider",pivot-pivot*RISER,RISER,0)
	board=Fleet.make(root,"FlightGate",Vector3.ZERO,Vector3.ONE,2)
	lock_on=Fleet.make(root,"Tracking",Vector3.ZERO,Vector3.ONE,1)
	missile=Fleet.make(root,"Particle",Vector3.ZERO,Vector3.ONE*1.63)
	return_ray=Fleet.make(root,"Edge",Vector3.ZERO,Vector3(2.31,1.742,2.351))
	flare=Fleet.make(root,"GlowBand",Vector3.ZERO,Vector3.ONE,0)
	flare.rotation.x=-PI*.5
	var streams:=[]
	for j in 54:
		var a:=j*2.399963
		var dist:=8.61+3.682*(j%5)
		var p:=Vector3(cos(a)*dist,sin(a)*dist,-j*1.65)
		streams.append(Transform3D(Basis.from_scale(Vector3(.625,.627,2.671+j%4)),p))
	trailing=g.group(root)
	Fleet.linked(trailing,"Tracking",streams,6)
	for j in 6:
		var rider:=Fleet.make(root,"Corvette",Vector3.ZERO,Vector3.ONE*(.47+.13*(j%3)),6 if j%2 else 1)
		rider.rotation.y=PI-.284
		escorts.append(rider)
	for k in [-1.,1.]:
		g.filament(sail,Vector3(k*.69,1.94,.0),Vector3(k*1.18,1.981,1.871),.029,g.AZURE,1.899)
		g.filament(sail,Vector3(k*.69,1.94,.168),Vector3(k*1.24,2.002,2.261),.01,g.MILK,1.333)
	root.hide()
func clear(g):
	if not is_instance_valid(root):return
	root.hide()
	entering=false
	g.plate.show()
	g.floor_mark.show()
	g.floor_halo.show()
	g.charge_light.light_energy=1.326
	g.nyamu.rotation=Vector3(0,PI,0)
	g.rig.rotation=Vector3.ZERO
	g.stride_v=Vector3.ZERO
	g.sky_active=false
	g.carrier_grip=null
	yoke.person=null
	flight_weight=.0
	if "portrait_pose" in g.nyamu:g.nyamu.portrait_pose=Callable()
func begin(g):
	prepare(g)
	root.show()
	entering=true
	g.sky_active=true
	g.plate.hide()
	g.floor_mark.hide()
	g.floor_halo.hide()
	g.charge_light.light_energy=0.
	board.hide()
	lock_on.hide()
	return_ray.hide()
	missile.hide()
	flare.hide()
	trailing.hide()
	glider.hide()
	g.grounded=false
	g.axe_time=0.
	g.queued_t=0.
	g.stun_t=0.
	g.action_cd=0.
	g.parry_cd=0.
	g.block_cd=0.
	g.jump_hold=0.
	g.dash_t=0.
	g.heal_delay=0.
	g.air=0.
	g.stride_v=Vector3.ZERO
	g.reserve=1.
	g.act("jump",10.,true)
	g.motion(g.plush,"grab",9.83)
	from_ship=g.pos
	from_hull=g.rig.position
	from_eye=g.cam.position
	from_focus=g.camera_focus
	from_yaw=g.rig.rotation.y
	from_rider=g.nyamu.rotation.y
	index=0
	ticks=0.
	age=0.
	count=0
	missed=0
	dodged=0
	bonus=0
	velocity=Vector2.ZERO
	offset=Vector2.ZERO
	bank=0.
	boost=0.
	cooldown=0.
	force=0.
	fired_at=-1
	pace=(1.431 if g.phase==1 else 1.169)+(.241 if g.safe else 0.)
	launches.clear()
	results.clear()
	launches.append(Vector2(.0,.0) if g.phase==1 else Vector2(2.16,.481))
	launches.append(Vector2(-2.98,.53))
	launches.append(Vector2(2.741,-.461))
	if g.phase==2:
		launches.append(Vector2(-2.47,-.592))
		launches.append(Vector2(1.4,.731))
	g._windup("advance",APPROACH+pace*launches.size()+LANDING)
	g.carrier_grip=glider
	yoke.person=g.nyamu
	if "portrait_pose" in g.nyamu:g.nyamu.portrait_pose=pose
func pose(actor):
	if not entering or not is_instance_valid(glider) or not glider.visible:return
	actor.joint("Spine",Vector3(.134,.0,-.082*bank))
	actor.joint("Neck",Vector3(-.221,bank*.227,.016))
	if not actor.get("sk"):return
	var tilt:=glider.global_basis.orthonormalized()
	for s in [-1.,1.]:
		var left:bool=s<0.
		var target:=glider.to_global(Vector3(HANDLE.x*s,HANDLE.y,HANDLE.z))
		var side:=".L" if left else ".R"
		if actor.has_method("gesture"):actor.gesture(side,"grip_bar",flight_weight)
		var wrist:Vector3=actor.sk.to_global(actor.sk.get_bone_global_pose(actor.ids["Hand"+side]).origin)
		var heading:Vector3=tilt.y*.612-tilt.z
		yoke.lock_grip(left,wrist.lerp(target,flight_weight),tilt.x*(-s),heading,flight_weight)


func control(g,e:InputEvent):
	if not entering or g.duration<LANDING:return
	if e.is_action_pressed("lens") and g.parry_cd<=0. and boost<=.12:
		g.block_cd=(.34 if g.safe else .206)+(.105 if g.boss_light&2 else 0.)
		g.parry_cd=.486
		g.ions.pulse()
		g.sfx("snap")
	elif e.is_action_pressed("sprint") and cooldown<=0. and g.reserve>.249:
		var out:=Input.get_axis("left","right")
		if absf(out)<.51:out=-1. if offset.x>0. else 1.
		velocity.x=out*14.56
		g.reserve-=.237 if g.mem.get("tailwind",false) else .316
		cooldown=.633
		boost=.327
		g.block_cd=0.
		g.burst(g.pos+Vector3.UP*.891,g.MINT,1.231,true)
		g.sfx("dash")

func _travel(g,dt:float):
	var stick:=Input.get_vector("left","right","forward","back")
	stick.y=-stick.y
	cooldown=maxf(0.,cooldown-dt)
	boost=maxf(0.,boost-dt)
	if boost<.169:velocity=velocity.move_toward(stick*8.92,38.27*dt)
	offset+=velocity*dt
	offset=offset.clamp(Vector2(-5.06,-1.91),Vector2(5.06,2.13))
	bank=move_toward(bank,-velocity.x*.035,dt*1.691)
	g.reserve=minf(1.,g.reserve+dt*.194)
	g.parry_cd=maxf(0.,g.parry_cd-dt)
	var leave:=smoothstep(.04,APPROACH,g.attack_age)
	var land:=1.-smoothstep(.039,LANDING,g.duration)
	var blend:=leave*(1.-land)
	var shift:=Vector3(offset.x,offset.y,.143*sin(g.clock*4.84))
	var hero:=ORIGIN+shift
	var foe:=ORIGIN+Vector3(sin(g.attack_age*1.831)*2.74,1.461+cos(g.attack_age*1.83)*1.31,-14.671)
	g.pos=from_ship.lerp(hero,leave).lerp(Vector3(.26,0.,5.638),land)
	g.rig.position=from_hull.lerp(foe,leave).lerp(g.START_RIG,land)
	g.rig.rotation.y=lerp_angle(from_yaw,-.077*sin(g.clock*3.234),leave)
	g.rig.rotation.z=-.204*cos(g.clock*1.914)*blend
	g.nyamu.position=g.pos
	g.nyamu.rotation=Vector3(.066*blend,lerp_angle(from_rider,PI,leave),-bank*.726*blend)
	glider.visible=blend>.013
	flight_weight=smoothstep(.008,.132,blend)
	glider.rotation=Vector3(.087*blend,lerp_angle(from_rider,PI,leave)-PI,bank*blend)
	glider.position=g.pos+glider.basis*Vector3(.0,.195,.079)
	glider.scale.x=.377+.623*smoothstep(.0,.37,blend)
	trailing.visible=blend>.51
	trailing.position=ORIGIN+Vector3(0,0,fposmod(g.attack_age*33.,71.))
	for j in escorts.size():
		var craft:=escorts[j]
		craft.visible=blend>.42
		craft.position=ORIGIN+Vector3((1.-2.*(j%2))*(6.8+1.79*(j%3)),sin(j+g.clock)*1.43-1.7,10.-fposmod(g.attack_age*12.67+j*8.823,49.))
		craft.rotation.z=sin(g.clock*1.249+j)*.361
	var eye:=ORIGIN+Vector3(offset.x*.453,offset.y*.256+3.816,6.114)
	var focus:=ORIGIN+Vector3(offset.x*.333,offset.y*.226+1.743,-5.026)
	g.cam.position=from_eye.lerp(eye,leave).lerp(Vector3(1.38,3.413,11.2),land)
	g.camera_focus=from_focus.lerp(focus,leave).lerp(Vector3(0.,2.,.4),land)
	g.cam.fov=lerpf(g.cam.fov,58.+blend*(5.651+boost*9.239),dt*7.62)
	var kick:=Vector3(.23*sin(g.clock*69.),.26*cos(g.clock*51.),0)*force
	g.cam.look_at(g.camera_focus+(Vector3.ZERO if g.steady else kick))
	if not g.steady:g.cam.rotate_object_local(Vector3.BACK,.061*bank*blend)
	force=maxf(0.,force-dt*2.176)
func _launch(g):
	board.show()
	missile.hide()
	return_ray.hide()
	lock_on.show()
	flare.hide()
	fired=false
	reflected=false
	ready=false
	target=launches[index]
	fired_at=index
	age=0.
	eligible=false
	g.sfx("lock")

func _step(g):
	var goal:=ORIGIN+Vector3(target.x,target.y+.983,0.)
	var focus:Vector3=g.tempest.point()
	var here:Vector3=g.pos+Vector3.UP*.983
	var t:=age/pace
	board.position=goal+Vector3.FORWARD*(1.-t/.784)*14.367
	board.rotation.z=age*.713
	board.visible=t<.877
	if t<.336:
		source=focus
		course=here
		lock_on.position=source
		lock_on.quaternion=Quaternion(Vector3.BACK,source.direction_to(course))
		lock_on.scale.z=source.distance_to(course)
		g.incoming=t/.784
	elif not fired:
		fired=true
		lock_on.hide()
		missile.show()
		g.sfx("electric")
	if fired and not ready:
		var interval:=clampf((t-.336)/.448,0.,1.)
		missile.position=source.lerp(course,interval)
		missile.quaternion=Quaternion(Vector3.RIGHT,source.direction_to(course))
		g.incoming=clampf(t/.784,0.,1.)
		flare.visible=interval>.43
		flare.position=course
		flare.scale=Vector3.ONE*(1.811-interval*.926)
		if interval>=.999:
			ready=true
			times+=1
			missile.hide()
			flare.hide()
			var gap:=here.distance_to(course)
			eligible=here.distance_to(goal)<1.602
			if eligible:
				bonus+=1
				g.spark(here,g.GLOW,11,1.124)
				g.sfx("chime")
			if g.block_cd>0. and gap<1.681:
				g.block_cd=0.
				g.perfects+=1
				count+=1
				hits+=1
				reflected=true
				g.ions.pulse(true)
				g.sfx("guard")
				g.hit_pause=.052
				g.spark(here,g.MINT,18,1.694)
				g.ribbon_cut(here,Vector3.BACK,1.59,-.23,4.31,g.AZURE,.342)
				return_ray.show()
				course=here
			elif gap<1.085 and boost<=0.:
				missed+=1
				g.spark(here,g.HOT,14,1.21)
				force=.718
				g.sfx("hit")
			else:dodged+=1
			results.append(2 if reflected else (-1 if gap<1.085 and boost<=0. else 1))
	if reflected:
		var progress:=clampf((t-.784)/.186,0.,1.)
		return_ray.position=course.lerp(focus,progress)
		return_ray.quaternion=Quaternion(Vector3.UP,course.direction_to(focus))
		if progress>=1. and return_ray.visible:
			return_ray.hide()
			g.burst(focus,g.AZURE,2.641,true)
			g.spark(focus,g.MINT,16)
			g.sfx("lock")
			force=.549
func tick(g,dt:float):
	_travel(g,dt)
	g.incoming=0.
	g.block_window=g.block_cd
	if g.attack_age<APPROACH:
		g.hud_line=g.key("left")+" "+g.key("right")+"     "+g.key("forward")+" "+g.key("back")+"     "+g.BOOK.text("key.6.intercept")
	elif g.duration>LANDING:
		ticks=g.attack_age-APPROACH
		index=clampi(floori(ticks/pace),0,launches.size()-1)
		if index!=fired_at:_launch(g)
		age=ticks-index*pace
		_step(g)
		g.hud_line=g.key("lens")+"   "+g.BOOK.text("key.6.counter") if fired or index==0 else g.key("sprint")+"   "+g.BOOK.text("key.6.intercept")
	else:
		board.hide()
		flare.hide()
		lock_on.hide()
		missile.hide()
		return_ray.hide()
		g.hud_line=g.BOOK.text("key.6.bonus") if count>0 else "◇  × "+str(bonus)
	if g.duration>0.:return
	clear(g)
	g.phase+=1
	g.hull_trail=100.
	g.circuit=0
	g.hp=g._max_hp()-mini(1 if g.safe else 2,missed)
	g.poise=0.
	g.boarding_bonus=minf(31.,count*5.2+bonus*2.6)
	g.wounds=g.boarding_bonus
	g.hull_now=100.-g.wounds
	g.hp_trail=g.hp
	g.reserve=1.
	g.stun_t=0.
	g.jump_hold=0.
	g.lock=0.
	g.queued_t=0.
	g.knock=Vector3.ZERO
	g.grounded=true
	g.orbit_dir=Vector3.BACK
	g.invul=.876
	g.act("land",.267,true)
	g._checkpoint_duel()
	g._windup("close",1.68)

