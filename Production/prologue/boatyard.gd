extends RefCounted
# Rear water stage. The first arch is a counterweighted projection screen,
# followed by two linked chalk walls, a fly bridge and an aerial rig.
const V3:=Vector3.ZERO
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const TWILL=preload("twill.gdshader")
const GLOW=preload("flood.gdshader")
const RUN=preload("undertow.gd")
const NAVY:="metal/26384b"
const STEEL:="metal/726750"
const WAX:="metal/e8b370"
const RED:="metal/c14727"
const PINE:="oak/ae683e"
const LOOM:="linen/d6b277"
const DY:=5.36
const BRIDGE:=16.36
const END:=Vector3(16.36,9.31,-73.)
const ROWS:=[Vector3(3.53,DY,-30.58),Vector3(10.657,DY,-30.58),Vector3(BRIDGE,DY,-45.1)]
const YOKE:=Vector3(BRIDGE,DY,-29.537)
const LAND:=Vector3(BRIDGE,6.581,-56.88)
const SHIP:=Vector3(BRIDGE,7.835,-65.)
var q
var kit:Node3D
var stat:Node3D
var bridge:Node3D
var bridge_stop:StaticBody3D
var bridge_path:StaticBody3D
var second:Node3D
var valance:Node3D
var safety:StaticBody3D
var duck:Node3D
var weights:=[]
var wheels:=[]
var holds:=[]
var carriers:=[]
var entries:=[]
var tags:=[]
var posts:=[]
var cloths:=[]
var returns:=[]
var shutters:=[]
var discs:=[]
var handles:=[]
var aerial:Array[Node3D]=[]
var far_gate:MeshInstance3D
var screen:Node3D
var painted:Node3D
var seat:Node3D
var prop_cache:={}
var shots:=[]
var stage_light:DirectionalLight3D
var flood:SpotLight3D
var windmills:=[]
var wind_bars:=[]
var hoops:Array[Node3D]=[]
var hoop_lights:Array[OmniLight3D]=[]
var markers:=[]
var pilot:OmniLight3D
const CAST="res://set/loft.case"
func make(t):
	q=t
	kit=q.group(q,Vector3.ZERO,"BackclothTank")
	stat=q.group(kit)
	var source:=preload("res://set/reel_stock.gd").model(CAST)
	if source:
		for item in source.get_children():
			if not item is MeshInstance3D:continue
			var model:Mesh=item.mesh
			for j in model.get_surface_count():
				var mat:Material=model.surface_get_material(j)
				if mat is StandardMaterial3D:model.surface_set_material(j,q.TRIM.prop(mat,true))
			prop_cache[String(item.name)]=model
		source.free()
	_doors()
	_cyclorama()
	_trestles()
	for j in 2:_mechanism(j)
	_winch()
	_catch()
	_dress()
	q.batch(stat)
	kit.hide()

func _part(root:Node3D,id:String,p:Vector3,scale:=1.)->MeshInstance3D:
	var h:=MeshInstance3D.new()
	if not prop_cache.has(id):push_error("Missing fly loft rig "+id)
	else:h.mesh=prop_cache[id]
	root.add_child(h)
	h.position=p
	h.name=id
	h.scale=Vector3.ONE*scale
	return h

func flag(root:Node3D,p:Vector3,d:Vector2,id:int,c:String,b:String,stage:=.0,breeze:=.0)->MeshInstance3D:
	var nap:MeshInstance3D=q.panel(root,p,d,TWILL,{"ground":Color(c),"ink":Color(b),"height":d.y,"width":d.x,"stage":stage,"motif":id,"breeze":breeze})
	if breeze>0.:
		nap.mesh.subdivide_depth=32
		nap.mesh.subdivide_width=48
		nap.custom_aabb=AABB(Vector3(-d.x*.5,-d.y*.5,-1.),Vector3(d.x,d.y,3.))
	return nap

func _doors():
	# Same plate and placement as the original painted exit. Only the
	# centre physical panel retracts. The surrounding flat stays opaque.
	screen=q.first_door
	for side in [-1.,1.]:
		q.wall(q,Vector3(3.53+side*1.97,7.49,-22.969),Vector3(1.988,4.6,.19))
		q.bezel(stat,Vector3(3.53+side*1.957,7.598,-23.152),Vector3(1.932,4.46,.169),.082,NAVY)
		q.line_between(stat,Vector3(3.53+side*2.67,9.258,-23.829),Vector3(3.53+side*2.67,9.165,-22.741),7,.12,.025,"linen/85523a",false)
	for j in 5:
		q.bezel(stat,Vector3(3.53,9.236+j*.224,-23.04),Vector3(5.363,.222,.155),.028,PINE)
	q.bezel(screen,Vector3(.0,-1.77,.0),Vector3(5.18,.08,.059),.023,WAX)
	q.wall(q,Vector3(3.53,11.732,-23.344),Vector3(6.62,5.298,.58))

