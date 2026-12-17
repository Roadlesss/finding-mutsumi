extends "res://prologue/night_joinery.gd"
const Campus=preload("res://prologue/campus/pigment.gd")

# Continuous covered walkway, from the radio booth to the last carriage.
const H:=1.8
const START:=36.27
const PLATFORM:=105.35
const SHELTERS:=[Vector2(45.071,1.),Vector2(54.099,-1.),Vector2(64.233,1.),Vector2(73.124,-1.),Vector2(81.59,-1.),Vector2(89.23,1.),Vector2(96.181,-1.)]
const COPPER="metal/ad8558"
const TILE="metal/294248"
const POLISHED="oak/9c7058"
const CHALK="e2cc9d"
const WATER="729ea6"
const TARP="2c3d52"
var school
var switch_pos:=Vector3(1.226,H+1.231,35.58)
var booth
var toggle
var runner
var fire
var lever
var whistle
var arc
var motor
var bulbs:=[]
var rails:=[]
var letters:=[]
var lining
var banner
var disk
var trail
var down
var head
var flight
var foyer
var beacon
var platform_light
var halo
var spring
var shutters:=[]
var shutters_film:=[]
var door_leaf
var rng:=RandomNumberGenerator.new()

func build_set():
	rng.seed=231056
	foyer=group(self)
	_radio()
	_escape()
	runner=group(self,Vector3(0,H,0))
	await preload("res://set/reel_stock.gd").next_frame(29.0/100.)
	_covered_walk()
	await preload("res://set/reel_stock.gd").next_frame(30.0/100.)
	for j in SHELTERS.size():
		var def:Vector2=SHELTERS[j]
		_blockage(j,def.x,-1. if j==5 else def.y)
	for i in 37:
		var scrap=group(runner,Vector3(0,0,0))
		var sheet=box(scrap,Vector3.ZERO,Vector3(.207,.003,.297),CHALK)
		for k in 5:box(sheet,Vector3(.0,.0026,-.076+.023*k),Vector3(.181,.0014,.002),"60576a")
		box(sheet,Vector3(-.068,.0028,-.122),Vector3(.032,.0016,.019),"c45c59")
		letters.append(scrap)
		scrap.hide()
	var footlamp=light(runner,Vector3(0,3.041,105.411),"f5ae6f",2.82,6.3)
	footlamp.add_to_group("task_light")
	platform_light=light(runner,Vector3(0,3.44,108.018),"ffc589",2.19,6.26)
	platform_light.add_to_group("task_light")
	await preload("res://set/reel_stock.gd").next_frame(31.0/100.)
	batch(lining)
	runner.hide()

