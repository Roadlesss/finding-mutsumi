extends RefCounted
# An articulated masquerade company. All positions, including past poses,
# are in the northern gallery's local frame. The masque faces positive Z.
const Hotel = preload("res://episodes/gala/hotel.gd")
const Deck = preload("res://episodes/gala/loge.gd")
enum Role { PORTER, SILVER, FOX, CROW, COUNT }
const HP = [3,5,3,3,10]
const WARNING = [.73,.83,.61,1.20,.66]
const POWER = [16.,21.,13.,120.,14.]
const BEAT = [2.91,2.38,2.42,3.42,2.83]
const SPEED = [1.16,.893,3.26,1.77,1.61]

var kind:int
var slot:int
var side:float
var path:PackedVector3Array
var waypoint:=1
var pace:=0.
var rest:=0.
var hp:=0
var lived:=.0
var step:=.0
var recoil:=.0
var flinch:=.0
var blind:=.0
var knee:=.0
var sight:=.0
var last:=.0
var lock:=-1.
var volley:=0
var cooldown:=.0
var death:=-1.
var heading:=0.
var lean:=.0
var was_exposed:=false
var aim:=.0
var body:Node3D
var hips:Node3D
var chest:Node3D
var head:Node3D
var blazon:Node3D
var medallion:Node3D
var petals:Array[MeshInstance3D]=[]
var colors:Array[ShaderMaterial]=[]
var notes:=0
var chime:=.0
var ward:Area3D
var key:OmniLight3D
var edge:OmniLight3D
var pin:OmniLight3D
var emitter:Node3D
var eye:Node3D
var light:SpotLight3D
var regions:Array[Area3D]=[]
var legs:=[]
var arms:=[]
var beam:Node3D
var spangle:Node3D
var tool:Node3D
var tip:Node3D
var sparkle:OmniLight3D
var costume_scale:=1.

func setup(scene,index:int,who:int,marks:Array,pause:float):
	var hall=scene.room
	var g=scene.g
	slot=index
	kind=who
	path=PackedVector3Array(marks)
	side=signf(path[0].x) if absf(path[0].x)>.01 else 1.
	hp=HP[kind]
	cooldown=pause
	rest=.0 if kind in [Role.SILVER,Role.FOX] else .46
	body=g.group(hall.agents,path[0])
	body.name="Masque"+str(slot)
	Hotel.footprint(body,Vector3.UP*.012,Vector2(.82,.62),true)
	hips=g.group(body,Vector3.UP*.884)
	costume_scale=1.114 if kind==Role.COUNT else (1.045 if kind==Role.SILVER else 1.)
	hips.scale=Vector3.ONE*costume_scale
	chest=hall.piece(hips,"Smoking")
	head=hall.piece(chest,"Visage",Vector3(0,.664,0))
	regions.append(hall.area(head,Vector3(0,.052,.033),Vector3(.33,.336,.33),Deck.SPOT,"mask",slot,true))
	regions.append(hall.area(chest,Vector3(0,.209,0),Vector3(.552,.806,.349),Deck.SPOT,"coat",slot))
	eye=g.group(head,Vector3(0,.047,.16))
	match kind:
		Role.PORTER: hall.piece(head,"Porter")
		Role.SILVER:
			hall.piece(head,"Helm")
			# A clockwork figure conducts a chord through three jewels. Its
			# two free gloves carry the same crest that appears in the reprise.
			blazon=hall.piece(chest,"Rampart",Vector3(.0,-.046,.58))
			ward=hall.area(blazon,Vector3(0,0,-.029),Vector3(.949,1.316,.14),Deck.SPOT,"plate",slot)
			regions.append(ward)
			pin=g._lamp(blazon,Vector3(.0,.574,.162),"ffd16d",1.013,1.56)
			medallion=g.group(blazon,Vector3(0,.025,.151))
			tip=g.group(medallion,Vector3(0,0,.126))
			sparkle=g._lamp(tip,Vector3.ZERO,"ffe8ba",2.07,0.)
			for j in 3:
				var ornament=hall.piece(medallion,"Pendant")
				ornament.rotation.z=TAU*j/3.
				ornament.position=Vector3.UP.rotated(Vector3.BACK,ornament.rotation.z)*.189
				ornament.scale=Vector3(.391,.573,.576)
				var shell:ShaderMaterial=hall.filigree[j]
				ornament.material_override=shell
				petals.append(ornament)
				colors.append(shell)
		Role.FOX: hall.piece(chest,"Flash")
		Role.CROW:
			hall.piece(head,"Raven")
			beam=scene.fx.streak(hall.agents,.011,Color(4.,.014,.008))
			spangle=scene.fx.streak(hall.agents,.035,Color(.961,.013,.012,.128))
			pin=g._lamp(eye,Vector3(.0,.01,.068),"ff180d",.981,.81)
		Role.COUNT:
			hall.piece(chest,"Director")
			hall.piece(head,"Doyen")
			hall.pool.show()
	for d in [-1.,1.]:
		var thigh=hall.piece(hips,"Stride",Vector3(.102*d,.0,.0))
		var shin=hall.piece(thigh,"Gaiter",Vector3(0,-.426,0))
		regions.append(hall.area(thigh,Vector3(0,-.218,0),Vector3(.197,.408,.187),Deck.SPOT,"trousers",slot))
		regions.append(hall.area(shin,Vector3(0,-.217,.024),Vector3(.172,.457,.177),Deck.SPOT,"trousers",slot))
		legs.append([thigh,shin])
		var sleeve=hall.piece(chest,"Sleeve",Vector3(.215*d,.476,0))
		var glove=hall.piece(sleeve,"Glove",Vector3(0,-.306,0))
		arms.append([sleeve,glove])
		if kind==Role.SILVER:continue
		if d<.0:
			emitter=g.group(glove,Vector3(.0,-.336,.0))
			tool=hall.prop.instantiate()
			emitter.add_child(tool)
			tool.rotation.y=PI
			tip=g.group(emitter,Vector3(0,.065,.294))
			sparkle=g._lamp(tip,Vector3.ZERO,"ffbf78",1.7,0.)
		elif kind==Role.PORTER:
			var torch=hall.piece(glove,"Watchlight",Vector3(0,-.337,0))
			torch.rotation.x=PI*.5
			light=SpotLight3D.new()
			torch.add_child(light)
			light.position=Vector3(0,0,.111)
			light.rotation.y=PI
			light.spot_range=9.
			light.spot_angle=21.
			light.spot_attenuation=1.2
			light.light_color=Color("d6eaff")
			light.light_energy=.86
			light.light_volumetric_fog_energy=.012
	key=g._lamp(chest,Vector3(-.232,.831,.669),"ffd59f" if kind!=Role.CROW else "ff767f",1.612,3.369)
	edge=g._lamp(chest,Vector3(.251,.92,-.536),"adceff",1.42,3.49)
	edge.light_volumetric_fog_energy=.0
	edge.light_cull_mask=1<<17
	key.light_volumetric_fog_energy=.0
	key.light_cull_mask=1<<17
	_sidelight()
	for part in body.find_children("*","MeshInstance3D",true,false):part.layers=1<<17
	heading=atan2(-path[0].x,absf(path[0].z))
	_pose()

