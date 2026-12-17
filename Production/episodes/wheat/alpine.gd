extends RefCounted
# A sequinned winter set folded into the baggage platform. The slalom gates,
# piste, lift line and both actors share the one bent strip of snow.
const TRAIL:=[
	Vector3(.0,6.,.0),Vector3(.0,2.76,-17.246),Vector3(-7.22,-9.18,-49.44),
	Vector3(-21.98,-18.77,-79.275),Vector3(-15.618,-30.896,-109.92),
	Vector3(9.125,-38.356,-138.472),Vector3(21.385,-52.861,-174.22),
	Vector3(15.139,-63.75,-203.144),Vector3(-1.064,-71.241,-233.458),
	Vector3(-6.117,-85.17,-271.03),Vector3(7.936,-94.682,-310.04),
	Vector3(12.54,-98.994,-336.761),Vector3(11.893,-99.108,-381.04)]
const BUOYS:=[
	Vector2(21.,-.41),Vector2(44.,-3.218),Vector2(69.,2.811),
	Vector2(107.,3.111),Vector2(132.,-3.705),Vector2(166.,-2.832),
	Vector2(205.,3.813),Vector2(235.,-.719),Vector2(273.,-3.881),
	Vector2(314.,3.118),Vector2(345.,-.719)]
const LOGS:=[Vector3(88.,-.565,2.563),Vector3(191.,1.577,3.197),Vector3(255.,-.341,3.49)]
const END:=369.913
const STOCK:=Vector3(-6.248,.0,-3.687)
const SCARF:="b5345a"
const BLUE:="275985"
const CLARET:="592f5c"
const JADE:="56ccc9"
const CRUST:="a9cfe7"
const HUD_SNOW:="f8e6c4"
var rack:Node3D
var rack_lamps:Array[Node3D]=[]
var shed:Array=[]
var flags:Array=[]
var flakes:Array[Node3D]=[]
var line=preload("stunt_line.gd").new()
var sky:MeshInstance3D
var floor0:Node3D
var gate_glow:Node3D
var rack_skis:Node3D
var skis:Array=[]
var shadow:Array=[]
var root:Node3D
var snow_idx:=0
var shavings:Array[Node3D]=[]
var wood:SurfaceTool

func _ski(game,mount:Node3D,location:Vector3,dyed:String):
	var ski:=game.group(mount,location) as Node3D
	game.panel(ski,Vector3(.0,.027,.017),Vector3(.132,.051,1.715),.023,dyed,.263)
	for s in [-1.,1.]:
		game.b(ski,Vector3(.053*s,.054,.052),Vector3(.009,.007,1.621),game.MILK,.353)
		game.b(ski,Vector3(.0,.078,.171*s),Vector3(.147,.074,.069),game.BRASS)
	for j in 4:
		var t:=(j+.5)*.25
		var m:=Vector3(.0,.023+.128*t*t,.861+.286*t)
		var a:=game.b(ski,m,Vector3(.134-.064*t,.051,.093+.026*t),dyed,.319) as Node3D
		a.rotation.x=-atan(.929*t)
	game.star(ski,Vector3(.0,.066,.614),.054,game.GLOW,.483,.007,4).rotation.x=PI*.5
	game.b(ski,Vector3(.0,.059,-.733),Vector3(.118,.009,.102),game.GLOW,.381)
	game.batch(ski)
	return ski

