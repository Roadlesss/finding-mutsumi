extends "res://episodes/wheat/lagoon.gd"
const CORAL:="ed5570"
const GHOST:="dafef7"
const ALGA:="28cba4"
const INLET:="25485a"
const DEPTH:="072846"
const GROUT:="815786"
const BONE:="a1c8c6"
const BEACON:="f5af54"
const SONIC:="64f9e4"
const FILM:="ffecca"
var spool:Node3D
var decklight:Node3D
var vapour:Array=[]
var lamps:Array=[]
var silvers:Array=[]
var baitfish:Array=[]
var seals:Array=[]
var veil:MeshInstance3D
var wheelhouse:Node3D
var haze0:ShaderMaterial
var rays:Array=[]
var glimmers:Array=[]
func _frond(p:Vector3,h:float,bend:Vector3,tint:String):
	var st:=static_box
	var x:=2.616*p.x
	var t:=_v(.268*cos(x),.0,.268*sin(x))
	var elbow:=p+Vector3.UP*(h*.526)+bend
	var tip:=p+Vector3.UP*h+bend*.895-t
	st.sheet(p-t,p+t,elbow+t*.577,elbow-t*.577,tint)
	st.triangular(elbow-t*.577,elbow+t*.577,tip,tint)
func _polyps(center:Vector3,size:float,seed:int):
	var st:=static_box
	var c:String=[CORAL,"dd7469","f5af4b","be6fc8"][seed%4]
	for j in 5:
		var a:=j*1.771+seed
		var stem:=_v(cos(a),.0,sin(a))
		var base:=center+stem*.169*size
		var elbow:=center+(stem*.481+Vector3.UP*(.461+.116*cos(j*1.334)))*size
		var tip:=center+(stem*(.464+sin(a)*.361)+Vector3.UP*(.786+j*.114))*size
		st.beam(base,elbow,.169*size,c)
		st.beam(elbow,tip,.14*size,c)
		st.beam(elbow,elbow+_v(-sin(a)*.281,.361,cos(a)*.364)*size,.109*size,c)
		st.post(tip,.18*size,.136*size,.033*size,FILM,5)
func _gardens():
	var st:=static_box
	st.slab(_v(.0,-17.692,-3.),_v(121.,1.,116.),"30768e")
	for s in [-1.,1.]:
		st.slab(_v(49.*s,-9.,-1.),_v(7.142,19.,101.721),INLET)
		for z in [-16.25,15.25]:
			var length:=23.5 if z<.0 else 21.5
			var x:float=s*LOCK_X
			st.slab(_v(x,-8.279,z),_v(9.917,16.677,length),INLET)
			for j in 7:
				var part:float=(j-3.)*length*.136
				st.slab(_v(x,-7.74,z+part),_v(10.3,16.,.327),BONE)
				for k in 3:
					st.slab(_v(x,-14.31+k*4.781,z+part),_v(10.412,.547,.392),GROUT)
			for h in [4.,7.,11.]:
				st.slab(_v(x,-h,z),_v(10.162,.141,length),TEAL)
		for z in [-43.,-30.,-16.,-4.,15.,31.]:
			var x:float=s*(41.828+cos(z*2.264)*.732)
			st.post(_v(x,-12.686,z),10.937+3.*sin(z*4.11),3.883,1.229,INLET,6)
		st.post(_v(-36.748,-8.13,-21.992),16.24,3.277,2.843,DEPTH)
	for z in [-55.321,47.128]:
		st.slab(_v(.0,-9.,z),_v(111.,19.84,6.806),INLET)
	for j in 149:
		var x:=40.426*sin(j*.783+cos(j*.412))
		var z:=-4.+42.467*cos(j*1.533+sin(j*.192)*.478)
		var y:=-16.869+.391*sin(j*5.77)
		var scale0:=1.137+.35*cos(j*2.54)
		var plant:=_v(x,y,z)
		if absf(x)<11. and z< -26.:continue
		st.post(plant,.556,scale0*1.421,scale0,["426684",SHALE,"2f7570","384973"][j%4],5)
		if j%2==0:
			_polyps(plant,scale0*(1.+.762*sin(j*.812)),j)
		else:
			for i in 10:
				var h:float=.661+(i%4)*.59+sin(j*3.414+i*1.33)*.381
				var p:=plant+_v(sin(i*1.71),.0,cos(i*1.71))
				_frond(p,h,_v(.28*h,.0,.206*sin(i)),[ALGA,"3a967d",TEAL,LIGHT][i%4])
	# A rising and falling chain of enamel beads connects the dock to the air
	# bell, the low span, and finally the open seam in the saloon deck.
	for j in 27:
		var x:=sin(j*.383)*1.781
		var z:=11.231-float(j)*1.722
		var y:=lerpf(-4.181,-11.623,smoothstep(2.,23.,float(j)))
		if z< -29.1:x-=4.616*smoothstep(21.,26.,float(j))
		var p:=_v(x,y,z)
		st.post(p,.148,.232,.096,FILM,6)
		st.post(p-Vector3.UP*.123,.126,.088,.241,FOIL,6)
	for i in 2:
		var s:float=i*2.-1.
		var shutter:=g.group(cellar,_v(s*LOCK_X,.0,.0)) as Node3D
		for j in 9:
			g.b(shutter,_v(.0,-8.5,j-4.),_v(.334,17.878,.94),WINE if j%2 else WOOD,.187)
			for h in 4:g.b(shutter,_v(.0,-1.765-h*4.086,j-4.),_v(.373,.167,1.02),CREAM,.284)
		g.batch(shutter)
		seals.append(shutter)
		_obstruction(10.607*s,-22.,2.715,2.715)
		st.post(_v(10.607*s,-9.43,-22.),18.871,1.551,1.257,INLET)
		st.slab(_v(1.24*s,-10.867,-22.),_v(.216,.126,1.892),FOIL)
		for h in 10:
			var p:=_v(10.661*s,-.983-h*1.744,-22.)
			st.post(p,.332,1.498,1.496,BONE)
	var gate:=g.group(cellar,_v(.0,.0,-22.)) as Node3D
	for j in 21:g.b(gate,_v(j-10.,-2.,.0),_v(.931,4.162,1.343),TEAL if j%2 else DEPTH,.152)
	g.b(gate,_v(.0,-4.107,.0),_v(21.,.187,1.511),SONIC,.721)
	g.batch(gate)
	seals.append(gate)
	_trim(cellar)

