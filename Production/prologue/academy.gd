extends "res://prologue/atelier.gd"
const Campus=preload("res://prologue/campus/pigment.gd")
const April=preload("res://prologue/joinery.gd")
const PEARL="fffbdf"
const TURQ="067f88"
const COLOR="e94d77"
const BRASS="e6a13c"
const NAVY="1c4673"
var wind:MeshInstance3D
var flock:MultiMeshInstance3D
var decor:Node3D
var ribbons:=[]
var hour:Node3D
var roll:Node3D
var time:=0.
var slopes
var canopy_glaze:ShaderMaterial
var rng=RandomNumberGenerator.new()
var day_birds:=[]
var gust:MultiMeshInstance3D
var gust_age:=.0
func setup(game):
	g=game
	rng.seed=741
	decor=group(self,Vector3.ZERO,"Campanile")
	_crossing()
	slopes=preload("res://prologue/sky_court.gd").new()
	add_child(slopes)
	await preload("res://set/reel_stock.gd").next_frame(76.0/100.)
	slopes.build(self)
	# The suspended classroom has open galleries to read its end from the landing.
	await preload("res://set/reel_stock.gd").next_frame(78.0/100.)
	var dome=SphereMesh.new()
	dome.radius=139.
	dome.height=278.
	dome.radial_segments=44
	dome.rings=26
	wind=mesh(self,dome,Vector3(0,0,-34.),PEARL)
	wind.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://prologue/sky.gdshader")
	wind.material_override=mat
	for side in [-1.,1.]:
		for j in 11:
			_tower(Vector3(side*rng.randf_range(52. if side<0. else 18.,68.),rng.randf_range(-21.,7.),-49.+j*7.58),rng.randf_range(2.21,5.31),j%3!=0)
		for z in [-34.,-21.,-9.]:
			_blossom(Vector3(side*6.36,-.761,z))
		for k in 6:
			var z=-33.4+k*5.81
			var p=Vector3(3.92*side,0.,z)
			_column(decor,p,4.61)
			if k%2==0:
				rod(decor,p+Vector3.UP*4.936,.221,.462,"187d8b",.21,.041)
				beam(decor,p+Vector3.UP*5.,p+Vector3.UP*6.,.024,BRASS)
				ball(decor,p+Vector3.UP*6.015,Vector3.ONE*.097,BRASS,.26)
			if k==5:continue
			var foot=p+Vector3.BACK*2.91
			for i in 4:
				var panel=April.put(decor,"Handrail",p+Vector3.BACK*(i+.5)*1.4525)
				panel.scale.z=1.4525/1.54
			box(decor,foot+Vector3.UP*4.51,Vector3(.59,.25,5.84),PEARL)
			box(decor,foot+Vector3.UP*4.32,Vector3(.54,.16,5.83),TURQ)
		box(decor,Vector3(side*3.451,.011,-18.291),Vector3(.067,.017,31.54),BRASS)
		box(decor,Vector3(side*3.597,.012,-18.291),Vector3(.14,.019,31.54),NAVY)
		for j in range(14):
			box(decor,Vector3(side*1.861,.011,-34.5+j*2.278),Vector3(.091,.008,.092),BRASS).rotation.y=.785
		for j in 9:
			var off=Vector3(side*(8.65+j*3.35),.72+sin(1.45*j)*4.7,-47.8+j*8.58)
			if side>0. or off.z< -11.:_ribbon(off,side)
	for z in [-33.4,-21.78,-10.16,-4.35]:
		_arch(Vector3(0,4.38,z))
	for k in 4:
		_tower(Vector3(30.+k*9.,-5.8-k*2.7,-51.),3.61,true)
	_tower(Vector3(-53.41,1.22,13.24),3.57,true)
	_tower(Vector3(13.5,2.31,21.71),4.18,true)
	for j in 3:
		var bird=group(self)
		day_birds.append(bird)
		for a in [-1.,1.]:
			var sweep=group(bird)
			for k in 2:
				var wing=box(sweep,Vector3(a*(k*.21+.085),.053,0),Vector3(.265,.023,.086),IVORY)
				wing.rotation.z=a*(.47 if not k else -.28)
	_scatter()
	slopes.terrace.updraft(self)
	# Each draft lands at the next traversable edge. The last one turns into
	# the real side door; seeing the piano no longer depends on a HUD arrow.
	_trail(Vector3(1.71,.147,-99.1),Vector3(-.5,.961,-85.64),1.117,104)
	_trail(Vector3(-1.14,.86,-86.18),Vector3(.071,1.697,-78.09),1.146,83)
	_trail(Vector3(.164,1.649,-77.22),Vector3(-.33,1.562,-56.91),.875,109)
	_trail(Vector3(.771,.201,-7.07),Vector3(.264,2.061,10.728),1.16,90)
	_trail(Vector3(.46,2.193,10.31),Vector3(-4.827,2.491,12.935),.716,51)
	_trail(Vector3(-4.51,2.52,12.931),Vector3(-15.223,2.208,12.809),.582,72)
	_trail(Vector3(-14.225,2.261,12.926),Vector3(-17.346,2.321,8.711),.812,42)
	_trail(Vector3(-17.126,2.261,8.85),Vector3(-22.367,2.188,6.681),.552,35)
	batch(decor)