func _sidelight():
	if not is_instance_valid(key):return
	# A sidelight reveals the brass trim without bleaching dark wool.
	key.light_energy=1.964
	key.position=Vector3(-.57,.76,.643)
	edge.light_energy=4.161
	edge.position=Vector3(.413,.826,-.48)

func retire():
	if is_instance_valid(beam):beam.queue_free()
	if is_instance_valid(spangle):spangle.queue_free()
	for a in regions:
		a.collision_layer=0
	if is_instance_valid(body):
		body.hide()
		body.queue_free()

func _pose():
	var gone=smoothstep(.0,.652,death)
	body.visible=death<.693
	if not body.visible:return
	body.rotation.y=heading
	# Hold the mechanical doll on its most legible startled frame. The
	# path, collision state, cue clock and hit rules continue in real time.
	var window:=1.-flinch
	var startle:=smoothstep(.0,.096,window)*(1.-smoothstep(.337,1.,window))
	var stun=smoothstep(.0,.25,blind)
	var bias=.027*sin(lived*3.12+slot)
	var s=sin(step)
	var angle=.064+.987*knee+.819*gone
	var lift=0.
	for j in 2:
		var d=2.*j-1.
		var flex=angle+.242*maxf(0.,d*cos(step))*pace
		var stride0=d*(s*.373*pace+.115)
		legs[j][0].rotation=Vector3(-flex+stride0,.106*d,.112*d)
		legs[j][1].rotation.x=flex*1.958
		lift+=.216*cos(stride0-flex)+.223*cos(stride0+.958*flex)
	hips.position=Vector3(.023*s*pace+lean,.007+(lift-.087*gone)*costume_scale,-.18*knee-.296*gone)
	hips.rotation.z=side*gone*.83
	chest.rotation=Vector3(bias*.63+.155*knee+.056*pace-.324*startle+.434*stun+.811*gone,.084*s*pace-.218*recoil,-lean*.63-.157*startle)
	head.rotation=Vector3(-.044-bias*.45-aim*.65+.27*stun-.21*startle,-chest.rotation.y,.05*stun*sin(lived*27.)-.078*startle)
	for j in 2:
		var d=2.*j-1.
		var upper:Node3D=arms[j][0]
		var fore:Node3D=arms[j][1]
		var off=0. if j==0 or kind==Role.PORTER else 1.
		if blazon:
			var fold=.5+.5*cos(lived*2.12)
			upper.rotation=Vector3(-.29-.046*fold+.17*stun,.0,.0)
			fore.rotation=Vector3(-.927-.062*fold+.194*stun,.0,.0)
			continue
		var open=1.-.72*stun-.88*gone
		var rear=.22+.842*open+.365*sight*open-.551*off*open
		upper.rotation=Vector3(-rear+.112*recoil+.49*gone,-d*(.119+.26*off),d*(.165+.064*pace+.217*stun))
		fore.rotation=Vector3(-.78-.48*off+.56*sight-.227*recoil,-d*(.195+.776*off),.0)
	if emitter:emitter.basis=arms[0][1].global_basis.inverse().orthonormalized()*body.global_basis*Basis(Vector3.RIGHT,-aim+.284*(1.-sight)-.128*recoil+gone+.597*stun)
	sparkle.light_energy=4.2*maxf(.0,recoil*.32+recoil*recoil-.72)
	if light:light.visible=gone<.1 and stun<.3
	if blazon:
		var glove:Vector3=arms[0][0].transform*arms[0][1].transform*Vector3(.0,-.336,.0)
		blazon.position=Vector3(.0,glove.y-.134,glove.z+.186)
		medallion.rotation.z=lived*.517+2.87*chime+stun*.579
		var beat=.5+.5*cos(4.186*lived)
		pin.light_energy=(1.163+1.77*beat+1.9*chime)*(1.-gone)
		for j in petals.size():
			colors[j].set_shader_parameter("candle",1.814 if j<notes else .241+.179*beat)
			colors[j].set_shader_parameter("color",Color("92ffe7") if j<notes else Color("ffb069"))
			petals[j].position.y=cos(TAU*j/3.)*(.189+.091*chime)
			petals[j].position.x=-sin(TAU*j/3.)*(.189+.091*chime)

