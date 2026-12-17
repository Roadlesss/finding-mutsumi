extends "res://episodes/moss/forest.gd"

const HANDS:=preload("res://actors/hands.gd")
const CENTER:=Vector3(0.,.845,-.36)
const SEAT:=CENTER+Vector3(0.,.289,0.)
const DROP:=Vector3(2.35,.989,-.271)
const EYE:=1.526
enum {LISTEN,OPEN,CARRY,CAST}
var stage:=LISTEN
var palm_focus:=.0
var warm_delay:=-1.
var echo:Node3D
var listening_record:=false
var little
var anchor:Node3D
var glove:MeshInstance3D
var glass:Node3D
var key:Node3D
var rollers:=[]
var wheels:=[]
var octave:=[]
var notes:=[]
var carriages:=[]
var smoke:CPUParticles3D
var track:=3.82
var speed:=.21
var steam:=.0
var desk:Node3D
var yaw:=.0
var pitch:=-.176
var feet:=Vector3(.073,.0,1.41)
var velocity:=Vector3.ZERO
var walking:=.0
var crouched:=.0
var scope:=.0
var touch:=.0
var waiting:=.0
var remind:=.0
var look_time:=.0
var beat:=-1
var chime:=.0
var start_pose:=Transform3D.IDENTITY
var dropped:=false
var catnap:=.0
var show_drop:=false
var soft:=false
var bounds:=[]

