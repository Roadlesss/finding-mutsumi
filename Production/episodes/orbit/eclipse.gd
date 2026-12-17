extends RefCounted
# Optional wing of the observatory, attached directly to the second platform.
# All motion is in world metres. Gravity belongs to the nearest surface, so
# running past the underside changes which way a jump will leave the globe.
const FlightPose=preload("res://episodes/wheat/pose.gd")
const CENTRES:=[
	Vector3(-4.125,1.91,21.342),Vector3(-9.511,-1.504,21.342),
	Vector3(-14.063,4.822,21.342),Vector3(-12.154,12.513,21.342),
	Vector3(-19.067,17.654,21.342)]
const RADII:=[1.737,2.37,2.135,2.194,2.619]
const GATES:=[
	Vector3(-14.369,19.308,16.112),Vector3(-7.786,16.117,8.435),Vector3(-3.177,13.897,3.689)]
const PAD:=41
const QUARTER:=PI*.5
const FLIGHT:=8.27
const G:=13.72
var art=preload("airship.gd").new()
var active:=false
var gliding:=false
var stage:=0
var best:=0
var angle:=QUARTER
var spin:=0.
var sense:=-1.
var velocity:=Vector2.ZERO
var local:=Vector2.ZERO
var ease:=0.
var jump_t:=0.
var spoken:=false
var lean:=0.
var aim:=0.
var pitch:=0.
var speed:=0.
var descent:=0.
var gust:=0.
var crossed:=0
var medals:=0
var wind:=false
var eye:=Vector3.ZERO
var target:=Vector3.ZERO
var line_to:=-1
var locked:=false
var queue_jump:=0.
var choice:=false
func build(game,folder:Node3D):
	art.build(game,folder,CENTRES,RADII,GATES)
	wind=bool(game.mem.get("tailwind",false))
func _centre(i:int)->Vector2:
	var c:Vector3=CENTRES[i]
	return Vector2(c.x,c.y)
func _up()->Vector2:
	return Vector2(cos(angle),sin(angle))
func _body()->Vector3:
	return Vector3(local.x,local.y,CENTRES[0].z)
func _nearest(p:Vector2)->int:
	var answer:=0
	var least:=INF
	for j in CENTRES.size():
		var gap:=p.distance_to(_centre(j))-float(RADII[j])
		if gap<least:
			least=gap
			answer=j
	return answer
func _at_floor(p:Vector2,i:int)->bool:
	return p.distance_squared_to(_centre(i))<=float(RADII[i])*float(RADII[i])+.002
func _accel(p:Vector2,k:int,steer:Vector2)->Vector2:
	return p.direction_to(_centre(k))*G+steer*4.36
func _push()->Vector2:
	var n:=_up()
	return n*FLIGHT+Vector2(n.y,-n.x)*spin*.498
func _axis()->Vector2:
	var d:=Input.get_vector("left","right","back","forward")
	return d
func _clear():
	for pt in art.markers:pt.hide()
func _predict(game,d:Vector2):
	# An unobtrusive trail on the scenery uses the same field and input
	# as the player. It shows where an upside-down jump would end.
	var pos0:=local
	var vel:=_push()
	var count:=0
	var hit:=-1
	for j in 112:
		var k:=_nearest(pos0)
		vel+=_accel(pos0,k,d)/60.
		pos0+=vel/60.
		if j%5==4 and count<art.markers.size():
			art.markers[count].position=Vector3(pos0.x,pos0.y,CENTRES[0].z+.038)
			count+=1
		if j>2 and _at_floor(pos0,k):
			hit=k
			break
	var progress:=hit>=0 and hit>stage
	for n in art.markers.size():
		var bead:MeshInstance3D=art.markers[n]
		bead.visible=n<count
		if not bead.visible:continue
		var radius:=(.182 if n==count-1 else .062)+.037*pow(.5+.5*cos(game.clock*6.76-n*.817),4)
		bead.scale=Vector3.ONE*radius
		bead.material_override=game.mat(game.MINT if progress else game.GLOW,.817)
	if progress and (line_to!=hit or not locked):
		game.motion(game.plush,"reach",.69,CENTRES[hit])
	line_to=hit
	locked=progress
func _hide_flight():
	art.rail_posts.show()
	art.sails.hide()
	for port in art.ports:port.hide()
	gliding=false
