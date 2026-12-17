extends "res://prologue/atelier.gd"
const Campus=preload("res://prologue/campus/pigment.gd")
# The long approach is physically attached to the familiar folding hall.
# All dimensions are metres. The golden rails are sightlines for the finder.
const April=preload("res://prologue/joinery.gd")
const MINT="569893"
const WHITE="fff7e8"
const PETAL="d36389"
const PINE="1f5363"
const HONEY="dc9e51"
const START=Vector3(0,.06,-104.7)
# A single hidden amp below the approach to the camera bridge.
const MUSIC_BAY=Vector3(-1.,-1.86,-74.49)
const BAY_REAR:=-75.55
var a
var set_root:Node3D
var trellis:Node3D
var bands:Node3D
var hour:Node3D
var minute:Node3D
var weather:=RandomNumberGenerator.new()
var crown:Mesh
var trees:=0
var glass:=ShaderMaterial.new()
var choir:ShaderMaterial
var flags:=[]
var lens_on:=false
var clock:=0.
var blossoms:=[]
var key:=0
var mark:=0
var lift:=0.
var wing:Node3D
var rising:Node3D
var petals_mesh:Mesh
var was_high:=false
var took_span:=false
var terrace

func build(academy):
	a=academy
	glass.shader=preload("res://prologue/campus_glass.gdshader")
	glass.set_shader_parameter("outside",true)
	g=a.g
	weather.seed=128805
	set_root=group(self,Vector3.ZERO,"Orchard")
	_road()
	_tower(Vector3(18.7,-9.,-49.9))
	for side in [-1.,1.]:
		for i in range(6):
			var p=Vector3(side*(6.1+weather.randf_range(.1,1.75)),.28 if i in [1,2,3,4] else -.38,-102.+11.15*i)
			if side>0. and i==3:p.x=9.761
			bloom(group(set_root,p),1.14+.23*sin(i*2.41+side))
		for j in range(4):
			var p=Vector3(side*(21.+weather.randf_range(1.,17.)),-7.33+11.7*cos(j*3.6+side),-102.+j*22.42)
			if side>0. and j==2:continue
			if side>0. and j==3:p.z+=14.971
			_classroom(p,2+j%3)
		for i in 6:
			a._tower(Vector3(side*weather.randf_range(43.,62.),weather.randf_range(-20.,5.),-116.+i*12.1),weather.randf_range(3.,6.),true)
	batch(set_root)

func _deck(x:float,z0:float,z1:float,w:float,h:float,edge:bool=false):
	var at=Vector3(x,h,(z1+z0)*.5)
	var d=z1-z0
	box(set_root,at-Vector3.UP*.132,Vector3(w,.264,d),"f2d5a8",true).material_override=Campus.varnish("terrazzo")
	box(set_root,at-Vector3.UP*.461,Vector3(w-.19,.393,d-.124),WHITE)
	box(set_root,at-Vector3.UP*.673,Vector3(w-.36,.066,d-.27),MINT)
	for side in [-1.,1.]:
		box(set_root,at+Vector3(side*(w*.5-.102),.006,0),Vector3(.121,.009,d-.028),PINE)
		box(set_root,at+Vector3(side*(w*.5-.194),.007,0),Vector3(.029,.01,d-.033),HONEY,false,.21)
		if edge:
			if z0==-57. and side>0.:
				_rail(3.98,z0,-54.431,h)
				_rail(3.98,-51.336,z1,h)
			else:_rail(x+side*(w*.5-.02),z0,z1,h)
	for k in range(floori(d/3.66)):
		var z=z0+1.1+k*3.66
		for side in [-1.,1.]:
			box(set_root,Vector3(x+.093*side,h+.011,z),Vector3(.221,.012,.063),WHITE,false,.2).rotation.y=side*.589

func _rail(x:float,z0:float,z1:float,h:float):
	var depth:=z1-z0
	var P:=Vector3(x,h,(z1+z0)*.5)
	wall(set_root,P+Vector3.UP*.48,Vector3(.146,.969,depth))
	var total=maxi(1,roundi(depth/1.54))
	for i in total:
		var mark0=Vector3(x,h,z0+depth*(i+.5)/total)
		var rail=April.put(set_root,"Handrail",mark0)
		rail.scale.z=depth/(1.54*total)
		rail.visibility_range_end=47.
