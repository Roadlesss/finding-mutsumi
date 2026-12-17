extends RefCounted

const POSE:=preload("pose.gd")
const TOP:=.969
const STANCE:=.372
var still:=0.
var rail:Node3D
var target:=Vector3.ZERO
var lean:=0.

func install(dock:Node3D,coast,z:float):
	# The working mooring lines hang well below the palms. A second
	# polished guard rail is connected directly to the three upright posts.
	rail=Node3D.new()
	dock.add_child(rail)
	rail.position=Vector3(0,TOP,z)
	var wood:=StandardMaterial3D.new()
	wood.resource_name="plank"
	wood.albedo_color=Color("a56237")
	var brass:=StandardMaterial3D.new()
	brass.resource_name="copper"
	brass.albedo_color=Color("de965e")
	for side in [-1.,1.]:
		for part in [[.916,.825,.038],[.173,.058,.044],[1.657,.052,.044],[.254,.011,.039],[1.582,.011,.039]]:
			var path:=CylinderMesh.new()
			path.radial_segments=40
			path.rings=4
			path.height=2.*part[1]
			path.bottom_radius=part[2]
			path.top_radius=part[2]
			var model:=MeshInstance3D.new()
			rail.add_child(model)
			model.position=Vector3(side*float(part[0]),-float(part[2]),0.)
			model.rotation.z=PI*.5
			model.mesh=path
			model.material_override=coast._finish("coast","Quarterdeck",wood if part[1]>.1 else brass)

func reset():
	lean=.0
	still=.0

func advance(distance:float,end:float,walking:bool,dt:float):
	var high:=smoothstep(end-.273,end-.014,distance)
	still=move_toward(still,1. if not walking else .0,dt*3.27)
	lean=move_toward(lean,high,dt*1.82)
	target=rail.global_position

func _plant(a,w:float):
	if w<=.001:return
	var bank=a.motions
	if not bank or not bank.tracks.has("rest_day"):return
	var tr:Array=bank.tracks["rest_day"]
	var j:=int(tr[0])+int(bank.stride)*floori(float(tr[2])*.261)
	var sk:Skeleton3D=a.joints
	var origin:Vector3=bank.base+bank._v3(j)*bank.height
	sk.set_bone_pose_position(bank.root,sk.get_bone_pose_position(bank.root).lerp(origin,w))
	for key in ["Pelvis","Thigh.R","Thigh.L","Shin.R","Shin.L","Foot.R","Foot.L","Toe.R","Toe.L","Spine","Chest"]:
		if not a.ids.has(key):continue
		var k:int=a.ids[key]
		var slot:int=bank.bones.find(k)
		if slot<0:continue
		var q:Quaternion=bank._q(j+slot*4+3)
		sk.set_bone_pose_rotation(k,sk.get_bone_pose_rotation(k).slerp(q,w).normalized())

func pose(a):
	if not is_instance_valid(rail) or not a.get("sk"):return
	var rest:=smoothstep(.0,.96,still)
	var grip:=smoothstep(.01,.97,lean)
	_plant(a,maxf(rest,grip))
	var ny:bool=a.role=="nyamu"
	var breath:=sin(a.clock*1.64+(.0 if ny else .8))
	a.joint("Spine",Vector3(.06+.029*breath,.0,.0)*grip)
	a.joint("Chest",Vector3(.061 if ny else .038,.041 if ny else -.017,.0)*grip)
	var s:=1. if ny else -1.
	var suffix:=".L" if ny else ".R"
	a.gesture(".R" if ny else ".L","relaxed",1.)
	if grip<.01:return
	POSE.arm(a,not ny,Vector3(-s*.312,-.953,-.068),Vector3(-s*.032,-.926,.38+.046*breath),grip)
	# Each hand's lowest pad is calibrated against the round rail, including
	# finger weights. The right and left models have different palm depths.
	var point:=Vector3(a.global_position.x-s*.226,target.y+(.05081 if ny else .04581),target.z+.083)
	var elbow:=point+Vector3(-s*.113,.041,.272)
	POSE.grip(a,s,point,Vector3(-.1*s,-.139,-.997),grip,Vector3(.0,-1.,.0),elbow)
	a.gesture(suffix,"hold_prop",.31*grip)

