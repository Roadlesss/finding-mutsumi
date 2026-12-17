extends RefCounted
# Body, including all five nail islands, stays in the original skin. The casts
# have wrist joints and no finger joints. Work in each wrist's measured bind
# frame, in metres. X points to the thumb, Y to the fingertips, Z into the palm.
var mesh:MeshInstance3D
var person
var previous:Mesh
var roles:=[]
var pose:=PackedFloat32Array()
var radius:=.0184
var counts:=[0,0]
var spans:=[.975,1.]
var frame_grip:=Vector3(.0,.055,.026)
var channels:=[[],[]]
var states:=["relax","relax"]
var tips:=[{},{}]
var indexes:=[{},{}]
var world_contact:=[Vector3.ZERO,Vector3.ZERO]
static var prepared:={}
var sculpted:=false

# The common pre-export data retains the original UV/nail masks and two
# subdivision levels. Map finger influences back to the corresponding wrist,
# since the motions below express the individual contacts as blend shapes.
func _polish(a,data:Array)->Array:
	var path:="res://actors/palms/"+str(a.role)+".bin"
	if not FileAccess.file_exists(path):return data
	var file:=FileAccess.open_compressed(path,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not file:return data
	var raw:Array=file.get_var(false)
	file.close()
	if raw.size()!=Mesh.ARRAY_MAX or raw[Mesh.ARRAY_VERTEX].size()<=data[Mesh.ARRAY_VERTEX].size():return data
	var skin:=mesh.skin
	var count:=skin.get_bind_count()
	var hand_ids:=[-1,-1]
	for i in mini(count,28):
		for j in 2:
			var key:="Hand.L" if j==0 else "Hand.R"
			if skin.get_bind_bone(i)==a.sk.find_bone(key) or skin.get_bind_name(i)==key:hand_ids[j]=i
	if hand_ids.has(-1):return data
	var slot:PackedInt32Array=raw[Mesh.ARRAY_BONES]
	var w:PackedFloat32Array=raw[Mesh.ARRAY_WEIGHTS]
	var binds:=count-30 if mesh.get_meta("articulated",false) else count
	for i in range(0,slot.size(),4):
		for j in 4:
			var k:=i+j
			if slot[k]<binds:continue
			if slot[k]>=binds+30:return data
			var id:int=hand_ids[0 if slot[k]<binds+15 else 1]
			slot[k]=id
			for k2 in range(i,k):
				if slot[k2]==id:
					w[k2]+=w[k]
					w[k]=.0
					break
	raw[Mesh.ARRAY_BONES]=slot
	raw[Mesh.ARRAY_WEIGHTS]=w
	sculpted=true
	return raw


static func axes(left:bool)->Basis:
	var d:=1. if left else -1.
	var along:=Vector3(.451*d,-.856,.252).normalized()
	var thumb:=Vector3(-.244*d,.154,.957).normalized()
	thumb=(thumb-along*thumb.dot(along)).normalized()
	return Basis(thumb,along,-d*thumb.cross(along)).orthonormalized()

func fit(a,blade:=false):
	if not a or not a.get("sk") or not a.get("figure"):return
	person=a
	person.set_meta("custom_fingers",true)
	mesh=a.figure.find_child("Body",true,false) as MeshInstance3D
	if not mesh or not mesh.skin:return
	previous=mesh.get_meta("hand_bind_mesh",mesh.mesh)
	if previous.get_surface_count()!=1:return
	mesh.set_meta("hand_bind_mesh",previous)
	var cache_key:=str(a.role)+"-blade" if blade else str(a.role)
	if prepared.has(cache_key):
		var old:Dictionary=prepared[cache_key]
		indexes=old.indexes
		tips=old.tips
		spans=old.spans
		counts=old.counts
		channels=old.channels
		roles=old.roles
		sculpted=old.sculpted
		pose.resize(roles.size())
		_attach(old.body)
		return
	var data:=_polish(a,previous.surface_get_arrays(0))
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var bones:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var width:=int(float(bones.size())/points.size())
	var body:=ArrayMesh.new()
	body.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var morphs:=[]
	roles.clear()
	pose.clear()
	var patterns:=[["relax","bar"],["relax","bar","hold"]]
	if not blade:
		if person.role=="umiri":patterns=[["relax","strum","pluck","talk"],["relax","press","shift","talk"]]
		else:patterns=[["relax","bar","hold","shutter","click","reach"],["relax","bar","hold","support"]]
	for j in 2:
		var left:=j==1
		var key:="Hand.L" if left else "Hand.R"
		var hand:int=person.sk.find_bone(key)
		var bind:=-1
		for i in mesh.skin.get_bind_count():
			if mesh.skin.get_bind_bone(i)==hand or mesh.skin.get_bind_name(i)==key:
				bind=i
				break
		if bind<0:continue
		var wrist:Vector3=mesh.skin.get_bind_pose(bind).affine_inverse().origin
		var axis:=axes(left)
		var measured:=[]
		var reach:=.0
		for i in points.size():
			var valid:=false
			for k in width:
				if bones[i*width+k]==bind and weights[i*width+k]>.89:valid=true
			if not valid:continue
			var local:=axis.transposed()*(points[i]-wrist)
			reach=maxf(reach,local.y)
			measured.append([i,local])
		counts[j]=measured.size()
		spans[j]=clampf(reach/.1553,.883,1.134)
		tips[j]={}
		indexes[j]={}
		channels[j]=[]
		for key2 in patterns[j]:
			var tag:String=key+"_"+key2
			indexes[j][key2]=roles.size()
			channels[j].append(roles.size())
			body.add_blend_shape(tag)
			roles.append(tag)
			var target:=[]
			target.resize(Mesh.ARRAY_MAX)
			var xyz:=points.duplicate()
			var face:=normals.duplicate()
			var high:=[.0,.0,.0,.0,.0]
			var contact:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
			for item in measured:
				var n:int=item[0]
				var local:Vector3=item[1]/float(spans[j])
				if local.y<.024:continue
				var id:=digit(local)
				var q:=_bend(local,id,key2)
				var solution:Vector3=q[0]*float(spans[j])
				var orientation:Basis=q[1]
				xyz[n]=wrist+axis*solution
				face[n]=(axis*orientation*axis.transposed()*normals[n]).normalized()
				if local.y>high[id]:
					high[id]=local.y
					contact[id]=solution
			tips[j][key2]=contact
			target[Mesh.ARRAY_VERTEX]=xyz
			target[Mesh.ARRAY_NORMAL]=face
			if data[Mesh.ARRAY_TANGENT]!=null:target[Mesh.ARRAY_TANGENT]=data[Mesh.ARRAY_TANGENT]
			morphs.append(target)
			pose.append(.0)
	if morphs.is_empty():return
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,morphs)
	prepared[cache_key]={"body":body,"indexes":indexes,"tips":tips,"spans":spans,"counts":counts,"channels":channels,"roles":roles,"sculpted":sculpted}
	_attach(body)

