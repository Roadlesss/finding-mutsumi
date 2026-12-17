extends Node3D

const TRIM=preload("res://prologue/millwork.gd")
const Fabrics=preload("res://set/surface.gd")
const IVORY="ffefd3"
const BLUE="204967"
const RED="d45042"
const DEEP="132339"
const GOLD="d89049"
const SEA="1e776e"
const BLACK="101d32"
var g
var materials:={}
var meshes:={}
var models:={}

func group(n:Node,p:=Vector3.ZERO,id:="")->Node3D:
	var o:=Node3D.new()
	if id!="":o.name=id
	n.add_child(o)
	o.position=p
	return o

func finish(c:String,e:=0.,smoothness:=.28,metal:=0.)->Material:
	if c.contains("/"):
		var pair=c.split("/")
		return Fabrics.pigment(pair[0],Color(pair[1]))
	var id=c+str(Vector3(e,smoothness,metal))
	if materials.has(id):return materials[id]
	if e<=0. and c.length()==6 and is_instance_valid(g) and g.chapter in [1,2]:
		var source:String=get_script().resource_path.get_file()
		if source!="holding.gd":
			var stock:=TRIM.ink(g.chapter,c,1.-smoothness,metal,source in ["tank.gd","tidal.gd"])
			materials[id]=stock
			return stock
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(c)
	m.roughness=1.-smoothness
	m.metallic=metal
	if e>0:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=e
	if c.length()==8:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	materials[id]=m
	return m

func mesh(n:Node,geo:Mesh,p:Vector3,c:String,e:=0.,s:=.33,m:=0.)->MeshInstance3D:
	var x=MeshInstance3D.new()
	x.mesh=geo
	x.material_override=finish(c,e,s,m)
	n.add_child(x)
	x.position=p
	if c.length()==8 or e>1.:x.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return x

func box(n:Node,p:Vector3,d:Vector3,c:String,solid:=false,e:=0.)->MeshInstance3D:
	var key=d.abs()
	if not meshes.has(key):
		var geo:=BoxMesh.new()
		geo.size=key
		meshes[key]=geo
	var o=mesh(n,meshes[key],p,c,e)
	if solid:wall(o,Vector3.ZERO,d)
	return o

func wall(n:Node,p:Vector3,d:Vector3)->StaticBody3D:
	var b:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	var s:=BoxShape3D.new()
	s.size=d.abs()
	cs.shape=s
	b.add_child(cs)
	n.add_child(b)
	b.position=p
	return b

func ball(n:Node,p:Vector3,r:Vector3,c:String,e:=0.,shine:=.41)->MeshInstance3D:
	if not meshes.has("sphere"):
		var s:=SphereMesh.new()
		s.radius=1.
		s.height=2.
		s.radial_segments=32
		s.rings=16
		meshes["sphere"]=s
	var o=mesh(n,meshes.sphere,p,c,e,shine)
	o.scale=r
	return o

func rod(n:Node,p:Vector3,r:float,h:float,c:String,e:=0.,top:=1.)->MeshInstance3D:
	var id="rod"+str(Vector3(r,h,top))
	if not meshes.has(id):
		var s:=CylinderMesh.new()
		s.radial_segments=36
		s.rings=1
		s.bottom_radius=r
		s.top_radius=top*r
		s.height=h
		meshes[id]=s
	return mesh(n,meshes[id],p,c,e,.59,.16)

func beam(n:Node,a:Vector3,b:Vector3,r:float,c:String,e:=0.)->MeshInstance3D:
	var d:Vector3=b-a
	var k=rod(n,(a+b)*.5,r,maxf(.0001,d.length()),c,e)
	k.quaternion=Quaternion(Vector3.UP,d.normalized()) if d.length()>.0001 else Quaternion.IDENTITY
	return k

func ring(n:Node,p:Vector3,r:float,a:float,c:String,e:=0.)->MeshInstance3D:
	var key="hoop"+str(Vector2(r,a))
	if not meshes.has(key):
		var t=TorusMesh.new()
		t.outer_radius=r+a
		t.inner_radius=r-a
		t.rings=48
		t.ring_segments=10
		meshes[key]=t
	return mesh(n,meshes[key],p,c,e,.57,.18)

