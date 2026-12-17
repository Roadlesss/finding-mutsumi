extends "res://episodes/rail/bay.gd"
const PINE="174b4c"
const CARPET="286f68"
const TRIM="b57648"
var skyline=[]
var scaffold:Node3D
var loggia:=preload("loggia.gd").new()
var loops=[]
var valve:Node3D
var deck_light:OmniLight3D
var carriage:Node3D
var door:Node3D
var signage:Label3D
var cat:Node3D
var hideaway:StaticBody3D
var umi:Node3D
var extraphoto:Node3D
var landing:Node3D
var stage_door:Node3D
var prop_muzzle:Node3D
var city:Node3D
var route=preload("roof_watch.gd").new()
var hatch=preload("service_hatch.gd").new()
var pilot:Node3D
var window:Node3D
var sign_bar:Node3D
var rope:MeshInstance3D
var trapeze:Node3D
var train_shell:Node3D
var cabins:Array=[]
var roof_room:Node3D
var film_sky:Array=[]
var scenery_groups:Array=[]
var seasonal:Array=[]
var deck_slots:Array=[]
var afterglow:ShaderMaterial
var wind_stage:Node3D
var lights:Array=[]
var strap_cases:Array=[]
var instrument:Node3D
var instrument_hook:Node3D
var ambient_car:=0
var in_reels:=false
var placards:=[]
var extra_spots:=[]
const PITCH_CAR=12.0

func scenery():
	city=group(root)
	_sky()
	await preload("res://set/reel_stock.gd").next_frame(17.0/100.)
	carriage=group(root)
	painted=true
	train_shell=group(carriage)
	for j in 4:
		var n:=group(train_shell,V(0,0,-PITCH_CAR*j))
		await preload("res://set/reel_stock.gd").next_frame(19.0/100.+.041*j)
		var placed:=_train(false,j,n)
		preload("res://set/lighting.gd").zone(n,V(0,1.586,0),V(4.61,3.13,10.44),true,.716,V(.044,-.189,1.768))
		cabins.append([n,door,signage,deck_light,window,placed])
	await preload("res://set/reel_stock.gd").next_frame(36.0/100.)
	_aisle()
	await preload("res://set/reel_stock.gd").next_frame(38.0/100.)
	_landing()
	painted=false
	await preload("res://set/reel_stock.gd").next_frame(42.0/100.)
	_swing()
	chase.visible=false
	landing.visible=false
	painted=true
	_grade()

func _grade():
	var screen:=CanvasLayer.new()
	screen.layer=1
	add_child(screen)
	var print_stock:=ColorRect.new()
	print_stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(print_stock)
	print_stock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	afterglow=ShaderMaterial.new()
	afterglow.shader=preload("res://episodes/rail/nightglass.gdshader")
	print_stock.material=afterglow

# The same seven silhouettes recur with a period of exactly 25 m. Batch by
# silhouette and depth so the distant layers avoid hundreds of draw calls.
func _avenue(side:int):
	var plan:=RandomNumberGenerator.new()
	for lane in 3:
		var dist:float=[6.293,11.982,20.322][lane]
		var base:=group(city,V(dist*side,[-3.88,-3.625,-3.566][lane],0))
		skyline.append([base,[9.679,4.853,1.924][lane]])
		var count:int=[21,15,11][lane]
		var spacing:=25./count
		var frames:=[[],[],[],[],[],[],[],[]]
		for j in range(-count*2,count):
			plan.seed=330102+lane*781+posmod(j,count)*101+side*31
			var z:=j*spacing
			var height:=plan.randf_range(2.23,3.687)+lane*.932
			var w:=plan.randf_range(.841,1.372)+.276*lane
			var depth:=spacing*plan.randf_range(.719,.916)
			var summit:=plan.randi_range(0,6)
			if lane==2 and posmod(j,4)==1:height+=plan.randf_range(.887,1.47)
			if lane==0:height*=.874
			var place:=V(plan.randf_range(-.478,.529),.0,z)
			var axis:=Basis(Vector3.UP,plan.randf_range(-.148,.124)).scaled(V(w,height/3.09,depth))
			frames[summit].append(Transform3D(axis,place))
			if lane==0 and posmod(j,7)==4:
				frames[7].append(Transform3D(Basis.IDENTITY,V(-1.423*side,3.176,z)))
		for i in 8:
			if frames[i].is_empty():continue
			EXPRESS.dress(self,base,"District"+str(i) if i!=7 else "SignalLamp",frames[i],0)
	# Elevated tracks passing below the sill.
	for k in [-1,1]:
		b(scaffold,V((4.74+k*.297)*side,-.469,0),V(.095,.137,84),"181225")
		b(scaffold,V((4.74+k*.297)*side,-.351,0),V(.032,.018,84),WARM,.37)