func _flood(p:Vector3,at:Vector3,width:float,d:float,f:float,beam:=true):
	var pivot:Node3D=q.group(stat,p)
	pivot.look_at(at,U,true)
	_part(pivot,"ArcFlood",V3,d)
	var top:Vector3=pivot.to_global(U*.808*d)
	pivot.set_meta("shackle",top)
	q.beam(stat,top,Vector3(top.x,26.11,top.z),.043*d,STEEL)
	var reach:=p.distance_to(at)
	var lamp:=SpotLight3D.new()
	pivot.add_child(lamp)
	lamp.rotation.y=PI
	lamp.position.z=.531*d
	lamp.light_color=Color("ffcb7f")
	lamp.light_energy=f
	lamp.light_volumetric_fog_energy=.713
	lamp.spot_range=reach*1.325
	lamp.spot_attenuation=.66
	lamp.spot_angle=rad_to_deg(atan(width/reach))
	lamp.spot_angle_attenuation=.671
	lamp.shadow_enabled=false
	shots.append(lamp)
	if not beam:return
	var cone:MeshInstance3D=q.panel(pivot,Z*d*.556,Vector2(1.,1.),preload("aerial_beam.gdshader"),{
		"distance_m":reach,"radius":width,"source_radius":.462*d,
		"amount":.342 if p.z<-64. else .203,"gold":Color("ffb963")})
	cone.custom_aabb=AABB(Vector3(-width,-width,-.07),Vector3(2.*width,2.*width,reach+1.))
	q.panel(pivot,Z*d*.56,Vector2.ONE*2.26*d,GLOW,{"tone":Color("ffce87"),"burn":.85})

func _cyclorama():
	var dawn:=preload("second_sky.gdshader")
	for j in [-1,1]:
		var side:Node3D=q.panel(stat,Vector3(6.676+j*51.,18.,-62.),Vector2(80.,69.),dawn)
		side.rotation.y=PI*.5
	q.panel(stat,Vector3(6.676,18.,-101.),Vector2(103.,69.),dawn)
	# Working face of the old flat, with a flown proscenium.
	for i in [-1.,1.]:
		var x:float=3.53+i*22.073
		var drape:=flag(stat,Vector3(x,8.943,-24.02),Vector2(41.28,40.),0,"313042","ac7031")
		drape.rotation.y=PI
		var border:=flag(stat,Vector3(3.53,7.114+8.55*i,-24.021),Vector2(3.01,12.76),0,"32364d","c6924b")
		border.rotation.y=PI
	var sun_here:=Vector3(1.483,12.27,-92.)
	var orb:Node3D=q.group(stat,sun_here)
	var practical:MeshInstance3D=q.rod(orb,V3,9.013,.918,"fecc81")
	practical.rotation.x=PI*.5
	var lamp_mat:=ShaderMaterial.new()
	lamp_mat.shader=preload("limelight.gdshader")
	practical.material_override=lamp_mat
	practical.cast_shadow=0
	for a in [[9.041,.097,STEEL],[9.164,.041,WAX],[8.872,.019,"ffbb68"]]:
		q.ring(orb,Z*.43,a[0],a[1],a[2],1.84 if a[1]<.02 else .0).rotation.x=PI*.5
	for sign0 in [-1.,1.]:
		for j in [0,1]:
			var e:=2.712 if j else 6.23
			q.beam(orb,Vector3(sign0*e,sqrt(9.102*9.102-e*e),0),Vector3(sign0*e,14.29,.0),.059,STEEL)
			q.beam(orb,Vector3(sign0*e,14.29,.0),Vector3(sign0*e,24.,-2.),.042,NAVY)
	for j in [0,1]:q.panel(orb,Z*(.514+j*.02),Vector2(52.,52.) if j==0 else Vector2(96.,9.),GLOW,{"tone":Color("ff9936" if j==0 else "ffbb52"),"burn":.758 if not j else .236})
	for i in 8:
		var z:=-26.34-i*9.41
		q.truss(stat,Vector3(-19.54,26.16,z),Vector3(31.72,26.16,z),U,.702,23)
		for x in [-18.18,30.46]:
			q.truss(stat,Vector3(x,-3.3,z),Vector3(x,26.16,z),X,.646,15)
			if i>0:q.line_between(stat,Vector3(x,15.24,z),Vector3(x,15.24,z+9.41),17,1.942,.036,STEEL,true)
	for i in 3:
		var x:=(-10.+i*16.)
		q.truss(stat,Vector3(x,26.13,-25.76),Vector3(x,26.13,-96.924),U,.431,31)
	q.truss(stat,Vector3(-18.2,22.66,-93.1),Vector3(30.46,22.66,-93.1),U,.712,26)
	for i in 23:
		var u:=(-12.994+i*1.506)
		q.beam(stat,Vector3(u,-1.91,-93.57),Vector3(u,22.65,-93.57),.129,PINE)
		q.beam(stat,Vector3(u,1.821,-93.57),Vector3(u+1.506,11.22,-93.57),.136,PINE)
	for j in range(4):q.beam(stat,Vector3(-12.99,1.88+j*5,-93.568),Vector3(20.2,1.88+j*5,-93.568),.157,PINE)
	var sea:MeshInstance3D=q.panel(stat,Vector3(5.348,-1.103,-62.8),Vector2(83.491,77.93),preload("offing.gdshader"))
	sea.rotation.x=-PI*.5
	for x in [-10.,25.]:
		for j in 4:
			var p:=Vector3(x+2.4*sin(j*5.323),17.84+sin(j*3.775)*2.706,-34.26-j*12.11)
			_flood(p,Vector3(7.24+j*2.063,1.86,p.z+4.4),5.28,1.56,7.95)
	_flood(Vector3(-3.8,21.984,-84.552),Vector3(4.71,.6,-75.5),4.23,1.6,15.4)
	_flood(Vector3(.77,22.85,-84.55),Vector3(12.91,1.7,-71.89),4.61,1.6,12.8)
	_flood(Vector3(8.75,23.31,-84.55),Vector3(19.67,3.67,-68.54),3.86,1.6,14.3)
	# Stringers carry the working lights. Each rig has a return to a transverse truss.
	q.truss(stat,Vector3(-16.1,26.12,-84.55),Vector3(31.18,26.12,-84.55),U,.316,22)
	for pos in [Vector3(-10.,26.12,-34.26),Vector3(25.,26.12,-34.26)]:
		q.truss(stat,pos+Z*6.21,pos-Z*41.35,U,.385,19)
	for lamp in shots:
		var pin:Vector3=lamp.get_parent().get_meta("shackle")
		pin.y=26.11
		var at:=Vector3(-10. if pin.x<0. else 25.,26.12,pin.z) if pin.z>-83. else Vector3(pin.x,26.12,-84.55)
		q.beam(stat,pin,at,.055,STEEL)
	_flood(Vector3(7.25,14.36,-24.916),Vector3(7.25,6.805,-30.189),7.984,.94,9.41,false)
	var brace:Vector3=shots[-1].get_parent().get_meta("shackle")
	brace.y=26.11
	q.beam(stat,brace,Vector3(brace.x,26.11,-26.34),.055,STEEL)