func _bulkhead(x:float,z:float,sx:float,sy:float,sz:float,y:float,tone:String,obstacle:=true):
	static_box.slab(_v(x,y,z),_v(sx,sy,sz),tone)
	if obstacle:_obstruction(x,z,sx,sz,y-sy*.5,y+sy*.5)
func _liner():
	# Enter from either the starboard tear or the flooded foyer. Sail over the
	# deck, but not through it. The reel sits under the clock near midships.
	var st:=static_box
	_bulkhead(.0,-37.3,18.6,.423,8.86,-14.25,WOOD)
	_bulkhead(.0,-41.579,18.7,6.181,.471,-11.021,DEPTH)
	_bulkhead(-9.231,-37.3,.511,6.128,8.86,-11.021,DEPTH)
	_bulkhead(4.013,-33.02,10.722,6.09,.486,-11.047,DEPTH)
	_bulkhead(-8.226,-33.02,2.41,6.09,.486,-11.047,DEPTH)
	_bulkhead(-4.211,-33.02,6.037,.793,.537,-8.117,BONE)
	for z in [-33.763,-40.832]:_bulkhead(9.262,z,.397,6.312,1.934,-11.024,TEAL)
	_bulkhead(.0,-37.326,18.664,.69,8.989,-7.782,"674158")
	# The thinner middle roof uses a cutaway while directly overhead.
	for side in [-1.,1.]:
		var z:float=-37.3+side*4.257
		st.slab(_v(.0,-7.394,z),_v(18.83,.084,.124),OCHRE)
		for j in 13:
			var x:float=(j-6.)*1.473
			st.slab(_v(x,-6.97,z),_v(.093,.807,.097),FOIL)
			if side>0. and x> -1.:
				var turn:=Basis(Vector3.RIGHT,PI*.5)
				st.post(_v(x,-9.88,z+.298),.096,.553,.553,BONE,10,turn)
				st.post(_v(x,-9.88,z+.354),.081,.435,.442,TEAL,10,turn)
		st.slab(_v(.0,-6.531,z),_v(18.931,.119,.104),BONE)
	for j in 7:
		var x:=1.986+j*.984
		st.slab(_v(x,-11.211,-32.749),_v(.231,5.927,.16),SHALE)
	for side in [-1.,1.]:
		var x:float=1.686+side*2.1
		st.slab(_v(x,-12.727,-40.096),_v(.242,4.734,.234),APRICOT)
		st.slab(_v(x,-8.662,-39.291),_v(.253,.231,2.645),WOOD)
	for x in [-7.291,-1.081]:
		st.slab(_v(x,-10.872,-32.669),_v(.384,5.866,.398),BEACON)
		st.post(_v(x,-8.726,-32.413),.611,.275,.187,FILM,7)
	for i in range(9):
		st.slab(_v(-4.128,-13.789,-34.146-i*.72),_v(4.996,.051,.691),OCHRE if i%2 else WOOD)
	for i in range(4):
		_polyps(_v(1.213+i*2.184,-7.228,-34.071),.591+.267*i,i)
		_polyps(_v(-7.+i,-14.021,-40.),.776,i)
	for z in [-34.69,-39.724]:
		st.slab(_v(9.517,-10.783,z),_v(.257,5.771,.27),FOIL)
		st.slab(_v(9.554,-9.113,z),_v(.423,1.381,.487),FILM)
	# Tilted wheelhouse and snapped mast.
	_bulkhead(2.798,-38.971,5.726,2.641,3.197,-6.107,TEAL)
	st.slab(_v(2.798,-4.662,-38.971),_v(6.091,.219,3.601),BONE)
	for i in 5:st.slab(_v(.453+1.163*i,-5.792,-37.349),_v(.96,1.223,.145),INLET if i%3 else ALGA)
	st.post(_v(2.789,-3.51,-39.461),2.066,.891,.853,WINE,10,Basis(Vector3.RIGHT,-.143))
	st.post(_v(2.789,-2.527,-39.562),.333,1.027,1.037,DEPTH,10)
	st.beam(_v(-6.,-7.299,-39.111),_v(-3.718,-2.274,-39.716),.313,WOOD)
	st.beam(_v(-7.102,-4.889,-39.627),_v(-1.544,-5.728,-39.627),.16,BEACON)
	for i in 6:
		var x:float=-6.791+i*.876
		var y:float=-4.883-i*.132
		st.triangular(_v(x,y,-39.6),_v(x+.72,y-.07,-39.6),_v(x+.362,y-.881,-39.6),RUST if i%2==1 else CREAM)
	_trim(cellar)
	spool=g.group(cellar,REEL)
	for q in [-1.,1.]:
		g.drum(spool,_v(.0,.0,q*.157),.734,.123,FOIL,.632,1.,20).rotation.x=PI*.5
		for j in 5:
			var a:=j*TAU/5.
			g.drum(spool,_v(cos(a)*.433,sin(a)*.433,q*.218),.131,.063,OIL,.079,1.,8).rotation.x=PI*.5
	g.drum(spool,Vector3.ZERO,.574,.327,RUST,.491).rotation.x=PI*.5
	g.b(spool,_v(.957,-.447,.0),_v(1.137,.085,.238),BEACON,.588).rotation.z=.34
	for j in 3:
		g.b(spool,_v(.804+j*.201,-.345-.068*j,.122),_v(.074,.034,.016),FILM,.11).rotation.z=.34
	var gem:=g.star(spool,_v(.0,.0,.246),.269,FILM,1.1,.055) as Node3D
	decklight=g.group(cellar,REEL-Vector3.UP*1.13)
	for s in [-1.,1.]:
		var lamp:Node3D=g.group(decklight,_v(s*.869,-.189,.0))
		g.drum(lamp,Vector3.ZERO,.183,.206,OIL,.06,.715,14)
		g.drum(lamp,_v(.0,.151,.0),.116,.202,FILM,.882,.873,18)
		g.drum(lamp,_v(.0,.294,.0),.142,.111,FOIL,.126,.411,14)