func _incline(x:float,width:float,from_z:float,to_z:float,h0:float,h1:float):
	var n=group(set_root,Vector3(x,.5*(h0+h1),.5*(from_z+to_z)))
	n.rotation.x=-atan2(h1-h0,to_z-from_z)
	var len0=Vector2(h1-h0,to_z-from_z).length()
	box(n,Vector3.DOWN*.094,Vector3(width,.19,len0+.032),"d8a478",true).material_override=Campus.varnish("strips")
	for side in [-1.,1.]:
		box(n,Vector3(side*(width*.5-.057),.009,0),Vector3(.091,.012,len0),WHITE)
		beam(n,Vector3(side*(width*.5-.089),-.19,-len0*.48),Vector3(side*(width*.5-.089),-.19,len0*.48),.079,MINT)

func _road():
	_deck(0.,-109.,-96.,8.,0.,true)
	_deck(0.,-96.,-88.,8.,0.)
	_deck(0.,-88.,-80.,8.,.73)
	_deck(0.,-80.,-73.,8.,1.44)
	# The left strip is a continuous walking alternative to the two risers.
	_incline(-2.71,2.42,-94.,-88.,.003,.732)
	_incline(-2.71,2.42,-86.,-80.,.731,1.442)
	for delta in [0.,8.]:
		var z=-88.+delta
		var y=.73 if delta<1. else 1.44
		_rail(-3.93,z-8.,z-6.,y-.73)
		_rail(3.93,z-8.,z,y-.73)
		for j in 12:
			var p=Vector3(-1.296+j*.454,y-.328,z-.076)
			box(set_root,p,Vector3(.423,.578,.133),MINT if j%3 else PINE)
			box(set_root,p+Vector3.UP*.295,Vector3(.433,.053,.154),"metal/e0a26a")
			if j%3==2:
				rod(set_root,p+Vector3.FORWARD*.071,.098,.027,WHITE,.22).rotation.x=PI*.5
				box(set_root,p+Vector3.FORWARD*.095,Vector3(.082,.083,.013),PETAL).rotation.z=PI*.25
		for i in 3:
			for sign0 in [-1.,1.]:
				box(set_root,Vector3(.176*sign0,y-.698,z-1.337+.321*i),Vector3(.441,.018,.089),PETAL,false,.31).rotation.y=sign0*.596
	# A row of hinged camera slates is seen edge-on from the normal world.
	# The far side has a second, evergreen route that cannot be lost by lowering the camera.
	_deck(3.,-73.,-65.,2.,1.44)
	_deck(3.,-65.,-57.,2.,1.44)
	_rail(3.94,-73.,-69.391,1.44)
	_rail(3.94,-66.39,-57.,1.44)
	_deck(5.104,-69.475,-66.301,2.209,1.44)
	_rail(6.124,-69.459,-66.316,1.44)
	_deck(0.,-57.,-51.,8.,1.44,true)
	trellis=group(self,Vector3(0,1.44,-65.),"ViewBridge")
	bands=group(self,Vector3(0,1.44,-65.),"Unexposed")
	for i in 8:
		var p=Vector3(-.68,-.101,i*2.-7.)
		box(trellis,p,Vector3(3.45,.2,1.992),"oak/edc998",true)
		for side in [-1.,1.]:
			var q=p+Vector3(side*1.596,.115,0.)
			box(trellis,q,Vector3(.127,.018,1.971),"d97a79",false,.43)
			for j in 4:box(bands,q+Vector3(0,.053,.47*j-.702),Vector3(.075,.018,.249),WHITE,false,.87)
		for j in 5:box(trellis,p+Vector3(.14*j-.301,.118,-.712),Vector3(.074,.014,.257),MINT)
	g.active(trellis,false)
	for z in [-73.3,-56.7]:
		for x in [-2.24,.88]:
			April.put(set_root,"Finder",Vector3(x,1.449,z))
	_incline(0.,7.99,-51.,-39.,1.44,0.)
	for side in [-1.,1.]:
		for i in 8:
			var z=(i+.5)*1.5
			var section=April.put(set_root,"Handrail",Vector3(side*3.947,1.44-.12*z,-51.+z))
			section.rotation.x=atan(.12)
			section.scale.z=1.51075/1.54
		var rail=group(set_root,Vector3(side*3.94,1.2,-45.))
		rail.rotation.x=atan(.12)
		wall(rail,Vector3.ZERO,Vector3(.124,.972,12.086))
	# The lower landing now continues under the first platform. Its far end
	# is reachable even without the lens, with the same ramp back to daylight.
	_deck(-1.,BAY_REAR,-57.04,5.99,MUSIC_BAY.y)
	_incline(-1.,3.65,-67.26,-57.02,MUSIC_BAY.y,1.453)
	_listening_bay()
	for z in [-106.,-80.,-55.2]:
		var y:float=0 if z< -90. else 1.44
		var n=group(set_root,Vector3(0,y,z))
		for side in [-1.,1.]:
			var p=Vector3(3.89*side,0,0)
			a._column(n,p,4.24)
		a._arch(Vector3(0,4.158+y,z))
	# On the rear of the landing a fabric sail still ripples underfoot.
	for step in 13:
		var tuft=box(set_root,Vector3(-2.64+step*.44,.06,-107.25),Vector3(.432,.082,3.32),"linen/fff7ea" if step%2 else "linen/f0e5de")
		tuft.rotation.z=.113 if step%2 else -.113
	for side in [-1.,1.]:
		box(set_root,Vector3(side*2.44,.134,-107.25),Vector3(.126,.014,3.37),PETAL)

