extends RefCounted
# Finger rigs are restored from the artist's pre-export skin. Each cast keeps
# its own palm length / joint centres. Existing full-contact shapes (fitted
# to a prop in Blender) own the vertices but share the arm diagnostics.
const HAND_RELAXED:="relaxed"
const HAND_GRIP_BAR:="grip_bar"
const HAND_HOLD_PROP:="hold_prop"
const HAND_CLASP_SHY:="clasp_shy"
const HAND_WAVE_CHEER:="wave_cheer"
const HAND_POINT_GESTURE:="point_gesture"
const NAMES:=["Index","Middle","Ring","Little","Thumb"]
const SIDES:=[".L",".R"]
# Each ray is MCP flexion, PIP flexion, DIP flexion, fan. Thumb uses
# CMC opposition, MCP flexion and IP flexion plus adduction.
const BOOK:={
	HAND_RELAXED:[[9,12,6,2],[12,17,8,0],[15,23,11,-1],[20,28,13,-2],[10,9,6,6]],
	HAND_GRIP_BAR:[[56,76,44,7],[60,81,46,3],[64,83,47,0],[68,82,48,-3],[27,42,55,5]],
	HAND_HOLD_PROP:[[26,30,14,4],[33,39,15,1],[39,44,19,-1],[45,48,20,-4],[15,14,9,2]],
	HAND_CLASP_SHY:[[31,36,18,5],[38,41,20,0],[43,44,23,-3],[46,49,25,-5],[16,19,16,5]],
	HAND_WAVE_CHEER:[[3,6,3,-3],[6,8,4,-2],[10,12,6,3],[13,17,9,9],[6,6,3,-6]],
	HAND_POINT_GESTURE:[[2,4,2,1],[58,65,37,1],[62,79,40,-1],[70,82,44,-3],[23,39,35,9]],
	"peace":[[5,5,3,-7],[2,6,4,9],[65,84,48,0],[70,88,47,-2],[28,39,38,19]],
	"chord":[[23,46,30,2],[34,42,39,4],[47,52,28,6],[45,54,34,12],[40,-5,24,-33]],
	"pick":[[40,48,30,4],[28,38,18,2],[36,42,19,2],[29,47,22,2],[22,22,17,13]],
	"fret":[[35,44,29,0],[52,52,39,4],[44,59,30,7],[52,63,35,11],[18,16,14,13]],
	"strum":[[46,56,31,4],[15,21,15,0],[29,34,18,2],[37,44,21,5],[28,27,24,14]],
	"jog":[[28,31,16,4],[34,42,20,1],[39,49,24,-1],[46,55,27,-3],[21,22,11,15]],
	"flat_support":[[6,10,6,-2],[9,13,7,-1],[11,16,8,1],[15,23,12,4],[11,11,6,3]]
}
const ELBOW_MAX:=149.
const FLEX_MAX:=55.
const SIDE_MAX:=26.
static var profiles:Dictionary={}
static var stream:PackedByteArray
static var skin_cache:Dictionary={}
static var pose_cache:Dictionary={}
var palm:MeshInstance3D
var assigned:=false
var frame:Dictionary={}
var metrics:Dictionary={}
var aim:Dictionary={}
var finger_ids:Dictionary={}
var last:Dictionary={}
var first:=true
var mode:=""
var role:=""
var max_bend:=0.
var max_elbow:=0.

static func _load_bank():
	var file:=FileAccess.open("res://actors/digits.bin",FileAccess.READ)
	if not file:return
	var n:=file.get_32()
	profiles=JSON.parse_string(file.get_buffer(n).get_string_from_utf8())
	stream=file.get_buffer(file.get_length()-file.get_position())
	file.close()

static func _array(offset:Array)->PackedByteArray:
	return stream.slice(int(offset[0]),int(offset[0])+int(offset[1]))

static func _vectors(offset:Array)->PackedVector3Array:
	var raw:=_array(offset).to_float32_array()
	var points:PackedVector3Array=[]
	for k in range(0,raw.size(),3):points.append(Vector3(raw[k],raw[k+1],raw[k+2]))
	return points

static func _axis(profile:Dictionary)->Basis:
	var b:=_vectors(profile.basis)
	return Basis(b[0],b[1],b[2]).orthonormalized()

