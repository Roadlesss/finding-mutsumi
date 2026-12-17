extends Node3D
const T=preload("res://episodes/rail/tickets.gd")
# Shared stage craft. All distances in metres; screen-space controls live elsewhere.
func V(x:float,y:float,z:float)->Vector3: return Vector3(x,y,z)
const INK="172136"
const NIGHT="101933"
const WARM="ffd193"
const MILK="ffefd1"
const SEA="317970"
const BRASS="e8aa57"
const SUN="ffe16b"
const MINT="7ff3db"
const RED="f8505b"
const BERRY="e5578e"
var _materials:Dictionary={}
var _unit:=BoxMesh.new()
var _round:=SphereMesh.new()
var rng:=RandomNumberGenerator.new()
var host
var sun:DirectionalLight3D
var cam:Camera3D
var root:Node3D
var hud
var pos:=Vector3.ZERO
var yaw:=0.0
var pitch:=0.0
var clock:=0.0
var shake:=0.0
var spots:Dictionary={}
var focus:=""
var lens:=false
var gone:=false
var cue:=""
var cue_t:=0.0

func init_world(h,seed_no:int,dark:bool):
	host=h
	rng.seed=seed_no
	_round.radial_segments=20
	_round.rings=12
	root=group(self)
	cam=Camera3D.new()
	add_child(cam)
	cam.near=.012
	cam.far=170
	cam.fov=65
	cam.current=true
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("24294c" if dark else "163248")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("d2deff" if dark else "d1e9ff")
	e.ambient_light_energy=.344 if dark else .524
	e.ssao_enabled=true
	e.ssao_radius=.687 if dark else .356
	e.ssao_intensity=2.69
	e.ssao_detail=1.764
	e.ssao_light_affect=.63
	e.fog_enabled=true
	e.fog_density=.009 if dark else .012
	e.fog_light_color=Color("5c4769" if dark else "81afb8")
	e.fog_light_energy=.72
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	e.tonemap_exposure=1.104 if dark else .998
	e.adjustment_enabled=true
	e.adjustment_contrast=1.047
	e.adjustment_saturation=1.092
	e.glow_enabled=true
	e.glow_intensity=.69
	e.glow_hdr_threshold=1.12
	cam.environment=e
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation=V(-.79,.65,-.5)
	sun.light_color=Color("ebd8ff" if dark else "ffebb9")
	sun.light_energy=.425 if dark else .91
	sun.shadow_enabled=true
	sun.shadow_bias=.029
	sun.shadow_blur=1.731
	sun.light_angular_distance=.641 if dark else .252
	sun.directional_shadow_max_distance=28

func group(p:Node3D,v:=Vector3.ZERO)->Node3D:
	var n:=Node3D.new()
	p.add_child(n)
	n.position=v
	return n

const Fabric=preload("res://episodes/rail/furnishings.gd")
var painted:=false
func mat(c:String,light:=0.0)->Material:
	var key=c+"@"+str(light)+str(painted)
	if _materials.has(key):return _materials[key]
	if painted and light==0. and c.length()==6:
		var finish:=-1
		if c in ["633b38","7b4738","995f51","875150","452420","864425","50261d","64321d","8c5435","572e24","72342f","592b22","402122"]:finish=0
		elif c in ["174b4c","286f68","317970","773646","ab4853","702336","1a5244","164636","112f2a","12593f","163f37","65162b","803143","353f55","6c1629"]:finish=1
		elif c in [BRASS,"b57648","a57846","ba7733","faad4d","d39254","eab669","f6cc83"]:finish=2
		if finish>=0:
			var family:String=["wall","nap","brass"][finish]
			if c in ["773646","ab4853","65162b","803143","6c1629"]:family="velour"
			var surface:=Fabric.dye(family,c)
			_materials[key]=surface
			return surface
	var m:=StandardMaterial3D.new()
	m.roughness=.63
	m.albedo_color=Color(c)
	if light>0:
		m.emission_enabled=true
		m.emission=Color(c)
		m.emission_energy_multiplier=light
	if m.albedo_color.a<.98:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	_materials[key]=m
	return m

func mesh(p:Node3D,m:Mesh,point:Vector3,span:Vector3,c:String,glow:=0.0)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=m
	n.material_override=mat(c,glow)
	p.add_child(n)
	n.position=point
	n.scale=span
	if glow>.4 or len(c)>6:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func b(p:Node3D,pt:Vector3,size:Vector3,c:String,glow:=0.0)->MeshInstance3D:
	return mesh(p,_unit,pt,size,c,glow)

func oval(p:Node3D,pt:Vector3,size:Vector3,c:String,glow:=0.0)->MeshInstance3D:
	return mesh(p,_round,pt,size,c,glow)

func drum(p:Node3D,pt:Vector3,r:float,h:float,c:String,glow:=0.0,tip:=1.0,edges:=20)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.radial_segments=edges
	m.rings=1
	m.top_radius=r*tip
	m.bottom_radius=r
	m.height=h
	return mesh(p,m,pt,Vector3.ONE,c,glow)