static var stratus:Texture2D
func _canopy(sky:ShaderMaterial):
	if stratus==null:
		stratus=preload("res://set/reel_stock.gd").texture("res://episodes/rail/art/Vesper.png")
	sky.set_shader_parameter("stratus",stratus)
	sky.set_shader_parameter("ink",1.)

func _sky():
	scaffold=group(city)
	for side in [-1,1]:
		var arc:=group(city,V(30*side,0,0))
		arc.rotation.y=-PI*.5*side
		var cloth:=QuadMesh.new()
		cloth.size=Vector2(110.,55.)
		var scrim:=mesh(arc,cloth,Vector3.ZERO,Vector3.ONE,MILK)
		var sky:=ShaderMaterial.new()
		sky.shader=preload("res://episodes/rail/panorama.gdshader")
		sky.set_shader_parameter("parity",float(side))
		_canopy(sky)
		scrim.material_override=sky
		scrim.cast_shadow=0
		film_sky.append(sky)
		_avenue(side)
		for x in [2.8,3.65]:
			b(scaffold,V(x*side,-1.15,0),V(.21,.24,91),TRIM)
		for j in 22:
			var z:float=j*1.42-14.
			b(scaffold,V(3.07*side,-.56,z),V(1.51,.19,1.33),"45394a")
			b(scaffold,V(3.68*side,-.44,z),V(.12,.044,1.17),BRASS,.36)
			for k in [-1,1]:
				b(scaffold,V((2.62+k*.3)*side,-1.75,z),V(.13,2.6,.15),INK)
			bar(scaffold,V(2.91*side,-.72,z),V(2.91*side,-3.46,z+1.31),.12,BRASS)
	b(scaffold,V(0,-4.31,0),V(5.89,.32,110),INK)
	batch(scaffold)

func train_preview():
	carriage=group(self)
	_train(true)

func preview_tick(dt:float):
	clock+=dt
	for n in loops:n.rotation.x=sin(clock*3.4+n.position.z*.76)*.24

