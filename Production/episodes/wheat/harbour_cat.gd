extends RefCounted

# A stray comes in from the café and settles under the hand before the
# tripod opens. It can be found on foot, independently of the relay.
const Pose=preload("pose.gd")
const BLACK="292638"
const CREAM="ffead0"
const RUST="a05c42"
const ROSE="bc7970"
const WAIT=Vector3(-1.156,.018,1.821)
const AWAY=Vector3(-5.683,.017,2.131)
var cat:Node3D
var body:Node3D
var head:Node3D
var touch:Node3D
var tail:Node3D
var paws:Array=[]
var ears:Array=[]
var eyes:Array=[]
var approach:=.0
var bending:=.0
var present:=false
var clock:=.0
var spotted:=false
var pet:=.0

func _eye(g,s:float):
	var socket:Node3D=g.group(head,Vector3(.036*s,.009,.068))
	socket.rotation=Vector3(.074,.32*s,.109*s)
	g.oval(socket,Vector3.ZERO,Vector3(.019,.021,.009),BLACK)
	g.oval(socket,Vector3(.0,-.001,.004),Vector3(.016,.018,.008),"d39b42",.114)
	g.oval(socket,Vector3(.0,.001,.009),Vector3(.007,.015,.005),"161a2c")
	g.oval(socket,Vector3(.005,.006,.013),Vector3(.004,.004,.003),"fff3d1",.794)
	eyes.append(socket)

func _ear(g,s:float):
	var root:Node3D=g.group(head,Vector3(.055*s,.048,-.009))
	root.rotation.z=-.246*s
	var out:=PackedVector2Array([Vector2(-.039,.0),Vector2(-.03,.033),Vector2(-.003,.083),Vector2(.004,.083),Vector2(.032,.027),Vector2(.038,.0)])
	g.prism(root,out,.027,BLACK if s>0. else RUST)
	var skin:MeshInstance3D=g.prism(root,out,.006,ROSE)
	skin.scale=Vector3(.624,.731,1.)
	skin.position=Vector3(.0,.006,.015)
	ears.append(root)

func build(g):
	cat=g.group(g.shore,AWAY)
	cat.name="CaféStray"
	cat.scale=Vector3.ONE*1.094
	cat.rotation.y=1.267
	cat.hide()
	g.soft(cat,Vector3(.0,.001,-.012),Vector2(.47,.611))
	body=g.group(cat)
	g.oval(body,Vector3(.0,.124,-.073),Vector3(.101,.113,.142),BLACK)
	g.oval(body,Vector3(0,.167,.027),Vector3(.084,.119,.086),BLACK).rotation.x=.253
	g.oval(body,Vector3(0,.167,.078),Vector3(.066,.112,.052),CREAM).rotation.x=.091
	g.oval(body,Vector3(-.049,.137,-.047),Vector3(.061,.082,.127),RUST).rotation.x=-.246
	g.oval(body,Vector3(0,.227,.068),Vector3(.079,.093,.072),CREAM)
	head=g.group(body,Vector3(.0,.304,.091))
	g.oval(head,Vector3.ZERO,Vector3(.098,.085,.081),BLACK)
	g.oval(head,Vector3(-.043,.025,.016),Vector3(.053,.053,.058),RUST)
	g.oval(head,Vector3(.0,.003,.051),Vector3(.018,.062,.03),CREAM)
	g.oval(head,Vector3(.0,-.042,.034),Vector3(.064,.04,.055),CREAM)
	g.oval(head,Vector3(.0,-.014,.097),Vector3(.009,.006,.007),ROSE)
	for side in [-1.,1.]:
		g.oval(head,Vector3(side*.024,-.026,.073),Vector3(.032,.025,.024),CREAM)
		_eye(g,side)
		_ear(g,side)
		for k in 3:
			g.filament(head,Vector3(.041*side,-.023-.006*k,.086),Vector3((.121-.012*k)*side,-.008-.021*k,.122),.00084,CREAM)
		for k in 2:
			var paw:Node3D=g.group(cat,Vector3(side*(.043+.026*k),.0,.087-.16*k))
			g.oval(paw,Vector3(.0,.078,.0),Vector3(.028+.012*k,.089,.029+.03*k),RUST if side<.0 else BLACK)
			g.oval(paw,Vector3(.0,.009,.015),Vector3(.033,.023,.054),CREAM)
			paws.append(paw)
	touch=g.group(head,Vector3(.0,.078,.005))
	tail=g.group(body,Vector3(.0,.071,-.172))
	var curve:=Curve3D.new()
	curve.bake_interval=.005
	for p in [Vector3.ZERO,Vector3(.012,.0,-.058),Vector3(.098,.013,-.099),Vector3(.195,.039,-.054),Vector3(.243,.101,.009)]:
		curve.add_point(p,Vector3(-.016,-.003,.0),Vector3(.016,.003,.0))
	for k in 21:
		g.oval(tail,curve.sample_baked(curve.get_baked_length()*k/20.,true),Vector3.ONE*(.025-.004*k/20.),CREAM if k>=18 else (RUST if k in [6,7,8] else BLACK))
	spotted=g.host.has_mark("raana:08")