func _attach(body:ArrayMesh):
	var mat:=mesh.get_active_material(0)
	mesh.mesh=body
	if mat:
		if mat is ShaderMaterial and sculpted:mat.set_shader_parameter("fitted_palm",true)
		mesh.set_surface_override_material(0,mat)
	relax()

static func digit(p:Vector3)->int:
	if p.x>.033:return 4
	return int(p.x<.006)+int(p.x<-.014)+int(p.x<-.029)

# Route opposition around the outside of the shaft. A straight interpolation
# across the palm would drive the IP joint through the top of the index.
func _oppose(p:Vector3)->Array:
	var base:=Vector3(.032,.034,.006)
	var ray:=Vector3(.043,.058,.001).normalized()
	var length:=(p-base).dot(ray)
	var t:=clampf(length/.072,0.,1.)
	var u:=1.-t
	var a:=Vector3(.046,.007,.023)
	var b:=Vector3(.029,.008,.055)
	var c:=Vector3(.004,.037,.062)
	var spine:=base*u*u*u+a*3.*u*u*t+b*3.*u*t*t+c*t*t*t
	var tangent:=((a-base)*u*u+(b-a)*2.*u*t+(c-b)*t*t).normalized()
	var rot:=Quaternion(ray,tangent)
	var target:=spine+rot*(p-base-ray*(t*.072))
	var tw:=smoothstep(.033,.057,p.x)*smoothstep(.026,.056,p.y)
	var src:=_wrap(p,0)
	return [(src[0] as Vector3).lerp(target,tw),(src[1] as Basis).slerp(Basis(rot),tw)]

