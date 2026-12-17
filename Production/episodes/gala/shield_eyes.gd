extends RefCounted
# One skin from the original tailored gown. The lamp and its left sleeve
# remain in the same mesh; only the free sleeve, cuff and glove move.
const PIVOT:=Vector3(.181,1.339,.008)
const ELBOW:=Vector3(.203,1.086,-.006)
const TIP:=Vector3(.187,.735,.083)
const END:=Vector3(.229,1.354,.257)
const TOWARD:=Vector3(-.029,1.574,.172)
static var fitted:ArrayMesh
static var fitted_vertices:=0
var skeleton:Skeleton3D
var amount:=.0
var shoulder:=Quaternion.IDENTITY
var forearm:=Quaternion.IDENTITY

static func _root(groups:PackedInt32Array,k:int)->int:
	while groups[k]!=k:k=groups[k]
	return k

static func _join(groups:PackedInt32Array,a:int,b:int):
	var i:=_root(groups,a)
	var j:=_root(groups,b)
	if i!=j:groups[maxi(i,j)]=mini(i,j)

static func _fit(source:Mesh):
	fitted=ArrayMesh.new()
	for k in source.get_surface_count():
		var data:=source.surface_get_arrays(k)
		var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
		var groups:=PackedInt32Array()
		groups.resize(v.size())
		var map:={}
		for i in v.size():
			var key:=v[i].snapped(Vector3.ONE*.00018)
			groups[i]=map.get(key,i)
			if groups[i]==i:map[key]=i
		for i in range(0,indices.size(),3):
			_join(groups,indices[i],indices[i+1])
			_join(groups,indices[i],indices[i+2])
		var sizes:={}
		for i in v.size():
			var j:=_root(groups,i)
			groups[i]=j
			var span:AABB=sizes.get(j,AABB(v[i],Vector3.ZERO))
			sizes[j]=span.expand(v[i])
		var bones:=PackedInt32Array()
		var weights:=PackedFloat32Array()
		bones.resize(4*v.size())
		weights.resize(4*v.size())
		for i in v.size():
			var p:AABB=sizes[groups[i]]
			var free:=p.position.x>.097 and p.position.y>.701 and p.position.y<1.16 and p.end.z>-.028
			weights[4*i]=1.
			if not free:continue
			fitted_vertices+=1
			var low:=1.-smoothstep(1.018,1.133,v[i].y)
			var seam:=1.-smoothstep(1.314,1.386,v[i].y)
			bones[4*i+1]=1
			bones[4*i+2]=2
			weights[4*i]=1.-seam
			weights[4*i+1]=(1.-low)*seam
			weights[4*i+2]=low*seam
		data[Mesh.ARRAY_BONES]=bones
		data[Mesh.ARRAY_WEIGHTS]=weights
		fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		fitted.surface_set_material(k,source.surface_get_material(k))
	if fitted_vertices<1580 or fitted_vertices>2300:push_error("Free sleeve islands: "+str(fitted_vertices))

func bind(gown:MeshInstance3D):
	if not fitted:_fit(gown.mesh)
	skeleton=Skeleton3D.new()
	skeleton.name="Porcelain"
	gown.add_child(skeleton)
	for part in ["Livery","Sleeve","Cuff"]:skeleton.add_bone(part)
	skeleton.set_bone_parent(1,0)
	skeleton.set_bone_parent(2,1)
	skeleton.set_bone_rest(1,Transform3D(Basis.IDENTITY,PIVOT))
	skeleton.set_bone_rest(2,Transform3D(Basis.IDENTITY,ELBOW-PIVOT))
	skeleton.reset_bone_poses()
	gown.mesh=fitted
	gown.skin=skeleton.create_skin_from_rest_transforms()
	gown.skeleton=gown.get_path_to(skeleton)
	shoulder=Quaternion((ELBOW-PIVOT).normalized(),(END-PIVOT).normalized())
	forearm=shoulder.inverse()*Quaternion((TIP-ELBOW).normalized(),(TOWARD-END).normalized())
	gown.custom_aabb=AABB(Vector3(-.42,.38,-.24),Vector3(.94,1.32,.92))

func shade(dt:float,closed:bool):
	if not closed and amount<=.0:return
	amount=move_toward(amount,1. if closed else .0,dt*(5.17 if closed else 2.68))
	skeleton.set_bone_pose_rotation(1,Quaternion.IDENTITY.slerp(shoulder,smoothstep(.0,.78,amount)))
	skeleton.set_bone_pose_rotation(2,Quaternion.IDENTITY.slerp(forearm,smoothstep(.17,1.,amount)))
