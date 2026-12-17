extends "res://prologue/atelier.gd"
const COPYBOOK=preload("res://wording.gd")

# A 170 mm rise over a 271 mm going. The top landing and the booth share
# a datum. The 17 rendered treads sit on a continuous sloping collider.
const LANDING:=2.89
const RUN:=4.60
const START_Z:=-7.45
const END_Z:=-12.05
const STAIR_X:=4.27
const FRONT_GLASS:=-13.71
const WOOD:="oak/975947"
const PINE:="oak/413040"
const STRIP:="metal/d9ad6a"
const INK:="metal/2b3f52"
const SHELL:="315463"
const MINT:="94ece9"
const GLOW:="ffce88"

var walk:Node3D
var anon:Node3D
var gear:={}
var foundry=preload("res://prologue/lido/department.gd").new()
var grips:=[]
var cue_desk:Node3D
var replay:=[]
var show_time:=-1.
var hand_at_glass:=0.
var cab_door:Node3D
var glass_timer:=-1.
var booth_lamp:OmniLight3D
var booth_practical:OmniLight3D
var booth_diffuser:StandardMaterial3D
var projector:Node3D
var reels:=[]
var clappers:=[]
var powder:MultiMeshInstance3D
var optical
var light_ray:ShaderMaterial
var cue_gels:=[]


func _finishes():
	var props:=preload("res://set/reel_stock.gd").model("res://actors/wardrobe/lot15.cast")
	if not props:return
	var paints:={}
	for ob in props.find_children("*","MeshInstance3D",true,false):
		var shape:Mesh=ob.mesh
		for i in shape.get_surface_count():
			var dye:StandardMaterial3D=shape.surface_get_material(i)
			var key:=dye.resource_name.get_slice(".",0)
			if not paints.has(key):
				var kind:=""
				if key in ["brass","gold","silver","teal","charcoal"]:kind="metal"
				if key in ["scotch","camel","chord"]:kind="oak"
				if key in ["cord","tan","amber"]:kind="hide"
				if key=="plum":kind="velvet"
				if key=="linen":kind="linen"
				if key.begins_with("Lace_"):
					var cloth:=ShaderMaterial.new()
					cloth.shader=preload("res://actors/couture.gdshader")
					cloth.set_shader_parameter("part",9 if key.ends_with("GHair") else 10)
					cloth.set_shader_parameter("tex",dye.albedo_texture)
					cloth.set_shader_parameter("gel",Color("ffe7da"))
					cloth.set_shader_parameter("energy",.97)
					paints[key]=cloth
				elif not kind.is_empty():paints[key]=Fabrics.pigment(kind,dye.albedo_color)
				else:
					dye.cull_mode=BaseMaterial3D.CULL_DISABLED
					if key in ["light","screen","ruby"]:
						dye.emission_enabled=true
						dye.emission=dye.albedo_color
						dye.emission_energy_multiplier=.68 if key!="light" else 1.41
					paints[key]=TRIM.prop(dye)
			shape.surface_set_material(i,paints[key])
		gear[String(ob.name)]=shape
	props.free()
	foundry.prepare(gear)

func _set_piece(n:Node,key:String,at:=Vector3.ZERO,az:=0.)->MeshInstance3D:
	var o:=MeshInstance3D.new()
	o.name=key
	o.mesh=gear[key]
	n.add_child(o)
	o.position=at
	o.rotation.y=az
	return o

func _tag(n:Node,words:String,at:Vector3,height:float,c:Color)->Label3D:
	var label:=Label3D.new()
	label.text=words
	label.font=g.host.signs.label if g.host else SystemFont.new()
	label.font_size=90
	label.outline_size=0
	label.pixel_size=height/90.
	label.modulate=c
	label.shaded=false
	n.add_child(label)
	label.position=at
	return label

const STAGE_COATS=preload("res://prologue/lido/finish.gd")