func _listening_bay():
	var y:=MUSIC_BAY.y
	var back:=BAY_REAR+.17
	var w:=5.99
	wall(set_root,Vector3(-1.,y+.478,back),Vector3(w,.955,.122))
	for i in 4:
		var rail:=April.put(set_root,"Handrail",Vector3(-1.+(i-1.5)*w*.25,y,back),PI*.5)
		rail.scale.z=w*.25/1.54
	for side in [-1.,1.]:
		_rail(-1.+side*2.929,BAY_REAR+.32,-72.76,y)
		var x:float=MUSIC_BAY.x+side*1.933
		# Frame the case rather than closing the horizon. The undersurface of
		# the upper landing is 2.594 m above this deck.
		var pillar:=April.put(set_root,"Pillar",Vector3(x,y,-73.51))
		pillar.scale=Vector3(.82,2.594/4.223,.82)
		var at:=Vector3(x-side*.686,y+2.216,-73.51)
		April.put(set_root,"DropLamp",at)
		wall(set_root,Vector3(x,y+1.216,-73.51),Vector3(.426,2.43,.426))
		var lantern:=OmniLight3D.new()
		lantern.position=at+Vector3.DOWN*.141
		lantern.light_color=Color("ffdb9f")
		lantern.light_energy=1.163
		lantern.light_specular=.36
		lantern.omni_range=2.875
		lantern.shadow_enabled=false
		set_root.add_child(lantern)
	wall(set_root,MUSIC_BAY+Vector3.UP*.571,Vector3(.811,1.142,.474))

func _tower(center:Vector3):
	var base=group(set_root,center)
	base.rotation.y=-2.743
	April.put(base,"BellTower")
	var face=group(base,Vector3(0,19.,5.466))
	April.put(face,"Dial")
	minute=group(face)
	hour=group(face)
	April.put(hour,"Hour",Vector3(0.,0.,.433))
	April.put(minute,"Minute",Vector3(0.,0.,.762))
	terrace=preload("res://prologue/sunrise_clock.gd").new()
	add_child(terrace)
	terrace.fit(self,base,face)

func _classroom(at:Vector3,levels:int):
	var root=group(set_root,at)
	root.rotation.y=PI*.5*signf(-at.x)
	box(root,Vector3(0,-.682,0),Vector3(25.2,1.27,9.),MINT)
	box(root,Vector3(0,levels*3.76+.321,0),Vector3(25.54,.49,9.),PINE)
	for i in levels:
		var y=i*3.76
		box(root,Vector3(0,y+1.872,-.32),Vector3(23.72,3.742,6.49),WHITE).material_override=Campus.varnish("wall")
		box(root,Vector3(0,y+.12,0),Vector3(24.8,.28,8.81),WHITE).material_override=Campus.varnish("wall")
		box(root,Vector3(0,y+.984,4.18),Vector3(24.,.13,.14),HONEY)
		for j in 12:
			var x=(j-5.5)*1.956
			box(root,Vector3(x,y+2.,3.023),Vector3(1.57,2.568,.314),"6e9cbf").material_override=glass
			for h0 in [.634,3.312]:box(root,Vector3(x,y+h0,3.19),Vector3(1.731,.103,.35),WHITE)
			box(root,Vector3(x,y+2.764,3.188),Vector3(1.588,.047,.072),WHITE)
			if (i+j)%5==0:
				var blossom0=group(root,Vector3(x,y+.733,3.32))
				bezel(blossom0,Vector3.ZERO,Vector3(1.31,.328,.492),.083,"oak/a46450")
				for n in 6:
					var pt=Vector3(n*.204-.521,weather.randf_range(.283,.417),.092)
					ball(blossom0,pt,Vector3(.198,.151,.198),PINE)
					ball(blossom0,pt+Vector3(.02,.121,.013),Vector3(.111,.137,.123),PETAL if n%3 else WHITE)
			box(root,Vector3(x,y+2.,3.19),Vector3(.085,2.526,.107),WHITE)
			box(root,Vector3(x+.802,y+1.866,4.163),Vector3(.168,3.74,.141),MINT)
			for k in 3:box(root,Vector3(x-.636+k*.455,y+.64,4.186),Vector3(.059,.691,.063),PINE)
	for j in range(5):
		rod(root,Vector3((j-2)*4.5,-2,0),.071,weather.randf_range(3.,10.),PINE)