func deck(p:Vector3,span:Vector2,parent:Node3D=null,solid:=true):
	if not parent:parent=stat
	var planks:int=ceili(span.y/.311)
	var d:=span.y/planks
	for i in planks:
		var center:=p+Z*(span.y*.5-d*(i+.5))
		q.bezel(parent,center-U*.066,Vector3(span.x,.129,d-.007),.014,["oak/9c6746","oak/b77d4d","oak/b37553","oak/946448"][i%4])
		if i%2==0:
			for sign0 in [-1.,1.]:q.rod(parent,center+X*(span.x*.5-.123)*sign0,.021,.008,STEEL)
	for sign0 in [-1.,1.]:
		var pos:Vector3=p+X*sign0*(span.x*.5-.094)
		q.bezel(parent,pos-U*.209,Vector3(.238,.167,span.y),.023,NAVY)
		q.beam(parent,pos-U*.133+Z*span.y*.499,pos-U*.133-Z*span.y*.499,.031,WAX)
	if solid:return q.wall(parent,p-U*.128,Vector3(span.x,.256,span.y))
	return null
func guard(a:Vector3,b:Vector3,side:=true,parent:Node3D=null,stop:=true):
	if not parent:parent=stat
	var parts:=maxi(1,roundi(a.distance_to(b)/1.287))
	for k in range(parts+1):
		var v:=a.lerp(b,float(k)/parts)
		q.rod(parent,v+U*.469,.039,.994,NAVY)
		q.rod(parent,v+U*.12,.072,.251,STEEL)
		q.rod(parent,v+U*.926,.051,.097,WAX)
		if k%3==0:
			q.ball(parent,v+U*.994,Vector3(.063,.052,.063),"ffbb67",1.71)
			q.rod(parent,v+U*1.039,.051,.018,NAVY)
	for h in [.261,.567,.95]:
		q.beam(parent,a+U*h,b+U*h,.048 if h>.9 else .015,WAX if h>.9 else STEEL)
	if not stop:return
	q.wall(parent,(a+b)*.5+U*.434,Vector3(.089,.873,a.distance_to(b)) if side else Vector3(a.distance_to(b),.873,.089))

