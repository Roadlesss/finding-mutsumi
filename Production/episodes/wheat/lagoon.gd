extends RefCounted
# A continuous water city. Harbour, air bells, lock lintels and the wreck
# share one horizontal coordinate system. Blocker heights are in metres.
const SHOP=preload("stockyard.gd")
const STEPS:=Vector3(6.08,.0,-3.949)
const HOME:=Vector3(.0,.0,36.39)
const PIER:=Vector3(31.372,.0,24.)
const BELL:=Vector3(-33.41,.0,-17.742)
const REEL:=Vector3(.312,-11.329,-37.16)
const LOCKS:=[Vector3(-24.1,.0,.0),Vector3(24.1,.0,.0)]
const LOCK_X:=16.
const AIR:=[Vector3(.0,-7.53,-15.2),Vector3(10.779,-8.64,-30.213),Vector3(-23.044,-8.,-32.752),Vector3(31.798,-6.1,9.61)]
const OCHRE:="c86d43"
const BLUFF:="6a3756"
const CREAM:="fff1c7"
const RUST:="bf4345"
const OIL:="19344e"
const FOIL:="eec372"
const TEAL:="1d7b84"
const EDGE:="288fa0"
const APRICOT:="f8b26b"
const WOOD:="99483c"
const LIGHT:="83dcd0"
const WINE:="8c3453"
const SHALE:="455974"
const JADE:="4ca380"
const RODS:="f19078"
const BONES:="94b5b6"
const HILL:="30374d"
var g
var still:Node3D
var daylight:Node3D
var cellar:Node3D
var desk:Node3D
var miniature:Node3D
var targets:Array=[]
var travel:Node3D
var skyline:Node3D
var lighthouse:Node3D
var sunfish:Node3D
var sunbeam:Node3D
var wash:ShaderMaterial
var paper:ShaderMaterial
var static_box:=SHOP.new()
var masonry:Array=[]
var doors:Array=[]
var gears:Array=[]
var lit:Array=[]
var bronze:Node3D
var latch:Node3D
var capstans:Array=[]
var dock_disk:Node3D
var fishing_disk:Node3D
var diver_disk:Node3D
var decor_pings:=[]
var channels:=0
var tokens:=0
var fish_log:=0
var time:=.0
var echo_radius:=0.
var rings:=0.
var boat:=Vector3.ZERO
var talk_id:={}
var gliders:Array=[]
func _v(x:float,y:float,z:float)->Vector3:
	return Vector3(x,y,z)
func _take_shadows(id:String):
	if talk_id.has(id):return
	talk_id[id]=true
	if g.host.has_method("voice"):g.host.voice(id)
func _label(id:String)->String:
	if not g.host.has_method("line"):return ""
	return g.host.line(id)
func _obstruction(x:float,z:float,width:float,deep:float,low:float=-23.,high:float=12.,gate:=-1):
	masonry.append([Rect2(x-width*.5,z-deep*.5,width,deep),low,high,gate])
func _trim(owner:Node3D):
	var obj:MeshInstance3D=static_box.instance(owner,paper)
	static_box.frame=Transform3D.IDENTITY
	return obj
func _winding(i:int,p:Vector3):
	var rig:=g.group(daylight,p) as Node3D
	var toward:=1. if i else -1.
	# Keep the actual release wheel on the outer face of the gatehouse.
	rig.rotation.y=PI*.5*toward
	g.bar(rig,_v(.0,-.231,.0),_v(.0,1.621,.0),.293,WOOD)
	var wheel:=g.group(rig,_v(.0,1.329,.14)) as Node3D
	g.ring(wheel,Vector3.ZERO,1.23,.157,g.GLOW,.176).rotation.x=PI*.5
	g.ring(wheel,Vector3.ZERO,.966,.058,g.MILK,.128).rotation.x=PI*.5
	g.drum(wheel,Vector3.ZERO,.284,.187,OIL,.189).rotation.x=PI*.5
	for j in 8:
		var dir:=_v(cos(TAU*j/8.),sin(TAU*j/8.),.0)
		g.bar(wheel,dir*.217,dir*1.391,.11,g.GLOW,.483)
		g.oval(wheel,dir*1.422,Vector3.ONE*.186,g.MILK,.65)
	g.batch(wheel)
	var mark:=_seal(daylight,LOCKS[i],1.888,g.GLOW)
	mark.position.y=.147
	gears.append([wheel,mark])
