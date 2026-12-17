extends RefCounted
# The last loggia is continuous with the apron. Everything inside this
# resource is measured from the back of the grand drape, including sight
# tests, the traverse behind the drinks bar, and the end of the two stairs.
const Art=preload("res://prologue/joinery.gd")
const Stock=preload("res://set/reel_stock.gd")
const Silk=preload("res://episodes/gala/palace/silk.gd")
const Hotel=preload("res://episodes/gala/hotel.gd")
const Exposure=preload("res://set/lighting.gd")
const CASE="res://episodes/gala/palace/Intrada.case"
const COSTUME="res://episodes/gala/palace/Pierrot.case"
const PROP="res://episodes/gala/court_prop.glb"
const ORIGIN=Vector3(.0,1.292,-150.)
const LEFT=1
const SCENERY=1<<14
const SPOT=1<<15
const ALLY=1<<16
const AXIS:=12.96
const LANDING:=4.86
const FLIGHT:=8.64
const ROOM:=30.
const BACK:=-33.4
const FRONT:=-3.4
var g
var hall:Node3D
var gates:=[]
var lamps:=[]
var vase:=[]
var drops:=[]
var stock:={}
var shade:={}
var filigree:Array[ShaderMaterial]=[]
var pool:SpotLight3D
var exit_light:OmniLight3D
var agents:Node3D
var scenery:Node3D
var shards:Node3D
var prop:PackedScene
var handoff=preload("res://episodes/gala/proscenium.gd").new()
var lock_factor:=.0
var resonance:=.0
var refrains:Array[OmniLight3D]=[]
var _hot:=false

static func V(x:float,y:float,z:float)->Vector3:return Vector3(x,y,z)

func _paint(m:StandardMaterial3D)->Material:
	var name0=m.resource_name.get_slice(".",0)
	if shade.has(name0):return shade[name0]
	var dye:Color=m.albedo_color
	var finish:Material
	match name0:
		"glass":finish=g.level_two._die("Prism",m)
		"slate":finish=g.level_two._die("TerraceStone",m)
		"ebony","walnut":finish=Silk.dyed("oak",dye)
		"onyx","denim","claret","plum","satin","garnet":finish=Silk.dyed("velvet",dye)
		"porcelain":
			finish=Silk.dyed("ceramic",dye)
			if m.resource_name.begins_with("porcelain"):
				finish=finish.duplicate()
				finish.set_shader_parameter("candle",.291)
		"signal","citrine","ruby":
			var bead=m.duplicate()
			if name0=="ruby":bead.albedo_color=Color("ff3f1e")
			bead.emission_enabled=true
			bead.emission=Color("ff2c12" if name0=="ruby" else ("ff9736" if name0=="citrine" else "ffcc81"))
			bead.emission_energy_multiplier=2.711 if name0=="ruby" else (1.173 if name0=="citrine" else 4.1)
			bead.clearcoat_enabled=true
			bead.clearcoat=.42
			finish=bead
		_:finish=Silk.dyed("metal",dye)
	shade[name0]=finish
	return finish

func _stock(file:String):
	var source=Stock.model(file)
	for n in source.find_children("*","MeshInstance3D",true,false):
		var geo:Mesh=n.mesh
		for i in geo.get_surface_count():
			var m=geo.surface_get_material(i)
			if m is StandardMaterial3D:geo.surface_set_material(i,_paint(m))
		stock[n.name]=geo
	source.free()

func piece(parent:Node3D,id:String,p:=Vector3.ZERO,turn:=.0)->MeshInstance3D:
	var mesh=MeshInstance3D.new()
	mesh.name=id
	mesh.mesh=stock[id]
	parent.add_child(mesh)
	mesh.position=p
	mesh.rotation.y=turn
	return mesh

