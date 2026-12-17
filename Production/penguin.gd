extends Node3D

# Cabinet faces the centre aisle. The bird's local origin is between its feet.
const BASE := Vector3(3.045,1.8,17.19)
const INK := "172a43"
const BLUE := "244968"
const IVY := "28756a"
const CREAM := "fff0cf"
const GOLD := "efb84d"
const HONEY := "ffde72"
const RED := "e4444d"
const RIM := "8d5427"
const HOP := .46
const CALL := HOP * 9.0
enum State { TILTED, OPENING, WAITING, HELD, FLYING, CALLING, REST }
var game
var held := false
var catcher:Node3D
var palm:MeshInstance3D
var keylight:OmniLight3D
var toss_age:=0.
var propscale:=.469
var lure := Vector3.ZERO
var lure_time := 0.0

var _state := State.TILTED
var _cab:Node3D
var _door:Node3D
var _handle:Node3D
var _take:Node3D
var _toy:Node3D
var _wings:Array[Node3D] = []
var _rollers:Array[Node3D] = []
var _key:Node3D
var _jaw:Node3D
var _ribbon:Node3D
var _puff:Node3D
var _rings:Array[Node3D] = []
var _dust:Array[Node3D] = []
var _vel := Vector3.ZERO
var _age := 0.0
var _hop_idx := -1
var _angle := 0.0
var _sweep := PhysicsShapeQueryParameters3D.new()

func _group(p:Node3D, pos:Vector3)->Node3D:
	var n:=Node3D.new()
	p.add_child(n)
	n.position=pos
	return n

func _box(p:Node3D,pos:Vector3,size:Vector3,color:String,light:=0.0)->MeshInstance3D:
	return game.box(p,pos,size,color,false,light)

func _mesh(p:Node3D,m:Mesh,pos:Vector3,col:String,light:=0.0)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=m
	n.material_override=game.trim_stock(col,light)
	p.add_child(n)
	n.position=pos
	return n

func _oval(p:Node3D,at:Vector3,span:Vector3,col:String,light:=0.0)->MeshInstance3D:
	var m:=SphereMesh.new()
	m.radial_segments=20
	m.rings=11
	var n:=_mesh(p,m,at,col,light)
	n.scale=span
	return n

func _loop(p:Node3D,at:Vector3,r:float,width:float,col:String,light:=0.0)->MeshInstance3D:
	var m:=TorusMesh.new()
	m.rings=36
	m.ring_segments=6
	m.outer_radius=r
	m.inner_radius=r-width
	return _mesh(p,m,at,col,light)

func _cabinet():
	var root:=_group(self,BASE)
	root.rotation.y=-PI*.5
	# A fixed hull keeps the cabinet out of the running lane while it rights itself.
	var hull:MeshInstance3D=game.box(root,Vector3(0,1.10,0),Vector3(.98,2.19,.53),INK,true)
	hull.visible=false
	_cab=_group(root,Vector3.ZERO)
	_cab.rotation=Vector3(.119,0,-.043)
	preload("res://prologue/joinery.gd").put(_cab,"Display")
	for i in 5:
		_box(_cab,Vector3(0,1.83-i*.062,.23),Vector3(.41 if i<4 else .25,.013,.008),"b89157")
	for s in [-1,1]:
		_box(_cab,Vector3(s*.041,1.876,.247),Vector3(.066,.182,.015),RED).rotation.z=s*.25
		_box(_cab,Vector3(s*.181,1.51,.24),Vector3(.083,.048,.012),IVY)
	_oval(_cab,Vector3(0,1.956,.255),Vector3(.221,.221,.036),RIM)
	_oval(_cab,Vector3(0,1.956,.268),Vector3(.191,.191,.04),HONEY,.26)
	_box(_cab,Vector3(0,1.956,.295),Vector3(.081,.081,.013),GOLD).rotation.z=PI*.25
	_door=_group(_cab,Vector3(0,.75,.266))
	preload("res://prologue/joinery.gd").put(_door,"Flap")
	_handle=_group(_door,Vector3(0,.222,.034))
	var lever:=_group(_door,_handle.position)
	_loop(lever,Vector3(0,0,.029),.101,.029,HONEY,.95).rotation.x=PI*.5
	_oval(lever,Vector3.ZERO,Vector3(.092,.092,.12),RED,.4)
	game.hot(_handle,Vector3(0,.225,.02),.72,_right,3.32)
	_box(_cab,Vector3(0,1.185,.264),Vector3(.82,.034,.04),GOLD,.22)
	_take=_group(_cab,Vector3(0,.985,.51))
	_take.visible=false
	game.hot(_take,Vector3.ZERO,.39,_grab,3.24)