func _ground(n:Node):
	box(n,Vector3(0,-.126,-14.76),Vector3(12.,.252,17.5),"434954",true).material_override=STAGE_COATS.coat(0)
	box(n,Vector3(0,5.84,-14.51),Vector3(12.14,.24,17.07),"172031",true)
	box(n,Vector3(0,2.85,-22.82),Vector3(12.,5.9,.21),"11142c",true).material_override=STAGE_COATS.coat(1,Color("2b3448"))
	# Join the real opening in the sliding door wall to the taller sound stage.
	box(n,Vector3(0,4.865,-6.058),Vector3(11.96,1.91,.186),"173a46",true)
	for side in [-1.,1.]:
		if side>0.:
			box(n,Vector3(side*5.97,2.83,-14.51),Vector3(.19,5.83,17.23),"243849",true).material_override=STAGE_COATS.coat(1,Color("345162"))
		else:
			# Actual opening to the staff stairs, with a recessed sliding leaf.
			for edges in [[-23.125,VAULT_Z-.893],[VAULT_Z+.893,SIDE_Z-.533],[SIDE_Z+.533,-5.895]]:
				box(n,Vector3(-5.97,2.83,(edges[0]+edges[1])*.5),Vector3(.19,5.83,edges[1]-edges[0]),"243849",true).material_override=STAGE_COATS.coat(1,Color("345162"))
			box(n,Vector3(-5.97,4.017,SIDE_Z),Vector3(.19,3.456,1.066),"243849",true).material_override=STAGE_COATS.coat(1,Color("345162"))
			box(n,Vector3(-5.97,4.103,VAULT_Z),Vector3(.19,3.284,1.786),"243849",true).material_override=STAGE_COATS.coat(1,Color("345162"))
			_staff_stairs(n)
		box(n,Vector3(side*5.45,1.956,-6.09),Vector3(1.11,4.,.27),"203649",true)
		for y in [.125,2.67,5.54]:
			if side<0. and y<.2:continue
			box(n,Vector3(side*5.821,y,-14.45),Vector3(.116,.154,16.71),INK)
			box(n,Vector3(side*5.748,y+.043,-14.45),Vector3(.026,.029,16.71),STRIP)
		for i in 9:
			var z:float=-6.56-i*1.945
			if side<0. and i in [0,4]:continue
			box(n,Vector3(side*5.79,2.83,z),Vector3(.11,5.73,.137),INK)
			for y in [.34,2.68,5.2]:
				box(n,Vector3(side*5.717,y,z),Vector3(.057,.236,.19),"32495e")
				for offset in [-.071,.071]:
					rod(n,Vector3(side*5.68,y+offset,z),.014,.015,STRIP).rotation.z=PI*.5

	for i in 4:
		var z:float=-6.54-i*1.493
		box(n,Vector3(0,5.57,z),Vector3(11.91,.23,.137),INK)
		for y in [5.465,5.653]:
			box(n,Vector3(0,y,z),Vector3(11.9,.035,.241),"485368")
		for x in [-4.61,-1.75,1.76,4.65]:
			rod(n,Vector3(x,5.367,z),.177,.192,DEEP,.0,.61)
			rod(n,Vector3(x,5.267,z),.15,.028,GLOW,.91)
	# Ventilation ducting at the rear face, away from head clearance.
	for y in [4.38,4.59]:
		beam(n,Vector3(-5.75,y,-6.41),Vector3(5.75,y,-6.41),.092,INK)
		for i in 15:
			rod(n,Vector3(-5.51+i*.794,y,-6.41),.111,.074,STRIP).rotation.z=PI*.5
	light(n,Vector3(-3.53,2.77,-8.71),"ffc085",2.43,5.25,true)
	light(n,Vector3(3.66,3.27,-8.38),"ffdab9",2.28,4.61,true)
	light(n,Vector3(1.17,1.97,-8.084),"ffd692",1.51,3.86)
	light(n,Vector3(-.046,2.06,-11.91),"76d5ff",1.23,3.48)

const VAULT_Z:=-14.051
const SIDE_Z:=-7.196
var staff_leaf:Node3D
var staff_room:Node3D
var staff_opened:=false
var staff_shut:=false
var staff_slide:=.0
func _staff_stairs(n:Node):
	staff_room=group(n,Vector3(-5.831,.0,SIDE_Z),"Stairs")
	staff_room.rotation.y=PI*.5
	var bay:=staff_room
	box(bay,Vector3(0.,-.073,-1.78),Vector3(1.632,.146,3.7),"434954").material_override=STAGE_COATS.coat(0)
	# The public navigation volume ends here. Do not let the player ride
	# the moving panel or reach an unloaded part of the building.
	wall(bay,Vector3(0.,1.16,.287),Vector3(1.214,2.33,.122))
	for side in [-1.,1.]:
		box(bay,Vector3(.786*side,1.474,-1.963),Vector3(.112,3.13,3.796),SHELL)
		bezel(bay,Vector3(.557*side,1.155,.027),Vector3(.091,2.31,.153),.019,"oak/553c3b")
		bezel(bay,Vector3(.553*side,1.157,.111),Vector3(.019,2.29,.014),.006,STRIP)
		beam(bay,Vector3(.65*side,.922,-.65),Vector3(.65*side,1.47,-3.488),.032,STRIP)
	box(bay,Vector3(.0,1.54,-3.627),Vector3(1.66,3.164,.123),INK)
	box(bay,Vector3(.0,2.937,-1.926),Vector3(1.743,.15,3.888),SHELL)
	for j in 4:
		bezel(bay,Vector3(.0,.07+.145*j,-2.317-j*.347),Vector3(1.454,.151,.353),.021,"oak/664636")
	bezel(bay,Vector3(0.,2.35,.06),Vector3(1.242,.197,.181),.037,INK)
	bezel(bay,Vector3(0.,2.36,.155),Vector3(.786,.047,.019),.014,GLOW,.586)
	light(bay,Vector3(0.,1.86,-2.323),"ffb572",1.54,2.62)
	staff_leaf=group(walk,staff_room.position,"CrewDoor")
	staff_leaf.rotation.y=PI*.5
	# Leaf slides behind the timber facing. Both sides are opaque.
	bezel(staff_leaf,Vector3(0,1.14,.0),Vector3(1.094,2.284,.062),.021,"oak/52463e")
	for row in [[.477,.764],[1.57,1.15]]:
		bezel(staff_leaf,Vector3(.0,row[0],.033),Vector3(.889,row[1],.016),.033,STRIP)
		bezel(staff_leaf,Vector3(.0,row[0],.046),Vector3(.866,row[1]-.021,.018),.028,"oak/314950")
	for j in 4:
		bezel(staff_leaf,Vector3(.0,1.733+j*.048,.061),Vector3(.49,.024,.023),.008,"metal/98704a")
	for y in [.9,1.237]:beam(staff_leaf,Vector3(-.368,y,.042),Vector3(-.368,y,.114),.019,STRIP)
	beam(staff_leaf,Vector3(-.368,.9,.113),Vector3(-.368,1.237,.113),.021,STRIP)