func _thumb(p:Vector3,kind:String)->Array:
	if kind=="bar":return _oppose(p)
	# Opposition starts at the saddle joint, then the distal segment rests
	# across either the index phalanx or the back of the instrument neck.
	var hinge:=Vector3(.032,.034,.006)
	var end:=Vector3(.066,.096,.019)
	match kind:
		"hold","shutter","click":end=Vector3(.022,.084,.052)
		"press","shift":end=Vector3(.044,.047,.078)
		"strum","pluck":end=Vector3(.027,.088,.045)
		"support","reach":end=Vector3(.06,.095,.026)
		"talk":end=Vector3(.067,.097,.014)
	var u:=smoothstep(.033,.058,p.x)*smoothstep(.025,.049,p.y)
	var ray:=(Vector3(.075,.092,.007)-hinge).normalized()
	var turn:=Quaternion.IDENTITY.slerp(Quaternion(ray,(end-hinge).normalized()),u)
	var destination:=hinge+turn*(p-hinge)
	var tip:=smoothstep(.057,.078,p.x)*smoothstep(.059,.086,p.y)
	if kind in ["press","shift"]:
		destination+=Vector3(.0,.0,.003)*tip
	return [destination,Basis(turn)]

func _bend(p:Vector3,i:int,kind:String)->Array:
	if i==4:
		var q:=_thumb(p,kind)
		if kind=="bar" or p.x>.045:return q
		var prior:=_bend(p,0,kind)
		var w:=smoothstep(.033,.045,p.x)
		return [(prior[0] as Vector3).lerp(q[0],w),(prior[1] as Basis).slerp(q[1],w)]
	if kind=="bar":return _wrap(p,i)
	# Integrated tangent at MCP, PIP and DIP. Nails share the distal frame.
	var hinge:float=[.074,.076,.071,.063][i]
	if p.y<=hinge:return [p,Basis.IDENTITY]
	var curl:float=[.526,.667,.827,.951][i]
	var spread:=.018
	var arch:=.0
	match kind:
		"press","shift":
			curl=[1.56,1.656,1.594,1.015][i]
			var down:bool=(i==0 or i==2) if kind=="press" else (i==1 or i==3)
			if down:curl+=.413 if i<3 else .169
			arch=-.15 if down else -.253
			spread=.073
		"strum","pluck":
			curl=[1.243,1.816,2.227,2.426][i] if kind=="strum" else [1.953,1.357,2.321,2.553][i]
			arch=.039
		"shutter","click":
			curl=([.652,1.798,2.144,2.337] if kind=="shutter" else [1.21,1.837,2.219,2.284])[i]
			arch=.018 if i>0 else -.11
		"support":curl=[.49,.546,.667,.723][i]
		"hold":curl=[1.622,2.034,2.246,2.429][i]
		"reach":curl=[.177,.406,.593,.634][i]
		"talk":
			curl=[.304,.547,.683,.771][i]
			spread=.146
	var length:float=[.0778,.0795,.0712,.0633][i]
	var distance:=p.y-hinge
	var joint:=Vector3(p.x,hinge,.0)
	var theta:=.0
	var delta:=length/9.
	for step in 10:
		var segment:=clampf(distance-step*delta,.0,delta)
		if segment<=.0:break
		var along:float=(step+.5)/9.
		theta=arch+curl*(.274*smoothstep(.0,.144,along)+.466*smoothstep(.291,.618,along)+.26*smoothstep(.678,.887,along))
		joint+=Vector3(.0,cos(theta),sin(theta))*segment
	var rot:=Basis(Vector3.RIGHT,theta)
	var moved:=joint+rot*Vector3(.0,.0,p.z)
	moved.x+=(1.57-i)*spread*distance*.37
	return [moved,rot]