func _bird():
	_toy=_group(self,Vector3.ZERO)
	_oval(_toy,Vector3(0,.194,0),Vector3(.303,.327,.255),INK)
	_oval(_toy,Vector3(0,.181,.057),Vector3(.251,.269,.175),CREAM,.11)
	_oval(_toy,Vector3(0,.337,.008),Vector3(.316,.263,.277),BLUE)
	# Split ivory eye mask and inset brass cap rivets.
	for s in [-1,1]:
		_oval(_toy,Vector3(s*.051,.332,.087),Vector3(.153,.168,.117),CREAM,.19)
		_oval(_toy,Vector3(s*.062,.347,.139),Vector3(.042,.055,.019),INK)
		_oval(_toy,Vector3(s*.056,.361,.148),Vector3(.011,.013,.007),"ffffff",1.05)
		_oval(_toy,Vector3(s*.094,.306,.123),Vector3(.042,.018,.009),"fd8070",.14)
		_oval(_toy,Vector3(s*.068,.033,.035),Vector3(.129,.062,.181),GOLD,.2)
		var wheel:=_group(_toy,Vector3(s*.112,.038,-.054))
		_rollers.append(wheel)
		_loop(wheel,Vector3.ZERO,.041,.015,INK).rotation.z=PI*.5
		_box(wheel,Vector3.ZERO,Vector3(.014,.061,.012),GOLD)
		_oval(wheel,Vector3(s*.009,0,0),Vector3(.015,.024,.024),HONEY)
		var wing:=_group(_toy,Vector3(s*.133,.235,0))
		_wings.append(wing)
		_oval(wing,Vector3(s*.024,-.08,0),Vector3(.061,.219,.119),BLUE)
		_oval(wing,Vector3(s*.019,0,0),Vector3(.035,.057,.057),GOLD)
		_oval(wing,Vector3(s*.023,-.14,.003),Vector3(.049,.084,.09),IVY)
	_oval(_toy,Vector3(0,.307,.145),Vector3(.101,.043,.092),HONEY,.3)
	_jaw=_group(_toy,Vector3(0,.296,.13))
	_oval(_jaw,Vector3(0,-.01,.029),Vector3(.092,.027,.079),"f2932e",.24)
	_oval(_jaw,Vector3(0,0,.025),Vector3(.074,.012,.064),"8d232a")
	_oval(_toy,Vector3(0,.246,.002),Vector3(.311,.061,.291),RED,.18)
	_ribbon=_group(_toy,Vector3(.12,.237,.083))
	_box(_ribbon,Vector3(0,-.053,0),Vector3(.053,.12,.024),RED,.16)
	_box(_ribbon,Vector3(0,-.089,.001),Vector3(.054,.016,.025),HONEY)
	for i in 2:
		_oval(_toy,Vector3(0,.197-.062*i,.146),Vector3(.023,.023,.014),RIM)
	# Double bow key on top, with a rotating spindle.
	_oval(_toy,Vector3(0,.459,-.011),Vector3(.082,.038,.082),RIM)
	_key=_group(_toy,Vector3(0,.47,-.011))
	_box(_key,Vector3(0,.022,0),Vector3(.022,.058,.022),GOLD)
	for s in [-1,1]:
		_loop(_key,Vector3(s*.029,.062,0),.037,.014,HONEY,.38).rotation.x=PI*.5
	_toy.visible=false

func _effects():
	_puff=_group(self,Vector3.ZERO)
	for i in 2:
		var ring:=_loop(_puff,Vector3.ZERO,1,.022 if i else .037,CREAM if i else HONEY,1.55)
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(ring)
	for i in 21:
		var n:=_box(_puff,Vector3.ZERO,Vector3(.033,.084,.032),CREAM if i%4 else HONEY,.95)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dust.append(n)
	_puff.visible=false

func setup(g):
	game=g
	var ball:=SphereShape3D.new()
	ball.radius=.135
	_sweep.shape=ball
	_sweep.collision_mask=1
	_sweep.exclude=[game.player.get_rid()]
	_cabinet()
	_bird()
	_effects()
	catcher=_group(game.cam,Vector3.ZERO)
	catcher.name="Support"
	palm=preload("res://actors/hands.gd").install(catcher,"support",.001,.629)
	keylight=OmniLight3D.new()
	catcher.add_child(keylight)
	keylight.position=Vector3(-.081,.171,.112)
	keylight.omni_range=.232
	keylight.light_energy=.079
	keylight.light_color=Color("9edbbf")
	keylight.light_cull_mask=1<<19
	keylight.add_to_group("task_light")
	catcher.hide()