func bezel(n:Node,p:Vector3,d:Vector3,r:float,c:String,e:=0.)->MeshInstance3D:
	var key="case"+str(d)+"/"+str(r)
	if not meshes.has(key):
		var mid:Array[Vector2]=[]
		for corner in range(4):
			var v:=Vector2(1 if corner==0 or corner==3 else -1,1 if corner<2 else -1)
			for step in range(7):
				mid.append(v*(Vector2(d.x,d.y)*.5-Vector2.ONE*r)+Vector2.RIGHT.rotated((corner+step/6.)*PI*.5)*r)
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in mid.size():
			var a:=mid[j]
			var b:=mid[(j+1)%mid.size()]
			var z:=Vector3.BACK*d.z*.5
			var s:=Vector3(a.x,a.y,0)
			var u:=Vector3(b.x,b.y,0)
			for q in [z,u+z,s+z,-z,s-z,u-z,s+z,u+z,u-z,u-z,s-z,s+z]:
				st.set_uv(Vector2(q.x/d.x+.5,.5-q.y/d.y))
				st.add_vertex(q)
		st.generate_normals()
		meshes[key]=st.commit()
	return mesh(n,meshes[key],p,c,e,.36,.17)

func panel(n:Node,p:Vector3,d:Vector2,shader:Shader,params:Dictionary={})->MeshInstance3D:
	var m:=ShaderMaterial.new()
	m.shader=shader
	for k in params:m.set_shader_parameter(k,params[k])
	var quad:=QuadMesh.new()
	quad.size=d
	var o=mesh(n,quad,p,IVORY)
	o.material_override=m
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o

func light(n:Node,p:Vector3,c:String,power:float,size_m:float,shade:=false)->OmniLight3D:
	var l:=OmniLight3D.new()
	n.add_child(l)
	l.position=p
	l.light_color=Color(c)
	l.light_energy=power
	l.omni_range=size_m
	l.light_size=.06
	l.omni_attenuation=1.18
	l.shadow_enabled=shade
	l.shadow_opacity=.68
	return l

func pool(n:Node,p:Vector3,r:Vector2,density:=.54):
	var o=panel(n,p,r*2.,preload("res://prologue/pool.gdshader"),{"strength":density})
	o.rotation.x=-PI*.5
	return o

func prop(n:Node,id:String,p:Vector3,height:float,yaw:=0.)->Node3D:
	var wrap=group(n,p)
	if not models.has(id):
		var original:=preload("res://set/reel_stock.gd").model("res://episodes/orbit/coast/"+id+".bin")
		if not original:return wrap
		for part in original.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var source=part.mesh.surface_get_material(i)
				if source is StandardMaterial3D:part.mesh.surface_set_material(i,TRIM.prop(source))
		var sc:=PackedScene.new()
		sc.pack(original)
		original.free()
		models[id]=sc
	var model:Node3D=models[id].instantiate()
	wrap.add_child(model)
	var bounds:=AABB()
	for m in model.find_children("*","MeshInstance3D",true,false):
		var a:Transform3D=wrap.global_transform.affine_inverse()*m.global_transform
		var q:AABB=a*m.get_aabb()
		bounds=bounds.merge(q) if bounds.has_volume() else q
	var pivot:=bounds.get_center()
	pivot.y=bounds.position.y
	model.position-=pivot
	wrap.scale=Vector3.ONE*height/maxf(.01,bounds.size.y)
	wrap.rotation.y=yaw
	return wrap

func vanish(n:Node3D):
	n.hide()
	g.active(n,false)
	n.process_mode=Node.PROCESS_MODE_DISABLED

func body(n:Node,key:String,p:Vector3,yaw:=0.)->Node3D:
	var person:Node3D=g.host.actor(key) if g.host else preload("res://actors/cast.gd").new().spawn(key)
	n.add_child(person)
	person.position=p
	person.rotation.y=yaw
	return person

func glance(p:Vector3,alignment:=.92,range_m:=4.)->bool:
	var delta:Vector3=p-g.cam.global_position
	return delta.length()<range_m and delta.normalized().dot(-g.cam.global_basis.z)>alignment

func arm_end(who:Node3D,side:String)->Vector3:
	var sk:Skeleton3D=who.sk
	var pose:=sk.get_bone_global_pose(who.ids["Hand."+side])
	return sk.to_global(pose.origin+pose.basis*Vector3(.014 if side=="L" else -.014,-.035,.014))

# Collapse fixed scenery to one draw per material and primitive. Moving parts live outside.
func batch(root:Node3D):
	var groups:={}
	var local:=root.global_transform.affine_inverse()
	for n in root.find_children("*","MeshInstance3D",true,false):
		if not n.visible or n.get_child_count()!=0 or not n.mesh or not n.material_override:continue
		var k=str(n.mesh.get_instance_id())+"/"+str(n.material_override.get_instance_id())+"/"+str(n.cast_shadow)
		if not groups.has(k):groups[k]=[]
		groups[k].append(n)
	for row in groups.values():
		if row.size()<3:continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=row[0].mesh
		mm.instance_count=row.size()
		var item:=MultiMeshInstance3D.new()
		item.multimesh=mm
		item.material_override=row[0].material_override
		item.cast_shadow=row[0].cast_shadow
		root.add_child(item)
		for i in row.size():
			mm.set_instance_transform(i,local*row[i].global_transform)
			row[i].free()