func _trestles():
	deck(Vector3(9.927,DY,-26.206),Vector2(17.134,6.614))
	guard(Vector3(1.423,DY,-23.15),Vector3(1.423,DY,-29.44))
	guard(Vector3(1.419,DY,-23.32),Vector3(2.404,DY,-23.32),false)
	guard(Vector3(4.712,DY,-23.32),Vector3(18.391,DY,-23.32),false)
	guard(Vector3(18.39,DY,-23.32),Vector3(18.39,DY,-29.41))
	guard(Vector3(1.415,DY,-29.418),Vector3(14.86,DY,-29.418),false)
	guard(Vector3(17.879,DY,-29.418),Vector3(18.389,DY,-29.418),false)
	for j in [-1.,1.]:
		q.truss(stat,Vector3(1.37,DY-.501,-26.22+2.82*j),Vector3(18.5,DY-.501,-26.22+2.82*j),U,.331,13)
		for x in [1.57,6.63,13.273,18.18]:
			q.truss(stat,Vector3(x,-1.267,-26.22+2.82*j),Vector3(x,DY-.226,-26.22+2.82*j),X,.214,5)
	bridge=q.group(kit,YOKE)
	bridge_path=deck(-Z*4.514,Vector2(3.04,9.03),bridge)
	for j in [-1.,1.]:
		guard(Vector3(1.437*j,0.,-.071),Vector3(1.437*j,0.,-8.937),true,bridge,false)
		q.rod(stat,YOKE+X*1.697*j,.177,.51,STEEL).rotation.z=PI*.5
		q.rod(stat,YOKE+X*1.973*j,.096,.057,WAX).rotation.z=PI*.5
		q.truss(bridge,Vector3(1.39*j,-.368,-.035),Vector3(1.39*j,-.368,-8.971),U,.215,8)
		q.wall(bridge,Vector3(1.457*j,.441,-4.5),Vector3(.082,.88,8.981))
	bridge_stop=q.wall(stat,YOKE+Z*.08+U*.776,Vector3(3.073,1.551,.076))
	q.batch(bridge)
	deck(Vector3(BRIDGE,DY,-41.052),Vector2(6.303,5.))
	for j in [-1.,1.]:
		var a:=Vector3(BRIDGE+3.052*j,DY,-38.663)
		guard(a,a-Z*4.795)
		guard(a,Vector3(BRIDGE+j*1.532,DY,-38.663),false)
		q.truss(stat,a-U*7.,a-U*.224,X,.271,5)
		q.truss(stat,a-U*.405,a-Z*4.84-U*.405,U,.236,6)
	guard(Vector3(BRIDGE-3.02,DY,-43.455),Vector3(BRIDGE+3.02,DY,-43.455),false)