func discover(g):
	if spotted or not present:return
	spotted=true
	pet=2.481
	if g.host.mark("raana:08"):g.sfx("cat")

func advance(g,dt:float):
	if not is_instance_valid(cat):return
	clock+=dt
	pet=maxf(.0,pet-dt)
	present=g.scene_step==3 and not g.visiting.returning and g.step_t>.042
	var old:=approach
	approach=move_toward(approach,1. if present else .0,dt*(.598 if present else .927))
	cat.visible=approach>.001
	var lowering:=present and approach>.546
	bending=move_toward(bending,1. if lowering else .0,dt*(1.45 if lowering else 2.481))
	if not cat.visible:return
	var arrival:=smoothstep(.0,1.,approach)
	var walking:=minf(1.,absf(approach-old)/maxf(.001,dt)*1.833)*sin(arrival*PI)
	cat.position=AWAY.lerp(WAIT,arrival)+Vector3(.0,.0,.168)*walking
	cat.rotation.y=lerp_angle(1.546 if present else -1.547,1.987 if pet<.01 else .47,smoothstep(.62,1.,approach))
	body.position.y=.007*(1.+cos(2.63*clock))+.029*walking*absf(sin(24.*clock))
	head.rotation.x=-.31+.12*cos(3.17*clock)-.186*sin(PI*pet/2.481)
	head.rotation.y=.194*sin(1.91*clock)
	tail.rotation.x=.236+.318*sin(.91*clock)+1.344*walking
	tail.rotation.y=.424*cos(2.43*clock)
	for j in eyes.size():
		eyes[j].scale.y=1.-.881*smoothstep(.943,1.,cos(2.33*clock))
		ears[j].rotation.x=.131*sin(5.1*clock+.33*j)
	for j in paws.size():
		var phase:=clock*24.+(PI if j in [1,2] else .0)
		paws[j].position.y=walking*.055*maxf(.0,sin(phase))
		paws[j].rotation.x=walking*.344*cos(phase)
	if not spotted and approach>.93 and g.visiting.live and g.visiting.closest==1 and g.lens and g.cam.is_position_in_frustum(touch.global_position):
		discover(g)

func crouch(person):
	var w:=smoothstep(.0,1.,bending)
	if w<.001:return
	Pose.dip(person,w,.506)
	person.joint("Spine",Vector3(.437,-.216,-.047)*w)
	person.joint("Chest",Vector3(.129,.0,.086)*w)
	person.joint("Head",Vector3(.164,-.258,-.094)*w)
	Pose.arm(person,true,Vector3(.439,-.783,.341),Vector3(.019,.897,.493),w)
	var wrist:Vector3=touch.global_position+Vector3(.036,.052+.012*cos(clock*4.73),-.071)
	Pose.grip(person,-1.,wrist,Vector3(-.37,-.311,.854),w,Vector3.DOWN)
	person.gesture(".R","relaxed",w)