func staff_passage(p:Vector3,dt:float)->bool:
	if not is_instance_valid(staff_leaf):return false
	if p.x< -2.241:staff_opened=true
	if not staff_opened:return false
	var beyond:=p.x< -6.569
	staff_slide=move_toward(staff_slide,.0 if beyond else 1.,dt*(2.96 if beyond else 2.52))
	staff_leaf.position.z=SIDE_Z-1.137*smoothstep(.0,1.,staff_slide)
	if not beyond or staff_slide>.0 or p.x> -7.413:return false
	if not staff_shut:
		g.sounds.point(staff_leaf,"lock",-14.,.92,8.)
		staff_shut=true
	# Her whole silhouette (including swinging hair) must be behind
	# the fully closed opaque partition, with the camera on the public side.
	return p.x+.59<staff_leaf.global_position.x-.04 and g.cam.global_position.x>staff_leaf.global_position.x+.04

func _portal(n:Node):
	# Outside the stair bay the bridge bears on two jambs and a full-width lintel.
	box(n,Vector3(-3.845,2.83,-11.53),Vector3(4.207,5.73,.321),SHELL,true)
	box(n,Vector3(2.503,1.343,-11.537),Vector3(1.514,2.686,.316),SHELL,true)
	box(n,Vector3(0,4.635,-11.53),Vector3(3.49,2.20,.359),"264353",true)
	for side in [-1.,1.]:
		box(n,Vector3(1.73*side,1.81,-11.531),Vector3(.186,3.62,.484),INK,true)
		box(n,Vector3(1.728*side,1.84,-11.279),Vector3(.03,3.399,.028),STRIP)
		for z in [-11.28,-11.78]:
			box(n,Vector3(1.668*side,1.86,z),Vector3(.029,3.26,.022),MINT,false,.71)
		for h in [.156,2.587]:
			box(n,Vector3(1.73*side,h,-11.531),Vector3(.24,.169,.519),STRIP)
			box(n,Vector3(1.73*side,h,-11.531),Vector3(.251,.121,.531),INK)
		for z in [-11.42,-11.653]:
			box(n,Vector3(1.629*side,1.83,z),Vector3(.027,3.41,.052),"8eabae")
		for j in (13 if side<0 else 5):
			var x:float=side*(1.971+j*.296)
			box(n,Vector3(x,1.386,-11.349),Vector3(.276,2.547,.04),"oak/4f4544")
			box(n,Vector3(x-.083,1.401,-11.315),Vector3(.017,2.496,.019),"9b7162")
	for i in 14:
		var x:float=-5.742+i*.291
		box(n,Vector3(x,4.147,-11.35),Vector3(.257,2.73,.064),"31535e")
	for k in [2.711,4.677,5.317]:
		box(n,Vector3(-3.843,k,-11.289),Vector3(4.073,.052,.117),STRIP)
	box(n,Vector3(0,3.58,-11.529),Vector3(3.78,.247,.54),INK)
	box(n,Vector3(0,3.59,-11.235),Vector3(3.76,.031,.061),STRIP)
	bezel(n,Vector3(0,4.15,-11.248),Vector3(2.262,.682,.135),.166,STRIP)
	bezel(n,Vector3(0,4.15,-11.172),Vector3(2.184,.605,.044),.137,"122f38")
	_tag(n,COPYBOOK.text("u42b5efb9d7"),Vector3(0,4.153,-11.138),.319,Color("ffe2a5"))
	for side in [-1.,1.]:
		for y in [4.032,4.15,4.269]:
			box(n,Vector3(.825*side,y,-11.14),Vector3(.27-absf(4.15-y),.017,.015),GLOW,false,.83)
		for j in 7:
			var h:float=.321+j*.477
			rod(n,Vector3(1.85*side,h,-11.245),.072,.105,STRIP).rotation.x=PI*.5
			ball(n,Vector3(1.85*side,h,-11.176),Vector3.ONE*.055,"fff3c7",2.38)
	for i in 11:
		ball(n,Vector3(-1.517+i*.303,3.46,-11.275),Vector3.ONE*.046,"fff2c4",1.49)
	light(n,Vector3(-.43,3.891,-10.409),"ffce91",1.5,3.77)
	light(n,Vector3(-4.31,3.71,-10.48),"99d8e1",1.46,4.54)
	# Ventilated return wall behind the projector, with recessed cable ducts.
	for i in 14:
		var x:float=-5.688+i*.284
		box(n,Vector3(x,2.791,-11.734),Vector3(.251,5.535,.059),INK)
		for y in [.178,2.322,4.336]:
			rod(n,Vector3(x,y,-11.774),.02,.023,STRIP).rotation.x=PI*.5
	for y in [.093,2.416,4.417]:
		box(n,Vector3(-3.837,y,-11.788),Vector3(4.043,.066,.068),STRIP)
	for i in 3:
		var x:float=-5.046+1.184*i
		box(n,Vector3(x,1.254,-11.784),Vector3(1.074,.832,.07),WOOD)
		bezel(n,Vector3(x,1.26,-11.833),Vector3(1.026,.752,.039),.056,BLACK)
		for j in 13:
			box(n,Vector3(x,.95+j*.051,-11.859),Vector3(.952,.019,.036),INK)
	var archive=_set_piece(n,"Orpheum",Vector3(-3.129,.0,-10.964))
	wall(archive,Vector3(0,1.138,0),Vector3(1.604,2.276,.748))
	pool(archive,Vector3(0,.006,0),Vector2(1.24,.73),.7)
	var rack=_set_piece(walk,"Marconi",Vector3(-5.143,0,-8.329),1.349)
	wall(rack,Vector3(0,.682,.024),Vector3(1.081,1.367,.856))
	pool(rack,Vector3(0,.005,0),Vector2(.829,.782))
	_replay(rack,Vector3(-.219,1.379,0))
	_slate(rack,Vector3(.262,1.363,.091),-.38,.847)


