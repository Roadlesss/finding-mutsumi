extends RefCounted
# The deck in the booth is flat. Preserve the keys of the reactions above
# the hips, keeping the ankle rotation and the length of both leg bones.
# The actual red soles are rigidly bound to Foot, with a flat contact patch.
const MARKS:=[Vector3(.0,.0,-.049),Vector3(.0,.0,.066),Vector3(.027,.0,.062),Vector3(-.027,.0,.062)]
const SIDES:=[".L",".R"]
const PLANT:=.00019
var left:=[]
var right:=[]

func fit(who,deck:float):
	var rig:Skeleton3D=who.sk
	if not is_instance_valid(rig):return
	for side in SIDES:
		var upper:int=who.ids["Thigh"+side]
		var lower:int=who.ids["Shin"+side]
		var foot:int=who.ids["Foot"+side]
		var a:=rig.get_bone_global_pose(upper)
		var b:=rig.get_bone_global_pose(lower)
		var c:=rig.get_bone_global_pose(foot)
		var taps:Array=left if side==".L" else right
		if taps.is_empty():
			var inv:=rig.get_bone_global_rest(foot).affine_inverse()
			for p in MARKS:
				taps.append(inv*(p+Vector3.RIGHT*(.045 if side==".L" else -.045)))
		var sole:=rig.global_transform*c
		var base:=INF
		for p in taps:
			var point:Vector3=sole*p
			base=minf(base,point.y)
		var wanted:=c.origin+rig.global_basis.inverse()*(Vector3.UP*(deck+PLANT-base))
		var thigh:=b.origin-a.origin
		var shin:=c.origin-b.origin
		var goal:=wanted-a.origin
		var normal:=goal.normalized()
		var d:=minf(goal.length(),thigh.length()+shin.length()-.00005)
		if d<.01:continue
		var h:=(d*d+thigh.length_squared()-shin.length_squared())/(2.*d)
		var knee:=thigh.slide(normal)
		# Keep a forward bend if a straightened knee approaches its pole.
		var straight:=1.-smoothstep(.011,.049,knee.length())
		var pole:=knee.lerp((c.basis.z*.034).slide(normal),straight).normalized()
		var mid:=normal*h+pole*sqrt(maxf(.0,thigh.length_squared()-h*h))
		var above:=Basis(Quaternion(thigh.normalized(),mid.normalized()))*a.basis
		var below:=Basis(Quaternion(shin.normalized(),(normal*d-mid).normalized()))*b.basis
		var root:=rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis
		rig.set_bone_pose_rotation(upper,(root.inverse()*above).get_rotation_quaternion())
		rig.set_bone_pose_rotation(lower,(above.inverse()*below).get_rotation_quaternion())
		rig.set_bone_pose_rotation(foot,(below.inverse()*c.basis).get_rotation_quaternion())

# A horizontal fall uses the authored stagger, including its airborne phase.
# Test the deformed body, shoes and hair against the real stage deck and sill.
# Only the root translates. No individual limb is pulled out of its pose.
var support_ids:=PackedInt32Array()
var spans:=PackedInt32Array()
var joints:=PackedInt32Array()
var rest:=PackedVector3Array()
var factors:=PackedFloat32Array()
var shift:=Vector3.ZERO
func prepare(rig:Skeleton3D):
	if not support_ids.is_empty():return
	var data=FileAccess.open("res://prologue/booth_support.case",FileAccess.READ)
	if not data:return
	for name in JSON.parse_string(data.get_buffer(data.get_32()).get_string_from_utf8()):
		support_ids.append(rig.find_bone(name))
	while data.get_position()<data.get_length():
		var n:=data.get_8()
		spans.append(n)
		for j in n:
			joints.append(data.get_8())
			rest.append(Vector3(data.get_float(),data.get_float(),data.get_float()))
			factors.append(data.get_float())
	data.close()

func tumble(who,deck:float,pane:float):
	var rig:Skeleton3D=who.sk
	if not rig or not who.motions:return
	prepare(rig)
	var world:Array[Transform3D]=[]
	var base:=rig.global_transform
	for idx in support_ids:
		if idx<0:return
		world.append(base*rig.get_bone_global_pose(idx))
	var lowest:=INF
	var front:=-INF
	var k:=0
	for span in spans:
		var p:=Vector3.ZERO
		for link in span:
			var bone:=world[joints[k]]
			p+=bone.basis*rest[k]+bone.origin*factors[k]
			k+=1
		lowest=minf(lowest,p.y)
		front=maxf(front,p.z)
	shift=Vector3(.0,maxf(.0,deck+.007-lowest),minf(.0,pane-.11-front))
	var root:int=who.motions.root
	var parent:=rig.get_bone_parent(root)
	if parent>=0:base=base*rig.get_bone_global_pose(parent)
	rig.set_bone_pose_position(root,rig.get_bone_pose_position(root)+base.basis.inverse()*shift)