func _air_bells():
	for k in AIR.size():
		var p:Vector3=AIR[k]
		var tank:=g.group(cellar,p) as Node3D
		var h:=p.y+17.192
		g.drum(tank,_v(.0,-h*.5-1.,.0),.794,h-1.942,INLET,.173,.263,7)
		g.drum(tank,_v(.0,-2.127,.0),.996,.462,FOIL,.251)
		g.drum(tank,_v(.0,-1.727,.0),.793,.369,OIL,.021,.571,19)
		g.drum(tank,_v(.0,-1.392,.0),.449,.597,SONIC,.647,.887,21)
		g.drum(tank,_v(.0,-1.031,.0),.58,.177,FOIL,.102,.887,19)
		for j in 6:
			var angle:=TAU*j/6.
			g.drum(tank,_v(cos(angle)*.449,-1.39,sin(angle)*.449),.046,.639,WOOD,.02,.87,9)
		for i in 18:
			var bubble:=g.oval(tank,Vector3.ZERO,Vector3.ONE,GHOST+"79",.521) as Node3D
			vapour.append([bubble,p.y,k])
		lamps.append(tank)
func _fish_body(parent:Node3D,id:int,tint:String,scale0:float):
	var fish:=g.group(parent) as Node3D
	var height:=.603 if id%2 else .486
	g.oval(fish,Vector3.ZERO,_v(1.269,height,.369),tint,.471)
	g.oval(fish,_v(.1,-.071,.0),_v(.966,height*.792,.378),CREAM,.261)
	for s in [-1.,1.]:
		var fin:=g.prism(fish,[Vector2(.129,.013),Vector2(-.248,-.326),Vector2(-.199,.0)],.043,tint,.257) as Node3D
		fin.position.z=.158*s
		g.oval(fish,_v(.391,.072,.137*s),_v(.162,.163,.076),CREAM,.576)
		g.oval(fish,_v(.426,.079,.176*s),_v(.074,.077,.065),OIL)
		if id!=1:
			for i in 3:
				g.b(fish,_v(.191-i*.198,.021,.156*s),_v(.047,.109-i*.029,.04),tint,.29).rotation.z=.32
	var ridge:=g.prism(fish,[Vector2(.1,height*.389),Vector2(-.376,height*.754),Vector2(-.326,height*.22)],.073,tint,.49) as Node3D
	var tail0:=g.group(fish,_v(-.5,.0,.0)) as Node3D
	g.prism(tail0,[Vector2(.096,.0),Vector2(-.335,.307),Vector2(-.288,.0),Vector2(-.335,-.316)],.065,tint,.644)
	g.batch(fish)
	fish.scale=Vector3.ONE*scale0
	return [fish,tail0]