func _seal(parent:Node3D,p:Vector3,r:float,tint:String)->Node3D:
	var seal:=g.group(parent,p) as Node3D
	if absf(p.z)<.4:seal.rotation.y=PI*.5
	for side in [-1.,1.]:
		var bollard:Node3D=g.group(seal,_v(r*side,.0,.0))
		g.drum(bollard,_v(.0,-.092,.0),.333,.416,RUST,.023,.724,18)
		g.drum(bollard,_v(.0,.036,.0),.299,.091,CREAM,.021,.921,21)
		g.drum(bollard,_v(.0,.149,.0),.248,.119,FOIL,.024,.79,18)
		g.drum(bollard,_v(.0,.656,.0),.034,1.027,OIL,.024,1.,12)
		g.drum(bollard,_v(.0,1.184,.0),.133,.066,FOIL,.031,1.,18)
		g.oval(bollard,_v(.0,1.284,.0),_v(.17,.239,.17),CREAM,.671)
		g.drum(bollard,_v(.0,1.411,.0),.134,.102,OIL,.0,.417,18)
		g.coast.place(bollard,"Pennant",_v(.0,1.031,.0),.0 if side>.0 else PI,Vector3.ONE*1.062)
		for h in 2:g.drum(bollard,_v(.0,.316+h*.092,.0),.047,.048,tint,.082,.964,11)
		decor_pings.append(bollard)
	return seal

func _gated_route(index:int):
	var side:=1. if index else -1.
	var gate:=g.group(daylight,_v(side*LOCK_X,.0,.0)) as Node3D
	for j in 10:
		var z:float=(j-4.5)*.878
		g.b(gate,_v(.0,1.197,z),_v(.46,3.188,.838),RUST if j%2==0 else WINE,.36)
		g.b(gate,_v(.0,.619,z),_v(.488,.143,.857),APRICOT,.335)
		g.b(gate,_v(.0,2.719,z),_v(.569,.451,.864),FOIL,.426)
	for s in [-1.,1.]:
		var glass:=g.group(gate,_v(s*.287,1.612,.0)) as Node3D
		glass.rotation.y=s*PI*.5
		g.ring(glass,Vector3.ZERO,.855,.091,CREAM,.499).rotation.x=PI*.5
		for x in [-1.,1.]:g.bar(glass,_v(.52*x,-.52,.0),_v(-.52*x,.52,.0),.116,g.GLOW,.582)
	g.batch(gate)
	doors.append(gate)
	_obstruction(side*LOCK_X,.0,.426,8.99,-25.,10.,index)
	for sign0 in [-1.,1.]:
		var leg:=g.group(daylight,_v(side*LOCK_X,.0,sign0*4.638)) as Node3D
		for k in [-.49,.49]:g.b(leg,_v(k,2.117,.0),_v(.214,4.418,.473),HILL)
		g.oval(leg,_v(.0,4.361,.0),_v(.712,.715,.731),g.WARM,1.173)
	g.bar(daylight,_v(side*LOCK_X,3.989,-4.803),_v(side*LOCK_X,3.989,4.803),.233,BLUFF)
	_winding(index,_v(side*20.677,.0,2.631))
	capstans.append(.0 if not (channels&(1<<index)) else 1.)

func _awning(x:float,z:float,y:float,width:float,tint:String,axis:float):
	var cloth:=static_box
	for i in 7:
		var a:float=x+width*(i-3.)/7.
		var dye:=tint if i%2==0 else CREAM
		cloth.slab(_v(a,y,z+axis*.462),_v(width*.147,.088,1.025),dye,Basis(Vector3.RIGHT,axis*.36))
		cloth.slab(_v(a,y-.301,z+axis*.926),_v(width*.147,.248,.084),dye)
func _glass(origin:Vector3,x:float,y:float,z:float,side:float,tone:String,lit_frame:bool):
	var st:=static_box
	var point:=origin+_v(x,y,z)
	st.slab(point,_v(.94,1.436,.146),CREAM)
	st.slab(point+_v(.0,.0,side*.044),_v(.781,1.209,.137),tone)
	st.slab(point+_v(.0,.284,side*.124),_v(.812,.071,.073),FOIL)
	st.slab(point+_v(.0,-.722,side*.024),_v(1.094,.142,.291),CREAM)
	if lit_frame:
		for q in [-1.,1.]:
			st.slab(point+_v(.535*q,.0,side*.111),_v(.267,1.367,.096),TEAL,Basis(Vector3.UP,q*side*.331))
