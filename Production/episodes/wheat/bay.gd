extends "res://episodes/wheat/run.gd"

const APRICOT="eeab85"
const SHADE="708aa7"
const FOAM="ffead1"
const PAVING="b5c2cd"
const MASON="6c8797"
const LEAF="256458"
const CAMERA_POINT:=Vector3(0.,1.1751,7.776)
# The rangefinder at this scale is 230 mm wide. A 59.4 mm focus ring at the
# same scale needs a 44.8 mm radius cover with a 2 mm lip, not a second lens.
const LENS_OFFSET:=Vector3(-.0026,-.00523,.09582)
const POSITIONS={
	"anon":Vector3(-1.195,.241,.78),"taki":Vector3(-.714,.241,.641),
	"umiri":Vector3(-.251,.241,.592),"soyo":Vector3(.241,.241,.613),
	"sakiko":Vector3(.762,.241,.817),"uika":Vector3(1.248,.241,.874),
	"raana":Vector3(-.853,0,1.544),"tomori":Vector3(-.404,0,1.477),
	"nyamu":Vector3(.046,0,1.478),"mutsumi":Vector3(.466,0,1.556)}
var shore:Node3D
var friends:={}
var marks:={}
var contacts:={}
var sea_camera:Node3D
var cap:Node3D
var light_diode:Node3D
var bird_flock:Array=[]
var cabin_door:Node3D
var pennants:Array=[]
var wrist:Node3D
var garments:Array=[]
var cover_original:Transform3D

var beam:Node3D
var bay_ships:Array=[]
var bay_sea:ShaderMaterial
var bay_sky:ShaderMaterial
const FIRST_STEP=4.218
const RUN=.384
const DROP=.148
const STAIR_Z=5.321
const TREADS=5
func _bay_shader(n:Node3D):
	bay_sky=_sunrise(n)
	bay_sea=_channel(n,V(0,-1.682,-37.))
	for mat0 in [bay_sky,bay_sea]:mat0.set_shader_parameter("sun",V(-.384,.151,-1.))
	# From the camera's true optical axis, point and lantern are just
	# outside the two rows of faces even in the narrowest group frame.
	var site:=V(29.281,-.794,-63.746)
	beam=coast.beacon(n,site,-.413)
	coast.place(n,"Walk",site,0.,V(1.97,2.17,2.24))
	coast.place(n,"Walk",site-Vector3.UP*.415,0.,V(2.11,2.31,2.37))
	for i in 36:
		var a:=TAU*i/36.
		var sz:=rng.randf_range(5.451,11.317)
		var point:=site+V(cos(a)*(9.+4.741*sin(3.*a)), -1.976, sin(a)*7.351)
		coast.place(n,"Boulder"+str(i%5),point,a,V(sz,sz*.679,sz))
	for i in 22:
		var p:=V(-118.+12.441*i,-8.21+rng.randf_range(-1.89,4.881),-123.-7.4*sin(i*2.456))
		var sz:=rng.randf_range(21.55,41.19)
		coast.place(n,"Boulder"+str(i%5),p,i*3.786,V(sz,sz*.628,sz*.681))
	for j in 3:
		var rig:=coast.place(n,"Yacht",[V(15.133,-2.,-14.),V(19.81,-1.913,-26.31),V(-10.083,-1.944,-19.947)][j],[-.843,-.519,.873][j],Vector3.ONE*(.68-.048*j))
		bay_ships.append([rig,rig.position])
	for i in 12:
		var p:=V(rng.randf_range(-24.,24.),rng.randf_range(2.711,9.45),rng.randf_range(-46.,-19.23))
		bird_flock.append(_gull(n,p,rng.randf_range(.41,.78)))