func _mechanism(i:int):
	var origin:Vector3=ROWS[i]
	var n:Node3D=q.group(stat,origin)
	var shell:=flag(n,Vector3(0,2.071,-.077),Vector2(6.956,4.296),4,"14354a" if i==0 else "173c47","c6894c",.203)
	for x in [-3.484,3.484]:
		q.rod(n,Vector3(x,2.087,0.),.062,4.483,WAX)
		q.rod(n,Vector3(x,11.676,-.231),.086,18.145,STEEL)
		q.beam(n,Vector3(x,-.072,-.06),Vector3(x,3.518,-.263),.042,NAVY)
		q.beam(n,Vector3(x,4.321,-.07),Vector3(x,3.588,-.283),.032,WAX)
		for h in range(10):q.ball(n,Vector3(x,.181+h*.435,.065),Vector3.ONE*.031,"ffe6ab",1.57)
	for t in [4.218,-.072]:
		q.beam(n,Vector3(-3.56,t,.01),Vector3(3.56,t,.01),.081,NAVY)
		q.beam(n,Vector3(-3.456,t-.016,.094),Vector3(3.456,t-.016,.094),.019,WAX)
	q.wall(stat,origin+U*1.86,Vector3(7.,4.388,.39))
	var spring:=Vector3(RUN.PAD_X[i],RUN.PAD_Y[i],.412)
	_part(n,"Springs",spring)
	var bed:=_part(kit,"Bouncer",origin+spring)
	entries.append(bed)
	q.ring(bed,U*.09,.82,.026,"ffd66e",1.45)
	for s in [-1.,1.]:
		var leg:Vector3=spring-U*.424+X*.567*s
		q.beam(n,leg,leg-U*1.253-Z*1.784,.071,NAVY)
		q.rod(n,leg,.097,.082,WAX)
	var vent:=Vector3(RUN.CRANK[i].x,RUN.CRANK[i].y-.444,.223)
	if i==0:vent.x+=.046
	else:vent.x-=.277
	var air:Node3D=q.group(kit,origin+vent)
	air.rotation.z=-.225 if not i else .335
	_part(air,"VaneCase",V3,.565)
	var rotor:=_part(air,"WindRotor",V3,.565)
	carriers.append(rotor)
	q.beam(n,vent-U*.205,V3+X*vent.x-U*.411-Z*.742,.116,STEEL)
	var spray:MeshInstance3D=q.panel(air,U*.801-Z*.155,Vector2(.644,1.631),GLOW,{"kind":1.,"burn":.457,"tone":Color("f3e6b2")})
	shutters.append(spray)
	var fan_dir:float=1. if i==0 else -1.
	var chev_root:Node3D=q.group(kit,origin+vent+Z*.18)
	var bars:Array[Node3D]=[]
	for wj in 4:
		var bar:Node3D=q.group(chev_root)
		q.beam(bar,Vector3(-.28,-.09,0),Vector3(0.,.09,0),.028,"fff2ad",2.1)
		q.beam(bar,Vector3(0.,.09,0),Vector3(.28,-.09,0),.028,"fff2ad",2.1)
		bars.append(bar)
	wind_bars.append([bars,fan_dir,origin+Vector3(RUN.CRANK[i].x,RUN.CRANK[i].y,.36)])
	if i==1:
		var baf:Node3D=q.group(kit,origin+Vector3(-1.05,2.30,.36))
		q.bezel(baf,V3,Vector3(1.40,.46,.14),.032,"oak/5c2d24")
		for sx in [-.46,.0,.46]:
			var stripe:Node3D=q.bezel(baf,Vector3(sx,0.,.075),Vector3(.13,.42,.018),.008,"e8b45a",.65)
			stripe.rotation.z=.38
		for ey in [-.22,.22]:
			q.beam(baf,Vector3(-.70,ey,.072),Vector3(.70,ey,.072),.018,WAX)
		for bx in [-.56,.56]:
			q.beam(baf,Vector3(bx,.0,-.05),Vector3(bx,.0,-.36),.036,STEEL)
	if i==0:
		duck=q.group(kit,origin+Vector3(-2.786,1.018,.412))
		var tin=q.model("Canary",duck)
		tin.scale=Vector3.ONE*1.234
		pilot=q.light(duck,U*.287+Z*.224,"ffdc92",.371,1.08)
	var pin:Vector2=RUN.CATCH[i]
	var press:Node3D=q.group(kit,origin+Vector3(pin.x,pin.y,.155))
	var clamp0:=Vector3(pin.x,4.227,.036)
	q.beam(n,clamp0,Vector3(pin.x,pin.y,.066),.044,STEEL)
	q.beam(n,clamp0-X*.192,Vector3(pin.x-.192,pin.y,.066),.012,WAX)
	q.beam(n,clamp0+X*.192,Vector3(pin.x+.192,pin.y,.066),.012,WAX)
	q.rod(press,V3,.508,.161,WAX).rotation.x=PI*.5
	q.rod(press,Z*.102,.458,.063,RED).rotation.x=PI*.5
	q.ring(press,Z*.147,.412,.014,WAX).rotation.x=PI*.5
	for j in 8:
		var a:=TAU*j/8.
		var v:=X*cos(a)+U*sin(a)
		q.ball(press,v*.368+Z*.149,Vector3.ONE*.018,"fff1ac",1.561)
		var ray:Node3D=q.ball(press,v*.137+Z*.147,Vector3(.166 if j%2==0 else .096,.042,.029),"ffda78",.739)
		ray.rotation.z=a
	q.ball(press,Z*.146,Vector3(.138,.138,.069),"ffdf7a",1.157)
	var m:MeshInstance3D=q.panel(press,Z*.232,Vector2.ONE*1.52,GLOW,{"burn":.448})
	tags.append(m.material_override)
	discs.append(press)
	var lamp:OmniLight3D=q.light(press,Z*.733,"ffcf68",1.06,2.11)
	holds.append(lamp)
	var shaft:Node3D=q.group(n,Vector3(-2.895,.938,.427))
	for s in [-1.,1.]:
		q.beam(shaft,Vector3(-.48,.0,s*.104),Vector3(.132,0.,s*.104),.043,WAX)
		q.bezel(shaft,Vector3(-.18,-.217,s*.105),Vector3(.466,.232,.096),.04,NAVY)
	q.beam(shaft,-Z*.11-U*.08,Z*.11-U*.08,.051,STEEL)
	q.beam(shaft,-Z*.103-U*.09,-Z*.519-U*.477,.052,WAX)
	# The chalk tray and extra pieces sit between the lower border and duck.
	q.bezel(n,Vector3(-2.604,.211,.214),Vector3(1.443,.115,.49),.047,WAX)
	for h in 3:q.beam(n,Vector3(-3.091+h*.171,.303,.149),Vector3(-3.067+h*.177,.303,.396),.034,["fff4be","f5b970","ace1ce"][h])
	var top:=flag(n,Vector3(-1.579,3.464,.001),Vector2(.777,1.124),i+1,"9b3735","ffdfa1",.142)
	q.beam(n,Vector3(-2.072,4.019,.021),Vector3(-1.086,4.019,.021),.038,WAX)
	var roller:=_part(kit,"Sheave",origin+Vector3(2.65,4.687,.12),1.326)
	wheels.append(roller)
	q.beam(n,Vector3(2.65,4.68,-.014),Vector3(2.65,5.517,-.014),.057,NAVY)
	q.beam(n,Vector3(2.65,5.51,-.014),Vector3(2.65,20.816,-.014),.019,STEEL)
	var bag:=_part(kit,"Ballast",origin+Vector3(2.948,4.495,.116),.926)
	weights.append(bag)
	# Counterweights run on the outside of the frame, clear of the switch.
	bag.position.x+=.697
	roller.position.x+=.697
	q.beam(n,Vector3(2.65,4.687,-.054),Vector3(3.348,4.687,-.054),.041,NAVY)
	var string:MeshInstance3D=q.rod(kit,bag.position+U*.101,.016,1.,STEEL)
	posts.append(string)
	var rack:Node3D=q.group(kit,origin+Vector3(-3.387,2.061,.84))
	for j in 9:
		var a:=float(j)/8.*1.939-.987
		var rod:Node3D=q.bezel(rack,Vector3(3.352,a*2.065,0.),Vector3(6.703,.48,.082),.047,"oak/6b3c2d")
		q.beam(rack,Vector3(.094,a*2.065+.216,.051),Vector3(6.622,a*2.065+.216,.051),.014,WAX)
	for x in [.271,3.307,6.432]:
		q.bezel(rack,Vector3(x,0,.071),Vector3(.19,4.361,.057),.042,STEEL)
		for j in 9:q.ball(rack,Vector3(x,(j-4)*.48,.106),Vector3.ONE*.044,WAX)
	q.batch(rack)
	handles.append(rack)
	if i==0:rack.hide()

