extends Node3D


const NAVY := "172732"
const STRAP := "584152"
const PINK := "ff4a72"
const ENAMEL := "ebebda"
const BRASS := "d49556"
var cam:Camera3D
var optic:ShaderMaterial
var horizon:ShaderMaterial
var branch:Node3D
var labels:Font
var surfaces := {}
var lens := false
var painting := -1
var kick := 0.
var sway := 0.
var stride := 0.
var low := false
var flies := []
var boat:Node3D
var clock := 0.

func group(root:Node,p:=Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position=p
	return n

func mat(code:String) -> Material:
	if not surfaces.has(code):
		var m := StandardMaterial3D.new()
		m.albedo_color=Color(code.trim_prefix('!'))
		m.roughness=.72
		if code in ["949899","697379","bcc9c3",BRASS,"e3dbbf"]:
			m.metallic=.20
			m.roughness=.42
		if code.begins_with("!"):
			m.albedo_color=Color(code.substr(1))
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		surfaces[code]=m
	return surfaces[code]

func geo(n:Node3D,p:Vector3,mesh:Mesh,c:String) -> MeshInstance3D:
	var k:=MeshInstance3D.new()
	k.mesh=mesh
	k.material_override=mat(c)
	n.add_child(k)
	k.position=p
	return k

func box(n:Node3D,p:Vector3,d:Vector3,c:String) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=d
	return geo(n,p,mesh,c)

func disk(n:Node3D,p:Vector3,r:float,h:float,c:String) -> MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=h
	mesh.radial_segments=64 if r>.16 else 20
	mesh.rings=1
	return geo(n,p,mesh,c)

func rod(n:Node3D,a:Vector3,b:Vector3,width:float,c:String) -> MeshInstance3D:
	var k:=box(n,(a+b)*.5,Vector3(width,width,a.distance_to(b)),c)
	k.look_at_from_position(n.to_global((a+b)*.5),n.to_global(b),Vector3.BACK if absf((a-b).normalized().y)>.975 else Vector3.UP,true)
	return k

func label(n:Node3D,p:Vector3,size:float,title:String,c:String) -> Label3D:
	var n0:=Label3D.new()
	n.add_child(n0)
	n0.font=labels
	n0.text=title
	n0.modulate=Color(c)
	n0.outline_size=0
	n0.font_size=66
	n0.pixel_size=size/66
	n0.position=p
	return n0

var returned:=false
func compose(font:Font,game=null):
	returned=game!=null and game.journal.cleared
	labels=font
	cam=Camera3D.new()
	add_child(cam)
	_frame_title()
	get_viewport().size_changed.connect(_frame_title)
	cam.near=.07
	cam.position=Vector3(0,1.36,3.646)
	cam.look_at(Vector3(0,.524,0.))
	cam.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("79cae9")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c9deff")
	env.ambient_light_energy=.856
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	cam.environment=env
	var sun:=DirectionalLight3D.new()
	add_child(sun)
	sun.light_color=Color("ffe6c1")
	sun.light_energy=1.9
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=7.4
	sun.shadow_bias=.034
	sun.shadow_normal_bias=.75
	sun.shadow_blur=.71
	sun.look_at(Vector3(-.68,-.69,.559),Vector3.UP)
	var rim:=DirectionalLight3D.new()
	add_child(rim)
	rim.light_energy=.41
	rim.light_color=Color("e5f8f3")
	rim.look_at(Vector3(.65,-.18,-.523),Vector3.UP)
	waterside()
	still_life()
	plant()
	camera()
	if returned:preload("res://ui/homecoming.gd").place(self,game)

func _frame_title():
	# Keep the grip and logo inside the photograph in narrower windows.
	var rect:=get_viewport().get_visible_rect().size
	var aspect:=rect.x/maxf(rect.y,1.)
	cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(15.5))*clampf(1.683/aspect,1.,1.31)))