func _terrace(paving:Node3D):
	var floor_y:=-TREADS*DROP
	# Keep the upper walk and sunken path flush with the five swept treads.
	coast.place(paving,"Walk",V(-8.391,0,4.317),0,V(25.218/STEP,1,11.27/4.))
	coast.place(paving,"Walk",V(12.609,0,1.081),0,V(16.782/STEP,1,4.798/4.))
	coast.place(paving,"Walk",V(12.609,0,8.58),0,V(16.782/STEP,1,2.744/4.))
	coast.place(paving,"Walk",V(13.57,floor_y,STAIR_Z),0,V(14.86/STEP,1,3.742/4.))
	for i in TREADS:
		coast.place(paving,"Step",V(FIRST_STEP+RUN*(i+.5),-DROP*(i+1),STAIR_Z))
	for s in [-1.,1.]:
		coast.place(paving,"Handrail",V(FIRST_STEP-.087,0,STAIR_Z+s*1.831))
	coast.place(paving,"Coffee",V(13.253,floor_y,STAIR_Z),-PI*.5)
	coast.place(paving,"CoffeeDoor",V(13.117,floor_y,STAIR_Z-.401),-PI*.5)
	for s in [-1.,1.]:
		coast.place(paving,"CaféTable",V(10.166,floor_y,STAIR_Z+s*1.371))
		coast.place(paving,"garden/Chair",V(10.981,floor_y,STAIR_Z+s*1.455),-PI*.57,Vector3.ONE*.716)
	for j in 7:
		coast.place(paving,"Step",V(0,-.024-j*.211,-1.486-j*.384),-PI*.5,V(1.,1.,8.849))
	var poses:=[]
	for j in 33:
		for side in [-1.,1.]:
			var x:=float(side)*rng.randf_range(3.86,21.)
			var p:=V(x,-1.741+rng.randf_range(-.156,.274),rng.randf_range(-7.46,-3.6))
			var sz:=rng.randf_range(1.242,3.386)
			if x<.0:x=minf(x,-5.44-sz*.56)
			poses.append(Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*sz),p))
	coast.band(paving,"Boulder3",poses)
	# Golden wheat carries round the balcony. The flag leaves move in
	# phase with the grass further up the ridge.
	for side in [-1.,1.]:
		coast.scatter(paving,"Sheaf",V(14.61*side,-.08,1.837),Vector2(10.02,3.05),108,1.28)
		coast.scatter(paving,"Cornflower",V(14.61*side,-.06,1.916),Vector2(10.02,3.05),12,1.18)
		coast.scatter(paving,"Meadow",V(11.996*side,0.,8.935),Vector2(16.548,2.1),57,1.14)
func _breakwater(n:Node3D):
	var paving:=group(n)
	_terrace(paving)
	coast.place(paving,"Landing",V(0.,0.,-.092),0.,V(1.,1.,.957))
	for i in 18:
		var x:=-16.362+i*1.818
		if absf(x+.909)<4.78:continue
		coast.place(paving,"Rail",V(x,0,-1.044))
	# Set the rangefinder on the broad middle of a block, away from
	# the two radiused ends of the masonry joint.
	for j in 17:
		coast.place(paving,"Coping",V(-16.+j*2.,0.,7.836),0.,V(1.,1.232,1.118))
	for i in [-1.,1.]:
		coast.place(n,"PublicLight",V(i*6.641,0,-.834),PI if i>0 else 0.)
		cable(n,V(i*6.641,4.25,-.831),V(i*13.811,3.481,-1.813),.447,.022,STEEL)
		for j in 9:
			var u:=j*.107
			var p:=V(i*(6.641+u*7.173),4.258-.77*u-.447*4.*u*(1.-u),-.831-.982*u)
			pennants.append(coast.place(n,"Pennant",p))
func _porch(n:Node3D):
	var porch:=coast.place(n,"Coffee",V(-6.18,0,2.412),1.138)
	cabin_door=coast.place(porch,"CoffeeDoor",V(-.401,0,.136))
	for j in 4:
		var point:=V(5.418+1.324*j,0.,2.49)
		coast.place(n,"Boxwood",point)
		coast.scatter(n,"Ears",point+Vector3.UP*.782,Vector2(1.139,.673),19,.88)
		coast.scatter(n,"Cornflower",point+Vector3.UP*.782,Vector2(1.139,.673),3,.791)
	for i in [-1.,1.]:
		coast.scatter(n,"Ears",V(4.161*i,-.13,.271),Vector2(1.5,1.639),23,.88)
		coast.scatter(n,"Blades",V(4.161*i,-.01,.514),Vector2(1.8,1.829),18,.913)
		coast.scatter(n,"Cornflower",V(4.161*i,-.13,.243),Vector2(1.5,1.84),4,.816)

func _camera_cap(n:Node3D)->Node3D:
	var g:=group(n)
	drum(g,Vector3.ZERO,.04483,.0093,INK_DARK,.054,1.,44)
	ring(g,V(0,.0046,0),.04271,.00347,STEEL,.218)
	ring(g,V(0,.0048,0),.03689,.00123,FOIL,.136)
	for j in 32:
		var a:=TAU*j/32.
		b(g,.04498*V(sin(a),.0,cos(a)),V(.00121,.00651,.00115),STEEL,.122).rotation.y=a
	for q in [-1.,1.]:
		b(g,V(.0,.0057,.0227*q),V(.035,.0046,.0091),STEEL,.079)
		for j in 3:b(g,V(.0,.0081,(.0202+j*.0024)*q),V(.0266,.0007,.00073),INK)
	panel(g,V(.025,.00581,.0),V(.0091,.0023,.0294),.001,"df425a",.162).rotation.y=.184
	batch(g)
	return g
const STONE_TOP:=.914*1.232
const FINDER_HEEL:=-.05394693
var finder_contact:MeshInstance3D
var cap_contact:MeshInstance3D

