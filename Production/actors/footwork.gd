extends RefCounted
# A locomotion clip is recorded in place. The foot at support phase moves
# back through bind space at the nominal speed below. Route distance, not
# real-time seconds, advances the phase so a stop doesn't keep cycling.
const SPEED={"jog":5.53,"run":7.79,"walk":.884}
const START={"jog":.431,"run":.311,"walk":.641}
var last:=Vector3.INF
var previous_yaw:=0.
var phase:=0.
var loop:=""
var pivot:=-1.
var spinning:=0.
var rise:=0.
var reached:={}
var toe_tip:={}
var sensors:={}
var last_side:=""
var beats:=0
var frozen:=false

func clock(a,pose:String,t:float,dt:float)->float:
	var now:Vector3=a.global_position
	var delta:float=last.distance_to(now) if last!=Vector3.INF else 0.
	var angle:float=wrapf(a.global_rotation.y-previous_yaw,-PI,PI) if last!=Vector3.INF else 0.
	spinning=lerpf(spinning,clampf(angle/maxf(dt,.002)*.039,-.31,.31),1.-exp(-dt*17.))
	last=now
	previous_yaw=a.global_rotation.y
	if loop!=pose:
		phase=START.get(pose,0.)
		reached.clear()
		loop=pose
	if not SPEED.has(pose):return t
	if not frozen:
		var ratio:float=1./float(SPEED[pose])
		phase+=minf(delta,.28)*ratio
	return phase

func _ankle(rig:Skeleton3D,ids:Dictionary,side:String,offset:Vector3,twist:float):
	var u:int=ids["Thigh"+side]
	var v:int=ids["Shin"+side]
	var w:int=ids["Foot"+side]
	var a:=rig.get_bone_global_pose(u)
	var b:=rig.get_bone_global_pose(v)
	var c:=rig.get_bone_global_pose(w)
	var goal:=c.origin+offset-a.origin
	var thigh:=b.origin-a.origin
	var shin:=c.origin-b.origin
	var axis:=goal.normalized()
	var total:=clampf(goal.length(),.12,thigh.length()+shin.length()-.00016)
	var pivot_at:=(total*total+thigh.length_squared()-shin.length_squared())/(2.*total)
	var pole:=thigh.slide(axis)
	if pole.length_squared()<.00015:pole=Vector3.BACK.slide(axis)
	var knee:=axis*pivot_at+pole.normalized()*sqrt(maxf(0.,thigh.length_squared()-pivot_at*pivot_at))
	a.basis=Basis(Quaternion(thigh.normalized(),knee.normalized()))*a.basis
	b.basis=Basis(Quaternion(shin.normalized(),(axis*total-knee).normalized()))*b.basis
	b.origin=a.origin+knee
	c.basis=Basis(Vector3.UP,twist)*c.basis
	c.origin=a.origin+axis*total
	rig.set_bone_global_pose(u,a)
	rig.set_bone_global_pose(v,b)
	rig.set_bone_global_pose(w,c)

func fit(a,dt:float):
	var rig:Skeleton3D=a.sk
	var active:=SPEED.has(loop)
	var turning:=pivot>=0. and pivot<1.
	var plant:Dictionary={}
	var clearance:=1.
	for s in [".L",".R"]:
		var ankle:=rig.get_bone_global_pose(a.ids["Foot"+s])
		var heel:=ankle*Vector3(0,-.109,-.047)
		var toe:=ankle*Vector3(0,-.104,.135)
		var shoe:=toe if toe.y<heel.y else heel
		toe_tip[s]=toe.y<heel.y
		plant[s]=shoe
		clearance=minf(clearance,shoe.y)
	var swing:=.0
	if active:
		swing=.027 if loop=="jog" else .034 if loop=="run" else .002
	# Keep a short ballistic flight between running steps. The original
	# long stride bank lifts BOTH shoes 20cm even during a slowed approach.
	var lift:float=maxf(0.,clearance-.019)*.21
	var target:=clampf(.003+minf(lift,swing)-clearance,-.176,.056)
	rise=lerpf(rise,target,1.-exp(-dt*72.))
	if clearance+rise<.001:rise=.001-clearance
	var pelvis:int=a.ids["Pelvis"]
	var p:=rig.get_bone_pose_position(pelvis)
	p.y+=rise
	rig.set_bone_pose_position(pelvis,p)
	a.joint("Chest",Vector3(.012*absf(spinning),spinning*.41,-spinning*.25))
	for s in [".L",".R"]:
		var shoe:Vector3=plant[s]+Vector3.UP*rise
		var offset:=Vector3.ZERO
		var twist:=0.
		var height:float=plant[s].y
		if turning:
			var leading:bool=(s==".L")==(spinning>0.)
			var step:=clampf((pivot-(.0 if leading else .38))/.62,0.,1.)
			var lift_phase:=sin(step*PI)
			offset.y+=.061*lift_phase
			offset.z+=.085*lift_phase
			twist=spinning*1.11*sin(PI*2.*step)
		elif active and height<.047:
			var world:=rig.to_global(shoe)
			if not reached.has(s) or reached[s][1]!=toe_tip[s]:
				reached[s]=[world,toe_tip[s]]
				if s!=last_side:
					last_side=s
					beats+=1
			offset=rig.global_basis.inverse()*(reached[s][0]-world)
			offset.y=.001-shoe.y
			offset=offset.limit_length(.066)*(1.-smoothstep(.011,.047,height))
		else:
			reached.erase(s)
		if offset.length_squared()>.0000001 or absf(twist)>.001:_ankle(rig,a.ids,s,offset,twist)
		sensors[s]=height+rise+offset.y