func _right():
	if _state!=State.TILTED:return
	_handle.visible=false
	_state=State.OPENING
	_age=0
	game.sfx("click")
	game.flag("cabinet")

func _rack():
	_state=State.WAITING
	_take.position=Vector3(0,.985,.51)
	_take.visible=true
	_toy.visible=true
	_toy.global_transform=_cab.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,.776,.492))
	_toy.scale=Vector3.ONE*.84
	_age=0
	_pose(0)

func _grab():
	if _state!=State.WAITING and _state!=State.REST:return
	_take.visible=false
	_state=State.HELD
	held=true
	_age=0
	_hold()
	game.sfx("pickup")
	game.flag("penguin_take")

func _hand_layers(first_person:bool):
	for visual in _toy.find_children("*","MeshInstance3D",true,false):
		visual.layers=1<<19 if first_person else 1
		visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if first_person else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _hand_pose():
	catcher.visible=true
	var dim=game.cam.get_viewport().get_visible_rect().size
	var wide:float=clampf(dim.aspect()/1.77778,.63,1.23)
	var yaw=sin(_age*2.021)
	var lean:float=sin(game.stride*.48)*clampf(game.player.velocity.length()*.163,.0,1.)
	var f=tan(deg_to_rad(game.cam.fov*.5))/tan(deg_to_rad(36.))
	var ready:float=1.-smoothstep(.0,.273,_age)
	var drop:float=clampf((.497-toss_age)/.497,.0,1.) if toss_age>0. else .0
	var action:float=sin(drop*PI)
	catcher.position=Vector3((-.21+.009*lean)*wide*f,(-.14+.0035*yaw+.007*lean-.214*ready+.074*action-.167*drop)*f,-.347-.103*action)*propscale
	catcher.rotation=Vector3(.0+.031*yaw+.42*action,-.143,.059+.07*lean-.17*drop)
	catcher.scale=Vector3(-1.,1.,1.)*propscale
	if palm:palm.set_blend_shape_value(0,.837*(1.-drop))

func _hold():
	if not catcher.visible:_hand_layers(true)
	_hand_pose()
	_toy.global_transform=catcher.global_transform*Transform3D(Basis.from_euler(Vector3(.0,-.684,.0))*Basis.from_scale(Vector3(-.242,.242,.242)),Vector3(.006,.003,-.013))
	_pose(.11+.09*sin(_age*5.4))

func toss()->bool:
	if not held:return false
	held=false
	_hand_layers(false)
	toss_age=.497
	_state=State.FLYING
	_age=0
	var cam:Camera3D=game.cam
	var dir:Vector3=-cam.global_basis.z
	_vel=dir*8.1+Vector3.UP*2.9+cam.global_basis.x*.23
	_toy.global_position=cam.global_position+dir*.22-Vector3.UP*.18-cam.global_basis.x*.13
	_toy.scale=Vector3.ONE*.23
	_toy.rotation=Vector3.ZERO
	_angle=atan2(-dir.x,-dir.z)
	game.sfx("click")
	game.record("penguin_throw")
	return true

func _land(at:Vector3):
	lure=at
	_state=State.CALLING
	_age=0
	_hop_idx=-1
	_puff.global_position=lure
	_puff.visible=true
	lure_time=CALL
	_call()

func _flight(dt:float):
	var gravity:=Vector3.DOWN*17.8
	var motion:=_vel*dt+gravity*(.5*dt*dt)
	_vel+=gravity*dt
	var center:=_toy.global_position+Vector3.UP*.18
	_sweep.transform=Transform3D(Basis.IDENTITY,center)
	_sweep.motion=motion
	var world:=get_world_3d().direct_space_state
	var contacts:=world.cast_motion(_sweep)
	if contacts.size()==2 and contacts[0]<1.0:
		# Rest query needs a tiny overlap on the unsafe side of the sweep.
		var contact:=center+motion*contacts[1]+motion.normalized()*.005
		_sweep.transform=Transform3D(Basis.IDENTITY,contact)
		_sweep.motion=Vector3.ZERO
		var hit:=world.get_rest_info(_sweep)
		if not hit.is_empty():
			var normal:Vector3=hit.normal
			if normal.y>.63 and _vel.y<=0:
				_land(hit.point+Vector3.UP*.012)
				return
			motion=motion*contacts[0]+normal*.012
			_vel=_vel.bounce(normal)*.47
	_toy.global_position+=motion
	_toy.scale=Vector3.ONE*lerpf(.28,.84,smoothstep(0,.14,_age))
	_toy.rotation=Vector3(-.35+sin(_age*9)*.38,_angle+sin(_age*11)*.25,sin(_age*14)*.25)
	_pose(.35+.35*sin(_age*23))
	if _age>2.8 or _toy.global_position.y<1.5:
		_rack()