func _pane(n:Node,pos:Vector3,width:float,height:float,angle:=0.,wash:=.058):
	var pane=panel(n,pos,Vector2(width,height),preload("res://prologue/laminate.gdshader"),{"wash":wash})
	pane.rotation.y=angle
	return pane

func _rail(n:Node,from:Vector3,to:Vector3,count:int):
	var span:=from.distance_to(to)
	var d:=(to-from).normalized()
	var az:=atan2(-d.z,d.x)
	for i in count+1:
		var p:=from.lerp(to,float(i)/count)
		rod(n,p+Vector3.UP*.474,.026,.951,INK)
		for h in [.066,.841]:rod(n,p+Vector3.UP*h,.038,.064,STRIP)
		if i==count:continue
		p+=.5*d*span/count
		_pane(n,p+Vector3.UP*.445,span/count-.06,.718,az,.159)
		for y in [.117,.771]:
			var line=box(n,p+Vector3.UP*y,Vector3(span/count-.075,.012,.019),MINT,false,.55)
			line.rotation.y=az
	for h in [.082,.864,.955]:
		beam(n,from+Vector3.UP*h,to+Vector3.UP*h,.041 if h>.9 else .019,WOOD if h>.9 else STRIP)
	wall(n,(from+to)*.5+Vector3.UP*.48,Vector3(span,.972,.094)).rotation.y=az

func _stair(n:Node):
	var base:=Vector3(STAIR_X,0.,START_Z)
	var top:=Vector3(STAIR_X,LANDING,END_Z)
	var span:=base.distance_to(top)
	var slope:=atan2(LANDING,RUN)
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,slope)
	var ramp:=wall(n,.5*(base+top)-normal*.08,Vector3(1.816,.16,span))
	ramp.name="GalleryIncline"
	ramp.rotation.x=slope
	_set_piece(n,"Bandstand",base)
	for side in [-1.,1.]:
		wall(n,Vector3(STAIR_X+side*.819,1.918,-9.807),Vector3(.112,3.838,4.484))
	# Landing, return and a window-side listening position for the playable desk.
	box(n,Vector3(3.826,LANDING-.117,-14.251),Vector3(4.151,.234,4.402),"oak/734438",true)
	box(n,Vector3(2.581,LANDING-.117,-11.225),Vector3(1.661,.234,1.65),"oak/734438",true)
	for z in [-12.167,-13.723,-16.28]:
		box(n,Vector3(3.834,2.606,z),Vector3(4.163,.104,.195),INK)
		for x in [1.877,5.648]:
			if x<2. and z> -12.7:continue
			box(n,Vector3(x,1.31,z),Vector3(.189,2.638,.213),INK,true)
			for h in [.137,2.488]:box(n,Vector3(x,h,z),Vector3(.237,.186,.278),STRIP)
			for h in [.268,2.384]:box(n,Vector3(x,h,z),Vector3(.263,.04,.309),INK)
	for x in [1.858,3.246,4.88]:
		box(n,Vector3(x,2.567,-14.29),Vector3(.124,.171,4.239),SHELL)
	for z in [-12.054,-13.608]:
		box(n,Vector3(3.831,LANDING+.002,z),Vector3(4.087,.004,.093),STRIP)
	# One continuous fall guard around the three open sides.
	_rail(n,Vector3(1.811,LANDING,-10.484),Vector3(1.811,LANDING,FRONT_GLASS),4)
	_rail(n,Vector3(1.811,LANDING,-10.484),Vector3(3.404,LANDING,-10.484),2)
	_rail(n,Vector3(3.404,LANDING,-10.484),Vector3(3.404,LANDING,END_Z),2)
	_rail(n,Vector3(5.087,LANDING,END_Z),Vector3(5.744,LANDING,END_Z),1)
	box(n,Vector3(2.577,2.765,-10.389),Vector3(1.691,.227,.081),INK)
	box(n,Vector3(2.577,2.823,-10.343),Vector3(1.718,.025,.032),STRIP)
	box(n,Vector3(1.737,2.763,-13.404),Vector3(.042,.229,6.01),INK)
	box(n,Vector3(1.701,2.819,-13.404),Vector3(.034,.019,6.014),GLOW,false,.37)
	for x in [2.479,4.914]:
		light(n,Vector3(x,4.931,-11.926),"ffe8c2",1.643,3.51)
		var z:float=-13.03 if x==2.479 else -12.89
		box(n,Vector3(x,5.491,z),Vector3(1.671,.186,.367),INK)
		bezel(n,Vector3(x,5.389,z),Vector3(1.538,.251,.039),.063,GLOW,1.08).rotation.x=PI*.5