func mount(game):
	g=game
	hall=g.group(g.root,ORIGIN)
	hall.name="LOrangerie"
	hall.hide()
	_stock(CASE)
	_stock(COSTUME)
	# The conductor is unique in the second reprise. Reserve her three
	# enamel inlays here, using the same plated finish as the hall.
	for j in 3:
		var enamel:ShaderMaterial=Silk.dyed("metal",Color("ffb069")).duplicate()
		enamel.set_shader_parameter("candle",.241)
		filigree.append(enamel)
	var model=Stock.model(PROP,true)
	prop=PackedScene.new()
	prop.pack(model)
	model.free()
	agents=g.group(hall)
	agents.name="Liveries"
	shards=g.group(hall)
	shards.name="Confetti"
	scenery=g.group(hall)
	scenery.name="Sleeper"
	_architecture()
	_service()
	for row in vase:
		var lamp=g._lamp(row[0],Vector3(.231,.741,.32),"ffd483",1.964,.0)
		lamp.light_specular=.83
		lamp.light_volumetric_fog_energy=.06
		refrains.append(lamp)
	_lighting()
	handoff.mount(self)
	reset()

func _architecture():
	var a=g.level_two
	var floor0=g._wall(hall,V(0,-.188,(FRONT+BACK)*.5),V(29.26,.376,ROOM),0,true)
	floor0.material_override=g.spectacle.floor_finish
	Art.solid(hall,V(0,14.542,(FRONT+BACK)*.5),V(29.42,.182,ROOM))
	for j in 5:
		var z=FRONT-3.-6.*j
		a._m(hall,"Oriflamme",V(0,0,z))
		for side in [-1.,1.]:
			a._m(hall,"Lisieux",V(side*14.57,0,z),-side*PI/2.)
			if j%2==1:g._lamp(hall,V(side*13.06,6.18,z),"ed9563",5.674,2.037)
	var start=FRONT-.357
	var span=start-BACK-FLIGHT
	for side in [-1.,1.]:
		var x=side*AXIS
		Art.solid(hall,V(side*14.768,7.3,(FRONT+BACK)*.5),V(.416,14.7,ROOM))
		a._m(hall,"Marche",V(x,0,start),.0,V(side,1,1))
		for j in 6:
			a._m(hall,"Tribune",V(x,LANDING,start-FLIGHT-j*span/6.),.0,V(side,1,span/20.22))
		var middle=(start-FLIGHT+BACK)*.5
		Art.solid(hall,V(x,LANDING-.187,middle),V(3.12,.375,span+.064))
		Art.solid(hall,V(side*11.667,2.194,middle),V(.114,4.419,span))
		Art.solid(hall,V(side*11.473,5.331,middle),V(.091,.944,span))
		var run=Vector2(LANDING,FLIGHT).length()
		var pitch=atan2(LANDING,FLIGHT)
		var center=V(x,LANDING*.5+.067,start-FLIGHT*.5)
		var step=Art.solid(hall,center-Vector3.UP.rotated(Vector3.RIGHT,pitch)*.098,V(2.97,.196,run+.026))
		step.rotation.x=pitch
		var rail=Art.solid(hall,V(side*11.652,center.y+.423,center.z),V(.156,.93,run+.034))
		rail.rotation.x=pitch
		Art.solid(hall,V(side*11.66,LANDING*.25,center.z-FLIGHT*.25),V(.16,LANDING*.5,FLIGHT*.5))
	for z in [BACK,FRONT]:
		a._m(hall,"Vespers",V(.0,.0,z),PI if z==FRONT else .0)
		Art.solid(hall,V(0,10.783,z),V(29.32,7.414,.251))
	# The wings either side of the proscenium do not lead behind the set.
	for side in [-1.,1.]:
		Art.solid(hall,V(side*9.01,3.58,FRONT),V(11.08,7.16,.31))
		g._art(hall,"Cabana",V(side*8.723,.0,FRONT-.351),PI).scale=V(3.881,1.894,.91)
		var door=g.group(hall,V(side*1.754,.0,BACK+.166))
		g._art(door,"Cabana",Vector3.ZERO,.0,.0).scale=V(1.442,1.681,.745)
		Art.solid(door,V(0,2.939,0),V(3.62,5.942,.311))
		gates.append(door)
	# The two staggered galleries can be entered from either side of a bar.
	for row in [[3.74,-8.88],[7.86,-13.49],[3.74,-18.74],[7.86,-23.98],[3.74,-28.71]]:
		for side in [-1.,1.]:
			var footing=g.group(hall,V(row[0]*side,0,row[1]))
			piece(footing,"Ogive")
			var post=g._art(footing,"Column",V(0,4.,0),0.,.0)
			post.scale=V(1.136,1.402,1.136)
			var tube=StaticBody3D.new()
			var bit=CollisionShape3D.new()
			var shape=CylinderShape3D.new()
			shape.height=13.84
			shape.radius=.468
			bit.shape=shape
			tube.add_child(bit)
			footing.add_child(tube)
			tube.position.y=6.928
			Hotel.footprint(footing,V(.0,.009,.0),Vector2(2.186,2.281),true)
			if row[0]>5.:
				g._sconce(footing,V(-side*.412,2.682,.0),-side*PI*.5)
			else:g._sconce(footing,V(.0,2.529,.453))