const GALLERY=preload("res://episodes/rail/gallery.gd")
func _train(preview:=false,zone:=0,interior:Node3D=null)->Node3D:
	if not interior:interior=carriage
	var car:=group(interior)
	var last_paint:=painted
	painted=true
	var roofs:=[]
	var benches:=[]
	var cases:=[]
	var ceiling:=[]
	for j in 5:
		var z:float=-4.19+2.095*j
		roofs.append(Transform3D(Basis.IDENTITY,V(0,0,z)))
		if j%2==0:lamp(car,V(0,2.773,z),WARM,4.73,1.071)
	for s in [-1,1]:
		var axis:=Basis(Vector3.UP,PI if s<0 else 0.)
		var bays:=[]
		var shades:=[]
		for j in 5:
			var z:float=-4.19+2.095*j
			if not (zone==2 and s<0 and j==2):bays.append(Transform3D(axis,V(0,0,z)))
			if j<4:
				shades.append(Transform3D(axis,V(0,0,z+1.0475)))
				lamp(car,V(1.792*s,1.922,z+1.0475),"ffad5f",1.876,1.293)
			if j in [1,3]:lamp(car,V(2.052*s,1.485,z),"72b8ff",2.794,.721)
			if (zone==0 and j==4) or (zone<2 and j==0 and s<0):
				benches.append(Transform3D(axis,V(1.647*s,0,z)))
			if zone==2 and s<0 and j==2:continue
			if (j*2+s+zone)%3!=0:
				cases.append(Transform3D(axis,V(1.808*s,2.812,z+.162*s)))
			if j%2==0:
				var strap:=group(car,V(1.241*s,3.267,z+.453*s))
				loops.append(strap)
				EXPRESS.dress(self,strap,"Suspension",[Transform3D.IDENTITY],zone)
		EXPRESS.dress(self,car,"Bay",bays,zone)
		EXPRESS.dress(self,car,"Lattice",bays,zone)
		EXPRESS.dress(self,car,"Applique",shades,zone)
		ceiling.append(Transform3D(Basis(Vector3.UP,PI if s>0 else .0),V(0,0,5.282*s)))
	EXPRESS.dress(self,car,"Floor",[Transform3D.IDENTITY],zone)
	EXPRESS.dress(self,car,"Vault",roofs,zone)
	EXPRESS.dress(self,car,"Pendant",[roofs[1],roofs[3]],zone)
	EXPRESS.dress(self,car,"Bulkhead",ceiling,zone)
	EXPRESS.dress(self,car,"Berth",benches,zone)
	EXPRESS.dress(self,car,"Crate",cases,zone)
	if not preview and zone==0:EXPRESS.dress(self,car,"Door",[Transform3D(Basis(Vector3.UP,PI),V(0,0,5.252))],zone)
	door=group(interior,V(0,0,-5.25))
	EXPRESS.dress(self,door,"Door",[Transform3D.IDENTITY],zone)
	signage=_inscription(car,V(0,2.917,-5.11),zone)
	window=group(interior,V(-2.23,1.692,0))
	spot("window",window,.87,3.21,"")
	deck_light=lamp(interior,V(.33,2.62,.26),WARM,4.5,.62)
	deck_light.shadow_enabled=true
	deck_light.shadow_bias=.021
	deck_light.shadow_normal_bias=.293
	deck_light.shadow_blur=1.271
	deck_light.light_size=.096
	_finish_car(car,zone)
	batch(car)
	painted=last_paint
	return car

func _inscription(parent:Node3D,at:Vector3,zone:int)->Label3D:
	var frame:=[Transform3D(Basis.IDENTITY,at)]
	EXPRESS.dress(self,parent,"Insignia",frame,zone)
	if zone<3:EXPRESS.dress(self,parent,"Number"+str(zone+1),frame,zone)
	else:
		var numeral:=tag(parent,at+V(-.151,.0,.043),"%02d"%(zone+1),.115,"ffcf6b")
		numeral.outline_size=1
	var title:=T.t(["3.train_first","3.train_second","3.train_third","3.tower_goal" if T.BOOK._bank.has("3.tower_goal") else "3.train_third"][zone]).get_slice("\uff1a",0)
	var caption:=tag(parent,at+V(.059,.0,.043),title,.128,"ffdc96")
	caption.outline_size=1
	return caption

func _finish_car(car:Node3D,zone:int):
	# Slightly reflective inner glazing, except the operable observation window.
	for k in [-1,1]:
		for i in 5:
			if i==2 and k<0:continue
			var z:float=-4.19+i*2.095
			b(car,V(k*2.347,1.643,z),V(.005,1.467,1.791),"aadcff0c")
		if zone!=1 or k<0:
			GALLERY.frame(self,car,Transform3D(Basis.IDENTITY,V(1.542*k,1.954,-5.128)),zone%3,k)
		if zone>=2:
			GALLERY.frame(self,car,Transform3D(Basis(Vector3.UP,PI),V(1.542*k,1.954,5.128)),1,-k)
		if zone==3 and k==-1:b(car,V(0,1.328,-6.521),V(1.994,2.684,.062),INK)
		if k==1:
			b(car,V(0,-.094,-6.),V(1.66,.204,1.49),"452420")
			b(car,V(0,2.705,-6.),V(1.66,.16,1.49),"402122")
			b(car,V(0,2.559,-6.),V(1.22,.032,.096),WARM,1.51)
		b(car,V(.752*k,1.31,-6.),V(.17,2.69,1.49),"402122")
		for j in 5:
			b(car,V(.691*k,1.277,-5.47-j*.192),V(.053,2.561,.082),"4a4650")
			if k==1:b(car,V(0,2.604,-5.47-j*.192),V(1.398,.057,.041),TRIM)
	if zone==2:
		loggia.build(self,car)
		return
	var rail:=group(car,V(-2.011,1.214,.013))
	rail.rotation.y=PI*.5
	for k in [-1,1]:
		drum(rail,V(k*.616,-.264,-.084),.052,.259,TRIM).rotation.x=PI*.5
		oval(rail,V(k*.616,-.263,.061),V(.079,.083,.078),BRASS)
	drum(rail,V(0,-.263,.062),.022,1.243,BRASS).rotation.z=PI*.5
	batch(rail)