func _replay(n:Node,at:Vector3,az:=0.):
	var monitor=_set_piece(n,"Replay",at,az)
	var surface=panel(monitor,Vector3(-.032,.152,.184),Vector2(.379,.213),preload("res://prologue/oscilloscope.gdshader"),{"phase":float(replay.size())*.276})
	replay.append(surface)
	return monitor

func _gallery(n:Node):
	var front:=Vector3(0,LANDING,FRONT_GLASS)
	var room:=group(n,front,"ControlRoom")
	box(room,Vector3(3.82,1.363,-2.588),Vector3(4.123,2.735,.147),"oak/5e3c36",true)
	box(room,Vector3(3.82,2.685,-1.289),Vector3(4.142,.208,2.726),"264353",true)
	for x in [1.823,5.764]:
		for h in [.244,2.375]:
			box(room,Vector3(x,h,-1.313),Vector3(.142,.479,2.605),SHELL,true)
		for h in [.453,.524,2.109]:
			box(room,Vector3(x,h,-1.274),Vector3(.183,.031,2.65),STRIP)
		for z in [-.04,-1.302,-2.528]:
			box(room,Vector3(x,1.30,z),Vector3(.156,2.586,.139),INK)
		for z in [-.667,-1.928]:_pane(room,Vector3(x,1.295,z),1.208,1.646,PI*.5)
		wall(room,Vector3(x,1.292,-1.272),Vector3(.101,2.581,2.602))
	for i in 17:
		var x:float=1.949+i*.232
		box(room,Vector3(x,1.312,-2.49),Vector3(.211,2.373,.054),"oak/8e543c")
		box(room,Vector3(x+.053,1.317,-2.445),Vector3(.026,2.282,.041),PINE)
	for x in [1.824,4.416,5.655]:
		box(room,Vector3(x,1.318,.0),Vector3(.136,2.614,.174),INK)
		box(room,Vector3(x-.024,1.301,.091),Vector3(.019,2.588,.017),STRIP)
	box(room,Vector3(3.827,2.395,0.),Vector3(4.143,.425,.19),INK)
	box(room,Vector3(3.117,.246,0.),Vector3(2.498,.49,.142),SHELL)
	for y in [.093,.388,.48,2.186,2.517]:
		box(room,Vector3(3.118,y,.022),Vector3(2.481,.037,.158),STRIP)
	# One thick sill. There is no opaque back face between the player and Anon.
	bezel(room,Vector3(3.114,.525,.113),Vector3(2.518,.075,.307),.021,WOOD)
	_pane(room,Vector3(3.105,1.34,.015),2.513,1.671,0.,.053)
	for h in [.594,.629,2.016]:
		box(room,Vector3(3.117,h,.025),Vector3(2.484,.013,.007),"a3ebeec3")
	wall(room,Vector3(3.817,1.318,0.),Vector3(4.068,2.627,.101))
	# Door leaf, rebates, two-sided handle, hinges and latch are all modelled.
	cab_door=group(walk,front+Vector3(5.581,.0,.0),"JammedDoor")
	for x in [-1.018,-.061]:
		bezel(cab_door,Vector3(x,1.084,.0),Vector3(.127,2.159,.091),.021,"oak/864f3c")
	for y in [.06,2.104,.527]:
		box(cab_door,Vector3(-.537,y,0),Vector3(.865,.113,.088),WOOD)
		box(cab_door,Vector3(-.537,y,.049),Vector3(.867,.021,.025),STRIP)
	box(cab_door,Vector3(-.546,.296,.0),Vector3(.89,.358,.071),INK)
	_pane(cab_door,Vector3(-.54,1.302,0),.91,1.508,0.,.128)
	for y in [.22,1.947,1.15]:
		rod(cab_door,Vector3(.007,y,.047),.024,.169,STRIP)
	for s in [-1.,1.]:
		for y in [.866,1.336]:beam(cab_door,Vector3(-1.014,y,0),Vector3(-1.014,y,.117*s),.023,STRIP)
		beam(cab_door,Vector3(-1.014,.862,.117*s),Vector3(-1.014,1.341,.117*s),.026,STRIP)
		rod(cab_door,Vector3(-1.014,.721,.053*s),.035,.03,RED,.74).rotation.x=PI*.5
	# Stage-left playback rack and the desk inside, plus an operable panel outside.
	var desk=_set_piece(room,"Console",Vector3(3.772,.0,-2.01))
	for x in [-.317,.279]:_replay(desk,Vector3(x,.944,-.042))
	var playback=_set_piece(walk,"Marconi",Vector3(5.132,LANDING+.0,FRONT_GLASS-1.944),-.243)
	_slate(playback,Vector3(0,1.365,.076),.18,1.13)
	_set_piece(room,"Orpheum",Vector3(2.233,0,-1.542),PI*.5)
	for x in [2.984,4.955]:
		box(room,Vector3(x,2.518,-1.25),Vector3(1.745,.118,.304),PINE)
		var diffuser:=box(room,Vector3(x,2.449,-1.25),Vector3(1.629,.052,.231),GLOW,false,1.765)
		if not booth_diffuser:booth_diffuser=diffuser.material_override.duplicate()
		diffuser.material_override=booth_diffuser
	booth_practical=light(room,Vector3(3.923,2.177,-1.507),"688bb5",.226,4.31,true)
	booth_lamp=light(room,Vector3(2.067,1.999,-.219),"90c5ff",.059,3.184)
	cue_desk=_set_piece(walk,"Console",Vector3(2.274,LANDING,-11.439),PI*.5)
	wall(cue_desk,Vector3(0,.48,0),Vector3(1.46,.961,.671))
	_replay(cue_desk,Vector3(-.017,.923,-.084))
	# Faders the player can see move when calling a lighting preset.
	for j in 4:
		var slide=_set_piece(cue_desk,"CueFader",Vector3(-.448+j*.064,.925,.188))
		grips.append(slide)
	var under=group(n)
	for x in [2.48,4.87]:
		var stage_case=_set_piece(under,"Marconi",Vector3(x,.0,-15.665),-.474)
		wall(stage_case,Vector3(0,.685,.046),Vector3(1.097,1.363,.82))
		_replay(stage_case,Vector3(0,1.379,.07))
		pool(stage_case,Vector3(0,.008,0),Vector2(.979,.861))
	# Keep the cool rim behind the actor instead of bathing the face in cyan.
	light(n,Vector3(3.694,LANDING+1.806,-15.323),"8abfff",1.021,2.64)
	# Interactive actor and live hands must not be batched with scenery.
	anon=body(walk,"anon",front+Vector3(3.189,.003,-.511),-.53)
	anon.set_gel(Color("ffd9c9"),1.032)
	pool(walk,anon.position+Vector3.UP*.007,Vector2(.41,.257))