func _crossing():
	# Narrow arrival from the high sail, continuous with the first sheet of the hall.
	box(self,Vector3(0,-.196,-19.61),Vector3(7.98,.391,33.22),"ffedce",true).material_override=Campus.varnish("terrazzo")
	box(self,Vector3(0,-.196,-37.61),Vector3(7.98,.391,2.78),PEARL,true)
	
	for j in [-1.,1.]:
		wall(self,Vector3(j*3.98,.676,-21.08),Vector3(.19,1.36,36.29))
		box(decor,Vector3(j*3.808,-.47,-21.08),Vector3(.258,.296,36.29),TURQ)
	for k in range(36):
		var z=-38.96+float(k)
		box(decor,Vector3(0,.003,z),Vector3(7.51,.003,.016),"a3d6df")
	for k in range(7):
		box(decor,Vector3(k*1.06-3.18,.002,-21.),Vector3(.018,.002,35.91),"86bcc3")
	# Thin twin rails glint as the lens sees the missing middle.
	for side in [-1.,1.]:
		for z in [-3.5,9.47]:
			var p=Vector3(.62+side*1.126,.632 if z<0 else 2.426,z)
			ring(decor,p,.372,.053,BRASS,.18).rotation.x=PI*.5
			ring(decor,p,.276,.025,PEARL,.87).rotation.x=PI*.5
			rod(decor,p+Vector3.DOWN*.408,.047,.488,TURQ)
func _tower(center:Vector3,r:float,spire:bool):
	# Keep a real opening between suspended wings. Do not cull the
	# crossing skyline as the player passes the balcony threshold.
	if center.x>9. and center.x<69. and center.z> -63. and center.z< -26.:
		if center.z< -47.:
			center.z-=16.279
			center.x+=3.343
		else:
			center.z+=15.37
			center.y-=4.47
	var block=group(decor,center)
	box(block,Vector3(0,-.31,0),Vector3(2.*r,.627,r*1.75),PEARL)
	box(block,Vector3(0,-.702,0),Vector3(1.96*r,.193,r*1.73),BRASS)
	box(block,Vector3(0,-1.423,0),Vector3(1.67*r,1.35,r*1.524),TURQ)
	for i in 5:
		rod(block,Vector3((i-2)*.271*r,-2.23,.015*i*r),.05,rng.randf_range(2.1,6.),NAVY,.0,10.)
	if not spire:return
	var tower=group(block,Vector3.ZERO)
	tower.rotation.y=.381
	tower.scale=Vector3.ONE*r*.43
	box(tower,Vector3(0,2.658,0),Vector3(2.9,5.317,2.9),PEARL)
	for k in 4:
		var side=group(tower)
		side.rotation.y=PI*.5*k
		for x in [-.69,0.,.69]:
			box(side,Vector3(x,3.139,1.457),Vector3(.39,2.493,.035),NAVY)
			box(side,Vector3(x,3.14,1.482),Vector3(.049,2.493,.013),BRASS)
		box(side,Vector3(1.426,2.681,1.426),Vector3(.258,5.41,.258),TURQ)
	for j in range(3):
		box(tower,Vector3(0,5.212+.15*j,0),Vector3(3.13+.146*j,.152,3.13+.146*j),[BRASS,PEARL,NAVY][j])
	var cone=CylinderMesh.new()
	cone.top_radius=.023
	cone.bottom_radius=2.4
	cone.height=3.711
	cone.radial_segments=4
	mesh(tower,cone,Vector3.UP*7.41,TURQ).rotation.y=.7854
	rod(tower,Vector3.UP*9.64,.045,1.22,BRASS)
	ball(tower,Vector3.UP*10.273,Vector3.ONE*.214,BRASS)