func enter(_game,data:Dictionary):
	soft=host.controls.prefs.reduced
	weather()
	walls(4.8,-4.8,.0)
	lamp(Vector3(-.31,1.63,.12),.41,1.41,"ffe1a3")
	lamp(Vector3(2.4,1.58,-.38),.61,1.68,"ffd983")
	nook(Vector3(2.64,0,-4.47))
	nook(Vector3(-2.64,0,-4.48),1.,false)
	make("Chair",Vector3(-2.77,0,-1.23),.71,1.26)
	make("Table",Vector3(-3.72,0,1.28),PI*.5,1.03)
	make("Pot",Vector3(-3.72,.876,1.22),.73,1.54)
	make("Cup",Vector3(-3.37,.87,.48),1.11,1.18)
	make("Cup",Vector3(-3.39,.87,1.77),.48,1.28)
	make("Lamp",Vector3(-3.72,.87,2.14),.41,1.51)
	lamp(Vector3(-3.71,1.49,2.14),.51,1.69)
	for i in 4:
		make(BOOKS[i%3],Vector3(-2.17,.16*(i+1),-.38),.2*i,1.02)
	make("Lamp",Vector3(-2.10,.65,-.38),.0,1.57)
	lamp(Vector3(-2.10,1.4,-.38),.84,2.61)
	for r in 3:
		make("Library",Vector3(-2.7+2.69*r,.0,4.56),PI)
		var n:=make("Lantern",Vector3(-2.7+2.69*r,3.28,-2.06))
		sway.append(n)
	for i in 12:
		flora(Vector3(-1.7+i*.3,.017,-1.27),.76+i*.034,i%3==0)
	for i in range(8):
		flora(Vector3(3.43,.017,-1.54+i*.39),.91,i%3==0)
	for i in 5:
		flora(Vector3(-1.74,.04,-.79+i*.41),.79,i%2==0)
	make("Table",Vector3(0,.0,-.36))
	shadow(self,Vector3(.0,.003,-.36),Vector2(3.8,2.4))
	desk=make("Jewellery",CENTER)
	make("Railway",Vector3(0,.846,-.36))
	shadow(self,CENTER+Vector3.UP*.002,Vector2(1.63,.89))
	glass=make("Cloche",CENTER+Vector3.UP*.274)
	key=make("Windup",CENTER+Vector3(.452,.124,.298),-.61)
	for s in [-1.,1.]:
		rollers.append(make("Combs",CENTER+Vector3(s*.331,.319,.0)))
		wheels.append(make("Windup",CENTER+Vector3(s*.331,.319,.19)))
		if s<.0:continue
		bloom("Daisy" if s<0. else "Buttercup",CENTER+Vector3(s*.779,.161,.033),.65,s,.71,.146)
		make("Clover",CENTER+Vector3(s*.804,.026,.066),s,1.13)
		make("Toadstool",CENTER+Vector3(s*.863,.022,-.168),s,.51)
		make("Fern",CENTER+Vector3(s*.621,.0,-.123),s,1.1)
	for i in 4:
		carriages.append(make("Locomotive" if i==0 else "Carriage",Vector3.ZERO,0.,.87))
	smoke=CPUParticles3D.new()
	smoke.mesh=masters["Petal"]
	smoke.amount=32
	smoke.lifetime=1.31
	smoke.local_coords=false
	smoke.direction=Vector3.UP
	smoke.spread=28.
	smoke.gravity=Vector3(.067,.12,.01)
	smoke.initial_velocity_min=.11
	smoke.initial_velocity_max=.21
	smoke.angular_velocity_max=34.
	smoke.angle_max=84.
	smoke.scale_amount_min=.16
	smoke.scale_amount_max=.59
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carriages[0].add_child(smoke)
	smoke.position=Vector3(.075,.2,.0)
	var body:=make("Keyboard",Vector3(2.35,.983,-.36),.0,.837)
	body.scale.y=(.983+.0035)/1.19
	make("Harp",Vector3(2.35,.991,-.89),.0,.835)
	for j in 9:
		var x:=2.35+(j-4)*.19
		octave.append(make("Key",Vector3(x,.984,-.76),.0,.837))
		notes.append(.0)
		if j in [0,1,3,4,5,7]:make("Black",Vector3(x+.095,.985,-.76),0.,.837)
	shadow(self,Vector3(2.35,.003,-.37),Vector2(2.46,1.79))
	arch(Vector3(2.35,.97,-.76),0.,.79)
	for j in 5:
		var x:=2.34+j*.162-.31
		wing(Vector3(x,1.29+sin(j)*.18,-.45),.71)
	wing(Vector3(-.5,1.24,.022),.66)
	wing(Vector3(.39,1.51,-.35),.69)
	season()
	bounds=[
		Rect2(-1.51,-1.26,3.02,1.78),Rect2(1.1,-1.07,2.54,1.4),
		Rect2(-3.61,-2.1,1.53,2.43),Rect2(-2.54,-.9,.74,1.03),
		Rect2(-4.68,-.27,1.91,3.09),Rect2(1.46,-4.79,2.77,2.52),
		Rect2(-3.72,-4.79,2.29,1.29),Rect2(3.21,-1.81,.7,3.54)]
	little=host.host.actor("plush")
	add_child(little)
	little.position=SEAT
	if little.has_method("set_gel"):little.set_gel(Color("fff6db"),1.09)
	host.host.perform(little,"wave",2.71,host.cam.global_position)
	anchor=branch()
	var palm:=branch(Vector3(.012,-.012,.024),1.0,anchor)
	palm.rotation=Vector3(.16,.46,-.12)
	glove=HANDS.install(palm,"cradle",.00095,1.02)
	anchor.visible=false
	if bool(data.get("held",false)):
		stage=CARRY
		feet=Vector3(.31,.0,1.27)
		yaw=-.57
		touch=1.31
		anchor.visible=true
		glass.visible=false
		little.reparent(anchor,false)
		little.position=Vector3(.011,.007,-.012)
		little.rotation.y=-.318
	if stage==LISTEN:
		host.speak("4.arrival",4.26)
		echo=preload("res://episodes/moss/resonance.gd").new()
		add_child(echo)
		echo.setup(self,data)
	host.book.aim=true
	_camera(.0)
	_train(.0)

func look(delta:Vector2):
	if stage in [OPEN,CAST]:return
	yaw-=delta.x*(1.-scope*.57)
	pitch=clampf(pitch-delta.y*(1.-scope*.57),-1.32,1.31)