func ring(p:Node3D,pt:Vector3,r:float,w:float,c:String,glow:=0.0)->MeshInstance3D:
	var m:=TorusMesh.new()
	m.rings=32
	m.ring_segments=8
	m.outer_radius=r
	m.inner_radius=maxf(.0001,r-w)
	return mesh(p,m,pt,Vector3.ONE,c,glow)

func bar(p:Node3D,a:Vector3,z:Vector3,width:float,c:String,glow:=0.0)->MeshInstance3D:
	var n:=b(p,(a+z)*.5,V(width,width,maxf(.0001,z.distance_to(a))),c,glow)
	if a.distance_to(z)>.0001:n.look_at(p.to_global(z),Vector3.RIGHT if absf(a.direction_to(z).y)>.98 else Vector3.UP)
	return n

# Extruded round-edged panel. Corners have real silhouettes even close to the lens.
func panel(p:Node3D,at:Vector3,size:Vector3,r:float,c:String,glow:=0.0)->MeshInstance3D:
	var shape:=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.set_smooth_group(-1)
	var path:Array[Vector3]=[]
	for k in 4:
		var centre=V((size.x*.5-r)*(1 if k==0 or k==3 else -1),(size.y*.5-r)*(1 if k<2 else -1),0)
		for j in 6:
			var a:float=(k+j/5.0)*PI*.5
			path.append(centre+V(cos(a),sin(a),0)*r)
	var f=Vector3.BACK*size.z*.5
	for i in path.size():
		var a:=path[i]
		var z:=path[(i+1)%path.size()]
		for v in [f,z+f,a+f,-f,a-f,z-f,a-f,a+f,z+f,a-f,z+f,z-f]:shape.add_vertex(v)
	shape.generate_normals()
	return mesh(p,shape.commit(),at,Vector3.ONE,c,glow)

func tag(p:Node3D,at:Vector3,words:String,size:float,c:=MILK)->Label3D:
	var n:=Label3D.new()
	p.add_child(n)
	n.position=at
	n.text=words
	n.pixel_size=size/64.0
	n.font_size=64
	n.modulate=Color(c)
	n.outline_size=4
	n.outline_modulate=Color("14233888")
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func lamp(p:Node3D,at:Vector3,c:String,r:float,power:float)->OmniLight3D:
	var n:=OmniLight3D.new()
	p.add_child(n)
	n.position=at
	n.omni_range=r
	n.light_energy=power
	n.light_color=Color(c)
	return n

func batch(p:Node3D):
	var groups:={}
	for n in p.get_children():
		if n is MeshInstance3D and (n.mesh==_unit or n.mesh==_round):
			var k=n.material_override.get_instance_id()*2+int(n.mesh==_unit)
			if not groups.has(k):groups[k]=[]
			groups[k].append(n)
	for arr in groups.values():
		if arr.size()<3:continue
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=arr[0].mesh
		multi.instance_count=arr.size()
		var node:=MultiMeshInstance3D.new()
		node.multimesh=multi
		node.material_override=arr[0].material_override
		node.cast_shadow=arr[0].cast_shadow
		p.add_child(node)
		for i in arr.size():
			multi.set_instance_transform(i,arr[i].transform)
			arr[i].free()

func actor(p:Node3D,key:String,where:Vector3,turn:=0.0)->Node3D:
	var n:Node3D=host.actor(key)
	if not n:n=Node3D.new()
	p.add_child(n)
	n.position=where
	n.rotation.y=turn
	return n

func spot(id:String,node:Node3D,radius:float,distance:float,word:String):
	spots[id]=[node,radius,distance,word]

func choose_spot(valid:Array):
	var best:=1e6
	focus=""
	for id in valid:
		if not spots.has(id):continue
		var s=spots[id]
		var node:Node3D=s[0]
		if not is_instance_valid(node) or not node.is_visible_in_tree():continue
		var v:=node.global_position-cam.global_position
		var d:=v.length()
		if d>s[2] or v.dot(-cam.global_basis.z)<0:continue
		var w:float=v.cross(cam.global_basis.z).length()/(s[1]+.028*d)
		if w<1 and w+d*.08<best:
			focus=id
			best=w+d*.08

func look_input(e:InputEvent):
	if e is InputEventMouseMotion:
		var ratio:float=host.sensitivity()*(.7 if lens else 1.0)
		yaw-=e.relative.x*ratio
		pitch=clampf(pitch-e.relative.y*ratio,-1.47,1.32)

func walk(dt:float,speed:float)->Vector3:
	var axis:=Input.get_vector("left","right","forward","back")
	return V(axis.x,0,axis.y).rotated(Vector3.UP,yaw)*speed*dt*(1.7 if Input.is_action_pressed("sprint") else 1.0)

func pov(dt:float,height:=1.56,tilt:=0.0):
	var h:=height*.58 if Input.is_action_pressed("crouch") else height
	cam.position=pos+V(0,h,0)
	cam.rotation=V(pitch,yaw,tilt)
	cam.fov=lerpf(cam.fov,44 if lens else 68,1-exp(-dt*12))

func hint(s:String,t:=1.28):
	cue=s
	cue_t=t

func sfx(s:String):
	host.sfx(s)

func key(s:String)->String:
	return host.prompt_label(s)