func waterside():
	var field:=QuadMesh.new()
	field.size=Vector2(28,15)
	var plate:=geo(self,Vector3(0,.45,-6.4),field,NAVY)
	horizon=ShaderMaterial.new()
	horizon.shader=preload("res://ui/horizon.gdshader")
	if returned:horizon.set_shader_parameter("homecoming",1.)
	plate.material_override=horizon
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boat=group(self,Vector3(.37,.464,-5.9))
	box(boat,Vector3.ZERO,Vector3(.55,.038,.04),"!f7edda")
	box(boat,Vector3(-.114,.037,0),Vector3(.16,.045,.04),"!fffbf2")
	box(boat,Vector3(.14,.112,0),Vector3(.013,.225,.04),"!fdf3db")
	box(boat,Vector3(.11,.197,.022),Vector3(.072,.044,.04),"!d24d42")
	for i in 5:
		var bird:=group(self,Vector3(.3+i*.502,1.57+sin(i*.932)*.24,-5.57))
		rod(bird,Vector3(-.118,.054,0),Vector3.ZERO,.018,"!436777")
		rod(bird,Vector3(.096,.045,0),Vector3.ZERO,.013,"!436777")
		bird.rotation.z=sin(i*14.)*.448
	for x in [-2.8,.078,2.72]:
		box(self,Vector3(x,1.15,-1.15),Vector3(.106,2.56,.119),"b6c9bc")
		box(self,Vector3(x-.034,1.15,-1.079),Vector3(.029,2.56,.032),"fff7dd")
		box(self,Vector3(x+.037,1.15,-1.084),Vector3(.017,2.56,.036),"698f92")
		box(self,Vector3(x+.065,1.15,-1.208),Vector3(.011,2.56,.037),"314956")
	for y in [.063,.128,2.427,2.462]:
		box(self,Vector3(0,y,-1.14),Vector3(7,.047,.21),"c5d3c3")
	for x in [-3.82,-.32,3.176]:
		box(self,Vector3(x,.028,-2.43),Vector3(.046,.956,.046),"507d82")
		box(self,Vector3(x,.496,-2.43),Vector3(.066,.049,.066),ENAMEL)
	for h in [.2,.5]:
		box(self,Vector3(0,h,-2.43),Vector3(9,.027,.073),"488181")
		box(self,Vector3(0,h+.019,-2.422),Vector3(9,.014,.072),"ffefc5")

func still_life():
	for n in 13:
		var z:=1.478-.211*n
		var code:String=["d7c9ac","e8d8b9","eadbbd","ede2cd"][n%4]
		var board:=box(self,Vector3(0,-.044,z),Vector3(8,.087,.208),code)
		if returned:board.material_override=preload("res://set/surface.gd").pigment("oak",Color(code))
		box(self,Vector3(0,-.021,z+.105),Vector3(8,.032,.009),"a18970")
		for j in 5:
			var x:=sin(n*5.41+j*21.32)*2.483
			box(self,Vector3(x,.0007,z+sin(n*17.37+j*13.1)*.075),Vector3(.08+.32*absf(sin(n+j*2.342)),.001,.002),"cabb99")
	for i in 3:
		var script:=group(self,Vector3(.612,.002+i*.007,-.08))
		script.rotation.y=-.145+.054*i
		var paper:=box(script,Vector3.ZERO,Vector3(2.049,.005,1.274),"fff4cf" if i==1 else "f9f6df")
		if i==2:
			var proof:=ShaderMaterial.new()
			proof.shader=preload("res://set/contact_print.gdshader")
			paper.material_override=proof
	var anchor:=Vector3(.817,.394,.018)+Basis(Vector3.UP,PI-.602)*Vector3(-76.8,-11.,-1.)*.00992
	if returned:anchor=Vector3(-.017,.209,.122)+Basis(Vector3.UP,PI-.326)*Vector3(-76.8,-11.,-1.)*.00503
	var edge:=anchor
	for i in range(1,42):
		var t:float=i/41.
		var p:=Vector3(anchor.x+.256*sin(PI*t)-.51*t*t,.263*pow(1.-minf(t*4.,1.),2)+.023+.009*sin(t*4),anchor.z+t*1.06)
		if returned:
			p=Vector3(anchor.x+.108*sin(PI*t*1.805)-.126*t*t,.024+(anchor.y-.024)*pow(1.-minf(t*3.42,1.),2),anchor.z+t*1.283)
		var b0:=box(self,(edge+p)*.5,Vector3(.052 if returned else .086,.011 if returned else .014,edge.distance_to(p)+.003),STRAP)
		b0.look_at(p,Vector3.UP)
		box(b0,Vector3(0,.0059 if returned else .008,0),Vector3(.012 if returned else .021,.002,edge.distance_to(p)+.002),PINK)
		edge=p
	for i in 21:
		var mote:=disk(self,Vector3((i*83%181)*.013-.37,.14+(i*236%203)*.007,.4*cos(i*22.62)),.0028+.001*(i%3),.003,"!ffefbf")
		mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flies.append(mote)