func _move(dt:float,axes:Vector2):
	var h:=Vector3(axes.x,0,axes.y).rotated(Vector3.UP,yaw)
	if stage in [OPEN,CAST]:h=Vector3.ZERO
	var sprint:=Input.is_action_pressed("sprint")
	var speed_m:=2.83 if sprint else 1.75
	velocity=velocity.move_toward(h*speed_m*(1.-.54*crouched)*(1.-.57*scope),dt*12.6)
	var old:=feet
	for axis in [0,2]:
		feet[axis]+=velocity[axis]*dt
		for r in bounds:
			if r.has_point(Vector2(feet.x,feet.z)):
				feet[axis]=old[axis]
				break
	feet.x=clampf(feet.x,-4.03,4.01)
	feet.z=clampf(feet.z,-3.66,3.13)
	walking+=feet.distance_to(old)*4.72
	crouched=lerpf(crouched,1. if Input.is_action_pressed("crouch") else .0,1.-exp(-dt*13.))
	scope=lerpf(scope,1. if Input.is_action_pressed("lens") and stage==LISTEN else .0,1.-exp(-dt*13.))

func _camera(dt:float):
	var c:Camera3D=host.cam
	var amplitude:=minf(1.,velocity.length())*(.0 if soft else float(host.controls.prefs.bob))*(1.-scope)
	c.position=feet+Vector3(.0,EYE-crouched*.39+sin(walking*2.)*.017*amplitude,.0)
	if stage==OPEN or stage==CAST:
		var prop:Vector3=SEAT if stage==OPEN else DROP
		var offset:=Vector3(c.position.x-prop.x,.0,c.position.z-prop.z)
		var push:=smoothstep(.0,.33,touch)*(1.-smoothstep(.56,1.15,touch)) if stage==OPEN else smoothstep(.0,.53,touch)
		c.position=c.position.lerp(prop+offset.limit_length(.55)+Vector3.UP*.31,push)
	c.rotation=Vector3(pitch,yaw,sin(walking)*.01*amplitude)
	if stage==OPEN:
		palm_focus=smoothstep(.414,1.157,touch)
	elif stage==CARRY:
		palm_focus=move_toward(palm_focus,.0,dt*(.583 if warm_delay<.0 else .0))
	else:
		palm_focus=.0
	var portrait:=smoothstep(.0,1.,palm_focus)
	c.fov=lerpf(lerpf(61.,29.,scope),48. if soft else 34.,portrait)
	if "gaze" in little:little.gaze=c.global_position
	if stage in [OPEN,CAST]:
		var goal:Vector3=SEAT+Vector3.UP*.09 if stage==OPEN else DROP+Vector3.UP*.194
		var toward:=goal-c.position
		var target_yaw:=atan2(-toward.x,-toward.z)
		var target_pitch:=atan2(toward.y,Vector2(toward.x,toward.z).length())
		yaw=lerp_angle(yaw,target_yaw,1.-exp(-dt*6.))
		pitch=lerp_angle(pitch,target_pitch,1.-exp(-dt*6.))

func _train(dt:float):
	steam=maxf(.0,steam-dt)
	speed=lerpf(speed,.68 if steam>.0 else .163,1.-exp(-dt*4.1))
	track+=dt*speed
	for i in carriages.size():
		var t:float=track-i*.213
		var n:Node3D=carriages[i]
		n.position=Vector3(1.038*cos(t),.866,-.36-.531*sin(t))
		n.rotation.y=atan2(.531*cos(t),-1.038*sin(t))
	for i in rollers.size():
		rollers[i].rotation.z+=dt*speed*(8.6 if i==0 else -8.6)
		wheels[i].rotation.z-=dt*speed*(5.71 if i==0 else -5.71)
	key.rotation.z+=dt*(.41+speed*4.11)
	for j in notes.size():
		notes[j]=maxf(.0,notes[j]-dt*4.1)
		octave[j].rotation.x=sin(notes[j]*PI)*.079

