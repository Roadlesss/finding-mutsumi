extends "res://actors/footwork.gd"

# Sakiko crosses the lit threshold on a 4.7 m/s route. Keep the authored
# bank's upper-body rhythm, and place the sole at world-space steps along
# the same arc. Distances below refer to the leading ball of her loafer.
const TREAD:=Vector3(.0,-.11506,.102)
const HEEL:=Vector3(.0,-.11506,-.042)
const STEP:=1.275
const STANCE:=.32
const SWING:=.66
var approach:=0.
var distance:=.0
var span:=STEP
var previous:=Vector3.INF
var plants:={}
var startup:={}
var rhythm:=0
var solved:={}
var soles:={}

func clock(a,pose:String,t:float,dt:float)->float:
	var old:=loop
	var time:=super.clock(a,pose,t,dt)
	if not pose in ["jog","run"]:return time
	if old!=pose:
		span=approach/maxf(1.,roundf(approach/STEP)) if pose=="jog" and approach>.12 else 1.374
		distance=.0
		previous=a.global_position
		rhythm=-1
		plants.clear()
		startup.clear()
		for s in [".R",".L"]:
			var ankle:Transform3D=a.sk.global_transform*a.sk.get_bone_global_pose(a.ids["Foot"+s])
			startup[s]=ankle
	distance+=previous.distance_to(a.global_position)
	previous=a.global_position
	var period:=float(a.motions.tracks[pose][1])
	phase=(.566 if pose=="jog" else .438)+distance*period/(2.*span)
	return phase