func counter(game):
	rack=game.group(game.deck,STOCK)
	rack_lamps.clear()
	var back:=game.group(rack,Vector3(.161,.0,.0)) as Node3D
	back.rotation.y=PI-.43
	game.panel(back,Vector3(.06,.109,.0),Vector3(1.198,.203,1.221),.079,game.BRONZE)
	for s in [-1.,1.]:
		game.bar(back,Vector3(.471,0,.429*s),Vector3(.471,.722,.429*s),.091,game.BRASS)
		game.panel(back,Vector3(.062,.212,.432*s),Vector3(1.163,.08,.094),.034,game.MILK)
	game.bar(back,Vector3(.471,.691,-.509),Vector3(.471,.691,.509),.089,game.GLOW,.773)
	rack_skis=game.group(back,Vector3(-.016,.954,-.103))
	for s in [-1.,1.]:
		var ski:Node3D=_ski(game,rack_skis,Vector3(.0,.014,.182*s),SCARF if s>0. else BLUE)
		ski.rotation=Vector3(-1.116,s*.297,.241*s)
		ski.scale=Vector3(1.537,1.18,1.172)
	for i in 6:
		var p:=Vector3(-.511,.266,-.391+.159*i)
		game.oval(back,p,Vector3.ONE*.136,game.JET)
		var light:=game.star(back,p+Vector3.UP*.042,.08,game.MINT,1.303,.017,4) as Node3D
		light.rotation.x=-PI*.5
		rack_lamps.append(light)
	gate_glow=game.group(back,Vector3(-.434,.031,.0))
	for j in 30:
		var a:=j*TAU/30.
		var b:=(j+.593)*TAU/30.
		game.bar(gate_glow,Vector3(cos(a),0,sin(a))*.863,Vector3(cos(b),0,sin(b))*.863,.041,game.MINT,.886)
	# A large snowflake fastened flat to the floor reads from the balcony.
	var plate:=game.group(back,Vector3(-.993,.037,.0)) as Node3D
	for j in 6:
		var twig:=game.group(plate) as Node3D
		twig.rotation.y=TAU*j/6.
		game.bar(twig,Vector3.ZERO,Vector3(.0,.0,.371),.047,game.MILK,.751)
		for x in [-.094,.094]:game.bar(twig,Vector3(0,0,.171),Vector3(x,.0,.261),.043,game.MILK,.713)
	game.batch(gate_glow)
func update_counter(game,near:bool,best:int):
	if not is_instance_valid(rack):return
	gate_glow.visible=near
	gate_glow.rotation.y=game.age*1.141
	rack_skis.position.y=.956+.05*sin(game.age*2.812)
	for j in rack_lamps.size():rack_lamps[j].visible=j<best

