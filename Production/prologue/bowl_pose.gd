extends RefCounted
# A matched pair for the seven porcelain bowls. Local +X belongs to the
# player's screen-right performer hand (her left). The sticks are rigid.
const ARC=preload("res://prologue/reach_arc.gd")
const SIDES:=[".L",".R"]
const LENGTH:=.2724
const HEAD:=.016
const BEAT:=.2
var solo=preload("res://prologue/coda_box.gd").new()
var artist:Node3D
var middle_hand:=1
var bowls:Array
var batons:Array[Node3D]=[]
var struck:=[-1,-1]
var started:=[-8.,-8.]
var source:=[Vector3.ZERO,Vector3.ZERO]
var tip:=[Vector3.ZERO,Vector3.ZERO]
var step:=[0.,0.]
var lifted:=[0.,0.]

# A leather wrap moulded up under the thumb web. The leather returns to
# the shaft radius before the brass collars, which close the two ends.
static func _wrap(left:bool)->ArrayMesh:
	const STEPS:=40
	var work:=SurfaceTool.new()
	work.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hoops:PackedFloat32Array=[-.0465,.0075]
	for k in range(1,25):hoops.append(.0075+.020*k/24.)
	hoops.append(.033)
	for j in hoops.size():
		var height:=hoops[j]
		var along:=clampf((height-.0175)/.01,-1.,1.)
		var rise:=pow(.5+.5*cos(PI*along),1.105)*(.00455 if left else .00442)
		for k in STEPS+1:
			var theta:=TAU*k/STEPS
			var facing:=maxf(.0,cos(theta))
			var r:float=(.00357 if left else .00359)+rise*facing*facing
			work.set_uv(Vector2(float(k)/STEPS,(height+.0465)/.0795))
			work.add_vertex(Vector3(r*cos(theta),height,r*sin(theta)))
			if k==STEPS or j==hoops.size()-1:continue
			var first:=j*(STEPS+1)+k
			var next:=first+STEPS+1
			for index in [first,first+1,next,next,first+1,next+1]:work.add_index(index)
	work.generate_normals()
	work.generate_tangents()
	return work.commit()

func bind(who,perch:Node3D,pegs:Array):
	artist=who
	bowls=pegs.duplicate()
	var kit=preload("res://prologue/atelier.gd").new()
	for i in 2:
		var wand:Node3D=kit.group(perch,Vector3.ZERO,"Reed"+SIDES[i][1])
		var trim:="metal/e7bd73"
		var tone:="071f36" if i==0 else "733827"
		var grip_radius:=.00345 if i==0 else .00349
		kit.rod(wand,Vector3.UP*(LENGTH-.056)*.5,grip_radius-.00024,LENGTH+.056,"oak/bc7849",.0,.795)
		kit.mesh(wand,_wrap(i==0),Vector3.ZERO,"hide/413236",.0,.59,.16)
		kit.rod(wand,Vector3.UP*.034,grip_radius+.00028,.004,trim)
		kit.rod(wand,Vector3.UP*(-.048),grip_radius+.00028,.005,trim)
		kit.ball(wand,Vector3.DOWN*.056,Vector3.ONE*grip_radius,trim)
		kit.rod(wand,Vector3.UP*(LENGTH-.021),.0036,.011,trim)
		kit.rod(wand,Vector3.UP*(LENGTH-.032),.0035,.008,tone)
		kit.ball(wand,Vector3.UP*LENGTH,Vector3.ONE*HEAD,"velvet/ebd4a6")
		kit.ring(wand,Vector3.UP*LENGTH,HEAD-.00046,.00098,tone)
		batons.append(wand)
		tip[i]=_ready(i,who.clock)
		wand.hide()
	solo.build(who,perch,kit)
	kit.free()
	who.set_meta("contact_wrists",true)
	who.portrait_pose=_perform

func hit(index:int):
	if index<0 or index>=bowls.size() or not is_instance_valid(artist):return
	var i:=1 if index<3 else 0
	if index==3:
		middle_hand=1-middle_hand
		i=middle_hand
	source[i]=tip[i]
	lifted[i]=step[i]
	struck[i]=index
	started[i]=artist.clock

func _ready(i:int,t:float)->Vector3:
	var sign_x:=1. if i==0 else -1.
	return Vector3(sign_x*(.134+.009*cos(t*1.94+i)),.962+.009*sin(t*2.56+2*i),.335+.012*cos(t*1.5+3*i))

func strike_point(index:int)->Vector3:
	var bowl:Node3D=bowls[index]
	# Land on the 86–89 mm flat lip of the evaluated porcelain surface.
	var toward:=1. if index<3 else -1.
	if index==3:toward=1. if middle_hand==0 else -1.
	var inward:=.793 if index in [0,6] else .34202
	var near:=Vector3(-sqrt(1.-inward*inward),0.,-inward*toward)
	return bowl.to_global(near*.08744+Vector3.UP*.086)+Vector3.UP*HEAD

func _travel(i:int,t:float)->Vector3:
	var d:float=t-started[i]
	var home:=_ready(i,t)
	if struck[i]<0 or d>.694:return home
	var goal:Vector3=artist.sk.to_local(strike_point(struck[i]))
	if d<BEAT:
		var w:=clampf(d/BEAT,0.,1.)
		var start:Vector3=source[i]
		var attack:=start.lerp(goal,smoothstep(0.,.875,w))
		attack.y=lerpf(start.y,goal.y,w*w*w)+.042*sin(PI*w)
		return attack
	if d<.246:return goal
	var r:=smoothstep(.246,.69,d)
	return goal.lerp(home,r)+Vector3.UP*.078*sin(PI*pow(r,.56))*(1.-r)