func answer(scene):
	if not blazon or hp<=0:return
	notes+=1
	chime=1.
	# Repeat the motif on the room's real glass ornaments, not on the HUD.
	scene.room.resonate()
	scene.g.host.foley.point(medallion,"chime",-4.86,[1.,1.26,1.5][mini(2,notes-1)],24.)
	if notes==3:
		notes=0
		hit(2,2.83)
		scene.fx.flourish(medallion.global_position-Deck.ORIGIN)
		scene.hit=1.
		scene.stuns+=1

func _stride(dt:float,target:Vector3):
	rest=maxf(0.,rest-dt)
	var arrives=path[waypoint]
	var delta=(arrives-body.position)
	var rad=body.position.distance_to(target)
	var halt=blind>.0 or rest>.0 or lock>.0 or flinch>.39 or (kind!=Role.CROW and rad<1.95)
	pace=move_toward(pace,0. if halt else 1.,dt*6.)
	if not halt:
		var length=dt*SPEED[kind]*maxf(.37,pace)
		body.position=body.position.move_toward(arrives,length)
		step+=minf(delta.length(),length)*4.716
		if body.position==arrives:
			# Do not send the centre guard backwards through furniture.
			if kind==Role.SILVER or kind==Role.COUNT:rest=900.
			else:
				waypoint+=1
				if waypoint>=path.size():waypoint=0
				rest=(1.26 if kind==Role.FOX else (.71 if kind==Role.CROW else 1.66))
	var watch:Vector3=target-body.position
	heading=rotate_toward(heading,atan2(watch.x,watch.z),(1.11 if kind==Role.SILVER else 3.784)*dt)
	var crouched=kind==Role.PORTER and absf(body.position.z+15.77)<.431 and rest>.0 and cooldown>.674 and lock<.0
	knee=move_toward(knee,1. if crouched else (.322 if kind==Role.SILVER else .0),3.4*dt)
	lean=lerpf(lean,side*(.081 if crouched else (-.093 if lock>.0 else .0)),1.-exp(-dt*6.))
	aim=clampf(atan2(target.y-body.position.y-1.43,Vector2(watch.x,watch.z).length()),-.86,.78)