func _raise():
	stage=OPEN
	touch=.0
	steam=2.15
	anchor.visible=true
	host.host.perform(little,"reach",1.014,host.cam.position)
	host.host.sfx("bell")
	host.book.pop()
	puff(SEAT,42,.69)
	if is_instance_valid(echo):echo.queue_free()
	listening_record=false

func _pickup(dt:float):
	var portrait:=smoothstep(.0,1.,palm_focus)
	var over_hand:=Vector3(.115,-.124,-.446).lerp(Vector3(.024,-.107,-.463),portrait)
	var end:Transform3D=host.cam.global_transform*Transform3D(Basis.IDENTITY,over_hand)
	if stage==OPEN:
		touch+=dt
		var lift:=smoothstep(.0,.41,touch)
		glass.position=CENTER+Vector3(-.42*smoothstep(.29,.89,touch),.274+.61*lift,-.39*smoothstep(.29,.79,touch))
		glass.rotation.z=.22*lift
		glass.scale=Vector3.ONE*(1.-.994*smoothstep(.43,.86,touch))
		glass.visible=touch<.86
		var advance:=smoothstep(.0,.46,touch)
		var pickup:=smoothstep(.46,1.157,touch)
		# Lift the wrist above the brass edge while the palm is at the
		# music box. A downward-pointing cuff would disappear into its lid.
		var turn:=Basis(Vector3.UP,-.42)*Basis(Vector3.RIGHT,-.378)
		var base:=Transform3D(turn,SEAT+Vector3(.021,.053,.146))
		var from:Transform3D=host.cam.global_transform*Transform3D(Basis.IDENTITY,Vector3(.23,-.42,-.24))
		anchor.global_transform=from.interpolate_with(base,advance).interpolate_with(end,pickup)
		anchor.position.y+=.082*sin(PI*pickup)+.123*sin(PI*advance)
		var hand:=anchor.to_global(Vector3(.011,.007,-.012))
		var jump:=smoothstep(.28,.56,touch)
		little.global_position=SEAT.lerp(hand,jump)+Vector3.UP*.099*sin(jump*PI)
		little.quaternion=Quaternion.IDENTITY.slerp(anchor.global_basis.orthonormalized().get_rotation_quaternion()*Quaternion(Vector3.UP,-.318),jump)
		if glove:glove.set_blend_shape_value(0,smoothstep(.31,.76,touch))
		if touch>=1.157:
			little.reparent(anchor,false)
			little.position=Vector3(.011,.007,-.012)
			little.rotation=Vector3(.0,-.318,.0)
			stage=CARRY
			host.host.mark("met:mutsumi")
			host.save({"held":true})
			warm_delay=.35
			host.book.burst(host.cam.unproject_position(anchor.position),23,true)
			puff(anchor.position,18,.24)
			catnap=3.6
	elif stage==CARRY:
		if warm_delay>=.0:
			warm_delay-=dt
			if warm_delay<.0:
				host.host.perform(little,"talk",2.17,host.cam.position)
				host.speak("4.little",2.72)
		catnap-=dt
		if catnap<=.0:
			host.host.perform(little,"wave" if beat%2==0 else "nod",1.12,host.cam.position)
			catnap=4.36
			beat+=1
		anchor.global_transform=end
		anchor.translate_object_local(Vector3(.004*sin(walking),.004*sin(walking*2.)+.003*sin(time*3.27),.004*cos(walking*2.)))
		if glove:glove.set_blend_shape_value(0,.764+.083*sin(time*3.))
	elif stage==CAST:
		touch+=dt
		var p:=smoothstep(.07,.683,touch)
		var side:=Basis.from_euler(Vector3(.0,yaw-.362,.0))*Basis(Vector3.RIGHT,-.301)
		var goal:=Transform3D(side,DROP+Vector3(.075,.057,.104))
		anchor.global_transform=start_pose.interpolate_with(goal,p)
		anchor.position.y+=.061*sin(PI*p)
		var cast:=smoothstep(.64,.97,touch)
		little.global_position=anchor.to_global(Vector3(.011,.007,-.012)).lerp(DROP,cast)+Vector3.UP*.116*sin(cast*PI)
		var riding:=anchor.global_basis.orthonormalized().get_rotation_quaternion()*Quaternion(Vector3.UP,-.318)
		little.quaternion=riding.slerp(Quaternion(Vector3.UP,PI),cast)
		var bail:=smoothstep(.697,.938,touch)
		anchor.position+=Vector3(.085*bail,.019*sin(PI*bail)-.319*smoothstep(.904,1.139,touch),.347*bail)
		if glove:glove.set_blend_shape_value(0,.87*(1.-cast))
		if touch>.967 and not dropped:
			dropped=true
			host.note(4)
			notes[4]=1.
			puff(DROP,33,.63)
			host.host.perform(little,"clap",.64)
		if touch>1.24:host.next()