func _pocket(n:Node,pos:Vector3,aim:Vector3,gel:String):
	var stand=_set_piece(n,"Tulip",pos,atan2(aim.x-pos.x,aim.z-pos.z))
	pool(stand,Vector3(0,.009,.0),Vector2(.63,.54))
	wall(stand,Vector3(0,.528,0),Vector3(.653,1.051,.631))
	wall(stand,Vector3(0,1.871,0),Vector3(.344,1.711,.331))
	var yoke=group(walk,pos+Vector3.UP*2.37)
	_set_piece(yoke,"Fork")
	var head=_set_piece(yoke,"KeyLight")
	var target=aim-yoke.position
	yoke.rotation.y=atan2(target.x,target.z)
	head.rotation.x=atan2(-target.y,Vector2(target.x,target.z).length())
	var spot:=SpotLight3D.new()
	head.add_child(spot)
	spot.position.z=.513
	spot.rotation.y=PI
	spot.light_color=Color(gel)
	spot.light_energy=4.1
	spot.spot_range=8.1
	spot.spot_angle=26.4
	spot.spot_angle_attenuation=.816
	spot.light_size=.21
	cue_gels.append([yoke,head,spot,yoke.rotation.y,head.rotation.x])
	return stand

func _soundstage(n:Node):
	# The fly loft clears the observation booth and remains visible from the stairs.
	for i in 4:
		var z:float=-16.859-1.63*i
		box(n,Vector3(0,5.51,z),Vector3(11.879,.083,.132),INK)
		for x in [-1.,1.]:
			var a=Vector3(x*5.558,5.531,z)
			var b=Vector3(0.,5.072,z)
			beam(n,a,b,.041,"526477")
			for k in 8:
				var p=a.lerp(b,(k+.5)/8.)
				for j in [-1.,1.]:beam(n,p,Vector3(p.x+j*.311,5.488,z),.019,"4c5e71")
			beam(n,Vector3(x*3.564,5.174,z),Vector3(x*3.564,4.913,z),.039,STRIP)
			rod(n,Vector3(x*3.564,4.839,z),.184,.217,INK,0.,.701)
			rod(n,Vector3(x*3.564,4.734,z),.155,.033,GLOW,.836)
	for side in [-1.,1.]:
		for i in 2:
			if i==0:continue
			var valance=_set_piece(n,"Drape",Vector3(side*5.476,.029,-15.789-i*4.722),-side*PI*.5)

			wall(valance,Vector3(.0,2.755,.0),Vector3(4.733,5.604,.239))
		var skirt=_set_piece(n,"Drape",Vector3(side*3.294,.031,-20.73),-side*.048)
		wall(skirt,Vector3(0,2.739,0),Vector3(4.652,5.6,.188))
		for j in 2:
			var p:=Vector3(side*(3.841-.4*(j%2)),0.,-17.344-j*1.995)
			var truck=_set_piece(n,"Transit")
			truck.position=p
			truck.rotation.y=side*(1.21+j*.33)
			wall(truck,Vector3(0,.451,0),Vector3(1.29,.88,1.12))
			pool(n,p+Vector3.UP*.004,Vector2(.976,.956))
		_pocket(n,Vector3(side*2.466,0,-16.621),Vector3(-side*.58,.199,-18.973),"cce8ff" if side<0 else "ffb973")
		_pocket(n,Vector3(side*2.076,0,-19.536),Vector3(-side*.317,.314,-16.615),"f77b6b" if side<0 else "8deeff")
		light(n,Vector3(side*4.184,3.057,-18.624),"f26965",1.474,4.616)
		light(n,Vector3(side*2.645,3.716,-13.844),"e7b773",1.072,3.936)
		# Rear split hides the physical stage behind the television.
		box(n,Vector3(side*.96,2.571,-20.682),Vector3(.157,5.211,.092),STRIP)
		box(n,Vector3(side*.81,2.557,-20.698),Vector3(.043,5.192,.049),MINT,false,.671)
	box(n,Vector3(0,2.81,-20.906),Vector3(11.865,5.69,.178),"velvet/241932",true)
	for j in 13:
		box(n,Vector3(-.726+j*.12,2.858,-20.778),Vector3(.089,5.613,.072),PINE)
	# A literal rim of marquee lights around the hero prop, not a UI marker.
	for i in 27:
		var a:float=PI*i/26.
		var p:=Vector3(1.482*cos(a),1.484+1.48*sin(a),-20.126)
		var nx:=Vector3(1.482*cos(a+PI/26.),1.484+1.48*sin(a+PI/26.),-20.126)
		if i<26:beam(n,p,nx,.052,STRIP)
		ball(n,p+Vector3.BACK*.065,Vector3.ONE*.047,GLOW,1.059)
	for x in [-1.482,1.482]:
		rod(n,Vector3(x,.744,-20.126),.057,1.488,STRIP)
		for j in 8:ball(n,Vector3(x,.098+j*.171,-20.05),Vector3.ONE*.047,GLOW,1.059)
	box(n,Vector3(0,1.015,-19.735),Vector3(2.937,2.061,.231),"velvet/201932",true)
	light(n,Vector3(.4,2.923,-15.41),"65a6ff",1.44,5.71)
	light(n,Vector3(.0,3.287,-19.481),"ffad6c",1.48,3.114)
	for j in 20:
		var a:=Vector3(-2.1+.106*j,.025,-18.96+.187*j)
		var b:=a+Vector3(.106,0,.187)
		a.x+=sin(j*.71)*.125
		b.x+=sin((j+1)*.71)*.125
		beam(n,a,b,.022,BLACK)
		beam(n,a+Vector3.RIGHT*.042,b+Vector3.RIGHT*.042,.014,RED)
	pool(n,Vector3(0,.012,-18.663),Vector2(1.87,1.34),.89)