func _radio():
	# Glazed exit, a cast bell, porcelain insulators and a spring-loaded lever.
	for side in [-1.,1.]:
		var jamb=group(foyer,Vector3(side*2.446,H,36.219))
		box(jamb,Vector3(0,2.54,0),Vector3(2.94,5.08,.158),TILE,true)
		box(jamb,Vector3(0,.512,-.096),Vector3(2.872,1.024,.082),POLISHED)
		for j in 11:box(jamb,Vector3(-1.311+.262*j,.497,-.151),Vector3(.027,.991,.031),"543e38")
		for y in [1.027,3.274]:
			box(jamb,Vector3(0,y,-.14),Vector3(2.872,.047,.14),COPPER)
		for k in [-1.,1.]:
			box(jamb,Vector3(k*.703,2.145,-.108),Vector3(1.314,2.128,.067),"273338")
			box(jamb,Vector3(k*.703,2.145,-.149),Vector3(1.231,2.056,.019),"37444a")
			for y in [1.569,2.266]:box(jamb,Vector3(k*.703,y,-.17),Vector3(1.268,.04,.037),"766453")
		var leaf=panel_leaf(self,.967,2.97,side)
		leaf.position=Vector3(side*.489,H+.013,36.217)
		shutters.append(leaf)
		casing(jamb,Vector3(-side*1.463,1.572,-.097),Vector3(.139,3.169,.08))
	box(foyer,Vector3(0,H+4.031,36.216),Vector3(1.98,2.062,.228),TILE,true)
	box(foyer,Vector3(0,H+3.1,36.053),Vector3(2.15,.22,.211),COPPER)
	beacon=bezel(foyer,Vector3(0,H+3.198,35.916),Vector3(.572,.14,.055),.038,"eb5747",.87)
	booth=group(self,Vector3(1.456,H,35.983))
	bezel(booth,Vector3(0,1.617,0),Vector3(.872,1.816,.329),.092,TILE)
	bezel(booth,Vector3(0,1.603,-.156),Vector3(.806,1.745,.12),.068,COPPER)
	bezel(booth,Vector3(0,1.531,-.223),Vector3(.736,1.539,.029),.043,"metal/283536")
	wall(booth,Vector3(0,1.25,-.058),Vector3(.87,2.5,.376))
	for side in [-1.,1.]:
		for y in [.786,1.666,2.361]:
			disk=rod(booth,Vector3(.318*side,y,-.241),.021,.026,COPPER)
			disk.rotation.x=PI*.5
			box(booth,Vector3(.318*side,y,-.257),Vector3(.025,.004,.007),"482521").rotation.z=.791*y
		for j in 4:rod(booth,Vector3(.232*side,1.516+j*.039,-.293),.063,.031,CHALK)
		beam(booth,Vector3(.232*side,1.644,-.294),Vector3(.232*side,1.843,-.294),.021,COPPER)
		beam(booth,Vector3(.232*side,1.81,-.294),Vector3(.08*side,1.971,-.294),.019,COPPER)
	lever=group(booth,Vector3(0,1.19,-.298))
	for side in [-1.,1.]:
		disk=rod(booth,Vector3(.199*side,1.19,-.28),.082,.098,COPPER)
		disk.rotation.z=PI*.5
		beam(lever,Vector3(.198*side,0,0),Vector3(.198*side,.313,-.17),.033,COPPER)
	toggle=bezel(lever,Vector3(0,.309,-.17),Vector3(.538,.111,.132),.049,"ac3927",.19)
	switch_pos=toggle.global_position
	g.hot(toggle,Vector3.ZERO,.48,school.broadcast,3.18)
	for j in 4:
		ring(booth,Vector3(0,2.076,-.29),.178+.018*j,.012,"ddb773",.111).rotation.x=PI*.5
	whistle=ball(booth,Vector3(0,2.076,-.277),Vector3(.188,.19,.112),COPPER)
	disk=rod(booth,Vector3(0,2.076,-.391),.025,.029,"ffe3a6",.29)
	disk.rotation.x=PI*.5
	spring=group(booth,Vector3(0,1.788,-.44))
	beam(spring,Vector3.ZERO,Vector3(.229,.147,0),.008,COPPER)
	ball(spring,Vector3(.229,.147,0),Vector3.ONE*.031,"8d8e7e")
	for k in 8:
		box(booth,Vector3(.0,.866+.026*k,-.257),Vector3(.422,.01,.012),"0b1518")
	arc=light(self,Vector3(1.17,H+1.935,34.892),"edb679",.0,3.47)
	arc.add_to_group("task_light")
	halo=light(self,Vector3(-1.449,H+1.869,34.364),"99e0c0",.0,4.117)
	halo.add_to_group("task_light")
	for j in 3:
		var speaker=group(foyer,Vector3(-2.706+j*.658,H+2.438,35.903))
		box(speaker,Vector3.ZERO,Vector3(.613,.811,.139),"oak/604b35")
		for m in 11:
			box(speaker,Vector3(0,-.277+m*.057,-.074),Vector3(.513,.036,.039),"263337")
		rod(speaker,Vector3(.167,-.369,-.077),.028,.036,COPPER).rotation.x=PI*.5