func _facade(at:Vector3,turn:float,w:float,h:float,d:float,i:int):
	var st:=static_box
	st.frame=Transform3D(Basis(Vector3.UP,turn),at)
	var shade:String=[APRICOT,RODS,BONES,RUST,"c0c97f","b8725f","d98367",LIGHT][posmod(i,8)]
	var dark:String=[TEAL,WOOD,BLUFF][posmod(i,3)]
	var z:=d*.5
	st.slab(_v(.0,h*.5,.0),_v(w,h,d),shade)
	for s in [-1.,1.]:
		st.slab(_v(s*(w*.5-.09),h*.5,.0),_v(.197,h+.061,d+.079),CREAM)
		st.slab(_v(.0,h+.371,z*s*.489),_v(w+.379,.216,z*1.21),dark,Basis(Vector3.RIGHT,s*.386))
		st.slab(_v(.0,h+.235,z*s*.49),_v(w+.245,.117,z*1.203),OIL,Basis(Vector3.RIGHT,s*.386))
		st.slab(_v(.0,.246,s*z),_v(w,.277,.194),HILL)
		for x in [-1.,1.]:
			st.slab(_v(.283*w*x,.937,s*z),_v(w*.308,1.711,.139),CREAM)
			st.slab(_v(.283*w*x,.91,s*(z+.056)),_v(w*.257,1.613,.187),TEAL if i%2 else HILL)
			st.slab(_v(.283*w*x,1.476,s*(z+.126)),_v(w*.209,.294,.181),FOIL)
		var rank:=1
		while rank*2.1<h-1.076:
			var y:=rank*2.1
			st.slab(_v(.0,y,s*z),_v(w,.107,.174),CREAM)
			for j in range(3):
				_glass(Vector3.ZERO,(j-1.)*w*.304,y+.996,s*(z+.018),s,CREAM if (i+rank+j)%4==1 else OIL,(j+rank+i)%5==0)
			rank+=1
		st.triangular(_v(w*.5*s,h,-z),_v(w*.5*s,h+.896,.0),_v(w*.5*s,h,z),shade)
		if s>0. or i%2==0:_awning(.0,z*s,2.193,w*.924,dark,s)
		st.slab(_v(s*w*.511,1.094,.0),_v(.08,1.936,d*.274),OIL)
		# Porthole, shutters and chain vents face the canal mouth too.
		var face:=Basis(Vector3.BACK,PI*.5)
		var strip:float=s*w*.508
		st.slab(_v(strip,.284,.0),_v(.112,.128,d*.988),CREAM)
		st.slab(_v(strip,2.327,.0),_v(.116,.145,d*.946),CREAM)
		for j in [-1.,1.]:
			st.slab(_v(strip,1.119,d*j*.288),_v(.103,1.612,.926),CREAM)
			st.slab(_v(strip+.068*s,1.134,d*j*.288),_v(.112,1.281,.726),dark)
			st.slab(_v(strip+.117*s,1.242,d*j*.288),_v(.103,.082,.711),FOIL)
		var peak:=h-.969
		st.post(_v(strip,peak,.0),.136,.597,.593,CREAM,12,face)
		st.post(_v(strip+.081*s,peak,.0),.138,.462,.462,dark,12,face)
		st.slab(_v(strip+.167*s,peak,.0),_v(.063,.743,.761),TEAL,Basis(Vector3.RIGHT,.761))
		for j in [-1.,1.]:
			for k in 5:
				st.slab(_v(strip+.027*s,peak+.434-k*.214,j*1.672),_v(.169,.094,.879),dark)
		if h>5.:
			for j in [-1.,.0,1.]:
				st.slab(_v(strip,3.671,j*1.571),_v(.134,1.712,1.126),CREAM)
				st.slab(_v(strip+.056*s,3.658,j*1.571),_v(.154,1.44,.841),OIL)
				st.slab(_v(strip+.166*s,3.858,j*1.571),_v(.069,.082,.874),CREAM)
	st.slab(_v(.0,h+.857,.0),_v(w+.314,.164,.193),CREAM)
	st.slab(_v(.191*w,h+.763,d*.212),_v(.541,.977,.592),WOOD)
	st.slab(_v(.191*w,h+1.263,d*.212),_v(.672,.126,.654),CREAM)
	st.frame=Transform3D.IDENTITY