func bloom(tree:Node3D,scale0:=1.):
	var f:float=scale0
	var wood=April.put(tree,"Sakura")
	wood.scale=Vector3.ONE*f
	wood.visibility_range_end=71.
	wood.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree.rotation.y=sin(1.78*trees)*2.71
	if not crown:
		var quad=QuadMesh.new()
		quad.size=Vector2.ONE
		crown=quad
		choir=ShaderMaterial.new()
		choir.shader=preload("res://prologue/bloom.gdshader")
		var pigment=preload("res://set/reel_stock.gd").texture("res://prologue/campus/Suzume.png")
		choir.set_shader_parameter("blossom",pigment)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=crown
	var bunch=19
	mm.instance_count=12*5*bunch
	var group0=MultiMeshInstance3D.new()
	group0.material_override=choir
	group0.multimesh=mm
	group0.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group0.extra_cull_margin=.629
	tree.add_child(group0)
	for i in 12:
		var angle=i*2.399
		var radius=1.473+.619*sin(i*.31+.62)
		var end=Vector3(radius*cos(angle),2.018+.206*i+.119*cos(angle*1.23),radius*sin(angle))
		for j in 5:
			var facing=angle+1.311*j
			var center=end+Vector3(.734*cos(facing),.093+.138*j+.093*cos(facing*1.81),.734*sin(facing))
			for k in bunch:
				var b=weather.randf_range(-1.,1.)
				var h=weather.randf_range(.0,TAU)
				var r=sqrt(1.-b*b)
				var normal=Vector3(cos(h)*r,b,sin(h)*r)
				var offset=normal*Vector3(.811,.546,.811)*pow(weather.randf(),.46)
				var at=(center+offset)*f
				var diameter=f*weather.randf_range(.34,.667)
				var id=(i*5+j)*bunch+k
				mm.set_instance_transform(id,Transform3D(Basis.from_scale(Vector3.ONE*diameter),at))
				mm.set_instance_custom_data(id,Color(normal.x*.5+.5,normal.y*.5+.5,normal.z*.5+.5,weather.randf()))
	trees+=1

func tick(dt:float,p:Vector3):
	clock+=dt
	minute.rotation.z=-.77-.13*clock
	hour.rotation.z=1.13-.011*clock
	if p.z> -35.:return
	terrace.tick(p)
	if g.lens!=lens_on:
		lens_on=g.lens
		g.active(trellis,lens_on)
		bands.visible=not lens_on
	if p.z> -73. and p.z< -57. and p.x<1.31:
		if g.lens and p.y>1.23 and not took_span:
			took_span=true
			g.sfx("rail")
		elif p.y<.45 and p.z< -61.:
			if not was_high:g.sfx("paper")
			was_high=true
	if not g.player.is_on_floor():return
	if p.z> -77.5 and p.z< -72.8 and mark==0:
		mark=1
		g.save_point(Vector3(.0,1.497,-76.55),PI)
	if p.z> -56.83 and p.z< -51.12 and mark<2:
		mark=2
		g.save_point(Vector3(.0,1.5,-55.11),PI)
		if took_span and not was_high:g.flag("sky_rail")
	if p.z> -39.1 and p.z< -35.2 and mark<3:
		mark=3
		g.save_point(Vector3(0,.052,-36.95),PI)