func _wrap(p:Vector3,i:int)->Array:
	# The hand encloses a live cylinder. The inner pads run on its surface,
	# the back of each nail stays at the tip's outer radius.
	var hinge:=frame_grip.y
	if p.y<=hinge:return [p,Basis.IDENTITY]
	var delta:=p.y-hinge
	# Taper continuously across the web and metacarpals. Discrete per-finger
	# paths would pinch the shared triangles on the back of the hand.
	var w:=smoothstep(.072,.104,p.y)
	var pivot:=smoothstep(-.035,.02,p.x)
	var curve:=frame_grip.z+lerpf(lerpf(-.0006,.0006,pivot),[.0006,.0003,.0,-.0007][i],w)
	var drift:=lerpf(.0012,[.0014,.0017,-.0011,.0035][i],w)
	var relative:=p.z-drift*smoothstep(.065,.097,p.y)
	var rho:=lerpf(curve-relative,maxf(radius-.0004,curve-relative),smoothstep(.054,.069,p.y))

	var angle:=delta/curve
	var q:=Vector3(p.x,hinge+rho*sin(angle),curve-rho*cos(angle))
	var shift:=smoothstep(.073,.137,p.y)
	q.x-=p.x*.076*shift
	return [q,Basis(Vector3.RIGHT,angle)]

func hand(left:bool,kind:String,weight:=1.,other:="",amount:=.0):
	if not is_instance_valid(mesh):return
	var j:=int(left)
	var dict:Dictionary=indexes[j]
	if dict.is_empty():return
	var idx:int=dict.get(kind,dict.relax)
	var alt:int=dict.get(other,idx)
	var w:=clampf(weight,0.,1.)
	var t:=clampf(amount,0.,1.)
	states[j]=kind
	for k in channels[j]:
		var coefficient:=.0
		if k==dict.relax:coefficient+=1.-w
		if k==idx:coefficient+=w*(1.-t)
		if k==alt:coefficient+=w*t
		if absf(coefficient-pose[k])>.0001:
			pose[k]=coefficient
			mesh.set_blend_shape_value(k,coefficient)

func relax():
	hand(false,"relax")
	hand(true,"relax")

# Angles are measured between the forearm and metacarpal (not finger tips).
# Cap the bend in hand space, then solve the live attachment from that frame.
func palm(left:bool,tool_axis:Vector3,toward:Vector3,press:=1.,limit:=47.)->Transform3D:
	if not is_instance_valid(person) or not person.get("sk"):return Transform3D.IDENTITY
	var sk:Skeleton3D=person.sk
	var suffix:=".L" if left else ".R"
	var wrist:=sk.find_bone("Hand"+suffix)
	var elbow:=sk.find_bone("Forearm"+suffix)
	if mini(wrist,elbow)<0:return Transform3D.IDENTITY
	var base:=sk.get_bone_global_pose(wrist)
	var loc:=sk.get_bone_global_pose(elbow).origin
	var axis:=axes(left)
	var along:=(base.origin-loc).normalized()
	var target:=sk.global_basis.inverse()*toward
	if target.length_squared()<.00001:target=along
	target=target.normalized()
	var angle:=along.angle_to(target)
	if angle>deg_to_rad(limit):
		target=along.slerp(target,deg_to_rad(limit)/angle).normalized()
	var roll:Vector3=(sk.global_basis.inverse()*tool_axis).slide(target)
	if roll.length_squared()<.0001:roll=(base.basis*axis.x).slide(target)
	var thumb:=roll.normalized()
	var z:=thumb.cross(target)*(-1. if left else 1.)
	var answer:=Basis(thumb,target,z)*axis.transposed()
	base.basis=base.basis.orthonormalized().slerp(answer.orthonormalized(),clampf(press,0.,1.))
	var bend:=along.angle_to((base.basis*axis.y).normalized())
	if bend>deg_to_rad(limit):
		var pos:=base.basis*axis.y
		base.basis=Basis(Quaternion(pos,pos.slerp(along,1.-deg_to_rad(limit)/bend).normalized()))*base.basis
	sk.set_bone_global_pose(wrist,base)
	var local:=Transform3D(base.basis*axis,base.origin)
	var frame:=sk.global_transform*local
	world_contact[int(left)]=frame*(frame_grip*float(spans[int(left)]))
	return frame

func inspect_angle(left:bool)->float:
	if not is_instance_valid(person) or not person.get("sk"):return .0
	var suffix:=".L" if left else ".R"
	var sk:Skeleton3D=person.sk
	var wrist:=sk.find_bone("Hand"+suffix)
	var elbow:=sk.find_bone("Forearm"+suffix)
	if mini(wrist,elbow)<0:return .0
	var base:=sk.get_bone_global_pose(wrist)
	var along:=base.origin-sk.get_bone_global_pose(elbow).origin
	return rad_to_deg(along.angle_to(base.basis*axes(left).y))