func _winch():
	# Two lifting ropes, terminating in metal eyes on the moving drawbridge.
	for d in [-1.,1.]:
		var hook:=YOKE+Vector3(d*1.779,9.389,.196)
		var bed:=_part(stat,"Sheave",hook,1.32)
		bed.rotation.y=PI*.5
		q.beam(stat,hook,Vector3(hook.x,26.13,hook.z),.069,NAVY)
		q.beam(stat,hook,hook-U*1.44-Z*.811,.042,STEEL)
		var tie:MeshInstance3D=q.rod(kit,hook,.031,1.,WAX)
		returns.append([hook-Z*.287,tie,Vector3(1.422*d,.942,-7.913)])
		q.rod(stat,YOKE+Vector3(d*1.755,4.651,.145),.062,9.472,NAVY)
	q.truss(stat,YOKE+Vector3(-1.775,9.41,.193),YOKE+Vector3(1.775,9.41,.193),U,.239,5)
	for d in [-1.,1.]:
		var star:=flag(stat,YOKE+Vector3(d*1.771,7.25,.32),Vector2(.826,3.727),1,"912928","ffca68",.152,.21)
		star.rotation.z=.011
	valance=q.group(kit,ROWS[2]+U*2.021)
	var flat:=flag(valance,V3,Vector2(6.879,4.364),3,"f2d6a0","ad3823",.167)
	# No arrows or guide dashes: marks cut directly into the working canvas.
	for j in [-1.,1.]:
		q.beam(valance,Vector3(-3.609,2.214*j,0),Vector3(3.609,2.214*j,0),.072,WAX)
		for k in range(19):
			var x:=(k-9.)*.361
			q.ring(valance,Vector3(x,2.158*j,.031),.076,.014,STEEL).rotation.z=PI*.5
		var pole:=ROWS[2]+Vector3(3.634*j,2.021,-.024)
		q.rod(stat,pole,.12,6.986,NAVY)
		q.beam(stat,pole+U*3.343,Vector3(pole.x,26.097,pole.z),.049,STEEL)
		for t in [-2.313,-2.,0.,2.,2.313]:
			q.rod(stat,pole+U*t,.174,.146,WAX)
		q.rod(stat,pole+.187*X*j,.168,.592,WAX).rotation.z=PI*.5
		q.rod(stat,pole+.479*X*j,.112,.091,STEEL).rotation.z=PI*.5
		q.beam(stat,pole+U*3.541,Vector3(6. if j<0. else 22.,26.1,-45.1),.025,STEEL)
		q.truss(stat,pole-U*8.827,pole-U*3.46,Z,.269,6)
	q.batch(valance)
	var stop:Node3D=q.group(valance,Vector3(-2.786,-1.003,.064))
	q.rod(stop,V3,.123,.03,RED).rotation.x=PI*.5
	q.ring(stop,Z*.027,.108,.014,WAX).rotation.x=PI*.5
	q.rod(stop,Z*.029,.043,.049,"fff9bc",.75).rotation.x=PI*.5