func _init_pose(a):
	assigned=true
	role=a.role
	if profiles.is_empty():_load_bank()
	if profiles.is_empty() or not profiles.rig.has(role):return
	var block:Dictionary=profiles.rig[role]
	for s in SIDES:
		var axes:=_axis(block[s[1]])
		frame[s]=axes
		var key:String=role+s
		if not pose_cache.has(key):pose_cache[key]=_compile(axes,s==".L")
		if not a.ids.has("Hand"+s):return
	palm=a.figure.find_child("Body",true,false) as MeshInstance3D
	if not palm or not palm.skin or not palm.mesh:return
	var mesh:=palm.mesh
	palm.set_meta("hand_bind_mesh",mesh)
	if a.get_meta("custom_fingers",false) or palm.get_blend_shape_count()!=0 or mesh.get_surface_count()!=1:return
	var raw:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
	if points.size()!=int(block.count):return
	var slot:PackedInt32Array=raw[Mesh.ARRAY_BONES]
	var wt:PackedFloat32Array=raw[Mesh.ARRAY_WEIGHTS]
	if slot.size()!=points.size()*4:return
	var sk:Skeleton3D=a.sk
	var skin:=palm.skin.duplicate() as Skin
	var groups:Dictionary={}
	for s in SIDES:
		var p:Dictionary=block[s[1]]
		var idx:=_array(p.ids).to_int32_array()
		for k in [0,-1]:
			var sample:Array=p.first if k==0 else p.last
			if points[idx[k]].distance_squared_to(Vector3(sample[0],sample[1],sample[2]))>.00000025:return
		var binds:PackedInt32Array=[]
		for name in ["Forearm","Hand"]:
			var found:=-1
			for j in skin.get_bind_count():
				if skin.get_bind_bone(j)==a.ids[name+s] or skin.get_bind_name(j)==name+s:
					found=j
					break
			if found<0:return
			binds.append(found)
		groups[s]=[idx,binds]
	# Bind only after both sides have passed the matching rest-geometry test.
	var cache_key:=role+":"+str(skin.get_bind_count())
	var cached:bool=skin_cache.has(cache_key)
	for s in SIDES:
		var sign_code:String=s[1]
		var bind:PackedInt32Array=groups[s][1]
		var heads:=_vectors(block[sign_code].heads)
		var ids:PackedInt32Array=[]
		for j in 15:
			var name:String=NAMES[floori(j/3.)]+str(j%3+1)+s
			var index:=sk.add_bone(name)
			var parent:int=a.ids["Hand"+s] if j%3==0 else ids[j-1]
			var global_bind:=Transform3D(Basis.IDENTITY,heads[j])
			var rest:=sk.get_bone_global_rest(parent).affine_inverse()*global_bind
			sk.set_bone_parent(index,parent)
			sk.set_bone_rest(index,rest)
			sk.reset_bone_pose(index)
			a.ids[name]=index
			ids.append(index)
			bind.append(skin.get_bind_count())
			skin.add_bind(index,global_bind.affine_inverse())
		finger_ids[s]=ids
		if not cached:
			var v:PackedInt32Array=groups[s][0]
			var local:=_array(profiles.side[sign_code].slot).to_int32_array()
			var weights:=_array(profiles.side[sign_code].weight).to_float32_array()
			for j in v.size():
				var pos:=v[j]*4
				for n in 4:
					slot[pos+n]=bind[local[4*j+n]]
					wt[pos+n]=weights[4*j+n]
	if not cached:
		var flex:=ArrayMesh.new()
		var path:="res://actors/palms/"+role+".bin"
		if FileAccess.file_exists(path):
			var source:=FileAccess.open_compressed(path,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
			if source:
				raw=source.get_var(false)
				source.close()
		if raw[Mesh.ARRAY_VERTEX].size()==points.size():
			raw[Mesh.ARRAY_BONES]=slot
			raw[Mesh.ARRAY_WEIGHTS]=wt
		flex.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,raw)
		flex.surface_set_material(0,mesh.surface_get_material(0))
		skin_cache[cache_key]=flex
	var mat:=palm.get_active_material(0)
	palm.skin=skin
	palm.mesh=skin_cache[cache_key]
	palm.set_surface_override_material(0,mat)
	palm.set_meta("articulated",true)
	if mat is ShaderMaterial and palm.mesh.surface_get_array_len(0)>points.size():
		mat.set_shader_parameter("fitted_palm",true)

static func _compile(alignment:Basis,left:bool)->Dictionary:
	var result:Dictionary={}
	var side:=1. if left else -1.
	# The source rig has its dorsal axis along +Z and the thumb toward -Y.
	# Reflect only the anatomical axes. All rotations are proper (det +1).
	for key in BOOK:
		var q:Array[Quaternion]=[]
		var rays:Array=BOOK[key]
		for i in 5:
			var curl:Array=rays[i]
			for j in 3:
				var r:Basis
				if i==4:
					if j==0:
						r=Basis(Vector3.BACK,deg_to_rad(curl[3]*side))*Basis(Vector3.RIGHT,deg_to_rad(curl[0]))*Basis(Vector3.UP,deg_to_rad(curl[0]*.45*side))
					else:
						var axis:=Vector3(.31,.49*side,.83*side).normalized()
						r=Basis(axis,deg_to_rad(curl[j]))
				else:
					r=Basis(Vector3.UP,deg_to_rad(curl[j]*side))
					if j==0:r=Basis(Vector3.BACK,deg_to_rad(curl[3]*side))*r
				q.append((alignment*r*alignment.transposed()).orthonormalized().get_rotation_quaternion())
		result[key]=q
	return result