func hit(value:int,hold:=.0):
	if hp<=0:return
	blind=maxf(blind,hold)
	flinch=1.
	lock=-1.
	volley=0
	cooldown=maxf(.46,cooldown)
	hp=maxi(0,hp-value)
	if hp==0:
		death=.0
		for a in regions:a.collision_layer=0
		if beam:
			beam.hide()
			spangle.hide()

func _warning(scene,target:Vector3,clean:bool):
	if not beam:return
	pin.light_energy=.761
	beam.visible=lock>.0 and clean
	spangle.visible=beam.visible
	if not beam.visible:return
	var a:Vector3=eye.global_position-Deck.ORIGIN
	var k=clampf(lock/WARNING[kind],0.,1.)
	# Draw a diagonal sweep from the upper gallery that converges on the lens.
	var hit=target.move_toward(a,minf(1.73,target.distance_to(a)*.24))
	var b=hit-scene.g.cam.basis.x*side*(1.372*k+.073)-Vector3.UP*(.581*k+.066)
	pin.light_energy=1.88+.76*sin(lock*31.)
	scene.fx.trace(beam,a,b)
	scene.fx.trace(spangle,a,b)
	if crossing(.74) or crossing(.32) or crossing(.14):
		scene.g.host.foley.play_cue("ch5_metal_chain_shell",-6.5,1.05+(1.-k)*.24)
	last=lock

func crossing(t:float)->bool:
	return last>t and lock<=t

func tick(scene,dt:float,target:Vector3):
	if death>=.744:return
	lived+=dt
	chime=move_toward(chime,.0,dt*2.76)
	if blazon:ward.collision_layer=Deck.SPOT if hp>0 and blind<=.0 else 0
	recoil=maxf(0.,recoil-7.69*dt)
	flinch=maxf(0.,flinch-3.896*dt)
	blind=maxf(0.,blind-dt)
	if hp<=0:
		death+=dt
		_pose()
		return
	_stride(dt,target)
	var source:Vector3=eye.global_position-Deck.ORIGIN
	var delta=target-source
	var faces=body.basis.z.dot(Vector3(delta.x,0,delta.z).normalized())>.843
	var clean:bool=blind<=.0 and faces and scene.visible_line(source,target) and knee<.57
	was_exposed=clean
	cooldown=maxf(.0,cooldown-dt)
	if kind==Role.COUNT:
		scene.room.pool.look_at(body.global_position+Vector3.UP*.4)
	if not clean:
		if lock>=.0:cooldown=maxf(.372,cooldown)
		lock=-1.
		volley=0
	elif lock<.0 and cooldown<=.0 and flinch<.46:
		volley=3 if kind==Role.COUNT else 1
		lock=WARNING[kind] * (1.22 if scene.g.assist and kind!=Role.CROW else 1.)
		last=lock
		if kind==Role.CROW:
			scene.g.host.foley.play_cue("ch5_metal_chain_shell",-4.5,1.12)
		else:
			scene.g.host.foley.point(head,"lock",-9.,1.08,34.)
	elif lock>=.0:
		lock=maxf(0.,lock-dt)
		if lock==.0:
			var start:Vector3=tip.global_position-Deck.ORIGIN
			# The view and the animated point of origin must both be clear.
			var end=scene.stop_at(start,target)
			if kind==Role.CROW:start=source;end=target
			recoil=1.
			scene.fx.flare(start,end,false)
			if blazon:
				scene.fx.flourish(start)
				scene.g.host.foley.point(tip,"chime",-4.4,.96,35.)
			else:scene.g.host.foley.point(tip,"ch5_pistol_shot_tight",-8.2,1.,43.)
			if end.distance_to(target)<.02:
				scene.wound(POWER[kind],source,kind==Role.CROW)
			volley-=1
			lock=.176 if volley>0 else -1.
			if volley==0:cooldown=BEAT[kind]+(.682 if scene.g.assist else .0)
	sight=move_toward(sight,1. if lock>.0 else .0,dt*6.1)
	_warning(scene,target,clean)
	_pose()

# The poses, not the physics world, run backwards during an interrupted take.
func snapshot()->Array:
	return [body.position,heading,lived,step,pace,knee,lean,recoil,flinch,blind,sight,aim,death,notes,chime]

func recall(v:Array):
	body.position=v[0]
	heading=v[1]
	lived=v[2]
	step=v[3]
	pace=v[4]
	knee=v[5]
	lean=v[6]
	recoil=v[7]
	flinch=v[8]
	blind=v[9]
	sight=v[10]
	aim=v[11]
	death=v[12]
	notes=v[13]
	chime=v[14]
	if beam:
		beam.hide()
		spangle.hide()
	_pose()