func _catch():
	# Shared central stretcher covers the narrow waist between the sprung beds.
	var centre:Node3D=q.group(kit)
	var cover:MeshInstance3D=q.bezel(centre,LAND-.052*U,Vector3(.967,.096,2.863),.043,"linen/b74e34")
	for side in [-1.,1.]:
		q.beam(cover,Vector3(side*.425,.044,-1.357),Vector3(side*.425,.044,1.357),.018,"linen/ffd885")
	aerial.append(centre)
	for sign0 in [-1.,1.]:
		var foot:Node3D=q.group(kit,LAND+X*1.68*sign0)
		var panel:=_part(foot,"Bouncer",V3)
		panel.scale=Vector3(1.884,1.737,4.089)
		aerial.append(panel)
		var cradle:=_part(foot,"Springs",V3)
		cradle.scale=panel.scale
		var disk:Node3D=q.group(foot,-U*.91)
		_part(disk,"VaneCase",V3,1.882)
		var vanes:=_part(disk,"WindRotor",V3,1.882)
		windmills.append(vanes)
		for s in [-1.,1.]:
			q.beam(foot,Vector3(1.313*s,-.51,1.382),Vector3(.839*s,-.882,.836),.071,STEEL)
			q.beam(foot,Vector3(1.313*s,-.51,-1.382),Vector3(.839*s,-.882,-.836),.071,STEEL)
		q.truss(foot,-U*8.13,-U*1.961,X,.886,5)
		q.rod(foot,-U*1.817,1.144,.143,WAX)
	var hoop_specs:=[[Vector3(BRIDGE,9.95,-49.35),2.65],[Vector3(BRIDGE,14.88,-64.61),2.90]]
	for hs in hoop_specs:
		var hp:Node3D=q.group(kit,hs[0])
		var hr:float=hs[1]
		var r1:Node3D=q.ring(hp,V3,hr,.11,WAX,1.15)
		r1.rotation.x=PI*.5
		var r2:Node3D=q.ring(hp,V3,hr-.18,.045,"fff0b0",2.1)
		r2.rotation.x=PI*.5
		for bk in 12:
			var ba:=TAU*bk/12.
			q.ball(hp,Vector3(cos(ba)*hr,sin(ba)*hr,.09),Vector3.ONE*.115,"ffe694",2.4)
		var hl:OmniLight3D=q.light(hp,V3,"ffd77a",2.6,7.5)
		hoops.append(hp)
		hoop_lights.append(hl)
	# Open, wind-filled sails frame both flanks. The air lane stays clear.
	for sign0 in [-1.,1.]:
		for i in 3:
			var foot:=Vector3(15.13+sign0*(10.711+3.267*cos(i*3.621)),10.586+sin(i*2.98)*3.873,-45.2-i*12.13)
			if sign0<0 and i==2:foot.x-=5.42
			var inner=q.group(stat,foot)
			inner.rotation=Vector3(.177*sign0*i,.313*sign0,.127*sign0)
			var span:=Vector2(8.973,14.94)*(1.+.076*i)
			flag(inner,V3,span,3,"812e1f" if i%2 else "ffce83","bf7731" if i%2 else "8a2b18",.104,2.491)
			for k in [-1.,1.]:
				q.beam(inner,Vector3(-span.x*.54,span.y*.501*k,.0),Vector3(span.x*.54,span.y*.501*k,.0),.123,NAVY)
				for h in [-1.,1.]:
					var anchor:Vector3=inner.to_global(Vector3(span.x*.524*h,span.y*.5*k,.0))
					q.beam(stat,anchor,Vector3(anchor.x,26.105 if k>0. else -2.,anchor.z),.049,STEEL)
			q.rod(inner,V3,.183,span.y*1.21,NAVY)
	deck(END+Z*.25,Vector2(12.83,7.49))
	for s in [-1.,1.]:
		guard(END+X*s*6.283-Z*3.318,END+X*s*6.283+Z*3.653)
		guard(END+X*s*5.98-Z*3.319,END+X*s*1.817-Z*3.319,false)
		q.beam(stat,END+Vector3(s*6.3,-.118,-3.319),END+Vector3(s*6.3,16.79,-3.319),.091,WAX)
		q.beam(stat,END+Vector3(s*6.3,-.118,3.672),END+Vector3(s*6.3,16.79,3.672),.091,WAX)
		q.truss(stat,END+Vector3(s*6.205,-.556,3.672),END+Vector3(s*6.205,-.556,-3.54),U,.412,6)
	guard(END+Vector3(-6.27,0.,3.612),END+Vector3(6.27,0.,3.612),false)
	for z in [-3.3,3.6]:q.truss(stat,END+Vector3(-6.21,-.557,z),END+Vector3(6.21,-.557,z),U,.423,11)
	var opening:Node3D=q.group(stat,END-Z*3.431+U*2.368)
	far_gate=q.panel(opening,V3,Vector2(3.926,4.752),preload("open_sky.gdshader"))
	q.wall(opening,-Z*.134,Vector3(3.861,4.726,.257))
	for sign0 in [-1.,1.]:
		for j in [1.998,2.172]:
			q.bezel(opening,X*(sign0*j),Vector3(.165,4.985,.28),.04,NAVY if j>2 else WAX)
			q.beam(opening,X*(sign0*j)+U*2.54,Vector3(sign0*j,14.396,.0),.024,WAX)
		var pleat:=flag(opening,X*sign0*2.441,Vector2(.41,4.863),1,"862422","edbf72",.147,.191)
		pleat.rotation.z=.025*sign0
		for j in 11:q.ball(opening,Vector3(2.026*sign0,.407*(j-5),.174),Vector3.ONE*.058,"ffdc98",1.921)
	q.bezel(opening,U*2.478,Vector3(4.587,.282,.34),.049,WAX)
	q.bezel(opening,U*2.728,Vector3(4.762,.211,.372),.072,NAVY)
	q.beam(opening,Vector3(-2.344,2.564,.216),Vector3(2.344,2.564,.216),.051,RED)
	for j in 10:q.ball(opening,Vector3((j-4.5)*.378,2.435,.196),Vector3.ONE*.056,"ffdc91",1.896)
	q.light(opening,Z*.783,"8cceff",3.694,4.782)
	q.light(stat,END+Vector3(-3.873,1.441,-2.473),"ff8539",4.374,4.638,true)
	seat=_part(stat,"CanvasSeat",END+Vector3(-4.85,.007,-.84))
	seat.rotation.y=-2.417
	q.wall(stat,seat.position+U*.437,Vector3(.67,.87,.69))
	var box:=END+Vector3(-5.892,.01,-1.42)
	q.bezel(stat,box+U*.238,Vector3(.526,.481,.497),.031,PINE)
	for s in [-1.,1.]:q.bezel(stat,box+U*.254+X*.209*s,Vector3(.049,.528,.517),.021,STEEL)
	q.wall(stat,box+U*.237,Vector3(.542,.493,.517))
	_part(stat,"PaperCup",box+U*.482,1.263)
	q.pool(stat,seat.position+U*.007,Vector2(.536,.485),.61)