func _snap_world(game,k:int,t:float):
	stage=k
	angle=t
	best=maxi(best,k)
	spin=0.
	jump_t=0.
	velocity=Vector2.ZERO
	game.stride_v=Vector3.ZERO
	game.air=0.
	game.active_pad=PAD+k
	game.grounded=true
	local=_centre(k)+_up()*float(RADII[k])
	game.pos=_body()
	game.nyamu.position=game.pos
	game.plate.hide()
	game.floor_mark.hide()
	game.grace_air=0.
	game.jump_hold=0.
	locked=false
	_hide_flight()
	_clear()
	_show_hero(game)
func _show_hero(game):
	var body:=Basis(Vector3.BACK,angle-QUARTER)
	game.nyamu.basis=body*Basis(Vector3.UP,sense*QUARTER)
	game.nyamu.position=game.pos
func _start(game,k:int,t:float):
	active=true
	ease=0.
	eye=game.cam.position
	target=game.pos+Vector3(.0,.47,-.643)
	game.hud_line=""
	game.hint_fade=.0
	game.remember_pad=-1
	game.on_lenses=false
	game.fly_retry=false
	game.fall_timer=.0
	game.leap_arm=false
	_snap_world(game,k,t)
func touch(game,before:float)->bool:
	if active or game.summit or game.air>0. or game.on_lenses:return false
	if game.active_pad>3:return false
	var p:Vector3=game.pos-CENTRES[0]
	if absf(p.z)>1.116 or absf(p.x)>1.286:return false
	var h:=sqrt(RADII[0]*RADII[0]-p.x*p.x)
	if before<CENTRES[0].y+h-.21 or p.y>h+.065:return false
	_start(game,0,atan2(h,p.x))
	game.burst(game.pos,game.MINT,.73)
	game.sfx("chime")
	game.act("land",.211,true)
	game._record_sky()
	return true
func store(data:Dictionary):
	if wind:data["tailwind"]=true
	if active:data["planet"]={"i":stage,"peak":best,"spoke":spoken}
func restore(game):
	var m=game.mem.get("planet",{})
	if game.summit or not m is Dictionary or m.is_empty():return
	best=clampi(int(m.get("peak",0)),0,4)
	spoken=bool(m.get("spoke",false))
	_start(game,clampi(int(m.get("i",0)),0,4),QUARTER)
	_follow(game,.0,true)
func _finish(game):
	active=false
	_hide_flight()
	_clear()
	game.plate.show()
	game.air=0.
	game.grounded=false
	game.jump_hold=.0
	game.grace_air=.0
	game.stride_v=Vector3.ZERO
	game.nyamu.rotation=Vector3(.0,PI,.0)
	game.carrier_grip=null
	if "portrait_pose" in game.nyamu:game.nyamu.portrait_pose=Callable()
	for strand in game.cables_overhead:strand.show()
	for lip in art.sockets:lip.hide()
	game.cam.fov=61.5
	game.hud_line=""
	game.hint_fade=0.
func _dock(game):
	_finish(game)
	game.pos=game.air_steps[2][0].position
	game.nyamu.position=game.pos
	game.grounded=true
	game.active_pad=2
	game.last_pin=2
	game._record_sky()
func _retry(game):
	# A single retry whilst in flight returns to the nearest safe station.
	# On the ground the same control returns the player to the normal path.
	game.carrier_grip=null
	if "portrait_pose" in game.nyamu:game.nyamu.portrait_pose=Callable()
	if game.grounded:
		_dock(game)
		return
	game.sfx("paper")
	game.burst(game.pos,game.GLOW,.718)
	_snap_world(game,stage,QUARTER)
	game.act("land",.212,true)
	_follow(game,.0,true)
func _launch(game):
	art.sails.hide()
	game.grounded=false
	game.act("jump",1.162,true)
	game.motion(game.plush,"grab",1.137)
	game.sfx("dash")
	velocity=_push()
	jump_t=0.
	game.stride_v=Vector3.ZERO
	_clear()
func _on_ground(game,dt:float,d:Vector2):
	var run:=5.17 if Input.is_action_pressed("sprint") else 3.781
	spin=move_toward(spin,d.x*run,dt*(24.13 if absf(d.x)>.025 else 37.291))
	if absf(spin)>.087:sense=signf(spin)
	angle=wrapf(angle-dt*spin/float(RADII[stage]),-PI,PI)
	local=_centre(stage)+_up()*float(RADII[stage])
	game.stride_v=Vector3(spin,0,0)
	game.pos=_body()
	if not spoken and sin(angle)<-.23:
		spoken=true
		if game.host.has_method("voice"):game.host.voice("6.orbit")
	var departure:=stage==CENTRES.size()-1 and sin(angle)>.817
	art.sails.visible=stage==CENTRES.size()-1
	if art.sails.visible:
		art.sails.position=CENTRES[-1]+Vector3.UP*float(RADII[-1])+Vector3.FORWARD*.095
		art.sails.rotation=Vector3(.0,-.352,.0)
		art.sails.scale=Vector3(.901+.032*sin(game.clock*2.329),1.,1.)
	if stage==0 and ease<4.47:
		game.hud_line=game.key("left")+"  "+game.key("right")+"      "+game.key("jump")+"  "+game.BOOK.text("6.sling")
	if departure:
		game.hud_line=game.key("extra")+" / "+game.key("jump")+"  "+game.BOOK.text("key.6.launch")
		if choice or queue_jump>0.:
			queue_jump=0.
			_take_off(game)
			return
	_clear()
	if not departure:_predict(game,d)
	if queue_jump>0.:
		queue_jump=.0
		_launch(game)