func _base_shadow(center:Vector2,half_base:Vector2,radius:float)->MeshInstance3D:
	var plane:=PlaneMesh.new()
	plane.size=2.*half_base+Vector2.ONE*.096
	var stamp:=MeshInstance3D.new()
	stamp.mesh=plane
	stamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stamp.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var dark:=ShaderMaterial.new()
	dark.shader=preload("contact_stone.gdshader")
	dark.set_shader_parameter("half_base",half_base)
	dark.set_shader_parameter("radius",radius)
	stamp.material_override=dark
	shore.add_child(stamp)
	stamp.position=V(center.x,STONE_TOP+.00029,center.y)
	return stamp

func _ground_camera():
	finder_contact.visible=sea_camera.visible and absf(sea_camera.position.y+FINDER_HEEL-STONE_TOP)<.015
	cap_contact.visible=cap.visible and absf(cap.position.y-.00465-STONE_TOP)<.012
	if cap_contact.visible:
		cap_contact.transparency=clampf((cap.position.y-.00465-STONE_TOP)*95.,0.,1.)

func _arrange_bay():
	shore=group(root)
	_bay_shader(group(shore))
	_breakwater(shore)
	_porch(shore)
	sea_camera=_mark_lens(shore)
	sea_camera.scale=Vector3.ONE*(.00147/.00248)
	# Stone cap 914 mm × 1.232. Keep the authored film axis and seat
	# both objects on the slab with their measured lower profiles.
	sea_camera.position=V(CAMERA_POINT.x,STONE_TOP-FINDER_HEEL,CAMERA_POINT.z)
	sea_camera.rotation.y=PI
	light_diode=oval(sea_camera,V(.125,.032,.088),V(.033,.033,.023),HOT,1.96)
	light_diode.hide()
	cap=_camera_cap(shore)
	cap.position=V(.217,STONE_TOP+.00465,7.836)
	finder_contact=_base_shadow(Vector2(.0042,7.778),Vector2(.1087,.0359),.027)
	cap_contact=_base_shadow(Vector2(.217,7.836),Vector2.ONE*.0448,.0448)
	_ground_camera()
	cover_original=cap.transform
	sun.rotation=V(-.482,3.476,-.045)
	sun.light_color=Color("ffdbac")
	sun.light_energy=.953
	sun.shadow_enabled=true
	sun.light_angular_distance=.863
	sun.shadow_blur=1.72
	sun.directional_shadow_max_distance=49.
	var sea_bounce:=DirectionalLight3D.new()
	shore.add_child(sea_bounce)
	sea_bounce.rotation=V(-.23,-.09,.0)
	sea_bounce.light_color=Color("e6edff")
	sea_bounce.light_energy=.568
	sea_bounce.light_specular=.197
	sea_bounce.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	cam.environment.fog_enabled=true
	cam.environment.fog_density=.00351
	cam.environment.fog_light_color=Color("ffc99c")
	cam.environment.fog_light_energy=.671
	cam.environment.fog_sky_affect=.0
	cam.environment.ambient_light_energy=.621
	cam.environment.ambient_light_color=Color("ffefde")
	cam.environment.glow_intensity=.178
	cam.environment.glow_strength=.759
	cam.environment.glow_hdr_threshold=1.553
	cam.environment.background_color=Color("9fd7ef")
	cam.environment.ssao_radius=.487
	cam.environment.ssao_intensity=2.28
	cam.environment.ssao_detail=1.589
	cam.environment.adjustment_saturation=1.122
	cam.environment.tonemap_exposure=1.242
	cam.far=297.
	coast.sway(0.,steady,.832)
	preload("res://set/lighting.gd").zone(shore,V(1.876,2.16,2.114),V(35.,11.,26.),false,.623,V(-.74,1.18,1.461))
func _bay_loop(dt:float):
	beam.rotation.y+=dt*.518
	for j in bird_flock.size():
		var bird:Node3D=bird_flock[j]
		bird.position.x+=dt*(.691+j*.084)
		bird.position.y+=dt*.071*sin(age+j)
		if bird.position.x>25.:bird.position.x=-24.
		bird.rotation.y=-1.187+.071*sin(j+age*.74)
		for i in 2:bird.get_child(i).rotation.z=(1.-2.*i)*sin(age*3.62+j*2.576)*.434
	for j in pennants.size():pennants[j].rotation.x=(sin(age*3.19+j*.827)+1.1)*.281
	for j in bay_ships.size():
		var ship:Node3D=bay_ships[j][0]
		ship.position=bay_ships[j][1]+V((.712 if j==2 else 1.39)*sin(age*.171+j),.066*sin(age*1.78+j),.327*cos(age*.62+j))
		ship.rotation.z=.073*sin(age*1.29+j)
		ship.rotation.x=.056*cos(age*1.61+j)
func _exit_tree():
	# All the coast meshes and their material dictionaries are chapter local.
	# Unwrap portrait callables before a replay starts a new camera.
	for actor0 in friends.values():
		if is_instance_valid(actor0) and "portrait_pose" in actor0:actor0.portrait_pose=Callable()