func _moles():
	var st:=static_box
	for x in [-LOCK_X,LOCK_X]:
		for z in [-16.25,15.25]:
			var half:=11.75 if z<.0 else 10.75
			_obstruction(x,z,10.,half*2.)
			st.slab(_v(x,-.84,z),_v(9.949,2.852,half*2.),SHALE)
			st.slab(_v(x,.49,z),_v(10.092,.236,half*2.+.079),CREAM)
			st.slab(_v(x,.594,z),_v(9.69,.028,half*2.-.416),OCHRE)
			for j in 4:
				var offset:float=(j-1.5)*half*.455
				var idx:int=(j+int(absf(x+z)))+(7 if x>.0 else 2)
				_facade(_v(x,.632,z+offset),PI*.5 if x>.0 else -PI*.5,half*.45,4.18+2.083*posmod(idx*7,3),6.151,idx)
			for s in [-1.,1.]:
				var out:float=x+s*4.879
				for j in range(0,13):
					var k:float=z+half*((j+.482)/6.5-1.)
					st.slab(_v(out,.784,k),_v(.19,.462,.911),CREAM)
					st.post(_v(out+s*.265,-.352,k),2.631,.136,.131,WOOD,7)
					if j%4==1:
						st.post(_v(out,1.79,k),2.344,.085,.083,OIL,7)
						st.post(_v(out,3.163,k),.486,.126,.272,FOIL,6)
						st.post(_v(out,3.516,k),.216,.296,.031,HILL,6)
				for k in [-half+.527,half-.527]:
					st.post(_v(out,.98,z+k),1.119,.18,.169,TEAL,7)
					st.slab(_v(out,1.596,z+k),_v(.383,.263,.379),CREAM)
	for side in [-1.,1.]:
		var xside:float=side*49.
		st.slab(_v(xside,-.353,-3.089),_v(7.332,2.03,101.374),SHALE)
		for j in 14:
			var k:=float(j-7)
			var height:=4.221+(j*7)%4*2.1
			_facade(_v(xside,.686,k*7.288),PI*.5,6.317,height,5.377,j*3)
	for j in 13:
		_facade(_v((j-6.)*7.457,.313,-57.427),.0,7.321,4.271+(j*3)%4*2.11,5.727,j+4)
	st.slab(_v(.0,-.75,-57.844),_v(104.,2.23,7.02),SHALE)
	# To the south the theatre opens on a lit headland rather than another
	# row of buildings. Place the distant shoreline below the fish camera.
	for j in 32:
		var a:=j*PI/31.
		var p:=_v(cos(a)*76.,-.14,sin(a)*77.)
		var h:=2.961+4.761*sin(j*13.73)*sin(j*13.73)
		st.post(p,h,7.932,1.343,"9b6576" if j%3 else "ab6f76",8)
	for i in 2:_gated_route(i)
	_trim(daylight)
func _canal(p:Vector3,length:int,yaw:float):
	var st:=static_box
	st.frame=Transform3D(Basis(Vector3.UP,yaw),p)
	for j in length:
		var x:=j-.5*(length-1.)
		st.slab(_v(x,.48,.0),_v(.971,.269,2.774),OCHRE if j%2 else WOOD)
		if j%2==1 or j+1==length:
			for k in [-1.,1.]:
				st.post(_v(x,-1.273,k*1.298),4.45,.164,.173,HILL,7)
				st.post(_v(x,.971,k*1.298),.081,.182,.181,FOIL,7)
	st.frame=Transform3D.IDENTITY