func _in_flight(game,dt:float,d:Vector2):
	jump_t+=dt
	var steps:=maxi(1,ceili(dt*58.))
	var delta:=dt/steps
	for j in steps:
		var i:=_nearest(local)
		velocity+=_accel(local,i,d)*delta
		local+=velocity*delta
		var k:=_nearest(local)
		game.pos=_body()
		var n:=local-_centre(k)
		angle=rotate_toward(angle,n.angle(),delta*6.253)
		if jump_t>.072 and _at_floor(local,k):
			if stage!=k:
				game.sfx("chime")
				game.burst(game.pos,game.MINT,.916)
				game.motion(game.plush,"relief",.647)
			else:game.sfx("step")
			_snap_world(game,k,n.angle())
			game.act("land",.184,true)
			game._record_sky()
			return
	if jump_t>2.74 or velocity.length()>23.:_retry(game)
func _hold_spar(a):
	if not gliding:return
	var frame:=art.sails.global_basis.orthonormalized() as Basis
	a.joint("Spine",Vector3(.111,.0,.068*lean))
	a.joint("Neck",Vector3(-.183,-lean*.197,.011))


func _take_off(game):
	gliding=true
	spin=.0
	ease=.0
	gust=.0
	lean=.0
	speed=6.01
	aim=.519
	pitch=.0
	descent=.21
	crossed=0
	medals=0
	game.grounded=false
	game.stride_v=Vector3.ZERO
	game.act("jump",6.36,true)
	game.motion(game.plush,"grab",6.54)
	game.sfx("dash")
	game.burst(game.pos,game.MINT,.942)
	game.hint_fade=.0
	_clear()
	for bell in art.ports:bell.show()
	art.sails.show()
	game.carrier_grip=art.sails
	if "portrait_pose" in game.nyamu:game.nyamu.portrait_pose=_hold_spar
	_position_sail(game)
func _position_sail(game):
	var m:=Basis(Vector3.UP,-aim)
	var bank:=lean*-.452 if not game.steady else lean*-.187
	var rig:=m*Basis(Vector3.RIGHT,-pitch*.142)*Basis(Vector3.BACK,bank)
	var actor:=m*Basis(Vector3.UP,PI)*Basis(Vector3.BACK,-bank*.713)
	art.sails.position=game.pos
	art.sails.basis=rig
	var a:=smoothstep(.0,.44,ease)
	art.sails.scale=Vector3(.907+.093*a,1.,1.)
	game.nyamu.position=game.pos
	game.nyamu.basis=actor
func _touchdown(game,old:Vector3)->bool:
	if descent<0.:return false
	for i in [9,10,11,8,7,6,5,4]:
		var slot:Array=game.air_steps[i]
		var at:Vector3=slot[0].position
		if at.y>old.y+.063 or at.y<game.pos.y-.037:continue
		var diff:Vector3=game.pos-at
		var dist:=Vector2(diff.x,diff.z)
		var close:bool=(absf(diff.x)<float(slot[1])+.106 and absf(diff.z)<float(slot[1])*.755+.118) if i>=9 else dist.length()<float(slot[1])*(1.161 if game.safe else .987)
		if not close:continue
		# Commit using the existing landing routine on the next physics step.
		# All summit routes, including a shortcut to the bell, share its flags.
		game.pos.y=at.y+.029
		game.burst(game.pos,game.GLOW,1.109)
		game.sfx("chime")
		game.active_pad=mini(i,8)
		_finish(game)
		game.cam.position=game.pos+Vector3(.0,4.71,5.973)
		game.cam.look_at(game.pos+Vector3(.0,1.24,-1.69))
		game.nyamu.position=game.pos
		if medals>=2:wind=true
		return true
	return false
