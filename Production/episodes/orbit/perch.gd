extends RefCounted
## Contact with the top seam of Nyamu's right shoulder strap. Use the three
## skin weights from the jacket, not an offset from the root of her walk.
const ANCHOR:=Vector3(-.12135,1.33140,-.00645)
const BONES:=["Arm.R","Clavicle.R","Chest"]
const WEIGHTS:=[.63065,.28812,.08123]
const SUPPORT:=Vector3(-.023,-.002,.013)
var person
var toy:Node3D
var passenger
var mount:Node3D
var joints:Skeleton3D
var indices:=PackedInt32Array()
var inverse:Array[Transform3D]=[]
var lean:=Vector2.ZERO
var speed:=Vector2.ZERO
var old:=Vector3.INF
var velocity:=Vector3.ZERO
var pulse:=.0
var carried:=false
var last_anchor:=Vector3.ZERO

func bind(actor,seat:Node3D,plush):
	person=actor
	joints=actor.sk
	toy=seat
	passenger=plush
	for bone in BONES:
		var i:=joints.find_bone(bone)
		if i<0:return
		indices.append(i)
		inverse.append(joints.get_bone_global_rest(i).affine_inverse())
	mount=actor.socket("Clavicle.R")
	update(.0,true)

func release():
	if not carried:return
	carried=false
	passenger.perched=false
	toy.reparent(person,true)
	toy.rotation=Vector3.ZERO
	toy.scale=Vector3.ONE
	old=Vector3.INF
	velocity=Vector3.ZERO
	lean=Vector2.ZERO
	speed=Vector2.ZERO
	pulse=.0

func _contact()->Vector3:
	var p:=Vector3.ZERO
	for i in 3:
		p+=(joints.get_bone_global_pose(indices[i])*(inverse[i]*ANCHOR))*WEIGHTS[i]
	return p

func home()->Vector3:
	if mount==null:return toy.position
	return person.to_local(joints.to_global(_contact()+SUPPORT))

func accent(beat:int):
	if not carried:return
	pulse=1.
	speed+=Vector2(-1.81 if beat!=2 else 1.68,-1.34)
	if beat==3:passenger.play("wave",.71)

func update(delta:float,aboard:bool):
	if not is_instance_valid(mount):return
	if not aboard:
		release()
		return
	if not carried:
		carried=true
		passenger.perched=true
		toy.reparent(mount,false)
	var joint:=joints.get_bone_global_pose(indices[1])
	var turn:Basis=(joint*inverse[1]).basis.orthonormalized()
	last_anchor=_contact()+SUPPORT
	var world:=joints.to_global(last_anchor)
	var dt:=minf(.05,delta)
	if dt>.0001 and old.is_finite() and world.distance_to(old)<.55:
		var v:=((world-old)/dt).limit_length(10.)
		var dv:Vector3=joints.global_basis.inverse()*lerp(Vector3.ZERO,(v-velocity).limit_length(2.),.43)
		speed+=Vector2(-dv.z+.32*dv.y,dv.x)
		velocity=v
	else:velocity=Vector3.ZERO
	old=world
	# Only roll and pitch have inertia. The seat never bounces off the strap.
	var n:=maxi(1,ceili(dt*120.))
	for _i in n:
		var t:=dt/n
		speed-=(lean*176.+speed*19.)*t
		lean=(lean+speed*t).limit_length(.185)
	pulse=move_toward(pulse,.0,dt*2.4)
	passenger.cling=maxf(pulse,smoothstep(.095,.96,velocity.length()))
	var body:=Basis.IDENTITY.slerp(turn,.49)*Basis.from_euler(Vector3(lean.x,.10,lean.y))
	toy.transform=joint.affine_inverse()*Transform3D(body,last_anchor)