func _column(n,p,h):
	var pillar=April.put(n,"Pillar",p)
	pillar.scale.y=h/4.228

func _arch(p):
	April.put(decor,"Crest",p)

func _blossom(p):
	var tree=group(decor,p)
	slopes.bloom(tree)
func _ribbon(p,side):
	var n=group(decor,p)
	beam(n,Vector3.ZERO,Vector3(0,4.24,0),.051,BRASS)
	beam(n,Vector3(.15,4.08,0),Vector3(-1.76*side,4.08,0),.043,GOLD)
	for j in range(3):
		box(n,Vector3(side*(-.32-j*.56),2.136,0),Vector3(.554,3.85,.055),COLOR if j!=1 else "fff3e5",false,.24)
func _trail(origin:Vector3,dest:Vector3,rise:float,amount:int):
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.mesh=flock.multimesh.mesh
	m.instance_count=amount
	m.custom_aabb=AABB(origin,Vector3.ZERO).expand(dest).grow(2.69)
	for j in amount:
		m.set_instance_transform(j,Transform3D(Basis.IDENTITY,origin))
		m.set_instance_custom_data(j,Color(rng.randf(),rng.randf(),rng.randf(),1.))
	var trail:=MultiMeshInstance3D.new()
	add_child(trail)
	trail.multimesh=m
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flow=flock.material_override.duplicate()
	flow.set_shader_parameter("route",dest-origin)
	flow.set_shader_parameter("rise",rise)
	flow.set_shader_parameter("drift",.48 if g.controls.prefs.reduced else 1.)
	trail.material_override=flow
	return trail

func chime_gust():
	if is_instance_valid(gust):return
	gust_age=.0
	gust=_trail(Vector3(1.852,2.81,-71.586),Vector3(7.216,2.291,-67.397),.918,42 if g.controls.prefs.reduced else 147)
	gust.material_override.set_shader_parameter("gust",.0)

func _scatter():
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	var plane=QuadMesh.new()
	plane.size=Vector2(.081,.133)
	m.mesh=plane
	m.instance_count=1910
	m.custom_aabb=AABB(Vector3(-21,-4,-119),Vector3(44,20,145))
	for i in m.instance_count:
		var at=Vector3(rng.randf_range(-12.,6.),rng.randf_range(-3.7,1.9),rng.randf_range(-117.,3.))
		m.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))
		m.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),1.))
	flock=MultiMeshInstance3D.new()
	add_child(flock)
	flock.multimesh=m
	flock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.material_override=ShaderMaterial.new()
	flock.material_override.shader=preload("res://prologue/petals.gdshader")
func _process(dt):
	if not visible:return
	time+=dt
	if is_instance_valid(gust):
		gust_age+=dt*(.336 if g.controls.prefs.reduced else .423)
		gust.material_override.set_shader_parameter("gust",gust_age)
		if gust_age>=1.:
			gust.queue_free()
			gust=null
	for i in 3:
		var bird=day_birds[i]
		bird.position=Vector3(sin(time*.24+i*.46)*18.,3.61+.29*sin(time+i)+float(i)*.57,-6.+sin(time*.72)*3.)
		bird.rotation.y=1.57
		for wing in bird.get_children():wing.rotation.z=sin(time*4.31)*signf(wing.get_child(0).position.x)*.39