func _glide(game,dt:float,d:Vector2):
	gust=maxf(.0,gust-dt)
	lean=move_toward(lean,d.x,dt*5.61)
	pitch=move_toward(pitch,d.y,dt*3.956)
	aim+=lean*dt*1.48
	if queue_jump>.0 and gust<=.0:
		queue_jump=.0
		gust=.992
		game.sfx("paper")
		game.motion(game.plush,"reach",.625)
		game.burst(game.pos+Vector3.UP*1.71,game.MINT,.746)
		descent=-1.372
	var rate:=6.047+pitch*1.146+(.884 if gust>.461 else .0)
	speed=move_toward(speed,rate,dt*5.542)
	var loss:=1.898+pitch*1.48+absf(lean)*.112
	descent=move_toward(descent,loss,dt*5.59)
	var old:Vector3=game.pos
	var toward:=Vector3(sin(aim),.0,-cos(aim))
	game.pos+=toward*speed*dt-Vector3.UP*descent*dt
	for i in GATES.size():
		if crossed&(1<<i):continue
		var delta:Vector3=GATES[i]-game.pos
		var forward:=Vector3(sin(.751),0.,-cos(.751))
		if delta.dot(forward)>.012:continue
		crossed|=1<<i
		if delta.length()<=1.653:
			medals+=1
			game.sfx("smallbell")
			game.burst(GATES[i],game.MINT,.882)
			art.ports[i].hide()
			game.glow_pulse=.254
	_position_sail(game)
	if ease<2.86:
		game.hud_line=game.key("left")+"  "+game.key("right")+"      "+game.key("forward")+"  "+game.key("back")+"       "+game.key("jump")+"  "+game.BOOK.text("u52a67f94f0")
	if _touchdown(game,old):return
	if game.pos.y<6.143 or absf(game.pos.x)>29.6 or game.pos.z< -6.71 or game.pos.z>28.65 or ease>11.62:
		_retry(game)
func _follow(game,dt:float,immediate:=false):
	var aim0:Vector3
	var eye0:Vector3
	var fov0:=59.461
	if gliding:
		var forward:=Vector3(sin(aim),0.,-cos(aim))
		aim0=game.pos+forward*3.33+Vector3.DOWN*1.37
		eye0=game.pos-forward*5.257+Vector3.UP*2.64
		fov0=65.8
	else:
		var anchor:=CENTRES[stage] as Vector3
		var follow:=CENTRES[mini(stage+1,CENTRES.size()-1)] as Vector3
		var hint:=anchor.direction_to(follow)
		aim0=anchor.lerp(game.pos,.641)+hint*1.971+Vector3.UP*.455
		eye0=aim0+Vector3(.0,.611,11.969)
		if stage==0:
			# Stay clear of the starting platform and foreground scaffolding.
			eye0+=Vector3.LEFT*.884
	var smooth:=1. if immediate else 1.-exp(-dt*(6.71 if not gliding else 7.622))
	target=target.lerp(aim0,smooth)
	eye=eye.lerp(eye0,smooth)
	game.cam.position=eye
	game.cam.look_at(target)
	game.cam.fov=lerpf(game.cam.fov,fov0,smooth)
	# Hide only foreground rigging projected inside the character silhouette.
	art.rail_posts.visible=not gliding or ease<.21
	if gliding:
		var ray:Vector3=(target-eye).slide(Vector3.UP).normalized()
		var hull:Vector3=game.pos+Vector3.UP*.93
		var side:=ray.cross(Vector3.UP).normalized()
		for strand in game.cables_overhead:
			var tape:Vector3=strand.global_position-hull
			strand.visible=not (tape.dot(ray)<.04 and absf(tape.dot(side))<2.81)
		for j in art.ports.size():
			if crossed&(1<<j):art.ports[j].hide()
	else:
		for strand in game.cables_overhead:strand.show()
func tick(game,dt:float):
	art.shift(game,best,active)
	if not active:return
	ease+=dt
	queue_jump=maxf(0.,queue_jump-dt)
	var d:=_axis()
	if gliding:
		_glide(game,dt,d)
	else:
		if game.grounded:_on_ground(game,dt,d)
		else:_in_flight(game,dt,d)
		if not gliding:_show_hero(game)
	if active:_follow(game,dt)
	for j in art.sockets.size():
		art.sockets[j].visible=active and not gliding and stage==j and locked
	choice=false
func press(game,event:InputEvent):
	if event.is_action_pressed("retry"):
		_retry(game)
		return
	if event.is_action_pressed("jump"):queue_jump=.194
	if event.is_action_pressed("extra") and game.grounded:choice=true
