extends Node3D
## Side stages use local metres. Keep structural collisions apart from painted trim.
var g
var batches:={}
var t:=0.
var aid:=false
var last_island:=0
var marked:={}
const INK:="162644"
const BONE:="ffefd4"
const BRASS:="ffc459"
const JADE:="1b7978"
const PEACH:="ff7566"
const LAMP:="87ffe0"

func joint(n:Node3D,p:Vector3)->Node3D:
	var k:=Node3D.new()
	n.add_child(k)
	k.position=p
	return k

func box(n:Node3D,p:Vector3,d:Vector3,c:String,solid:=false,em:=0.)->MeshInstance3D:
	return g.box(n,p,d,c,solid,em)

func trim(p:Vector3,d:Vector3,c:String,em:=0.,rot:=Vector3.ZERO):
	var k:=c+"_"+str(em)
	if not batches.has(k):batches[k]=[g.trim_stock(c,em),[]]
	batches[k][1].append(Transform3D(Basis.from_euler(rot)*Basis.from_scale(d),p))

func bake():
	for pair in batches.values():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=pair[1].size()
		for i in mm.instance_count:mm.set_instance_transform(i,pair[1][i])
		var n:=MultiMeshInstance3D.new()
		n.multimesh=mm
		n.material_override=pair[0]
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	batches.clear()

func post(n:Node3D,p:Vector3,r:float,h:float,c:String,em:=0.,segments:=20)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	m.radial_segments=segments
	m.rings=0
	var a:=MeshInstance3D.new()
	n.add_child(a)
	a.position=p
	a.mesh=m
	a.material_override=g.trim_stock(c,em)
	return a

func pipe(n:Node3D,a:Vector3,b:Vector3,r:float,c:String,em:=0.)->MeshInstance3D:
	var tube:=post(n,(a+b)*.5,r,a.distance_to(b),c,em,8)
	tube.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
	return tube

func ring(n:Node3D,p:Vector3,r:float,w:float,c:String,em:=0.)->MeshInstance3D:
	var m:=TorusMesh.new()
	m.inner_radius=r-w
	m.outer_radius=r+w
	m.rings=40
	m.ring_segments=7
	var a:=MeshInstance3D.new()
	n.add_child(a)
	a.position=p
	a.mesh=m
	a.material_override=g.trim_stock(c,em)
	return a

func lit(p:Vector3,c:String,power:float,reach:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	l.light_color=Color(c)
	l.omni_range=reach
	l.light_energy=power
	l.omni_attenuation=.82
	add_child(l)
	l.position=p
	return l

func arrow(p:Vector3,dir:Vector3,c:String,sz:=1.):
	var axis:=Vector3.UP.cross(dir)
	for side in [-1.,1.]:
		var delta:Vector3=(dir+axis*side)*sz*.34
		trim(p-delta*.5,Vector3(.092*sz,.019,delta.length()),c,.72,Vector3(0,atan2(delta.x,delta.z),0))

func state(s:String):
	if not g.flags.has(s):g.flag(s)

func remark(key:String,v:String,sec:=2.35):
	g.overlay.opening.once(key,v,sec,2)

func save_here(k:int,pos:Vector3,yaw:float):
	if last_island==k:return
	last_island=k
	g.save_point(to_global(pos+Vector3.UP*.065),yaw)

func floor_span(p:Vector3,w:float,d:float,c:String,border:String):
	box(self,p-Vector3.UP*.18,Vector3(w,.36,d),c,true)
	for r in [-1.,1.]:
		trim(p+Vector3(0,.012,(d*.5-.08)*r),Vector3(w,.018,.083),border,.38)
		trim(p+Vector3((w*.5-.08)*r,.012,0),Vector3(.083,.018,d),border,.38)
		trim(p+Vector3((w*.5-.13)*r,-.275,0),Vector3(.32,.099,d),INK)
		trim(p+Vector3(0,-.275,(d*.5-.13)*r),Vector3(w,.099,.32),INK)