static func area(root:Node3D,at:Vector3,span:Vector3,layer:int,kind:String,who:int,sphere:=false)->Area3D:
	var region=Area3D.new()
	region.collision_layer=layer
	region.collision_mask=0
	region.monitoring=false
	region.monitorable=false
	region.input_ray_pickable=false
	region.set_meta("kind",kind)
	region.set_meta("slot",who)
	var shape=CollisionShape3D.new()
	if sphere:
		var orb=SphereShape3D.new()
		orb.radius=span.x*.5
		shape.shape=orb
	else:
		var cube=BoxShape3D.new()
		cube.size=span
		shape.shape=cube
	region.add_child(shape)
	root.add_child(region)
	region.position=at
	return region

func _service():
	for side in [-1.,1.]:
		for p in [V(6.58*side,0,-8.2),V(2.976*side,0,-14.763),V(7.382*side,0,-18.17),V(3.848*side,0,-23.11),V(8.731*side,0,-28.111)]:
			_server(p,side*(.23 if p.z< -21. else -.084),absf(p.x)>4. and p.z> -24.,p.z< -13. and p.z> -24.)
		for p in [V(9.902*side,0,-10.457),V(9.654*side,.0,-20.57),V(1.442*side,0,-17.86)]:
			var item=piece(scenery,"Carafe",p)
			var shape=area(item,V(.0,.442,.0),V(.39,.907,.39),SCENERY,"carafe",vase.size())
			vase.append([item,shape,false])
		for p in [V(11.143*side,.0,-6.285),V(10.145*side,0,-25.655)]:
			var plinth=g._art(hall,"Plinth",p,side*1.533)
			g._art(plinth,"Swan",V(0,2.194,0),side*1.843).scale=Vector3.ONE*.821
			Art.solid(hall,p+V(0,.982,0),V(1.31,1.956,1.31))
		_lustre(V(side*5.82,4.821,-13.514),.984)
	_server(V(0,0,-6.185),.0,false,false)
	_lustre(V(.0,5.634,-25.382),1.356)
	exit_light=g._lamp(hall,V(0,3.105,BACK+1.152),"dfedff",5.4,4.9)

func _server(p:Vector3,spin:float,marble:bool,trick:bool):
	var counter=piece(hall,"Parapet" if marble else "Credence",p,spin)
	if not marble:counter.set_instance_shader_parameter("worn_lip",1.)
	var h=1.124 if marble else 1.088
	Art.solid(counter,V(0,h*.5,0),V(3.04 if marble else 2.704,h,.705 if marble else .826))
	Hotel.footprint(counter,V(.0,.011,.0),Vector2(4.113,1.871),true)
	if trick:
		var group=piece(counter,"Coupes",V(-signf(p.x)*.827,h,0))
		var shape=area(group,V(.0,.313,.0),V(.567,.641,.56),SCENERY,"glass",vase.size())
		vase.append([group,shape,false])
	var lamps0=piece(counter,"Sisters",V(signf(p.x)*1.086 if p.x!=0 else -1.064,h,0))
	lamps0.scale=Vector3.ONE*.65
	g._lamp(counter,lamps0.position+V(.0,.672,.0),"ffbf67",2.449,.821)