func _build_walk():
	_finishes()
	walk=group(self,Vector3.ZERO,"ServiceLane")
	var fabric:=group(walk,Vector3.ZERO,"Soundstage03")
	await preload("res://set/reel_stock.gd").next_frame(68.0/100.)
	_ground(fabric)
	_portal(fabric)
	await preload("res://set/reel_stock.gd").next_frame(72.0/100.)
	_stair(fabric)
	_gallery(fabric)
	await preload("res://set/reel_stock.gd").next_frame(76.0/100.)
	_soundstage(fabric)
	await preload("res://set/reel_stock.gd").next_frame(79.0/100.)
	_one_sheets(fabric)
	_projection()
	await preload("res://set/reel_stock.gd").next_frame(82.0/100.)
	batch(fabric)

func _one_sheets(n:Node):
	var art=preload("res://prologue/one_sheets.gd").new()
	for i in 3:
		_lobby_card(n,Vector3(-5.214+i*1.278,3.684,-11.24),0.,art.texture(i),.993)
		_lobby_card(n,Vector3(5.667,1.545+i*.859,-7.686-i*1.674),-PI*.5,art.texture([2,0,1][i]),.931)
		_lobby_card(n,Vector3(-5.669,4.278 if i==1 else 1.46,-12.484-i*1.567),PI*.5,art.texture([1,2,0][i]),1.)
	for i in 2:
		_lobby_card(n,Vector3(-5.661,3.68 if i==0 else 1.357,-7.107-i*2.859),PI*.5,art.texture([0,1][i]),1.114)
	_lobby_card(n,Vector3(3.985,1.547,-6.267),PI,art.texture(2),1.22)

func _lobby_card(n:Node,at:Vector3,az:float,art:Texture2D,size_m:float):
	var frame=group(n,at)
	frame.rotation.y=az
	var w:=size_m
	var h:=size_m*1.5
	var frame_3d=_set_piece(frame,"OneSheet")
	frame_3d.scale=Vector3.ONE*size_m
	var stat:=QuadMesh.new()
	stat.size=Vector2(w,h)
	var board:=MeshInstance3D.new()
	board.mesh=stat
	var letterpress:=ShaderMaterial.new()
	letterpress.shader=preload("res://prologue/lido/lithograph.gdshader")
	letterpress.set_shader_parameter("print_ink",art)
	letterpress.set_shader_parameter("paper",STAGE_COATS.layer("denim_fabric_05","rough"))
	board.material_override=letterpress
	frame.add_child(board)
	board.position.z=.053*size_m