func _dress():
	# Two folded sail banners and a film leader flutter on the starboard wing.
	for s in [-1.,1.]:
		var rail:=END+Vector3(s*6.3,4.483,.177)
		q.line_between(stat,rail-Z*3.53,rail+Z*3.51,22,1.587,.026,"linen/4e352f",true)
		var pennant:=flag(stat,END+Vector3(s*6.3,2.97,-3.205),Vector2(.789,4.07),1 if s>0 else 2,"752d2e","db9745",.064,.215)
		pennant.rotation.y=PI*.5*s
		q.beam(stat,END+Vector3(s*6.3,5.036,-3.651),END+Vector3(s*6.3,5.036,-2.727),.035,WAX)
		for z in [-3.319,3.672]:
			var pin:=END+Vector3(s*6.3,16.79,z)
			q.beam(stat,pin,Vector3(22. if s>0. else 6.,26.11,pin.z),.051,STEEL)
			q.rod(stat,pin,.16,.22,WAX)
	# Air catches a handful of dust in the light over the director's chair.
	var dust:=GPUParticles3D.new()
	kit.add_child(dust)
	dust.position=END+Vector3(-2.,2.636,-.4)
	dust.amount=266
	dust.lifetime=9.12
	dust.preprocess=2.44
	dust.visibility_aabb=AABB(Vector3(-7.,-5.,-6.),Vector3(14.,10.,12.))
	var swirl:=ParticleProcessMaterial.new()
	swirl.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	swirl.emission_box_extents=Vector3(5.454,2.69,4.593)
	swirl.direction=Vector3(-1.,.036,.174)
	swirl.spread=51.
	swirl.gravity=Vector3(.007,-.011,.003)
	swirl.initial_velocity_min=.052
	swirl.initial_velocity_max=.326
	swirl.scale_min=.21
	swirl.scale_max=.97
	var curve:=Curve.new()
	for point in [Vector2(0,0),Vector2(.18,1.),Vector2(.78,1.),Vector2(1.,0)]:curve.add_point(point)
	var lift_curve:=CurveTexture.new()
	lift_curve.curve=curve
	swirl.scale_curve=lift_curve
	dust.process_material=swirl
	var mote:=QuadMesh.new()
	mote.size=Vector2(.027,.027)
	var grain:=StandardMaterial3D.new()
	grain.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	grain.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	grain.billboard_keep_scale=true
	grain.albedo_color=Color(1.,.674,.245,.428)
	grain.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	grain.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mote.material=grain
	dust.draw_pass_1=mote
	for j in 3:
		var x:=16.916+sin(1.463*j)*5.793
		var pos:=Vector3(x,24.695,-39.712-j*19.779)
		for end in [-1.,1.]:
			var tie:Vector3=pos+X*end*3.43
			q.beam(stat,tie,Vector3(tie.x,26.145,tie.z),.044,STEEL)
		q.truss(stat,pos-X*3.522,pos+X*3.522,U,.346,7)
		q.line_between(stat,pos-X*3.478,pos+X*3.478,12,1.276,.022,STEEL,true)
	# A runway of wire drops, lamp cages and working scenery below the walking level.
	for j in 6:
		var p:=Vector3(-4.48+6.14*j,.091,-41.762-4.041*fposmod(3.14*j,6.))
		var hull=q.model("Tug",stat,p)
		hull.scale=Vector3.ONE*(.907+.045*j)
		hull.rotation.y=.53*float(j)-2.55


func bridge_wind(weight:float):
	var spin:float=lerpf(1.165,.0,weight)
	bridge.rotation.x=spin
	for rope in returns:
		var pt:Vector3=bridge.to_global(rope[2])
		var node:MeshInstance3D=rope[1]
		var pin:Vector3=rope[0]
		node.position=(pt+pin)*.5
		node.scale.y=pin.distance_to(pt)
		node.quaternion=Quaternion(U,(pin-pt).normalized())

func turn(index:int,level:float):
	var rope:MeshInstance3D=posts[index]
	var p:Vector3=ROWS[index]
	var y:float=.206+level*4.329
	var weight:Node3D=weights[index]
	weight.position.y=p.y+4.687-y
	rope.position.y=p.y+4.687-y*.5
	rope.scale.y=y
	wheels[index].rotation.z=level*-14.812
	discs[index].position.z=p.z+.155-.078*level
	holds[index].light_color=Color("b2fff3") if level>.48 else Color("ffce61")
	holds[index].light_energy=1.04+maxf(.0,sin(level*PI))*4.472
	if index==0:
		handles[1].position.y=p.y+2.061+4.968*level
		handles[1].visible=level<.9999
	else:bridge_wind(level)