func _lustre(p:Vector3,r:float):
	var link=g.group(scenery,V(p.x,p.y+1.412*r+.16,p.z))
	var chain=piece(link,"Pendant")
	var shape=area(link,V(0,0,0),V(.52,.57,.52),SCENERY,"link",drops.size())
	var stick=piece(scenery,"Chain",link.position+V(0,.191,0))
	var span=14.617-stick.position.y
	for i in 8:
		var span_link=stick if i==0 else piece(scenery,"Chain",stick.position+Vector3.UP*(span*i/8.))
		span_link.scale.y=span/8.
	var jeweler=g._lamp(link,V(.05,.112,.184),"ff5b31",1.437,2.371)
	var n=g._art(scenery,"Chandelier",p,.0,.0)
	n.scale=Vector3.ONE*r
	var crown=g._lamp(n,V(.0,-.328,.0),"ffad59",7.097,5.379)
	g.spectacle.fixture(n)
	var marker=area(n,V(0,.569,0),V(.39,1.67,.39),SCENERY,"link",drops.size())
	drops.append([link,shape,n,p,r,-1.,marker,crown,jeweler])

func _lighting():
	Exposure.zone(hall,V(0,7.244,-18.43),V(29.19,14.38,30.1),true,.534,V(.011,-4.776,.047))
	for side in [-1.,1.]:
		var begin=V(13.802*side,12.42,-18.84)
		var end=V(-1.67*side,.07,-8.16)
		var shaft=g.spectacle._beam(hall,1.22,2.86,"7aa7fc",.059)
		g.spectacle._span(shaft,begin,end)
		g.level_two._shaft(hall,begin,end,false)
		g._key(hall,V(side*5.743,8.711,-22.062),V(side*11.921,5.894,-21.671),34.,6.812,"f9c383")
		g._key(hall,V(-side*7.174,9.4,-6.926),V(-side*2.54,1.231,-15.413),27.,6.174,"9bc2ff")
		g._lamp(hall,V(side*8.227,8.394,-31.12),"d38b69",8.114,3.762)
	g.level_two._shaft(hall,V(0,12.72,-32.612),V(2.678,.084,-14.214),true)
	pool=g.spectacle._pool(hall,V(-2.145,10.621,-20.421),V(0,.717,-25.42),18.89,"ffd68a",11.641)
	pool.hide()

func resonate():
	resonance=2.411

func chorus(dt:float):
	if resonance<=.0:return
	resonance=maxf(.0,resonance-dt)
	var envelope:=smoothstep(.0,.524,resonance)*(1.-smoothstep(2.211,2.411,resonance))
	var tip:=envelope*(.77 if g.host.controls.prefs.reduced else (.641+.359*sin(resonance*6.77)))
	for lamp in refrains:lamp.light_energy=tip*4.789
	for link in drops:link[8].light_energy=2.371+tip*4.7

func reset():
	resonance=.0
	for lamp in refrains:lamp.light_energy=.0
	for link in drops:link[8].light_energy=2.371
	for p in vase:
		p[2]=false
		p[0].show()
		p[1].collision_layer=SCENERY
	for d in drops:
		d[0].show()
		d[1].collision_layer=SCENERY
		d[2].show()
		d[2].position=d[3]
		d[2].rotation=Vector3.ZERO
		d[5]=-1.
		d[6].collision_layer=SCENERY
		d[7].light_energy=5.379
		d[8].show()
	_hot=false
	pool.hide()
	gate(.0)

func gate(amount:float):
	lock_factor=clampf(amount,.0,1.)
	for i in 2:
		var t=lock_factor
		gates[i].position.x=(1.754+2.274*t)*(-1. if i==0 else 1.)
		gates[i].scale.x=1.-t*.471
	exit_light.light_energy=.65+5.719*lock_factor