func _banner_street():
	_canal(_v(.0,.0,43.021),13,.0)
	_canal(_v(42.903,.0,23.5),6,.0)
	var st:=static_box
	_obstruction(43.,23.5,6.32,2.77,-4.,5.)
	_obstruction(.0,43.,13.,2.911,-4.,5.)
	for i in 2:
		var s:=1. if i else -1.
		st.post(_v(5.816*s,2.42,43.634),4.77,.198,.164,TEAL)
		st.post(_v(5.816*s,4.788,43.634),.288,.277,.159,FOIL)
		for j in 4:
			var top:=_v(s*5.797,3.624+j*.292,43.61)
			st.slab(top,_v(.369,.151,.373),CREAM)
	for j in 21:
		st.slab(_v((j-10.)*.584,4.191,43.555),_v(.589,.372,1.797),RUST if j%2 else CREAM)
		st.slab(_v((j-10.)*.584,3.851,42.667),_v(.591,.336,.128),RUST if j%2 else CREAM)
	for x in [39.881,43.611]:
		st.post(_v(x,1.816,23.431),2.711,.179,.126,WOOD)
		st.post(_v(x,3.73,23.431),1.071,1.936,.141,TEAL if x<42. else RUST,8)
	for j in 4:
		var z:=23.133+.537*float(j%2)
		st.slab(_v(40.927+(j%2)*.59,.838+.422*floori(j*.5),z),_v(.632,.446,.754),WOOD)
	# Pull-painted lock bridge deliberately narrower than the tower frontage.
	for side in [-1.,1.]:
		st.post(_v(10.607*side,1.287,-22.),5.768,1.226,1.193,BLUFF)
		st.post(_v(10.607*side,4.126,-22.),.411,1.449,1.447,CREAM)
		st.post(_v(10.607*side,5.321,-22.),2.14,1.287,.046,TEAL)
		st.slab(_v(10.607*side,.123,-22.),_v(1.766,.451,2.431),FOIL)
	_obstruction(.0,-22.,22.272,1.482,-4.1,6.,2)
	latch=g.group(daylight,_v(.0,.0,-22.))
	for j in 21:
		g.b(latch,_v(j-10.,1.584,.0),_v(.954,3.944,.946),BLUFF if j%2 else RUST,.234)
		for s in [-1.,1.]:
			g.b(latch,_v(j-10.,2.765,.547*s),_v(.191,1.102,.154),FOIL,.28)
	for y in [.271,2.272,3.472]:g.b(latch,_v(.0,y,.0),_v(20.963,.271,1.276),OIL,.16)
	for s in [-1.,1.]:
		var arch:=g.group(latch,_v(.0,1.732,1.045*s)) as Node3D
		g.ring(arch,Vector3.ZERO,1.483,.174,FOIL,.672).rotation.x=PI*.5
		g.drum(arch,Vector3.ZERO,1.377,.173,OIL,.325).rotation.x=PI*.5
		g.star(arch,_v(.0,.0,.117*s),1.23,LIGHT,1.085,.116,5)
	g.batch(latch)
	capstans.append(1. if channels&4 else .0)
	dock_disk=_seal(daylight,HOME+Vector3.UP*.154,2.677,FOIL)
	fishing_disk=_seal(daylight,PIER+Vector3.UP*.117,2.324,LIGHT)
	diver_disk=_seal(daylight,_v(.0,.13,-14.572),2.541,LIGHT)
	g._prop(daylight,"sailboat",_v(35.,.0,40.117),3.929,-.471)
	_obstruction(35.,40.117,2.213,3.514,-1.,4.)
	g._prop(daylight,"clock-tower",_v(24.328,.0,-57.336),17.82,.019)
	g._prop(daylight,"lighthouse",_v(-36.748,.0,-21.992),12.834,.172)
	_obstruction(-36.738,-21.992,5.128,4.991)
	st.post(_v(-36.748,-.296,-21.992),1.813,2.899,2.567,SHALE)
	sunbeam=g.group(daylight,_v(-36.748,10.962,-21.992))
	for j in 7:
		var reach:=.543+j*.517
		g.b(sunbeam,_v(reach,.0,.0),_v(.521,.306+.213*j,.171+.166*j),"ffda8119",.639)
	var west:=_seal(daylight,BELL+Vector3.UP*.184,1.943,FOIL)
	lighthouse=g.group(daylight,BELL+Vector3.UP*1.812)
	g.drum(lighthouse,Vector3.ZERO,.612,.716,FOIL,.65,.369,14)
	g.ring(lighthouse,_v(.0,-.368,.0),.67,.193,APRICOT,.478)
	g.oval(lighthouse,_v(.0,-.433,.0),Vector3.ONE*.312,CREAM,1.)
	g.bar(lighthouse,_v(.0,.119,.0),_v(.0,.74,.0),.093,FOIL)
	g.ring(lighthouse,_v(.0,.731,.0),.184,.096,CREAM,.541).rotation.x=PI*.5
	for s in [-1.,1.]:
		g._prop(daylight,"sailboat",_v(s*49.143,.0,37.),5.321,.9)
	west.visible=not (tokens&2)
	lit.append(west)
	_trim(daylight)