func _perform(who):
	var sk:Skeleton3D=who.sk
	if not is_instance_valid(sk) or not is_instance_valid(artist):return
	var t:float=who.clock
	solo.phrases(who)
	var pull:=0.
	for i in 2:
		var phase:float=t-started[i]
		# Preserve the previous lift if this hand plays two consecutive notes.
		step[i]=lerpf(lifted[i],1.,smoothstep(0.,BEAT,phase))*(1.-smoothstep(.24,.58,phase))
		pull+=step[i]*(1. if i==0 else -1.)
	_stand(who,t,pull)
	who.joint("Neck",Vector3(.015,-.034*pull,.024*pull))
	for i in 2:
		tip[i]=_travel(i,t)
		_place(who,i,tip[i])

# The perch's origin is 16 mm above the gantry boards. Hold the ankles at
# fixed deck coordinates. The quiet weight transfer bends both knees instead
# of inheriting the long stride in the animation under this performance.
const DECK_Y:=-.016
func _stand(who,t:float,pull:float):
	var sk:Skeleton3D=who.sk
	var hip:int=who.ids["Pelvis"]
	var rest:=sk.get_bone_rest(hip).origin
	var breath:=sin(t*1.61)
	sk.set_bone_pose_position(hip,rest+Vector3(.006+.003*sin(t*1.21)+.016*pull,DECK_Y-.0041-.0007*breath,.0015))
	sk.set_bone_pose_rotation(hip,Quaternion.IDENTITY)
	for i in 2:
		var side:String=SIDES[i]
		var s:=1. if i==0 else -1.
		var first:int=who.ids["Thigh"+side]
		var lower:int=who.ids["Shin"+side]
		var shoe:int=who.ids["Foot"+side]
		var a:=sk.get_bone_global_pose(first).origin
		var b:=sk.get_bone_rest(lower).origin
		var c:=sk.get_bone_rest(shoe).origin
		var ank:=sk.get_bone_global_rest(shoe).origin
		ank.x=s*.069
		ank.y+=DECK_Y
		ank.z+=s*.003
		var knee:=ARC.elbow(a,ank,Vector3(-s*.21,.0,1.),b.length(),c.length(),.0001)
		var high:=Basis(Quaternion(b.normalized(),a.direction_to(knee)))
		var low:=Basis(Quaternion(c.normalized(),knee.direction_to(ank)))
		sk.set_bone_pose_rotation(first,high.get_rotation_quaternion())
		sk.set_bone_pose_rotation(lower,(high.transposed()*low).get_rotation_quaternion())
		sk.set_bone_pose_rotation(shoe,(low.transposed()*Basis(Vector3.UP,-s*.068)).get_rotation_quaternion())
		who.rest_joint("Toe"+side,Vector3.ZERO)
		who.rest_joint("Clavicle"+side,Vector3(.038,-s*(.078-.11*step[i]),-s*.042))
	who.rest_joint("Spine",Vector3(.062+.006*breath,-.065*pull,-.022-.095*pull))
	who.rest_joint("Chest",Vector3(.024+.016*maxf(step[0],step[1]),-.105*pull,-.044*pull))

func _place(who,i:int,head:Vector3):
	var sk:Skeleton3D=who.sk
	var side:String=SIDES[i]
	var sign_x:=1. if i==0 else -1.
	# A matched overhand grip. The wrist frame points towards the knuckles
	# (+/- X), little finger (+Y) and back of the hand (+Z). Start both
	# hands palm down. Mirror the entire roll in the sagittal plane so the
	# thumbs always face each other, even on the two outermost notes.
	var spread:=clampf(absf(head.x),.0,.525)
	var lift:=clampf((head.y-.829)/.152,.0,1.)
	var bend:=.510-.38*spread+.35*spread*spread-.276*lift
	var open:=.304+1.374*spread+1.30*spread*spread-.046*lift
	var pronate:=-.099+.13*spread+.423*spread*spread-.063*lift
	var turn:=Vector3(bend,sign_x*open,sign_x*pronate)
	var base:=Basis(Vector3.BACK*sign_x,Vector3.RIGHT*sign_x,Vector3.UP)
	var palm:=Basis(turn.normalized(),turn.length())*base
	var pole:=Vector3(sign_x*1.12,-.86-.14/(.055+spread),.14-.55*spread-.35*lift)
	# The shaft's centre in both articulated fists stays fixed.
	# Solve back from the tip, never twist to chase a note.
	var clasp:=Vector3(.04027,0.,-.01415) if i==0 else Vector3(-.04015,0.,-.01385)
	var shaft:=Vector3(sign_x*.308,-1.,-.077).normalized()
	var tilt:=palm*shaft
	var wrist:=head-tilt*LENGTH-palm*clasp
	var neutral:Basis=who.motions.articulation.frame.get(side,Basis.IDENTITY)
	if not who.motions.articulation.frame.has(side):
		batons[i].hide()
		who.gesture(side,"grip_bar",1.)
		return
	ARC.solve(who,side,sk.to_global(wrist),sk.global_basis*palm*neutral.transposed(),sk.global_basis*pole)
	who.gesture(side,"grip_bar",1.)
	var hand:=sk.get_bone_global_pose(who.ids["Hand"+side])
	var anchor:=hand.origin+hand.basis*neutral*clasp
	var saddle:=(-palm.x*sign_x).slide(tilt).normalized()
	var handle:=Basis(saddle,tilt,saddle.cross(tilt))
	batons[i].global_transform=Transform3D(sk.global_basis*handle,sk.to_global(anchor))
	batons[i].show()