func _surface(game):
	line.bake(TRAIL,3.151,.991)
	line.start()
	line.strip(-7.93,7.93,.0,.0,CRUST,19,"adcee7")
	for s in [-1.,1.]:
		line.strip(4.664*s,6.41*s,.009,.009,"a5bfde",9,"abc5df")
		line.strip(6.67*s,6.807*s,.029,.029,"377baa",1,"",.0,END)
		line.strip(6.839*s,6.928*s,.028,.028,"f5e2d0",1,"",.0,END)
		line.strip(7.663*s,9.176*s,.0,.693,"bedbf1",46,"c1dff2")
		line.strip(9.128*s,12.99*s,.689,1.275,"83a3cc",16,"96acd5")
		line.strip(12.91*s,24.879*s,1.267,-1.004,"6f8fbb",26,"7a99c5")
		line.strip(1.231*s,1.267*s,.025,.025,"8bb0d1",5,"a0bed9")
		line.strip(3.694*s,3.751*s,.023,.023,"91afd3",4,"adcde5")
		line.strip(7.018*s,7.293*s,.021,.021,"f8e48f",1,"",.0,END,3)
	var mesh:MeshInstance3D=line.finish(root)
	var paint:=ShaderMaterial.new()
	paint.shader=preload("powder.gdshader")
	mesh.material_override=paint
	sky=game.oval(root,Vector3.ZERO,Vector3.ONE*346.,game.INK)
	var atmosphere:=ShaderMaterial.new()
	atmosphere.shader=preload("winter.gdshader")
	sky.material_override=atmosphere
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _triangle(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	for p in [a,b,c]:
		wood.set_color(tint)
		wood.add_vertex(p)
func _cap(p:Vector3,height:float,r:float,dye:Array,offset:float):
	for j in 7:
		var a:=TAU*j/7.+offset
		var b:=a+TAU/7.
		var here:=p+Vector3(cos(a)*r,.078*r*sin(3.25*a),sin(a)*r)
		var there:=p+Vector3(cos(b)*r,.078*r*sin(3.25*b),sin(b)*r)
		var tip:=p+Vector3.UP*height
		var col:Color=dye[0] if j in [0,1,5] else dye[1] if j in [2,6] else dye[2]
		_triangle(here,there,tip,col)
func _pines(game):
	wood=SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green:=[]
	var white:=[]
	for c in ["1e4664","1b3156","122a4a"]:green.append(Color(c).srgb_to_linear())
	for c in ["c8eaec","89afe0","426591"]:white.append(Color(c).srgb_to_linear())
	var pine_count:=0
	for n in range(4,398,4):
		var world:Transform3D=line.frame(n)
		for s in [-1.,1.]:
			for i in 2:
				var x0:=sin(n*.317+s*5.9+i*4.7)
				if i==0 and n%33<7:continue
				var dist:float=10.416+1.176*x0+i*(7.43+3.765*sin(n*3.219))
				var center:=world*Vector3(.0,-.38,dist*s)
				var height:=2.562+1.873*(1.+x0)+1.871*i
				var width:float=height*(.196+.051*sin(n*4.16+i*2.673))
				for j in 3:
					var factor:=1.-j*.237
					var base:=center+Vector3.UP*(.096+.242*j)*height
					_cap(base,height*factor*.712,width*factor,green,n*.78)
					_cap(base+Vector3.UP*height*.061,height*factor*.754,width*factor*.963,white,n*.78)
				if pine_count%8==0:
					var pearl:=game.star(floor0,center+Vector3.UP*height*1.028,.231,game.GLOW,1.069,.069,4) as Node3D
					pearl.rotation.z=n*.947
				pine_count+=1
	var foliage:=StandardMaterial3D.new()
	foliage.vertex_color_use_as_albedo=true
	foliage.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	foliage.cull_mode=BaseMaterial3D.CULL_DISABLED
	wood.set_material(foliage)
	var forest:=MeshInstance3D.new()
	forest.mesh=wood.commit()
	floor0.add_child(forest)
	forest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lodge(game,t:Transform3D,tone:String,id:int):
	var hut:=game.group(floor0) as Node3D
	hut.transform=t
	game.b(hut,Vector3(.0,-1.427,.0),Vector3(6.08,5.72,5.375),game.STEEL)
	game.panel(hut,Vector3(.0,1.614,.0),Vector3(5.991,3.471,5.058),.091,tone,.141)
	game.prism(hut,PackedVector2Array([Vector2(-2.997,3.211),Vector2(.0,5.524),Vector2(2.997,3.211)]),5.087,tone,.236)
	for s in [-1.,1.]:
		game.b(hut,Vector3(s*1.706,4.301,.0),Vector3(4.472,.372,6.776),game.INK).rotation.z=-s*.613
		game.panel(hut,Vector3(s*1.769,4.516,.0),Vector3(4.549,.416,6.991),.119,CRUST,.261).rotation.z=-s*.613
		for j in 4:
			var p:=Vector3((j-1.5)*1.367,2.237,2.551*s)
			game.b(hut,p,Vector3(1.134,1.37,.094),CLARET)
			for k in [-1.,1.]:
				game.b(hut,p+Vector3(k*.242,.0,.05*s),Vector3(.41,1.169,.072),game.GLOW if (id+j)%3 else game.FOIL,1.218)
			game.b(hut,p+Vector3(.0,.0,.117*s),Vector3(1.038,.113,.092),tone)
			game.b(hut,p+Vector3(.0,-.732,.0),Vector3(1.254,.101,.279),CRUST,.37)
		for j in 9:
			var x:float=(j-4)*.792
			var bulb:=Vector3(x,5.48-absf(x)*.71,3.423*s)
			game.oval(hut,bulb,Vector3.ONE*.136,game.GLOW if j%2 else JADE,1.443)
		for j in 3:game.b(hut,Vector3(3.013*s,2.11,j*1.42-1.881),Vector3(.131,.89,1.172),game.GLOW,.935)
	game.b(hut,Vector3(-1.913,4.626,-.933),Vector3(.69,2.119,.71),SCARF)
	game.b(hut,Vector3(-1.913,5.673,-.933),Vector3(.788,.231,.897),CRUST)
	game.batch(hut)

func _course(game):
	for i in BUOYS.size():
		var p:Vector2=BUOYS[i]
		var frame:=line.frame(p.x) as Transform3D
		var gate:=game.group(floor0) as Node3D
		gate.transform=frame
		gate.position+=frame.basis.z*p.y
		var c:String=SCARF if i%2==0 else BLUE
		var banners:=[]
		for s in [-1.,1.]:
			var flag:=game.group(gate,Vector3(.0,.0,s*2.127)) as Node3D
			banners.append(flag)
			game.bar(flag,Vector3.ZERO,Vector3.UP*2.621,.078,c,.259)
			game.bar(flag,Vector3.UP*1.224,Vector3.UP*1.591,.096,game.MILK,.39)
			game.bar(flag,Vector3.ZERO,Vector3.UP*.197,.179,game.STEEL)
			game.oval(flag,Vector3.UP*2.594,Vector3.ONE*.163,game.GLOW,1.084)
			for j in 6:
				var a:=Vector3(.097*sin(j*.638),2.041-.041*sin(j*1.196),s*(.096+.146*j))
				var tile:=game.b(flag,a,Vector3(.059,.957-.061*j,.177),c,.414) as MeshInstance3D
				tile.rotation.z=.069*cos(j*.543)
				game.b(flag,a+Vector3(-.057,.181-.062*j,.0),Vector3(.038,.153,.168),game.MILK,.371)
			game.batch(flag)
		var line0:=game.b(gate,Vector3(.0,.024,.0),Vector3(.203,.036,4.221),c,.481) as MeshInstance3D
		var item:=game.star(gate,Vector3(.0,1.034,.0),.182,game.GLOW,1.083,.056,4) as Node3D
		item.rotation.y=-PI*.5
		flags.append([gate,banners,line0,item])
	for i in LOGS.size():
		var p:Vector3=LOGS[i]
		var hurdle:=game.group(floor0) as Node3D
		hurdle.transform=line.frame(p.x)
		hurdle.position+=hurdle.basis.z*p.y
		for s in [-1.,1.]:
			game.bar(hurdle,Vector3(.0,.0,p.z*s),Vector3(.0,.867,p.z*s),.119,CLARET,.24)
			game.oval(hurdle,Vector3(.0,.859,p.z*s),Vector3.ONE*.206,game.HOT,1.164)
		game.b(hurdle,Vector3(.0,.376,.0),Vector3(.377,.571,p.z*2.),SCARF,.338)
		for j in 14:
			var z:=p.z*((j+.5)/7.-1.)
			game.b(hurdle,Vector3(-.202,.387,z),Vector3(.066,.519,p.z*.062),game.MILK,.394).rotation.x=.334
		for j in 5:
			game.b(hurdle,Vector3(-.628-.53*j,.038,.0),Vector3(.216,.034,p.z*2.),SCARF,.156)
		var jewel:=game.star(hurdle,Vector3(.0,2.093,.0),.361,game.GLOW,1.377,.121,5) as Node3D
		jewel.rotation.y=-PI*.5
		shed.append([hurdle,jewel])
		game.batch(hurdle)
	for rank in [0,1]:
		var post:=game.group(floor0) as Node3D
		post.transform=line.frame(1.02 if rank==0 else END)
		for s in [-1.,1.]:
			game.bar(post,Vector3(.0,.0,6.911*s),Vector3(.0,5.173,6.911*s),.37,BLUE)
			for j in 6:game.b(post,Vector3(.0,.693*j+.312,6.911*s),Vector3(.391,.183,.391),game.MILK)
			game.star(post,Vector3(.0,5.551,6.91*s),.54,game.GLOW,1.39,.113,4).rotation.y=PI*.5
		game.b(post,Vector3(.0,4.977,.0),Vector3(.376,.618,14.367),SCARF,.252)
		for j in 23:
			game.b(post,Vector3(-.229,4.981,(j-11.)*.614),Vector3(.174,.531,.591),game.MILK if j%2 else BLUE,.31)
			if rank:
				for k in 2:game.b(post,Vector3(.587*k,.037,(j-11.)*.619),Vector3(.621,.057,.619),game.MILK if (k+j)%2 else game.JET,.202)
		game.batch(post)
	for j in 5:
		var t:Transform3D=line.frame(38.+j*71.)
		var dir:=1. if j%2 else -1.
		t.origin+=t.basis.z*13.851*dir
		t.basis=Basis(Vector3.UP,-dir*1.372+.472*sin(j*1.921))
		_lodge(game,t,["8e4f55","324873","526376"][j%3],j)
	var flagpole:=line.frame(END+7.54) as Transform3D
	for s in [-1.,1.]:
		var t:=flagpole
		t.origin+=t.basis.z*s*5.994
		t.basis=Basis(Vector3.UP,-s*.367)
		_lodge(game,t,"7d3748",2)

func _flurry(game):
	# Recycle a small, view-relative set of embroidered flakes.
	for j in 54:
		var pearl:=game.b(root,Vector3.ZERO,Vector3.ONE*(.011+.006*(j%5)),HUD_SNOW,1.043) as Node3D
		flakes.append(pearl)
	for j in 72:
		var plume:=game.oval(root,Vector3.ZERO,Vector3.ONE,CRUST,.512) as Node3D
		plume.hide()
		shavings.append(plume)
func weather(game,s:float,clock:float):
	sky.position=game.cam.position
	var t:=line.frame(s) as Transform3D
	for j in flakes.size():
		var p:=Vector3(fposmod(j*6.552-s,17.8)-4.,fposmod(j*2.134-clock*1.572,7.73)-.765,6.21*sin(j*137.913+clock*.237))
		flakes[j].position=t*p
		flakes[j].rotation=Vector3(.437,clock*1.814,j*.81+clock*1.06)
func spray(_game,p:Vector3,push:Vector3,clock:float):
	var flake:=shavings[snow_idx]
	snow_idx=(snow_idx+1)%shavings.size()
	flake.position=p
	flake.visible=true
	flake.scale=Vector3(1.,.88,1.54)*(.054+.039*(snow_idx%4))
	flake.set_meta("jump",Vector2(clock,.374))
	flake.set_meta("rush",push)
func drift(dt:float,clock:float):
	for n in shavings:
		if not n.visible:continue
		var t:Vector2=n.get_meta("jump")
		var v:=n.get_meta("rush") as Vector3
		var u:=clock-t.x
		if u>t.y:
			n.hide()
			continue
		n.position+=(v-Vector3.UP*u*9.1)*dt
		n.scale*=exp(-dt*4.26)

func _chairs(game):
	for i in 2:
		var at:=line.frame([65.,224.][i]) as Transform3D
		for s in [-1.,1.]:
			var p:Vector3=at.origin+at.basis.z*s*10.431
			game.truss(floor0,p,p+Vector3.UP*9.126,.453,BLUE)
			game.star(floor0,p+Vector3.UP*9.257,.548,game.GLOW,.938,.13,5)
		var c:=at.origin+Vector3.UP*8.729
		game.bar(floor0,c+at.basis.z*33.,c-at.basis.z*33.,.062,game.INK)
		for j in 5:
			var seat:=game.group(floor0) as Node3D
			seat.position=c+at.basis.z*(j*8.717-23.061)
			game.bar(seat,Vector3.ZERO,Vector3.DOWN*1.489,.073,game.BRASS)
			game.panel(seat,Vector3.DOWN*1.972,Vector3(1.661,1.476,1.447),.245,SCARF,.32)
			game.panel(seat,Vector3.DOWN*1.779,Vector3(1.698,.791,1.483),.226,game.JET,.36)
			for u in [-1.,1.]:
				for k in [-1.,1.]:
					game.b(seat,Vector3(.368*u,-1.782,.749*k),Vector3(.532,.429,.048),game.GLOW,.891)
			game.panel(seat,Vector3.DOWN*1.276,Vector3(1.701,.212,1.467),.093,CRUST,.45)
			game.batch(seat)
func mount(game):
	root=game.group(game)
	floor0=game.group(root)
	flags.clear()
	shed.clear()
	flakes.clear()
	shavings.clear()
	skis.clear()
	shadow.clear()
	snow_idx=0
	_surface(game)
	_pines(game)
	_course(game)
	_chairs(game)
	_flurry(game)
	for i in 2:
		var frame:=game.group(root) as Node3D
		for s in [-1.,1.]:
			_ski(game,frame,Vector3(.184*s,.0,.0),JADE if i else SCARF)
			var pole:=Vector3(.336*s,1.138,.349)
			var heel:=Vector3(.611*s,.058,-.563)
			game.bar(frame,pole,heel,.032,game.BRASS,.179)
			game.oval(frame,heel,Vector3(.123,.023,.125),game.JET)
			game.bar(frame,pole,pole+Vector3.UP*.083,.049,game.INK)
		skis.append(frame)
		var shadow0:=game.group(root) as Node3D
		game.soft(shadow0,Vector3(.0,.043,.0),Vector2(.828,1.753))
		shadow.append(shadow0)
	game.batch(floor0)