func request(side:String,item:String,weight:=1.):
	if not BOOK.has(item):return
	if side in ["L","R"]:side="."+side
	if side in SIDES:aim[side]=[item,clampf(weight,0.,1.)]

static func _default(action:String,side:String)->String:
	match action:
		"wave":return HAND_WAVE_CHEER if side==".R" else HAND_RELAXED
		"point":return HAND_POINT_GESTURE if side==".R" else HAND_RELAXED
		"fold","stagger","fear","worried","shock":return HAND_CLASP_SHY
		"push","use","phone","carry","chin","guard","block","grab","throw":return HAND_HOLD_PROP
		"run","dash","slide","jump","leap","jog","hit","roll","swing":return "jog"
		"climb","pull","drive","rail":return HAND_GRIP_BAR
		"reach":return "flat_support"
	return HAND_RELAXED

func apply(a,action:String,dt:float):
	if not assigned:_init_pose(a)
	mode=action
	var sk:Skeleton3D=a.sk
	var takeover:bool=a.get_meta("custom_fingers",false)
	for s in SIDES:
		if not frame.has(s) or not a.ids.has("Hand"+s):continue
		_limit(a,s,not a.get_meta("contact_wrists",false))
		if takeover or not finger_ids.has(s):continue
		var wished:Array=aim.get(s,[_default(action,s),1.])
		var style:String=wished[0]
		var amount:float=wished[1]
		last[s]=style
		var shelf:Dictionary=pose_cache[role+s]
		var target:Array=shelf[style]
		var neutral:Array=shelf[HAND_RELAXED]
		var ids:PackedInt32Array=finger_ids[s]
		var fade:=1. if first else 1.-exp(-maxf(0.,dt)*(32. if style in [HAND_GRIP_BAR,"fret","strum","chord","pick"] else 17.))
		for i in 15:
			var q:Quaternion=target[i] if amount>.999 else neutral[i].slerp(target[i],amount)
			var old:=sk.get_bone_pose_rotation(ids[i])
			if absf(old.dot(q))<.99999994:
				sk.set_bone_pose_rotation(ids[i],old.slerp(q,fade).normalized())
	first=false
	aim.clear()

func _limit(a,s:String,correct:bool):
	var rig:Skeleton3D=a.sk
	var u:int=a.ids["Arm"+s]
	var v:int=a.ids["Forearm"+s]
	var w:int=a.ids["Hand"+s]
	var f:=rig.get_bone_global_pose(v)
	var h:=rig.get_bone_global_pose(w)
	var upper:=rig.get_bone_global_pose(u).origin.direction_to(f.origin)
	var lower:=f.origin.direction_to(h.origin)
	var elbow:=rad_to_deg(upper.angle_to(lower))
	var was_elbow:=elbow
	if correct and elbow>ELBOW_MAX:
		var pole:=lower.slide(upper)
		if pole.length_squared()<.00001:pole=f.basis.z.slide(upper)
		var desired:=upper*cos(deg_to_rad(ELBOW_MAX))+pole.normalized()*sin(deg_to_rad(ELBOW_MAX))
		f.basis=Basis(Quaternion(lower,desired.normalized()))*f.basis
		rig.set_bone_global_pose(v,f)
		h=rig.get_bone_global_pose(w)
		lower=f.origin.direction_to(h.origin)
		elbow=rad_to_deg(upper.angle_to(lower))
	var rest:Basis=frame[s]
	var outward:=rest.x if s==".L" else -rest.x
	var along:Vector3=(h.basis*outward).normalized()
	var bend:=rad_to_deg(lower.angle_to(along))
	var was_bend:=bend
	# Measure deviation and flexion in palm space, independently of forearm
	# pronation. Clamp to an ellipse, preserving elbow IK and wrist position.
	var arc:Vector3=lower.slide(along).normalized()
	var x:float=arc.dot((h.basis*rest.y).normalized())
	var y:float=arc.dot((h.basis*rest.z).normalized())
	var cone:=minf(FLEX_MAX,1./sqrt(maxf(.000001,(x/SIDE_MAX)*(x/SIDE_MAX)+(y/FLEX_MAX)*(y/FLEX_MAX))))
	if correct and bend>cone+.001:
		if arc.length_squared()<.000001:arc=(h.basis*rest.z).normalized()
		var proper:=along*cos(deg_to_rad(cone))+arc*sin(deg_to_rad(cone))
		h.basis=(Basis(Quaternion(proper.normalized(),lower))*h.basis).orthonormalized()
		rig.set_bone_global_pose(w,h)
		bend=rad_to_deg(lower.angle_to(h.basis*outward))
	max_bend=maxf(max_bend,bend)
	max_elbow=maxf(max_elbow,elbow)
	metrics[s]=Vector4(bend,elbow,was_bend,was_elbow)