func camera():
	var prop:=preload("res://camera_prop.gd").new()
	add_child(prop)
	prop.setup_static()
	prop.body.scale=Vector3.ONE*.00992
	prop.body.position=Vector3(.817,.394,.018)
	prop.body.rotation=Vector3(0.,PI-.602,.0)
	if returned:
		prop.body.scale=Vector3.ONE*.00503
		prop.body.position=Vector3(-.017,.209,.122)
		prop.body.rotation.y=PI-.326
	prop.body.visible=true
	var still:=prop.tabletop()
	if still:
		add_child(still)
		still.rotation.y=PI
		still.position.y=.004
		still.scale=Vector3.ONE*.00992
		if returned:
			# Includes the two film cartridges, spooled negative and loose cap.
			still.position=Vector3(-.459,.0,.149)
			still.scale=Vector3.ONE*.00583
	# Wet paint on the table catches a thin band of daylight.
	for i in 8:
		var m:=mat(["255864","294b63"][i%2])
		m.roughness=.68
		box(self,Vector3(.353+i*.131,.018,.583),Vector3(.09,.002,.009),"294b63")
func plant():
	branch=group(self,Vector3(1.862,.0,-.47) if not returned else Vector3(2.064,.0,-.275))
	disk(branch,Vector3(0,.196,0),.233,.392,"c16b4a")
	disk(branch,Vector3(0,.352,0),.268,.093,"e59368")
	disk(branch,Vector3(0,.401,0),.225,.015,"413642")
	for j in range(12):
		var a:=float(j)*2.4
		var end:=Vector3(cos(a)*(.24+.103*sin(j)),.68+.441*(j%5)*.25,sin(a)*.34)
		rod(branch,Vector3(0,.402,0),end,.01,"277453")
		var leaf:=SphereMesh.new()
		leaf.radial_segments=9
		leaf.rings=5
		var l=geo(branch,end,leaf,["459963","347e68","689e5c","7eb365"][j%4])
		l.scale=Vector3(.19,.421,.035)
		l.rotation=Vector3(.15+j*.045,a+PI*.5,-.58)
func _process(dt:float):
	if not horizon:return
	clock+=dt
	horizon.set_shader_parameter("seconds",clock)
	boat.position.x=wrapf(.37+clock*.033,-5.4,5.4)
	boat.position.y=.458+sin(clock*1.82)*.005
	branch.rotation.z=.018*sin(clock*1.3)
	for i in flies.size():
		flies[i].position.y+=dt*(.007+.014*cos(i+clock*.76))
		if flies[i].position.y>1.53:flies[i].position.y=.031
	cam.position.x=.015*sin(clock*.28)
	cam.position.y=1.36+.012*sin(clock*.43)