func _lights(dt:float):
	for i in reels.size():
		reels[i].rotation.x+=dt*(2.651 if i else 1.861)*(2.871 if show_time>.0 else 1.)
	if show_time<0.:return
	show_time=minf(.81,show_time+dt)
	var go:=smoothstep(.0,.683,show_time)
	for i in grips.size():
		var j=grips[i]
		j.position.z=.182-.078*go*(1.-.56*sin(i*1.873+show_time*3.042))
	for screen in replay:screen.material_override.set_shader_parameter("gate",go)
	for i in cue_gels.size():
		var set_up=cue_gels[i]
		var turn:=(-1. if i<2 else 1.)*go*(.386+.361*sin(show_time*1.48+i*.241))
		set_up[0].rotation.y=set_up[3]+turn
		set_up[1].rotation.x=set_up[4]-.314*go
		set_up[2].light_energy=4.1+go*(3.584+1.21*cos(i+show_time*3.))
	


func _slap():
	for leaf in clappers:
		var t:=create_tween()
		t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		t.tween_property(leaf,"rotation:z",.0,.18)
		t.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		t.tween_property(leaf,"rotation:z",.193,.51)

func _slate(n:Node,at:Vector3,yaw:float,s:=1.):
	var ob=_set_piece(n,"Slate",at,yaw)
	ob.rotation.x=-.072
	ob.scale=Vector3.ONE*s
	var arm=_set_piece(ob,"Snap",Vector3(-.196,.312,.0))
	arm.rotation.z=.194
	clappers.append(arm)
	_tag(ob,COPYBOOK.text("u42b5efb9d7"),Vector3(0,.193,.016),.041,Color("f7d394"))
	_tag(ob,COPYBOOK.text("ue1337e15ca"),Vector3(0,.127,.016),.061,Color("fff1d1"))

func _projection():
	optical=preload("res://prologue/reel_burst.gd").new()
	walk.add_child(optical)
	optical.begin(g.controls.prefs.reduced)
	projector=_set_piece(walk,"Gate",Vector3(-4.246,.001,-12.738),.62)
	var film:=foundry.rental(projector,"filmstrip_projector_8mm",Vector3(0,.884,-.033),PI*.5,2.44) as Node3D
	for part in film.find_children("*","MeshInstance3D",true,false):
		if "_spool_takeup" in part.name or "_spool_feed" in part.name:
			reels.append(part)
		if part.name.ends_with("_cable"):part.hide()
	for side in [-1.,1.]:
		for z in [VAULT_Z,-9.955]:
			var pos=Vector3(5.72*side,3.81 if z>-12. else 3.044,z)
			if (side>0 and z<-12.) or (side<0 and z>-12.):continue
			foundry.rental(walk,"industrial_wall_lamp",pos,-side*PI*.5,1.42)
			light(walk,pos-Vector3.RIGHT*.36*side,"ffa343",1.42,2.7)
	pool(projector,Vector3(0,.006,.011),Vector2(.778,.553))
	wall(projector,Vector3(0,.89,.02),Vector3(1.12,1.78,.568))
	var cone:=CylinderMesh.new()
	cone.top_radius=.718
	cone.bottom_radius=.089
	cone.height=4.731
	cone.cap_top=false
	cone.cap_bottom=false
	cone.radial_segments=44
	var glass:=MeshInstance3D.new()
	projector.add_child(glass)
	glass.position=Vector3(2.672,1.113,.095)
	glass.rotation.z=-PI*.5
	glass.mesh=cone
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light_ray=ShaderMaterial.new()
	light_ray.shader=preload("res://prologue/arc_lamp.gdshader")
	glass.material_override=light_ray
	light(projector,Vector3(.46,1.164,.096),"ffd386",1.518,2.07)
	light(projector,Vector3(.1,2.341,.713),"f5bf85",1.245,3.71)
	var motes:=GPUParticles3D.new()
	projector.add_child(motes)
	motes.position=Vector3(2.513,1.113,.095)
	motes.amount=143
	motes.lifetime=4.64
	motes.preprocess=4.64
	motes.visibility_aabb=AABB(Vector3(-2.42,-.79,-.681),Vector3(4.812,1.69,1.57))
	var dust:=ParticleProcessMaterial.new()
	dust.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(2.032,.318,.191)
	dust.direction=Vector3(.511,.331,.168)
	dust.spread=37.1
	dust.initial_velocity_min=.023
	dust.initial_velocity_max=.086
	dust.gravity=Vector3(0,-.028,0)
	dust.scale_min=.218
	dust.scale_max=1.285
	motes.process_material=dust
	var fleck:=QuadMesh.new()
	fleck.size=Vector2(.022,.025)
	var mica:=StandardMaterial3D.new()
	mica.albedo_color=Color("ffe2b2")
	mica.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mica.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mica.albedo_texture=preload("res://vfx/motes.gd").stamp("spark_04")
	mica.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mica.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mica.cull_mode=BaseMaterial3D.CULL_DISABLED
	fleck.material=mica
	motes.draw_pass_1=fleck
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