func _aisle():
	umi=actor(carriage,"umiri",V(-.76,.028,2.04),.43)
	spot("chat",group(umi,V(0,1.037,.01)),.687,3.37,T.t("3.talk"))
	valve=group(carriage,V(1.35,1.398,-4.98))
	EXPRESS.dress(self,valve,"Valve",[Transform3D.IDENTITY],0)
	spot("valve",valve,.475,2.98,T.t("u4d23f0fec6"))
	var ladder:=group(carriage,V(-.048,0,-4.867))
	EXPRESS.dress(self,ladder,"Steprail",[Transform3D.IDENTITY],2)
	spot("roof",group(ladder,V(0,1.66,0)),.83,3.27,T.t("key.3.roof"))
	ladder.name="Ladder"
	spot("door",group(carriage,V(0,1.32,-5.084)),1.08,3.25,T.t("3.next"))
	var rooftop:=group(train_shell,V(0,3.46,-PITCH_CAR*3.))
	roof_room=rooftop
	var deck_panels:=[]
	for k in range(-10,11):deck_panels.append(Transform3D(Basis.IDENTITY,V(0,0,.5*k)))
	EXPRESS.dress(self,rooftop,"RoofPanel",deck_panels,2)
	# The terminal vent and luggage make a blind corner. The same solid
	# occluder is used by the riff, the shutter and the local discovery ray.
	cat=actor(rooftop,"raana",V(-.744,.061,4.574),1.801)
	hideaway=StaticBody3D.new()
	rooftop.add_child(hideaway)
	hideaway.position=V(-1.081,.907,3.513)
	var obstacle:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=V(1.64,1.817,.712)
	obstacle.shape=shape
	hideaway.add_child(obstacle)
	for column in 2:
		for row in 3:
			var parcel:=V(-1.493+.819*column,.337+.612*row,3.505+.015*(row%2))
			var dims:=V(.817,.608,.74-.034*row)
			EXPRESS.dress(self,rooftop,"Luggage",[Transform3D(Basis.IDENTITY.scaled(dims/V(.822,.614,1.23)),parcel)],(column+row)%4)
	cat.visible=false
	_roof_venue(rooftop)
	preload("res://set/lighting.gd").zone(rooftop,V(0,1.461,0),V(5.624,3.411,11.867),false,.531,V(.441,.108,-.931))
	var organ:=group(rooftop,V(.387,0,4.126))
	for i in 7:
		var h:float=.31+.094*i
		drum(organ,V(.19+.14*i,h*.5,-.81),.059,h,BRASS)
		drum(organ,V(.19+.14*i,h+.011,-.81),.036,.016,INK)
		for y in [h-.013,h-.081,.123]:ring(organ,V(.19+.14*i,y,-.81),.061,.006,WARM,.41)
		beat_notes.append(oval(organ,V(.19+.14*i,h+.077,-.81),V(.041,.044,.045),SUN,1.93))
	valve.visible=false
	ladder.visible=false