func _shoals():
	for i in 24:
		var t:Array=_fish_body(cellar,i,[ALGA,APRICOT,CORAL,FOIL][i%4],.51+.109*(i%5))
		silvers.append(t)
	for i in 117:
		var spot:=g.oval(cellar,Vector3.ZERO,Vector3.ONE*(.022+.009*(i%4)),FILM,1.331) as Node3D
		glimmers.append(spot)
func _substage():
	_gardens()
	_liner()
	_air_bells()
	_shoals()
	veil=g.oval(cellar,Vector3.ZERO,Vector3.ONE*264.,DEPTH) as MeshInstance3D
	haze0=ShaderMaterial.new()
	haze0.shader=preload("diving.gdshader")
	veil.material_override=haze0
	veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _draw_depth():
	veil.position=g.cam.position
	haze0.set_shader_parameter("clock",time)
	var show:bool=not (tokens&4) or boat.distance_to(REEL)<3.452
	spool.visible=show
	spool.rotation.y=.431*sin(time*1.66)
	spool.position=REEL+Vector3.UP*.216*cos(time*2.64)
	if show and (tokens&4):
		spool.position=boat+_v(-1.618,1.372+.071*cos(time*2.733),.49)
		spool.rotation.y=.761
	decklight.rotation.y=.042*sin(time*3.461)
	for i in 3:
		seals[i].position.y=capstans[i]*(20. if i<2 else 6.1)
		seals[i].visible=capstans[i]<1.
	for j in vapour.size():
		var line:Array=vapour[j]
		var n:Node3D=line[0]
		var f:float=fposmod(time*(.253+.037*(j%3))+j*.634,1.)
		var rad:=.79+.227*sin(2.375*j+time*.71)
		n.position=_v(rad*cos(j*3.72+time*.731),-1.814+f*(1.64-line[1]),rad*sin(j*3.72+time*.731))
		n.scale=Vector3.ONE*(.162+.127*(j%3))*(1.-f*.827)
	for j in silvers.size():
		var fish:Node3D=silvers[j][0]
		var tail0:Node3D=silvers[j][1]
		var s:float=-1. if (j%7)<3 else 1.
		var phase:=float(j%7)*.277+time*.367
		var rank:=floori(j/7.)
		var at:Vector3=AIR[rank]
		var face:=_v(cos(phase)*s,.039,sin(phase))
		fish.position=at+_v(sin(phase)*8.217*s,1.07+.53*(j%4)+.193*sin(phase*4.183),-cos(phase)*4.761)
		fish.rotation.y=-atan2(face.z,face.x)
		tail0.rotation.y=.578*cos(time*7.139+j*.98)
	for j in glimmers.size():
		var spark:Node3D=glimmers[j]
		spark.position=_v(fposmod(j*7.513-boat.x,31.)+boat.x-15.5,-fposmod(j*9.31-time*.371,15.86),fposmod(j*5.518-boat.z,36.)+boat.z-19.)
