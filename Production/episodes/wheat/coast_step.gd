extends "res://actors/footwork.gd"

# The track translates beneath a camera travelling with the pair. Keep
# planted shoes in the boardwalk's space, not fixed in the camera's space.
var road:Node3D
var mark:=.0

func track(node:Node3D):
	road=node
	mark=road.position.z
	return self

func clock(a,pose:String,t:float,dt:float)->float:
	if is_instance_valid(road):
		var delta:=road.position.z-mark
		mark=road.position.z
		if last.is_finite():last.z+=delta
		for key in reached:reached[key][0].z+=delta
	return super.clock(a,pose,t,dt)

func fit(a,dt:float):
	# Keep the heels below the lower edge of the long brown dress. Tighten
	# the reach at the knee before the shared solver plants each foot.
	var rig:Skeleton3D=a.sk
	if loop in ["jog","run","walk","jump"] and a.role in ["nyamu","mutsumi"]:
		for side in [".L",".R"]:
			var thigh:int=a.ids["Thigh"+side]
			var shin:int=a.ids["Shin"+side]
			var knee:Transform3D=rig.get_bone_global_pose(shin)
			var foot:Transform3D=rig.get_bone_global_pose(a.ids["Foot"+side])
			var hip:Transform3D=rig.get_bone_global_pose(thigh)
			var stride:=knee.origin-hip.origin
			var back:=maxf(.0,-stride.z)
			var ceiling:=.172 if a.role=="mutsumi" else .222
			if back>ceiling or stride.z>ceiling+.021:
				var restrained:=stride
				restrained.z=clampf(restrained.z,-ceiling,ceiling+.021)
				restrained.y=-sqrt(maxf(.006,stride.length_squared()-restrained.x*restrained.x-restrained.z*restrained.z))
				hip.basis=Basis(Quaternion(stride.normalized(),restrained.normalized()))*hip.basis
				rig.set_bone_global_pose(thigh,hip)
				knee=rig.get_bone_global_pose(shin)
				foot=rig.get_bone_global_pose(a.ids["Foot"+side])
			if a.role=="mutsumi" and foot.origin.y>.227:
				var release:=foot.origin-knee.origin
				var direction:=release
				direction.y=minf(direction.y,-.191)
				knee.basis=Basis(Quaternion(release.normalized(),direction.normalized()))*knee.basis
				rig.set_bone_global_pose(shin,knee)
	super.fit(a,dt)