func _landing():
	landing=group(root,V(0,0,50))
	var floor_frame:=Transform3D(Basis.IDENTITY.scaled(V(1.83,1.,1.)),Vector3.ZERO)
	EXPRESS.dress(self,landing,"Floor",[floor_frame],1)
	var facing:=Basis.IDENTITY.scaled(V(1.27,1.131,1.))
	var bulkheads:=[Transform3D(facing,V(0,0,-5.17)),Transform3D(Basis(Vector3.UP,PI)*facing,V(0,0,5.209))]
	EXPRESS.dress(self,landing,"Bulkhead",bulkheads,1)
	EXPRESS.dress(self,landing,"EndGlass",[Transform3D.IDENTITY],0)
	EXPRESS.dress(self,landing,"Door",[Transform3D(Basis(Vector3.UP,PI)*facing,V(0,0,5.143))],1)
	stage_door=group(landing)
	EXPRESS.dress(self,stage_door,"Door",[Transform3D(facing,V(0,0,-5.103))],1)
	_inscription(landing,V(0,3.299,-4.98),3)
	spot("exit",group(landing,V(0,1.57,-4.92)),1.08,3.44,T.t("u8f367cd8e5"))
	var field_light:=lamp(landing,V(.19,2.77,-1.48),WARM,7,1.38)
	field_light.light_size=.224
	field_light.shadow_enabled=true
	field_light.shadow_blur=1.604
	lamp(landing,V(0,2.865,-4),"ffbf67",4.53,1.28)
	lamp(landing,V(-2.828,2.387,-1.982),"fa836b",5.91,1.138)
	lamp(landing,V(2.971,2.267,-.634),"5cbfbc",4.97,.956)
	extraphoto=group(landing,V(-.694,1.19,-.76))
	spot("photo",extraphoto,1.372,6.66,T.t("u95662c842c"))
	var roof_sets:=[]
	var bays:=[]
	var sconces:=[]
	var stacks:=[[],[],[]]
	var slips:=[]
	var fittings:=[]
	var pendants:=[]
	var locality:=RandomNumberGenerator.new()
	locality.seed=31942
	for i in 5:
		var z:=i*2.095-4.19
		if i!=3:roof_sets.append(Transform3D(Basis.IDENTITY.scaled(V(1.826,1.136,1.)),V(0,0,z)))
		if i%2==0:pendants.append(Transform3D(Basis.IDENTITY,V(0,.427,z)))
		for s in [-1.,1.]:
			var axes:=Basis(Vector3.UP,PI if s<0 else 0.).scaled(V(1.,1.132,1.))
			bays.append(Transform3D(axes,V(1.949*s,0,z)))
			if i<4:sconces.append(Transform3D(axes,V(1.949*s,0,z+1.0475)))
			var n:int=1+posmod(i+int(s)*2,2)
			for j in n:
				var turn:=locality.randf_range(-.232,.231)
				var at:=V((3.013+.093*sin(i*3.12+j))*s,.253+.474*j,z+.037*j)
				var pose:=Basis(Vector3.UP,turn).scaled(V(1.157,1.0,1.243))
				stacks[posmod(j+i+int(s),3)].append(Transform3D(pose,at))
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			var m:=Basis(Vector3.UP,PI*.5*s).scaled(V(.964,1.127,.667))
			fittings.append(Transform3D(m,V(3.713*s,.0,5.08*j)))
		GALLERY.frame(self,landing,Transform3D(Basis.IDENTITY,V(1.949*s,2.185,-4.999)),0,int(s))
		GALLERY.frame(self,landing,Transform3D(Basis(Vector3.UP,PI),V(1.949*s,2.185,5.037)),1,int(s))
	for i in 17:
		var at:=V(locality.randf_range(-2.021,2.058),.036,locality.randf_range(-3.76,2.18))
		if absf(at.x)<.819:at.y=.039
		else:at.y=.011
		slips.append(Transform3D(Basis(Vector3.UP,i*.781),at))
	for i in 3:EXPRESS.dress(self,landing,"Bolster",stacks[i],i)
	EXPRESS.dress(self,landing,"Vault",roof_sets,1)
	EXPRESS.dress(self,landing,"Bay",bays,1)
	EXPRESS.dress(self,landing,"Lattice",bays,1)
	EXPRESS.dress(self,landing,"Applique",sconces,1)
	EXPRESS.dress(self,landing,"Pendant",pendants,1)
	EXPRESS.dress(self,landing,"Slip",slips,0)
	EXPRESS.dress(self,landing,"Cabin",fittings,1)
	hatch.build(self)

