extends RefCounted

# Follow both strides, rather than rotating each half of the hem as a rigid leg.
# Read local pose rotations only. Root turns, rolls and translation are immaterial.
static func _bend(v:Vector3)->float:
	return clampf(atan2(v.z,-v.y),-.82,1.87)

static func fit(sk:Skeleton3D,pose:String="",mix_in:float=1.)->void:
	if sk==null or sk.find_bone("GoreFront.L")<0:return
	var angles:=[Vector3.ZERO,Vector3.ZERO]
	for i in 2:
		var side:=".L" if i==0 else ".R"
		var t:=sk.get_bone_pose_rotation(sk.find_bone("Thigh"+side))
		if pose in ["roll","climb"]:
			var raw:=t*Vector3.DOWN
			var notch:=maxf(0.,atan2(raw.z,-raw.y)-1.62)
			t=Quaternion(Vector3.RIGHT,notch*.91*mix_in)*t
			sk.set_bone_pose_rotation(sk.find_bone("Thigh"+side),t.normalized())
		var leg:=t*Vector3.DOWN
		var below:=(t*sk.get_bone_pose_rotation(sk.find_bone("Shin"+side)))*Vector3.DOWN
		angles[i]=Vector3(_bend(leg),clampf(_bend(leg)-_bend(below),0.,2.23),leg.x)
	var rise:float=.5*(angles[0].x+angles[1].x)
	for i in 2:
		var s:=1. if i==0 else -1.
		var side:=".L" if i==0 else ".R"
		var diff:float=angles[i].x-rise
		var stride:=absf(diff)
		var spread:=clampf(s*angles[i].z-.09,-.146,.64)
		var air:=spread*.84 if spread>0. else spread*.54
		if pose=="leap":air*=1.19
		if pose=="climb":air*=1.05
		var folded:float=angles[i].y*.64+angles[1-i].y*.36
		for part in ["Front","Back"]:
			var d:=1. if part=="Front" else -1.
			var swing:=rise+diff*.608+stride*.39*d
			if pose=="climb" and d>0.:swing+=.157*stride
			var rise_gain:=1.175 if pose in ["run","roll","climb"] else (1.064 if pose in ["leap","sneak","crouch","kneel"] else .966)
			var lift:=clampf(swing*(rise_gain if d>0. else .85),-.69,2.32 if pose in ["roll","climb"] else 2.086)
			if d<0.:
				var pull:=.416*folded+.268*stride
				if pose in ["sit","sit_talk"]:pull*=.25
				if pose in ["run","leap","sneak"]:pull*=1.37
				if pose=="leap":pull*=1.16
				if pose=="climb":pull*=1.53
				lift-=pull
			var sweep:=.62 if pose in ["sit","sit_talk"] else (.297 if pose=="run" else .372)
			var drop:=clampf(folded*(sweep if d>0. else .193)+.028*stride,0.,1.04)
			if pose=="roll" and d>0.:drop+=.255*maxf(0.,lift-.61)
			var g:=sk.find_bone("Gore"+part+side)
			var h:=sk.find_bone("Sweep"+part+side)
			var root:=Quaternion(Vector3.RIGHT,-lift)*Quaternion(Vector3.BACK,air*s)
			var hem:=Quaternion(Vector3.RIGHT,drop)
			if mix_in<1.:
				root=sk.get_bone_pose_rotation(g).slerp(root,mix_in)
				hem=sk.get_bone_pose_rotation(h).slerp(hem,mix_in)
			sk.set_bone_pose_rotation(g,root)
			sk.set_bone_pose_rotation(h,hem)
		var adj=Vector3.ZERO
		match pose:
			"sit":adj=Vector3(-.26,.05,.03)
			"kneel":adj=Vector3(-.37,.394,.245)
			"roll":adj=Vector3(-.11,.397,.495)
			"climb":adj=Vector3(-.484,.378,.428)
			"crouch":adj=Vector3(-.21,.352,.176)
			"run":adj=Vector3(-.05,.108,.04)
			"reach":adj=Vector3(0.,.133,.018)
			"leap":adj=Vector3(0.,.20,.11)
			"sneak":adj=Vector3(-.224,.267,.177)
			"walk":adj=Vector3(0.,.097,0.)
			"idle":adj=Vector3(0.,.117,0.)
		adj*=mix_in
		if adj!=Vector3.ZERO:
			var clav:=sk.get_bone_pose_rotation(sk.find_bone("Clavicle"+side))
			var arm:=sk.find_bone("Arm"+side)
			if pose in ["roll","climb","kneel","reach"]:
				var upper:=clav*sk.get_bone_pose_rotation(arm)
				var palm:=upper*sk.get_bone_pose_rotation(sk.find_bone("Forearm"+side))
				var v:=Vector3(s*.38,-.92,0.)
				var chest:=sk.get_bone_pose_rotation(sk.find_bone("Spine"))*sk.get_bone_pose_rotation(sk.find_bone("Chest"))
				var shown:float=(chest*((upper*v)+(palm*v))).y
				adj*=clampf((.15-shown)*1.88,0.,1.)
			var spread_pose:=Quaternion(Vector3.RIGHT,adj.x)*Quaternion(Vector3.UP,adj.z*s)*Quaternion(Vector3.BACK,adj.y*s)
			sk.set_bone_pose_rotation(arm,(clav.inverse()*spread_pose*clav*sk.get_bone_pose_rotation(arm)).normalized())