func _escape():
	# The side landing, safety rail, hinged door and the stairs beyond it are actual depth.
	fire=group(self,Vector3(-3.912,H,34.364))
	for side in [-1.,1.]:
		box(fire,Vector3(0,1.914,side*.941),Vector3(.231,3.828,.138),TILE,true)
		box(fire,Vector3(.122,1.45,side*.878),Vector3(.043,2.9,.058),COPPER)
		box(fire,Vector3(-1.391,.0,side*.911),Vector3(2.681,.075,.057),TILE)
		beam(fire,Vector3(-.041,1.025,side*.915),Vector3(-2.373,1.025,side*.915),.035,COPPER)
		for j in 6:beam(fire,Vector3(-.21-j*.37,.001,side*.915),Vector3(-.21-j*.37,1.027,side*.915),.025,TILE)
	box(fire,Vector3(.0,3.397,0),Vector3(.224,.917,1.819),TILE,true)
	box(fire,Vector3(-1.289,-.108,.0),Vector3(2.755,.21,1.947),TILE,true)
	door_leaf=group(fire,Vector3(.0,.0,-.875))
	var exit_door=panel_leaf(door_leaf,1.724,2.9,1.)
	exit_door.rotation.y=-PI*.5
	exit_door.position=Vector3(.0,.011,.872)
	var bar=bezel(door_leaf,Vector3(.114,1.073,.87),Vector3(.103,.101,1.216),.021,BRONZE)
	bar.material_override=Campus.pressed(bar.mesh,1,Color("ad8b65"))
	for j in 15:
		box(fire,Vector3(-2.849-j*.3,-.127-j*.192,0),Vector3(.301,.108,1.766),TILE)
		box(fire,Vector3(-2.744-j*.3,-.069-j*.192,0),Vector3(.047,.014,1.766),"a7be90",false,.22)
		for side in [-1,1]:box(fire,Vector3(-2.78-j*.3,.39-j*.192,side*.882),Vector3(.041,.971,.041),COPPER)
	for side in [-1.,1.]:beam(fire,Vector3(-2.299,1.024,side*.883),Vector3(-7.19,-1.806,side*.883),.033,COPPER)
	head=light(fire,Vector3(.18,2.009,0),"77d7aa",.0,4.639)
	head.add_to_group("task_light")

func _covered_walk():
	lining=group(runner)
	var length=PLATFORM-START
	var center=START+.5*length
	box(runner,Vector3(0,-.188,center),Vector3(8.16,.376,length),"afa490",true).material_override=Campus.varnish("tiles")
	box(runner,Vector3(0,5.684,center-.973),Vector3(8.27,.182,length-1.946),"302c36",true)
	for side in [-1.,1.]:
		box(runner,Vector3(4.046*side,.504,center),Vector3(.201,1.008,length),"metal/264342",true)
		box(runner,Vector3(4.046*side,4.81,center),Vector3(.201,1.632,length),POLISHED,true).material_override=Campus.varnish("ruin")
		wall(runner,Vector3(4.062*side,2.5,center),Vector3(.201,3.018,length))
		for h in [.087,.868,1.053,3.785,4.093]:
			box(lining,Vector3(3.918*side,h,center),Vector3(.132,.063,length),COPPER)
		for i in 37:
			var z:float=START+length*(i+.5)/37.
			bezel(lining,Vector3(3.918*side,.47,z),Vector3(.083,.632,1.79),.02,TARP)
			bezel(lining,Vector3(3.873*side,.47,z),Vector3(.039,.559,1.696),.02,"1d3940").material_override=Campus.varnish("peel")
			for j in 4:box(lining,Vector3(3.841*side,.481,z-.53+j*.349),Vector3(.032,.519,.039),"2e4f4d")
		for i in 15:
			var depth:float=length/15.
			var z:float=START+(i+.5)*depth
			var pane=panel(lining,Vector3(side*4.059,2.473,z),Vector2(depth-.032,2.943),preload("res://prologue/diopter.gdshader"),{"tilt":side})
			pane.rotation.y=-side*PI*.5
			for j in [-2.,-1.,0.,1.]:
				box(lining,Vector3(side*3.99,2.49,z+j*depth*.25),Vector3(.172 if j==-2. else .067,3.,.102 if j==-2. else .06),TILE)
			for y in [1.492,3.117]:box(lining,Vector3(3.941*side,y,z),Vector3(.057,.058,depth),TILE)
			var far=group(lining,Vector3(side*rng.randf_range(6.4,11.83),0,z))
			var roof=rng.randf_range(2.878,6.15)
			box(far,Vector3(0,-.499,0),Vector3(.292,2.*roof,depth),"1e2f3b")
			for j in range(6):
				for k in range(3):
					var lit=rng.randf()>.53
					var col=["547795","c58a5d","6c928a"][j%3] if lit else "2b3f47"
					box(far,Vector3(-.181*side,k*1.551+.766,j*.748-1.863),Vector3(.06,.921,.518),col,false,.34 if lit else .027)
		for k in 3:
			beam(lining,Vector3(side*(3.366+k*.127),4.756,START),Vector3(side*(3.366+k*.127),4.756,PLATFORM),.037,TILE)
		# Brass studs on the skirting lead towards the train.
		for k in 69:
			var z=START+.19+k
			bezel(lining,Vector3(side*3.521,.039,z),Vector3(.069,.035,.216),.01,"eeb973",.41)
	for j in 16:
		var z:float=START+j*length/15.
		box(lining,Vector3(0,5.124,z),Vector3(7.959,.443,.203),POLISHED)
		for side in [-1.,1.]:
			box(lining,Vector3(side*3.681,2.49,z),Vector3(.278,4.98,.273),TILE)
			if side==1. and z>76.1 and z<96.:continue
			beam(lining,Vector3(side*3.688,3.789,z),Vector3(side*2.127,4.983,z),.099,COPPER)
		if j>=14:continue
		for x in [-1.2,1.2]:
			beam(lining,Vector3(x,4.947,z),Vector3(x,4.14,z+.079),.013,COPPER)
		box(lining,Vector3(0,4.129,z),Vector3(2.838,.145,.327),TILE)
		var tube=bezel(runner,Vector3(0,4.036,z),Vector3(2.692,.088,.226),.035,"9ac9b7",.34)
		tube.material_override=tube.material_override.duplicate()
		tube.material_override.set_meta("practical",true)
		var lamp=light(runner,Vector3(.0,3.29,z),"94d9d1" if j%3!=0 else "dfac82",.0,5.72)
		lamp.add_to_group("task_light")
		bulbs.append([lamp,tube.material_override,z])