func _swing():
	chase=group(root,V(0,0,-60))
	backdrop()
	roofwalk(-7,2.2,1.34,0)
	roofwalk(4.14,17,0,1)
	roofwalk(26,36.488,2.26,2)
	roofwalk(46.899,55.,2.26,2)
	route.cabin(self)
	sign_bar=group(chase,V(10.24,1.18,-.23))
	# A low lightbox with a visible edge, rather than a hanging billboard.
	panel(sign_bar,V(0,.332,0),V(2.636,.665,.298),.098,PINE)
	panel(sign_bar,V(0,.332,.136),V(2.568,.571,.086),.086,TRIM)
	panel(sign_bar,V(0,.332,.189),V(2.465,.469,.042),.07,"532429")
	for z in [-.112,.217]:
		bar(sign_bar,V(-1.264,.038,z),V(1.264,.038,z),.056,"ffe7cc",.775)
	for j in 10:
		drum(sign_bar,V(-1.065+.236*j,.354,.223),.073,.053,"ca6447" if j%2 else "f4bf8c",.83,1.,28).rotation.x=PI*.5
	lamp(sign_bar,V(0,.01,0),"ff815f",3.14,1.036)
	hookpoint(V(20.67,5.06,.12),0)
	hookpoint(V(17.33,6.32,.12),3)
	hookpoint(V(24.33,7.11,.12),3)
	route.rigging(self)
	rope=drum(chase,V(20,3,0),.014,1.,MILK,.56,1.,24)
	rope.visible=false
	trapeze=group(chase)
	trapeze.hide()
	drum(trapeze,Vector3.ZERO,.0186,.195,"24162a",.0,1.,36).rotation.z=PI*.5
	for d in [-1.,1.]:
		for k in 4:
			var x:float=d*(.018+k*.017)
			ring(trapeze,V(x,0,0),.0196,.0017,BRASS).rotation.z=PI*.5
		for k in 2:
			var x:float=d*(.083+k*.012)
			drum(trapeze,V(x,0,0),.026,.011,BRASS,.0,1.,32).rotation.z=PI*.5
		var z:=V(.092*d,.0,.0)
		var top:=V(.0,.143,.0)
		var stays:=drum(trapeze,(z+top)*.5,.0095,z.distance_to(top),BRASS,.0,1.,24)
		stays.basis=Basis(Quaternion(Vector3.UP,z.direction_to(top)))
		oval(trapeze,z,V(.048,.047,.042),BRASS)
	ring(trapeze,V(.0,.147,.0),.03,.009,BRASS).rotation.x=PI*.5
	drum(trapeze,V(.0,.181,.0),.021,.041,TRIM,.0,.71,28)
	tower=group(chase,V(25.92,1.03,.2))
	# A bolted wall and a glazed safety rail. Old opal chevrons are absent.
	panel(tower,V(.0,.083,-.188),V(.153,2.286,2.536),.046,PINE)
	for z in [-.899,.899]:
		drum(chase,V(32.11,2.676,z),.074,.831,BRASS)
		drum(chase,V(32.11,2.376,z),.096,.219,INK)
	var rail:=drum(chase,V(32.11,3.037,0),.066,2.026,MILK,.325,1.,32)
	rail.rotation.x=PI*.5
	for j in 7:
		var band:=drum(chase,V(32.11,3.037,-.918+.306*j),.069,.159,"882b24",.0,1.,32)
		band.rotation.x=PI*.5
	pilot=actor(landing,"taki",V(-1.122,.037,-.607),.479)
	batch(chase)