func _pose(strength:float):
	_wings[0].rotation.z=-.15-1.72*strength
	_wings[1].rotation.z=.15+1.72*strength
	_key.rotation.y=_age*(15.0 if _state==State.CALLING else 2.2)
	_jaw.rotation.x=.04+strength*1.26
	_ribbon.rotation.z=.33+strength*.88

func _call():
	var hop:=floori(_age/HOP)
	if hop!=_hop_idx:
		_hop_idx=hop
		game.sfx("penguin")
	var t:=fmod(_age,HOP)/HOP
	var lift:=4*t*(1.0-t)
	var hop_height:=.31+.14*absf(sin(hop*2.21))
	_toy.global_position=lure+Vector3.UP*(lift*hop_height)
	_toy.rotation=Vector3(-.22*lift,_angle+sin(_age*6)*.42,.18*sin(_age*17))
	_toy.scale=Vector3(.92-.09*lift,.71+.18*lift,.92-.09*lift)
	_pose(.53+.46*sin(_age*32))
	_jaw.rotation.x=.1+1.1*lift
	for i in _rings.size():
		var v:=clampf((t-.13*i)*1.16,0,1)
		var r:=.13+(.95+.19*i)*(1.0-(1.0-v)*(1.0-v))
		_rings[i].visible=v>0 and v<.98
		_rings[i].position.y=.042+v*(.18+i*.4)
		_rings[i].scale=Vector3(r,maxf(.03,1-v),r)
	for i in _dust.size():
		var a:=i*2.4+hop
		var span:=.28+.72*absf(sin(i*3.61))
		_dust[i].position=Vector3(sin(a)*(.13+t*span),.024+lift*span*.54,cos(a)*(.13+t*span))
		_dust[i].rotation=Vector3(i+t*4,a,t*6)
		_dust[i].scale=Vector3.ONE*(.02+lift)

func reset_after_fail():
	if _state in [State.TILTED,State.OPENING]:return
	toss_age=.0
	catcher.hide()
	_hand_layers(false)
	held=false
	lure_time=0
	_puff.visible=false
	_rack()

func restore(f:Dictionary):
	if not f.has("cabinet"):return
	_handle.hide()
	_cab.rotation=Vector3.ZERO
	_door.rotation.x=PI*.5
	_rack()
	if f.has("penguin_take"):
		_take.hide()
		held=true
		_state=State.HELD
		_hold()

func tick(dt:float):
	_age+=dt
	if toss_age>0.:
		toss_age=maxf(0.,toss_age-dt)
		_hand_pose()
		if toss_age<=.0:catcher.hide()
	match _state:
		State.OPENING:
			_age+=dt*1.147
			var straighten:=1.0-smoothstep(.05,1.20,_age)
			_cab.rotation=Vector3(.119,0,-.043)*(straighten+.058*sin(_age*18)*straighten)
			if _age>=1.18 and _age-dt*2.147<1.18:game.sfx("snap")
			var flap:=smoothstep(1.18,1.54,_age)
			_door.rotation.x=flap*PI*.5+sin(flap*PI)*.12
			var run:=smoothstep(1.43,1.98,_age)
			_toy.visible=_age>=1.24
			_toy.global_transform=_cab.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,.776,.035+.457*run))
			_toy.scale=Vector3.ONE*lerpf(.69,.84,smoothstep(.69,1.0,run))
			_toy.rotation.x=-.17*sin(run*TAU)
			for roller in _rollers: roller.rotation.x=run*14.67
			_pose(.26*sin(run*PI))
			if _age>=2.0:
				game.sfx("click")
				_rack()
		State.WAITING:
			_pose(.12*maxf(0,sin(_age*3.5)))
		State.HELD:
			_hold()
		State.FLYING:
			_flight(dt)
		State.CALLING:
			lure_time=maxf(0,CALL-_age)
			if lure_time>0:
				_call()
			else:
				_state=State.REST
				_toy.global_position=lure
				_toy.rotation=Vector3(0,_angle,0)
				_toy.scale=Vector3.ONE*.84
				_pose(0)
				_puff.visible=false
				_take.global_position=lure+Vector3.UP*.215
				_take.visible=true