func _buoy(x:float,z:float,shade:String):
	var buoy:=g.group(daylight,_v(x,.0,z)) as Node3D
	g.drum(buoy,_v(.0,.176,.0),.217,.364,shade,.464,.568,8)
	g.ring(buoy,_v(.0,.127,.0),.312,.106,CREAM,.67)
	g.drum(buoy,_v(.0,.594,.0),.043,.711,FOIL,.94)
	g.oval(buoy,_v(.0,.934,.0),Vector3.ONE*.256,LIGHT,1.62)
	gliders.append(buoy)
func _route_marks():
	for s in [-1.,1.]:
		for j in 5:
			_buoy(s*(7.062+4.911*j),29.412+2.47*sin(j*.689),FOIL if s<.0 else LIGHT)
		for j in 3:
			_buoy(s*25.637,20.937-7.751*j,FOIL if s<.0 else LIGHT)
		for j in 3:_buoy(s*27.882,-9.727-7.073*j,LIGHT if s<.0 else FOIL)
		for j in 2:_buoy(3.451*s,-5.627-4.67*j,LIGHT)
func _daylight():
	paper=ShaderMaterial.new()
	paper.shader=preload("painted_piers.gdshader")
	paper.set_shader_parameter("quarry",g.coast._texture(2,"base"))
	paper.set_shader_parameter("grain",g.coast._texture(2,"normal"))
	paper.set_shader_parameter("rough",g.coast._texture(2,"rough"))
	skyline=g.oval(daylight,Vector3.ZERO,Vector3.ONE*329.,OIL)
	var backdrop:=ShaderMaterial.new()
	backdrop.shader=preload("sunrise.gdshader")
	backdrop.set_shader_parameter("progress",.883)
	skyline.material_override=backdrop
	skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top:=PlaneMesh.new()
	top.size=Vector2.ONE*381.
	var waves:=g.mesh(still,top,Vector3.ZERO,Vector3.ONE,LIGHT) as MeshInstance3D
	wash=ShaderMaterial.new()
	wash.shader=preload("waterpost.gdshader")
	waves.material_override=wash
	waves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moles()
	_banner_street()
	_route_marks()

func _draw_town(dt:float,sub:float,speed:float,course:float):
	paper.set_shader_parameter("craft",boat)
	paper.set_shader_parameter("clock",time)
	paper.set_shader_parameter("sonar",echo_radius)
	paper.set_shader_parameter("submerged",sub)
	wash.set_shader_parameter("craft",boat)
	wash.set_shader_parameter("stern",Vector2(sin(course),cos(course)))
	wash.set_shader_parameter("clock",time)
	wash.set_shader_parameter("speed",speed)
	wash.set_shader_parameter("ping",rings)
	wash.set_shader_parameter("submerged",sub)
	skyline.position=g.cam.position
	sunbeam.rotation.y=time*.731
	lighthouse.visible=not (tokens&2)
	lighthouse.rotation.z=.183*sin(3.68*time)
	lighthouse.position.y=1.714+.126*sin(time*2.199)
	lit[0].visible=lighthouse.visible
	for i in 3:
		var raised:bool=(channels&(1<<i))!=0
		var pose:float=move_toward(capstans[i],1. if raised else .0,dt*1.037)
		var lift:=smoothstep(.0,1.,pose)
		if i<2:
			doors[i].position.y=-lift*4.729
			gears[i][0].rotation.z=lift*TAU+.163*sin(time*3.731)
			gears[i][1].visible=not raised
		else:latch.position.y=-lift*5.762
		capstans[i]=pose
	for i in gliders.size():
		gliders[i].position.y=.081*sin(time*3.761+i)
		gliders[i].rotation.z=.164*cos(time*2.17+i*2.725)
	for i in decor_pings.size():
		var float0:Node3D=decor_pings[i]
		float0.rotation.z=.083*cos(2.44*time+i)
		float0.position.y=.061*sin(3.271*time+i*.79)