func spot()->String:
	if stage==CARRY:return "04-3"
	if stage==LISTEN and host.facing(SEAT+Vector3.UP*.096,.85):return "04-1"
	return ""

func _interact():
	var target:Vector3=SEAT+Vector3.UP*.096 if stage==LISTEN else DROP
	var d:float=host.cam.global_position.distance_to(target)
	var reach:bool=d<1.64 or d<2.54 and host.facing(target,.63)
	var click:bool=host.press("action") or host.press("extra")
	var focus:bool=not spot().is_empty()
	host.book.nearby=reach
	host.book.vanishing=scope>.24 or stage in [OPEN,CAST]
	if stage in [OPEN,CAST]:
		host.point(Vector3.INF)
		return
	host.point(target+Vector3.UP*(.225 if stage==LISTEN else .135))
	if stage in [LISTEN,CARRY]:
		listening_record=echo.facing_horn()
		if listening_record:
			host.point(echo.hint)
			host.book.callout("4.jukebox_tip",["action"],1)
			if click:
				echo.toggle()
				host.book.used()
			elif host.press("photo"):preload("res://actors/shutter.gd").take(host.host)
			return
		if stage==LISTEN and not echo.ready_to_open and echo.paused:host.point(echo.hint)
	var toy:Vector3=carriages[0].position+Vector3.UP*.096
	if click and host.facing(toy,.9976) and host.cam.position.distance_to(toy)<2.91 and not host.facing(target,.991):
		host.book.used()
		steam=4.23
		host.host.sfx("rail")
		host.note(8)
		puff(toy,22,.46)
		host.book.burst(host.cam.unproject_position(toy))
		return
	# Approach the keyboard before offering the put-down action. The photo
	# spot, including a carried doll, can stay valid outside arm's reach.
	if not reach:
		if host.press("action") or host.press("photo"):
			if focus:host.photo(spot())
			else:preload("res://actors/shutter.gd").take(host.host)
			return
		host.book.callout("",[],1)
		return
	if stage==LISTEN:
		if echo.ready_to_open:host.book.callout("key.4.clasp",["action"],1)
		elif echo.paused:host.book.callout("",[],1)
		else:host.book.callout("key.4.echo",["action"],1)
		if host.press("photo"):
			if focus:host.photo(spot())
			else:preload("res://actors/shutter.gd").take(host.host)
		elif click and reach and host.facing(target,.93):
			if echo.ready_to_open:
				host.book.used()
				_raise()
			elif echo.strike():host.book.used()
	elif stage==CARRY:
		host.book.callout("4.setdown",["action","photo"],2)
		if host.press("photo"):host.photo(spot())
		elif click and reach:
			host.book.used()
			stage=CAST
			start_pose=anchor.global_transform
			little.reparent(self,true)
			host.host.perform(little,"wave",.91,host.cam.position)
			touch=.0
			host.host.sfx("paper")
			host.book.pop()

func tick(dt:float,axis:Vector2):
	if stage==LISTEN:echo.tick(dt)
	_move(dt,axis)
	_camera(dt)
	_train(dt)
	_pickup(dt)
	_interact()
	if host.press("retry"):
		feet=Vector3(.1,.0,1.4)
		yaw=-.47 if stage==CARRY else 0.
		pitch=-.26