func sky_tick(dt:float,gate:bool):
	for layer in skyline:
		var rail:Node3D=layer[0]
		rail.position.z=fposmod(rail.position.z+dt*layer[1],25.0)
	for n in loops:n.rotation.x=sin(clock*2.74+n.position.z*.76)*.136
	for sky in film_sky:sky.set_shader_parameter("seconds",clock)
	afterglow.set_shader_parameter("rolling",clock)
	scaffold.visible=gate
	if is_instance_valid(cycle_sky):cycle_sky.set_shader_parameter("seconds",clock)
	for j in beat_notes.size():
		var peal:=fposmod(clock*5.601-j,7.0)
		beat_notes[j].visible=peal<1.213
		beat_notes[j].position.y=.411+.094*j+peal*.306


var cycle_sky:ShaderMaterial
var beat_notes=[]
func _roof_venue(p:Node3D):
	var stage:=group(city)
	wind_stage=stage
	cycle_sky=ShaderMaterial.new()
	cycle_sky.shader=preload("res://episodes/rail/panorama.gdshader")
	_canopy(cycle_sky)
	cycle_sky.set_shader_parameter("scene",2)
	cycle_sky.set_shader_parameter("flying",true)
	for side in [-1,1]:
		var frame:=QuadMesh.new()
		frame.size=Vector2(142,75)
		var v:=mesh(stage,frame,V(0,7,side*54),Vector3.ONE,MILK)
		v.material_override=cycle_sky
		v.cast_shadow=0
		for j in 7:
			var z:=j*2.92-8.74
			var a:=V(side*3.113,1.2,z)
			var u:=V(side*3.113,8.692,z)
			b(stage,a,V(.241,15,.113),NIGHT)
			bar(stage,u,u+V(0,-2.14,2.91),.071,TRIM)
			bar(stage,u,u+V(0,-2.14,-2.91),.071,TRIM)
			b(stage,u,V(6.47,.113,.11),INK)
			b(stage,u+V(0,.482,0),V(6.47,.113,.11),INK)
			for i in 7:
				bar(stage,u+V(-2.862+i*.81,.448*(i%2),0),u+V(-2.862+(i+1)*.81,.448*(1-i%2),0),.071,TRIM)
			b(stage,u+V(0,-2.341,0),V(.192,.182,3.178),INK)
			b(stage,u+V(0,-2.331,.019),V(.269,.071,2.19),WARM,1.84)
			if j%2:
				var light:=group(stage,u+V(-side*.792,-.484,.073))
				light.rotation.z=-.527*side
				drum(light,Vector3.ZERO,.253,.82,INK,0,1.51)
				drum(light,V(0,-.423,0),.249,.042,SUN,1.62)
		for z in [-4.62,4.612]:
			EXPRESS.dress(self,p,"Vent",[Transform3D(Basis(Vector3.UP,PI if z>0 else 0.),V(1.454*side,0,z))],2)
	var frames:=[]
	for j in 9:frames.append(Transform3D(Basis.IDENTITY,V(0,0,j*1.1-4.4)))
	EXPRESS.dress(self,p,"Parapet",frames,2)
	p=group(p,V(.387,0,4.126))
	panel(p,V(.028,.072,-1.206),V(2.886,1.829,.044),.124,"923948").rotation.x=PI*.5
	for k in [-1,1]:
		b(p,V(.028,.096,-1.206+.854*k),V(2.711,.004,.034),WARM)
		b(p,V(.026+1.363*k,.096,-1.206),V(.032,.004,1.713),WARM)
	b(p,V(.635,.131,-.804),V(1.171,.093,.246),PLUM)
	for i in 8:
		var x:=i*.136+.114
		b(p,V(x,.091,-.481),V(.063,.012,.103),WARM)
	bar(p,V(-.381,.126,-.634),V(.135,.126,-.443),.024,TRIM)
	oval(p,V(.138,.126,-.434),V(.061,.067,.066),SUN,.56)
	lamp(p,V(-.584,1.954,-.52),"ffb77b",3.42,1.761)
	batch(stage)
	batch(p)


