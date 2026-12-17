extends RefCounted
# The rest chain is the ruler. Solve a triangle on one side of the torso,
# then key only local quaternions. No bone origins, scales or binds change.
static func elbow(a:Vector3,target:Vector3,pole:Vector3,u:float,v:float,bend:=.004)->Vector3:
	var ray:=a.direction_to(target)
	if ray.is_zero_approx():ray=Vector3.DOWN
	var d:=clampf(a.distance_to(target),absf(u-v)+.123,u+v-bend)
	var side:=pole.slide(ray)
	if side.length_squared()<.0001:side=Vector3.DOWN.slide(ray)
	if side.length_squared()<.0001:side=Vector3.RIGHT.slide(ray)
	var x:=(u*u-v*v+d*d)*.5/d
	return a+ray*x+side.normalized()*sqrt(maxf(0.,u*u-x*x))

static func solve(who,side:String,target:Vector3,wrist:Basis,pole:Vector3,bend:=.004):
	var sk:Skeleton3D=who.sk
	var first:int=who.ids["Arm"+side]
	var second:int=who.ids["Forearm"+side]
	var last:int=who.ids["Hand"+side]
	var a:=sk.get_bone_global_pose(first).origin
	var b:=sk.get_bone_rest(second).origin
	var c:=sk.get_bone_rest(last).origin
	var goal:=sk.to_local(target)
	var u:=b.length()
	var v:=c.length()
	var dst:=a+a.direction_to(goal)*clampf(a.distance_to(goal),absf(u-v)+.123,u+v-bend)
	var mid:=elbow(a,dst,sk.global_basis.inverse()*pole,u,v,bend)
	var upper:=a.direction_to(mid)
	var lower:=mid.direction_to(dst)
	# Bring the forearm into the plane of the palm without unrolling the
	# elbow. The deltoid follows only a fraction of forearm pronation.
	var hand:Basis=(sk.global_basis.inverse()*wrist).orthonormalized()
	var fore:=Basis(Quaternion((hand*c).normalized(),lower))*hand
	var swing:=Basis(Quaternion(b.normalized(),upper))
	var turn:=Basis(Quaternion((fore*b).normalized(),upper))*fore
	var upper_arm:=swing.slerp(turn,.19)
	var clavicle:=sk.get_bone_global_pose(sk.get_bone_parent(first)).basis.orthonormalized()
	sk.set_bone_pose_rotation(first,(clavicle.transposed()*upper_arm).get_rotation_quaternion())
	sk.set_bone_pose_rotation(second,(upper_arm.transposed()*fore).get_rotation_quaternion())
	sk.set_bone_pose_rotation(last,(fore.transposed()*hand).get_rotation_quaternion())

