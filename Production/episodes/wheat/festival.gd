extends RefCounted

# Seaward face of the open-air picture palace. It only exists on the
# optional jetty. The empty waterfront stays open for the sunrise.
const WHITE=preload("limelight.gdshader")
var cones:Array=[]
var old_berth:=Vector3.ZERO
var ferry:=false
var clock:=.0
var curtain:ShaderMaterial
var veil:ShaderMaterial

func arrive(g,lookout:float):
	# A full album makes the pier longer. Keep the passing yacht on
	# the water side of the outermost jetty in either configuration.
	if g.bay_ships.size()<3 or ferry:return
	old_berth=g.bay_ships[2][1]
	g.bay_ships[2][1]=Vector3(-21.223,old_berth.y,lookout-12.018)
	ferry=true

func depart(g):
	if not ferry:return
	if g.bay_ships.size()>2:g.bay_ships[2][1]=old_berth
	ferry=false

func _surface(parent:Node3D,size:Vector2,p:Vector3,mode:int)->MeshInstance3D:
	var mesh:=QuadMesh.new()
	mesh.size=size
	var m:=ShaderMaterial.new()
	m.shader=WHITE
	m.set_shader_parameter("kind",mode)
	var plane:=MeshInstance3D.new()
	parent.add_child(plane)
	plane.mesh=mesh
	plane.position=p
	plane.material_override=m
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return plane

func install(dock:Node3D,coast,z:float,steady:bool):
	var stage:=Node3D.new()
	dock.add_child(stage)
	var horizon:=Basis(Vector3.UP,.71265)
	stage.position=Vector3(1.466,.398,z+2.143)+horizon*Vector3(-30.7,.0,-60.34)
	stage.rotation.y=1.169
	coast.place(stage,"Walk",Vector3.ZERO,.0,Vector3(4.18,1.06,2.71))
	coast.place(stage,"hall/Rotunda",Vector3(.0,.0,-.71),.115,Vector3.ONE*.826)
	for j in 19:
		var phi:=float(j)*TAU/19.
		var p:=Vector3(9.457*cos(phi),-.585+.19*sin(phi*5.),5.84*sin(phi))
		coast.place(stage,"Boulder"+str(j%5),p,phi+1.573,Vector3(6.537,3.372+.69*sin(phi*4.),4.861))
		coast.place(stage,"Boulder"+str((j+3)%5),p*1.19-Vector3.UP*.64,phi+2.448,Vector3(6.067,3.123,3.123))
	for s in [-1.,1.]:
		coast.place(stage,"hall/Arcade",Vector3(s*6.174,.0,.714),.0,Vector3(.956,.612,.731))
		coast.place(stage,"hall/Column",Vector3(s*8.431,.0,.714),.0,Vector3.ONE*.623)
		coast.place(stage,"hall/Column",Vector3(s*3.911,.0,.714),.0,Vector3.ONE*.623)
		coast.place(stage,"hall/Balustrade",Vector3(s*6.721,.0,3.874),.0,Vector3(1.16,.948,.96))
		coast.place(stage,"PublicLight",Vector3(s*8.983,.0,4.278),PI if s>.0 else .0,Vector3.ONE*.761)
		var lamp:=Node3D.new()
		stage.add_child(lamp)
		lamp.position=Vector3(s*6.56,1.06,4.212)
		coast.place(lamp,"train/Fresnel",Vector3.ZERO,.0,Vector3.ONE*.646)
		_surface(lamp,Vector2(4.9,20.),Vector3(.0,10.,.0),1)
		cones.append(lamp)
	curtain=_surface(stage,Vector2(5.922,3.33),Vector3(.0,2.485,3.401),0).material_override
	veil=_surface(stage,Vector2(19.6,13.6),Vector3(.0,7.1,4.482),2).material_override
	var glow:=OmniLight3D.new()
	stage.add_child(glow)
	glow.position=Vector3(.0,2.46,4.01)
	glow.light_color=Color("ffe0a9")
	glow.omni_range=7.36
	glow.light_energy=2.62
	glow.shadow_enabled=false
	process(.0,steady)

func process(dt:float,steady:bool):
	if not curtain:return
	if not steady:clock+=dt
	curtain.set_shader_parameter("t",clock)
	veil.set_shader_parameter("t",clock)
	for j in cones.size():
		cones[j].rotation.z=(.532+.199*sin(clock*.456+float(j)*1.964))*(1. if j==1 else -1.)