# Solve each forearm around the actual handle. Keep the elbow below the
# shoulder and swing the elbow pole towards the grip tangent as needed.
func steer(left:bool,point:Vector3,facing:Vector3,amount:float):
	if not is_instance_valid(person) or not person.get("sk"):return
	var sk:Skeleton3D=person.sk
	var suffix:=".L" if left else ".R"
	var shoulder:int=person.ids["Arm"+suffix]
	var elbow:int=person.ids["Forearm"+suffix]
	var wrist:int=person.ids["Hand"+suffix]
	var top:=sk.get_bone_global_pose(shoulder)
	var mid:=sk.get_bone_global_pose(elbow)
	var end:=sk.get_bone_global_pose(wrist)
	var fore:=mid.origin.distance_to(end.origin)
	var size:=top.origin.distance_to(mid.origin)
	var v:=sk.to_local(point)-top.origin
	var direction:=v.normalized()
	var length:=clampf(v.length(),(fore+size)*.29,(fore+size)*.991)
	var center:=(size*size+length*length-fore*fore)/(2.*length)
	var axis:=Vector3(.664 if left else -.664,-1.,-.33).slide(direction).normalized()
	var target:=(sk.global_basis.inverse()*(-facing)).slide(direction)
	if target.length_squared()>.00001:
		axis=axis.slerp(target.normalized(),amount).normalized()
	var joint:=direction*center+axis*sqrt(maxf(.0,size*size-center*center))
	top.basis=Basis(Quaternion(top.origin.direction_to(mid.origin),joint.normalized()))*top.basis
	sk.set_bone_global_pose(shoulder,top)
	mid=sk.get_bone_global_pose(elbow)
	end=sk.get_bone_global_pose(wrist)
	mid.basis=Basis(Quaternion(mid.origin.direction_to(end.origin),(direction*length-joint).normalized()))*mid.basis
	sk.set_bone_global_pose(elbow,mid)


# At each motor grip or device choose the roll about the cylinder which
# admits a two-link arm without an overbent wrist. Each palm has its own
# measured size and remains pinned to the mesh through wind-up and release.
func lock_grip(left:bool,center:Vector3,thumb:Vector3,tangent:Vector3,amount:=1.):
	var actor=person
	if not is_instance_valid(actor) or not actor.get("sk"):return
	var sk:Skeleton3D=actor.sk
	var side:="L" if left else "R"
	var upper:=sk.get_bone_global_pose(sk.find_bone("Arm."+side)).origin
	var fore:=sk.get_bone_global_pose(sk.find_bone("Forearm."+side)).origin
	var palm_origin:=sk.get_bone_global_pose(sk.find_bone("Hand."+side)).origin
	var first:=upper.distance_to(fore)
	var last:=fore.distance_to(palm_origin)
	thumb=thumb.normalized()
	var heading:=tangent.slide(thumb)
	if heading.length_squared()<.0001:heading=actor.global_basis.x.slide(thumb)
	heading=heading.normalized()
	var best:=INF
	var goal:=center
	var axis:=heading
	var length:float=spans[int(left)]*sk.global_basis.x.length()
	for k in [0,-1,1,-2,2,-3,3,-4,4,-5,5,-6,6]:
		var turn:float=k*.1963
		var finger:=heading.rotated(thumb,turn)
		var inside:=thumb.cross(finger)*(-1. if left else 1.)
		var wrist:=center-(finger*frame_grip.y+inside*frame_grip.z)*length
		var offset:=sk.to_local(wrist)-upper
		var d:=maxf(.0001,offset.length())
		var opening:=acos(clampf((d*d+last*last-first*first)/(2.*d*last),-1.,1.))
		var swing:=absf(offset.angle_to(sk.global_basis.inverse()*finger)-opening)
		var reach_error:=absf(d-clampf(d,(first+last)*.283,(first+last)*.985))
		var cost:=reach_error*54.+maxf(.0,swing-.659)*4.+swing*.12+absf(turn)*.214
		if cost<best:
			best=cost
			goal=wrist
			axis=finger
	steer(left,goal,axis,.934)
	palm(left,thumb,axis,1.,47.)
	hand(left,"bar",amount)