func _blockage(index:int,z:float,side:float):
	var size:float=4.317 if index<3 else (3.123 if index==5 else 3.719)
	var n=group(lining,Vector3((3.97-size*.5)*side,0,z))
	# Real overturned classroom desks. Feet, aprons and books follow their orientation.
	var width=size/3.
	wall(n,Vector3(0,.682,0),Vector3(size,1.364,1.082))
	for j in 3:
		var h=group(n,Vector3((j-1)*width,.418,.084))
		h.rotation.y=.024*(j-1)
		h.rotation.x=-1.569+.062*j
		school._furniture(h,Vector3(0,.173,-.351)).scale=Vector3(.914,1.,.91)
		box(n,Vector3((j-1)*width,.49,-.439),Vector3(width-.058,.942,.147),POLISHED)
		box(n,Vector3((j-1)*width,.471,-.523),Vector3(width-.205,.728,.058),"oak/755543")
		box(n,Vector3((j-1)*width,.961,-.436),Vector3(width-.027,.079,.242),COPPER)
		var chair=group(n,Vector3((j-1)*width,.84,-.014))
		chair.rotation.y=.13*(j-1)
		chair.rotation.z=side*.173
		bezel(chair,Vector3(0,.194,-.123),Vector3(.979,.376,.613),.052,TILE)
		bezel(chair,Vector3(0,.386,-.123),Vector3(1.012,.082,.644),.031,POLISHED)
		for d in [-1.,1.]:
			beam(chair,Vector3(d*.437,.412,.086),Vector3(d*.437,.91,.153),.029,COPPER)
			beam(chair,Vector3(d*.427,.406,-.347),Vector3(d*.427,.911,-.391),.028,TILE)
		bezel(chair,Vector3(0,.819,.151),Vector3(.927,.21,.058),.024,"oak/6a5541")
		if j==1:continue
		for k in 5:
			var book=group(chair,Vector3(.01*sin(k*3.46),.433+k*.063,-.107))
			book.rotation.y=cos(k*4.827)*.62
			box(book,Vector3.ZERO,Vector3(.317,.061,.227),["ac5e53","5b6058","335057"][k%3])
			box(book,Vector3(.0,.0,-.012),Vector3(.301,.045,.214),CHALK)
	for j in 4:
		var x:float=-side*(.5*size-.086+j*.276)
		var head0=group(n,Vector3(x,.035,-.751-.39*j))
		head0.rotation.y=-.532*side
		for dir in [-1.,1.]:
			box(head0,Vector3(.074*dir,0,.0),Vector3(.219,.013,.061),"f3bd7f",false,.816).rotation.y=.579*dir
	var flare=light(runner,Vector3(-side*.709,1.072,z-1.682),"97f2d6",.0,4.763)
	flare.add_to_group("task_light")
	rails.append([flare,z])