func _prepare(actor):
	var obj:MeshInstance3D=actor.figure.find_child("Costume",true,false)
	var feet={".L":PackedVector3Array(),".R":PackedVector3Array()}
	var foot_indices:={}
	for id in obj.skin.get_bind_count():
		var name0:String=obj.skin.get_bind_name(id)
		if name0=="":name0=actor.sk.get_bone_name(obj.skin.get_bind_bone(id))
		if name0 in ["Foot.L","Foot.R"]:foot_indices[id]=name0.right(2)
	for k in obj.mesh.get_surface_count():
		var dye:String=obj.mesh.surface_get_material(k).resource_name
		if not dye.begins_with("Shoe_"):continue
		var arr=obj.mesh.surface_get_arrays(k)
		var pos:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=arr[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
		var width:=int(bones.size()/pos.size())
		for i in pos.size():
			var id:int=bones[width*i]
			if not foot_indices.has(id) or weights[width*i]<.997:continue
			var point:Vector3=obj.skin.get_bind_pose(id)*pos[i]
			if point.y<-.086:feet[foot_indices[id]].append(point)
	soles=feet

func _bottom(s:String,frame:Transform3D)->float:
	var raw:PackedVector3Array=soles[s]
	if raw.is_empty():return minf((frame*HEEL).y,(frame*TREAD).y)
	var samples:=frame*raw
	var lowest:=INF
	for center in samples:lowest=minf(lowest,center.y)
	return lowest

func _aim(a,s:String,foot:Transform3D)->Transform3D:
	var side:=1. if s==".L" else -1.
	var n:=roundi((distance-(span if side>0. else .0))/(span*2.))*2+(1 if side>0. else 0)
	var runout:=clampf(approach-distance,.0,approach) if loop=="jog" else 22.
	var d:=distance-float(n)*span
	var weight:=1.-smoothstep(STANCE,SWING,absf(d))
	# A shorter final stride lets both feet come to rest together.
	var finish:=1.-smoothstep(.0,.65,runout)
	var start:=1.-smoothstep(.0,.78,distance)
	var floor_y:float=a.global_position.y
	var to:Transform3D=foot
	if weight>0.:
		if not plants.has(n):
			var level:Basis=Basis(Vector3.UP,a.global_rotation.y+side*.055)
			var mark:Vector3=a.global_position+a.global_basis*Vector3(.091*side,.0,.115-d)
			if n==0:mark=startup[s]*TREAD
			mark.y=floor_y+.0007
			plants[n]=Transform3D(level,mark)
		var station:Transform3D=plants[n]
		var pitch:=.51*smoothstep(.0,.42,d)*(1.-finish)
		var angle:=station.basis*Basis(Vector3.RIGHT,pitch)
		var engaged:=Transform3D(angle,station.origin-angle*TREAD)
		to=foot.interpolate_with(engaged,weight)
		if weight>.999:
			reached[s]=[station.origin,true]
			if n>rhythm:
				rhythm=n
				last_side=s
				beats+=1
	if n<0 or (start>0. and s==".L"):
		var roll:Transform3D=startup[s]
		var stride:=clampf(distance/.82,.0,1.)
		roll.origin.y+=.114*sin(PI*stride)
		to=to.interpolate_with(roll,start)
	if finish>0. and weight<.995:
		var parked:Basis=Basis(Vector3.UP,a.global_rotation.y+.075*side)
		var spot:Vector3=a.global_position+a.global_basis*Vector3(side*.083,.116,.018)
		to=to.interpolate_with(Transform3D(parked,spot),finish)
	# Clearance of each end of the physical leather sole. The foot lifts on
	# the return arc so the heel never scuffs into a second sliding stance.
	var clearance:=_bottom(s,to)-floor_y
	var air:=smoothstep(STANCE,.76,absf(d))*(1.-finish)*(1.-start)
	var want:=.00012+.063*air
	if weight>.999 or clearance<want:to.origin.y+=want-clearance
	return to

func fit(a,dt:float):
	var rig:Skeleton3D=a.sk
	if not a.visible:return
	if soles.is_empty():_prepare(a)
	if not loop in ["jog","run"]:
		super.fit(a,dt)
		var lower:=INF
		for s in [".L",".R"]:
			lower=minf(lower,_bottom(s,rig.global_transform*rig.get_bone_global_pose(a.ids["Foot"+s])))
		var rest:=rig.get_bone_pose_position(a.ids.Pelvis)
		rest.y+=a.global_position.y+.00012-lower
		rig.set_bone_pose_position(a.ids.Pelvis,rest)
		return
	reached.clear()
	var targets:={}
	var height:=INF
	# Solve against both legs before shifting the single, shared pelvis.
	var pelvis:int=a.ids.Pelvis
	var p:=rig.get_bone_pose_position(pelvis)
	for s in [".L",".R"]:
		var u:Transform3D=rig.get_bone_global_pose(a.ids["Thigh"+s])
		var v:Transform3D=rig.get_bone_global_pose(a.ids["Shin"+s])
		var w:Transform3D=rig.get_bone_global_pose(a.ids["Foot"+s])
		var goal:Transform3D=rig.global_transform.affine_inverse()*_aim(a,s,rig.global_transform*w)
		targets[s]=goal
		var reach:=u.origin.distance_to(v.origin)+v.origin.distance_to(w.origin)-.003
		var delta:=u.origin-goal.origin
		var bound:=sqrt(maxf(.0,reach*reach-delta.x*delta.x-delta.z*delta.z))-delta.y
		height=minf(height,bound)
	var bounce:=.028*cos(distance/span*TAU+PI)-.012
	rise=minf(height,lerpf(rise,minf(height,bounce),1.-exp(-dt*26.)))
	rise=maxf(-.149,rise)
	p.y+=rise
	rig.set_bone_pose_position(pelvis,p)
	a.joint("Chest",Vector3(.012*absf(spinning),spinning*.41,-spinning*.25))
	for s in [".L",".R"]:
		var idx:int=a.ids["Foot"+s]
		var goal:Transform3D=targets[s]
		var base:=rig.get_bone_global_pose(idx)
		_ankle(rig,a.ids,s,goal.origin-base.origin,.0)
		var done:=rig.get_bone_global_pose(idx)
		done.basis=goal.basis
		rig.set_bone_global_pose(idx,done)
		var toe:=done*TREAD
		var heel:=done*HEEL
		sensors[s]=minf(toe.y,heel.y)
		toe_tip[s]=toe.y<=heel.y+.00001
		solved[s]=done.origin.distance_to(goal.origin)

# The regular hem bank follows the original clip. The longer blue pleats
# also have to clear the knee after contact with the threshold is solved.
func outfit(a):
	var sk:Skeleton3D=a.sk
	# The wardrobe bank animates rotations only. Restore bind translations
	# before applying absolute offsets, including the first frame at rest.
	for s in [".L",".R"]:
		for name0 in ["GoreFront","GoreBack","SweepFront","SweepBack"]:
			var bone:=sk.find_bone(name0+s)
			if bone>=0:sk.set_bone_pose_position(bone,sk.get_bone_rest(bone).origin)
	if not loop in ["run","jog"]:return
	var wind:=smoothstep(.08,.4,distance)
	if loop=="jog":wind*=smoothstep(.0,.41,approach-distance)
	if distance<=.0:return
	var front:=[]
	for s in [".L",".R"]:
		var v:Vector3=sk.get_bone_pose_rotation(a.ids["Thigh"+s])*Vector3.DOWN
		front.append(smoothstep(.051,.811,atan2(v.z,-v.y)))
	for i in 2:
		var side:=".L" if i==0 else ".R"
		var flare:float=(.226*front[i]+.127*front[1-i])*wind
		for patch in ["GoreFront","SweepFront"]:
			var j:=sk.find_bone(patch+side)
			if j<0:continue
			var value:=flare*(1. if patch=="GoreFront" else .437)
			var q:=sk.get_bone_pose_rotation(j)
			sk.set_bone_pose_rotation(j,(Quaternion(Vector3.RIGHT,-value)*q).normalized())
	# Lift the rear lining off the returning calf. Offsets are per panel
	# in root space, so the lower bias doesn't get applied twice to a child.
	var spread:=smoothstep(.0,.072,distance)
	if loop=="jog":spread*=smoothstep(.0,.22,approach-distance)
	var brake:=.0
	if loop=="jog":
		# The back pleat catches up a little later than the braking knee.
		var stop:=approach-distance
		brake=(1.-smoothstep(.382,.714,stop))*smoothstep(.06,.235,stop)
	var level:=sk.get_bone_global_pose(a.ids["Root"]).basis
	for i in 2:
		var sign_x:=1. if i==0 else -1.
		var side:=".L" if i==0 else ".R"
		for part in ["Front","Back"]:
			var front_bit:bool=part=="Front"
			var g:=sk.find_bone("Gore"+part+side)
			var h:=sk.find_bone("Sweep"+part+side)
			if g<0 or h<0:continue
			var high:=sk.get_bone_global_pose(g)
			var low:=sk.get_bone_global_pose(h)
			var bias:=Vector3(sign_x*.021,.014 if front_bit else .048,.043 if front_bit else -.078)
			if not front_bit:bias+=Vector3(.0,.028,-.059)*brake
			high.origin+=level*bias*spread
			bias.z=.084 if front_bit else -.153-.067*brake
			low.origin+=level*bias*spread
			sk.set_bone_global_pose(g,high)
			sk.set_bone_global_pose(h,low)
		# The forearm passes beside the pleats during the backswing.
		var elbow:=sk.get_bone_global_pose(a.ids["Arm"+side])
		var extra:=.0
		if loop=="run":
			var palm:=sk.get_bone_global_pose(a.ids["Hand"+side]).origin
			extra=.142*(1.-smoothstep(.91,1.11,palm.y))
		elbow.basis=Basis(Vector3.BACK,sign_x*(.149+extra)*spread)*elbow.basis
		sk.set_bone_global_pose(a.ids["Arm"+side],elbow)

