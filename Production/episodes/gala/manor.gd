extends "res://episodes/rail/atelier.gd"
# Hall dimensions are in metres. All sections join the same northward aisle.
const Silk=preload("res://episodes/gala/palace/silk.gd")
const Art=preload("res://prologue/joinery.gd")
const Skates=preload("res://episodes/gala/skates.gd")
const Hotel=preload("res://episodes/gala/hotel.gd")
const SOCIETY="res://episodes/gala/Society.case"
var dancers:=[]
var seated:=[]
var level_two
var spectacle=preload("res://episodes/gala/ci_limelight.gd").new()
var carillon
var sudden=preload("res://episodes/gala/counterturn.gd").new()
var breakout=preload("res://episodes/gala/breakout.gd").new()
var prism_cue=preload("res://episodes/gala/mirror_cue.gd").new()
var loge=preload("res://episodes/gala/loge.gd").new()
const FILE="res://episodes/gala/Minuit.case"
const Hands=preload("res://actors/hands.gd")
const LACE="eac890"
const SABLE="321625"
const VELVET="941536"
const CHAMPAGNE="ffdea3"
const PLUM="402030"
const FLOOR=1.292
const TRAVEL=-84.4
const START=Vector3(.0,.037,-.22)
const DOLLY=Vector3(.0,.026,-8.716)
const COLLAR=Vector3(.0,.027,-44.46)
const ARRIVE=Vector3(.0,.043,-87.76)
const ORCHESTRA=Vector3(.0,.027,-131.02)
const FOYER=1
const RIDE=2
const NIGHTFALL=3
const APPLAUSE=4
var section:=1
var phase:=""
var age:=.0
var loaded:=false
var assist:=false
var costumes:=[]
var body:CharacterBody3D
var figure:CapsuleShape3D
var standing:=true
var jump_queue:=.0
var coyote:=.0
var duck:=.0
var steps:=.0
var stride:=.0
var stride_fade:=.0
var footstep:=0.
var eye:=1.543
var tilt:=.0
var gallery
var rink
var reception
var scene
var salon
var shroud
var mask
var choir
var warming
var card
var rig
var cake
var tree
var vest
var fur
var rack
var lead
var bronze
var coat_tag
var invitation
var telescope
var cart
var guide
var champagne
var guests:=[]
var tables:=[]
var curtains:=[]
var curtains_hi:=[]
var guards:=[]
var markers:=[]
var lamps:=[]
var arcade:=[]
var showroom=[]
var moonlight:=ShaderMaterial.new()
var luna_texture:Texture2D
var stones:=[]
var mist
var frost
var warm
var stage_dress
var panel_left
var panel_right
var warm_cone
var cloche
var keyhole
var reflected
var steps_home
var servo
var awning
var stage_beams:=[]
var decor:=[]
var hems:={}
var disco
var keys
var keylight
var display
var doll
var lap_pad:MeshInstance3D
var soyo
var umiri
var uika
var grand:Node3D
var recital=preload("res://episodes/gala/matinee.gd").new()
var anon
var cat
var usher
var notice
var place
var tiny
var heel
var pedestal
var path_light
var rehearsal
var cover
var tray
var plate
var push
var glass
var hand_to_face
var hand_gala
var bits
var glints
var held
var costume:=""
var handed=preload("res://episodes/develop/shoulder.gd").new()
var active_lights:=[]
var follow_points:=[]
var watch:=[]
var duets:=[]
var vanishing:=[]
var plinths:=[]
var sweets:=[]
var stream:=[]
var roses:=[]
var special
var gold_bulb
var pendants=[]
var cart_pass
var last_song:=.0
var lever:MeshInstance3D
var cord:MeshInstance3D
var ecliptic:MeshInstance3D
var reflection:MeshInstance3D
var pull_elapsed:=9.
var uika_depart:=Vector3(.0,FLOOR+.026,-141.86)
var soyo_arrived:=false
var escort_started:=false
var gesture_faded:=false
var musical_time:=9.
var musical_step:=0
var soyo_post:=Vector3(-3.287,FLOOR+.026,-148.853)
var turn_marks:=[Vector3(-3.792,FLOOR+.026,-139.816),Vector3(-3.211,FLOOR+.026,-144.39),Vector3(-3.287,FLOOR+.026,-148.853)]
var watch_turn:=0

func _art(parent:Node3D,which:String,at:=Vector3.ZERO,spin:=.0,limit:=46.)->MeshInstance3D:
	var n=Art.put(parent,which,at,spin,FILE)
	if limit>0.:
		n.visibility_range_end=limit
		n.visibility_range_end_margin=2.871
	Silk.finish(n)
	return n

func _wall(parent:Node3D,point:Vector3,span:Vector3,surface:int,solid:=false)->MeshInstance3D:
	var item=b(parent,point,span,"fffcdd")
	item.material_override=stones[surface]
	if solid:Art.solid(parent,point,span)
	return item

func _wood(parent:Node3D,point:Vector3,span:Vector3,c:String,family:="oak")->MeshInstance3D:
	var item=b(parent,point,span,c)
	item.material_override=Silk.dyed(family,Color(c))
	return item

func _lamp(parent:Node3D,at:Vector3,tint:String,reach:float,power:float)->OmniLight3D:
	var n=lamp(parent,at,tint,reach,power)
	n.light_specular=.646
	n.omni_attenuation=.873
	n.light_volumetric_fog_energy=.0
	n.distance_fade_enabled=true
	n.distance_fade_begin=15.
	n.distance_fade_length=8.
	n.light_cull_mask=(1<<19)-1
	return n

func _actor(parent:Node3D,id:String,at:Vector3,facing:=.0):
	var n=actor(parent,id,at,facing)
	if n.has_method("set_gel"):n.set_gel(Color("ffe3c9"),1.126)
	return n

const Exposure=preload("res://set/lighting.gd")
func _key(parent:Node3D,at:Vector3,hits:Vector3,spread:float,energy:float,tint:String):
	var source=SpotLight3D.new()
	parent.add_child(source)
	source.position=at
	source.look_at(parent.to_global(hits),Vector3.UP)
	source.light_energy=energy
	source.spot_angle=spread
	source.spot_range=at.distance_to(hits)+3.672
	source.spot_attenuation=.886
	source.spot_angle_attenuation=1.048
	source.light_specular=.822
	source.light_volumetric_fog_energy=.14
	source.light_color=Color(tint)
	source.light_size=.124
	source.shadow_enabled=true
	source.shadow_normal_bias=.385
	source.shadow_bias=.019
	source.shadow_opacity=.64
	source.light_cull_mask=(1<<19)-1
	source.distance_fade_enabled=true
	source.distance_fade_begin=16.5
	source.distance_fade_shadow=9.0
	source.distance_fade_length=6.5

func _lustre():
	Exposure.zone(reception,V(.0,4.011,-3.21),V(17.72,8.28,14.56),true,.697,V(.185,-1.936,1.633))
	Exposure.zone(rink,V(.0,4.023,-47.40),V(17.72,8.39,74.18),true,.857,V(-.427,-1.865,.724))
	Exposure.zone(salon,V(.0,8.837,-108.4),V(29.29,17.93,48.17),true,.714,V(.611,-5.92,.502))
	Exposure.zone(scene,V(.0,FLOOR+4.02,-142.9),V(29.29,8.193,21.0),true,.63,V(-.276,-1.34,2.571))
	_key(reception,V(-2.211,4.547,-1.11),V(-.256,1.236,-3.143),34.4,2.261,"ffdbb9")
	for i in 7:
		var z=-20.-9.*i
		var flank=1. if i%2==0 else -1.
		_key(rink,V(-6.14*flank,5.889,z+1.536),V(1.412*flank,.39,z-.126),39.74,2.493,"b0daff")
	for i in 4:
		var z=-92.286-11.214*i
		var flank=1. if i%2==0 else -1.
		_key(salon,V(-3.187*flank,6.182,z+1.478),V(2.71*flank,1.27,z),38.4,2.67,"ffd7a1")
	_key(scene,V(3.731,FLOOR+5.246,-135.672),V(-1.841,FLOOR+1.221,-139.452),39.16,2.996,"ffdac0")
	_key(scene,V(-3.447,FLOOR+6.419,-142.172),V(2.8,FLOOR+1.532,-146.652),33.12,3.166,"f3deff")

func _curtain_light(h):
	if DisplayServer.get_name()=="headless" or not get_tree().paused or not h.get("changing"):return null
	var light=h.get("film_light")
	if not is_instance_valid(light) or not light.is_processing():return null
	return light

func _floorplan(h):
	init_world(h,51721,true)
	assist=host.assist()
	painted=false
	moonlight.shader=preload("res://episodes/gala/palace/pane.gdshader")
	Silk._apply(moonlight,"Paper002")
	var bank=ShaderMaterial.new()
	bank.shader=preload("res://episodes/gala/night.gdshader")
	luna_texture=preload("res://set/reel_stock.gd").texture("res://episodes/gala/palace/Lunette.png")
	bank.set_shader_parameter("banks",luna_texture)
	var night_sky=SphereMesh.new()
	night_sky.radius=131.
	night_sky.height=262.
	night_sky.radial_segments=54
	night_sky.rings=27
	var horizon=mesh(cam,night_sky,Vector3.ZERO,Vector3.ONE,"202039")
	horizon.material_override=bank
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 5:stones.append(Silk.stone(i))
	var e=cam.environment
	e.fog_density=.0078
	e.volumetric_fog_enabled=host.controls.prefs.quality>0
	e.volumetric_fog_density=.0064
	e.volumetric_fog_albedo=Color("aeac9e")
	e.volumetric_fog_ambient_inject=.131
	e.volumetric_fog_anisotropy=.447
	e.volumetric_fog_length=28.
	e.volumetric_fog_detail_spread=2.0
	e.volumetric_fog_temporal_reprojection_amount=.82
	e.ssr_enabled=host.controls.prefs.quality>0
	e.ssr_max_steps=20
	e.ssr_depth_tolerance=.375
	e.fog_light_energy=.515
	e.ssao_intensity=2.6
	e.ssao_radius=.68
	e.ssao_detail=.5
	e.fog_sun_scatter=.017
	sun.rotation=V(-.826,.619,.0)
	sun.directional_shadow_max_distance=24
	sun.shadow_opacity=.911
	sun.light_angular_distance=.638
	sun.light_cull_mask=(1<<19)-1
	cam.far=146.
	body=CharacterBody3D.new()
	body.name="Guest"
	root.add_child(body)
	var solid=CollisionShape3D.new()
	figure=CapsuleShape3D.new()
	figure.radius=.246
	figure.height=1.615
	solid.shape=figure
	body.add_child(solid)
	solid.position=Vector3.UP*.808
	body.floor_snap_length=.311
	body.floor_max_angle=.814
	body.floor_constant_speed=true
	body.floor_stop_on_slope=true
	body.safe_margin=.001
	gallery=group(root)
	reception=group(root)
	rink=group(root)
	salon=group(root)
	scene=group(root)
	gallery.name="Courtyard"
	reception.name="Cloakroom"
	rink.name="WinterGallery"
	salon.name="Ballroom"
	scene.name="CurtainCall"
	handed.attach(cam)
	preload("res://episodes/gala/press.gd").expose(self)
	var light=_curtain_light(h)
	if light:root.hide()
	await preload("res://set/reel_stock.gd").next_frame(18.0/100.)
	await _foyer()
	await preload("res://set/reel_stock.gd").next_frame(28.0/100.)
	await _ice()
	await preload("res://set/reel_stock.gd").next_frame(41.0/100.)
	await _dining_room()
	await preload("res://set/reel_stock.gd").next_frame(59.0/100.)
	await _stage()
	spectacle.rig(self)
	prism_cue.hang(self)
	await preload("res://set/reel_stock.gd").next_frame(.631)
	loge.mount(self)
	breakout.mount(self)
	await preload("res://set/reel_stock.gd").next_frame(68.0/100.)
	_carriage()
	await preload("res://set/reel_stock.gd").next_frame(.711)
	_palm_props()
	await preload("res://set/reel_stock.gd").next_frame(.735)
	sudden.mount(self)
	await preload("res://set/reel_stock.gd").next_frame(77.0/100.)
	_lustre()
	for n in [gallery,reception,rink,salon,scene]:batch(n)
	if light:
		# Only the completed batches need a rendering pass. The ordinary
		# first view and the saved region are restored by _reset_stage.
		var rooms=[reception,rink,salon,scene]
		for room in rooms:room.hide()
		light._process(.0)
		root.show()
		for j in rooms.size():
			rooms[j].show()
			await preload("res://set/reel_stock.gd").next_frame(.79+.021*j)
	
func _vault(parent:Node3D,left:float,right:float,start:float,finish:float,floor0:=.0,ice:=false):
	var width=right-left
	var span=start-finish
	var x=(left+right)*.5
	var z0=(start+finish)*.5
	_wall(parent,V(x,floor0-.188,z0),V(width+.08,.376,span),1 if ice else 0,true)
	var roof=_wall(parent,V(x,floor0+7.392,z0),V(width+.08,.328,span),2,true)
	roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var count=roundi(span/4.8)
	var depth=span/count
	for x0 in [left,right]:
		var side=signf(x0)
		Art.solid(parent,V(x0,floor0+3.594,z0),V(.21,7.304,span))
		for j in count:
			var z=start-(j+.5)*depth
			# The ballroom has a clear 118 m sightline back into the rink.
			# Never cull just the tracery and leave its bare glass visible.
			var wall=_art(parent,"Arcade",V(x0,floor0,z),-side*PI*.5,.0 if ice else 52.)
			wall.scale.x=depth/4.8
			var swag=_art(parent,"Swag",V(x0,floor0,z),-side*PI*.5,78. if ice else 34.)
			swag.scale.x=depth/4.8
			swag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var night=b(parent,V(x0+side*.142,3.514+floor0,z),V(.076,7.112,depth-.001),INK)
			night.material_override=moonlight
			night.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if j%2==0:
				var pillar=_art(parent,"Column",V(x0-side*.577,floor0,z+depth*.5))
				pillar.scale.x=.792
				pillar.scale.z=.792
				Art.solid(parent,pillar.position+Y()*3.5,V(.713,7.,.713))
				if ice and j>0:
					_sconce(parent,pillar.position+V(-side*.297,2.767,.0),-side*PI*.5)
		for dz in [0.,.063,.842,.912]:
			_wood(parent,V(x0-side*(.915+dz),floor0+.002,z0),V(.032,.004,span-.012),LACE,"metal")
		_wood(parent,V(x0-side*1.192,floor0+7.028,z0),V(.169,.312,span),LACE,"metal")
		_terrace(parent,x0,side,start,count,depth,floor0)
	for k in range(count):
		var z=start-(k+.5)*depth
		_wood(parent,V(x,floor0+7.101,z+depth*.5),V(width,.279,.124),SABLE)
		_wood(parent,V(x,floor0+6.943,z+depth*.5),V(width,.054,.061),LACE,"metal")
		if k%2==0:
			var anchors=[.0] if width<23. else [-7.541,7.541]
			for u in anchors:
				var light0=_art(parent,"Chandelier",V(u,floor0+5.614,z),.0,48.)
				pendants.append(light0)
				drum(parent,V(u,floor0+7.,z),.63,.401,"733323",.0,1.32)
				ring(parent,V(u,floor0+6.811,z),1.386,.081,LACE,.304)
				ring(parent,V(u,floor0+6.792,z),1.715,.048,LACE,.387)
				_lamp(parent,V(u,4.918+floor0,z),"ffd187" if not ice else "ffd399",8.561,3.584 if not ice else 2.56)
			if width>23.:_lamp(parent,V(.0,floor0+4.575,z),"fcc1be",8.,1.62)
func _terrace(parent:Node3D,x:float,side:float,start:float,count:int,span:float,ground:float):
	var balcony=group(parent,V(x,ground,start))
	balcony.name="Garden"
	var y=-.298
	var walk=_wall(balcony,V(side*1.637,y-.166,-span*count*.5),V(3.417,.339,span*count),2)
	walk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ledge=_wall(balcony,V(side*3.481,y-1.426,-span*count*.5),V(2.179,1.528,span*count),2)
	var grove=_wall(balcony,V(side*8.311,y-5.789,-span*count*.5),V(10.268,1.951,span*count),2)
	var ground0=_wall(balcony,V(side*17.281,y-7.431,-span*count*.5),V(24.516,1.609,span*count),2)
	for floor0 in [ledge,grove,ground0]:floor0.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in range(count):
		var z=-(.5+j)*span
		var post=V(side*3.13,y,z)
		var rail=_art(balcony,"Balustrade",post,-side*PI*.5,33.)
		rail.scale.x=span/4.8
		rail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if j%3==1:
			var lantern=_art(balcony,"GardenLight",post+V(.0,.0,span*.5),.0,51.)
			lantern.scale=Vector3.ONE*.847
		var border=_art(balcony,"Boxwood",V(side*(2.4 if j%4 else 3.922),y if j%4 else y-.663,z),-side*PI*.5,25.)
		border.scale=V(span/4.8,.788 if j%3 else 1.133,.817)
		if j%4==0 or (j%7==3 and side<.0):
			var oak=_art(balcony,"Hawthorn",V(side*(7.944+1.417*cos(j*9.7)),y-4.816,z-.642),j*2.14+side,42.)
			oak.scale=Vector3.ONE*(1.578+.227*cos(j*4.783))
			oak.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if j%9==(4 if side>.0 else 7):
			var arbor=_art(balcony,"Rotunda",V(side*20.781,y-6.627,z),j*2.337,71.)
			arbor.scale=Vector3.ONE*.976
			arbor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func Y()->Vector3:return Vector3.UP

func _portico(parent:Node3D,z:float,outer:float,opening:float,on_ground:=0.):
	for s in [-1.,1.]:
		var w=outer-opening
		_wall(parent,V((opening+w*.5)*s,on_ground+3.594,z),V(w,7.196,.324),2,true)
		_art(parent,"Column",V((opening+.349)*s,on_ground,z+.492))
		var mark=group(parent,V(s*(opening+w*.5),on_ground+3.214,z+.173))
		var width=maxf(.52,w-1.672)
		_wood(mark,V(0,0,0),V(width,5.78,.054),VELVET,"wall")
		for d in [-1.,1.]:
			_wood(mark,V(width*.478*d,.0,.044),V(.045,5.428,.062),LACE,"metal")
			_wood(mark,V(.0,d*2.679,.044),V(width*.951,.052,.072),LACE,"metal")
		var selection=0 if s<0 else 1
		if z< -120.:selection+=2
		elif z< -50.:selection=2 if s<0 else 3
		var offset=V(.646*s,-.554,.103) if w<6. else V(.423*s,-.514,.103)
		_picture(mark,offset,selection,minf(5.516,width*.667),3.366)
		if width>5.31:
			_sconce(mark,V(-width*.391,-.876,.177))
			_sconce(mark,V(width*.391,-.876,.177))
		else:
			_sconce(mark,V(.314*s,1.685,.177))
		var drape=_art(parent,"Cabana",V((opening+1.136)*s,on_ground,z+.712))
		drape.scale=V(.93,1.423,.731)
	_wall(parent,V(.0,6.414+on_ground,z),V(opening*2.,1.656,.319),2,true)
	for h in [5.61,5.72,6.812]:_wood(parent,V(.0,on_ground+h,z+.191),V(opening*2.,.041,.088),LACE,"metal")
	for h in [.0,.212,.397]:
		var arch=ring(parent,V(.0,on_ground+5.41,z+.215),1.017+h,.053,LACE,.158)
		arch.rotation.x=PI*.5
		arch.scale.z=.67
	for s in [-1.,1.]:
		for i in range(1,6):
			bar(parent,V(.0,5.41+on_ground,z+.214),V(1.46*s*sin(i*.31),5.41+on_ground+.972*cos(i*.31),z+.215),.013,CHAMPAGNE,.412)

func _sconce(parent:Node3D,p:Vector3,spin:=.0):
	var holder=group(parent,p)
	holder.rotation.y=spin
	_art(holder,"Candelabrum",Vector3.ZERO,.0,29.)
	_lamp(holder,V(.0,.461,.676),"ffbb68",4.682,1.526)

func _picture(parent:Node3D,p:Vector3,index:int,wide:float,tall:float):
	var setting=preload("res://episodes/gala/palace/archive/pictures.gd").canvas(index)
	if setting.is_empty():return
	var w=minf(wide,tall*setting[1])
	var h:float=w/setting[1]
	var stand=group(parent,p)
	var mount=_art(stand,"Canvas",Vector3.ZERO,.0,44.)
	mount.scale=V(w/1.839,h/1.839,.968)
	var geo=QuadMesh.new()
	geo.size=Vector2(w*1.024,h*1.024)
	var fabric=MeshInstance3D.new()
	stand.add_child(fabric)
	fabric.mesh=geo
	fabric.material_override=setting[0]
	fabric.position.z=.039
	fabric.visibility_range_end=44.
	fabric.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _foyer():
	_vault(reception,-8.81,8.81,4.,-10.4)
	await preload("res://set/reel_stock.gd").next_frame(.209)
	_portico(reception,-10.37,8.81,3.454)
	_wall(reception,V(.0,3.614,4.094),V(18.,7.25,.24),2,true)
	for x in [-6.941,-3.861,-.0,3.861,6.941]:
		var curtain=_art(reception,"Cabana",V(x,.0,3.712),PI)
		curtain.scale=V(1.44,1.851,1.)
	_art(reception,"Piano",V(5.306,.0,-5.286),-1.081)
	Art.solid(reception,V(5.312,.493,-5.27),V(2.08,.986,2.021))
	_art(reception,"Table",V(-5.96,.0,-5.222))
	Art.solid(reception,V(-5.96,.521,-5.222),V(2.1,1.042,2.12))
	var rug=_wood(reception,V(-.544,.005,-3.11),V(4.378,.012,3.128),"71102e","velvet")
	for s in [-1.,1.]:
		_wood(rug,V(2.04*s,.009,.0),V(.027,.006,2.894),LACE,"metal")
		_wood(rug,V(0,.009,1.427*s),V(4.106,.006,.032),LACE,"metal")
	await preload("res://set/reel_stock.gd").next_frame(.231)
	rack=group(reception,V(-.71,.016,-2.94))
	_art(rack,"Tree")
	vest=_art(rack,"Waistcoat",V(-.484,1.411,.018),.129)
	fur=_art(rack,"Photographer",V(.474,1.411,.018),-.084)
	Art.solid(rack,V(0.,.837,-.032),V(2.254,1.674,.52))
	_lamp(rack,V(.511,2.563,1.441),"ffdf9b",4.441,2.181)
	soyo=_actor(root,"soyo",V(1.401,.0,-3.411),-.429)
	await preload("res://set/reel_stock.gd").next_frame(.262)
	umiri=_actor(reception,"umiri",V(-2.755,.013,-3.931),.638)
	usher=group(reception,V(2.741,0,-6.58))
	Hotel.dress(usher,"Page")
	usher.rotation.y=-.432
	_lamp(reception,V(5.486,3.17,-4.841),"ff9a70",5.426,2.31)
	_lamp(reception,V(-5.441,3.046,-5.245),"ff959c",5.728,1.84)
	host.perform(umiri,"idle",240.,cam.position)
	soyo.posture="formal"
	host.perform(soyo,"smile",2.18,cam.position)
	for u in [vest,fur]:
		var anchor=group(u,V(.0,-.068,.155))
		spot("vest" if u==vest else "fur",anchor,.498,4.36,"")

var winter_drops:=[]

func _ice():
	_vault(rink,-8.81,8.81,-10.4,TRAVEL,.0,true)
	for i in 7:
		await preload("res://set/reel_stock.gd").next_frame(30.0/100.+.013*i)
		var z=-20.-9.*i
		var x:float=[2.79,-2.576,2.96,-2.779,2.564,-2.917,2.695][i]
		if i>2:z-=3.12
		follow_points.append(V(x,.0,z))
		var axis=signf(x)
		for j in range(3):
			var dx:float=[-3.176,-6.593,3.382][j]*axis
			var pivot=group(rink,V(x+dx,.0,z))
			var moving=i>1 and j==1
			if moving:
				var cart0=_art(pivot,"Cart",Vector3.ZERO,PI*.5*axis)
				_art(pivot,"Sweets",V(.0,.979,.0),PI*.5*axis)
				# Keep the escort on the outside of the service trolley. Even at
				# maximum sweep both coat and lantern clear its tray and the rail.
				var valet=group(pivot,V(-1.313*axis,.0,.0))
				valet.rotation.y=.5*PI*axis
				_ensemble(valet,"Marshal",0)
				var wheels0=Skates.new()
				wheels0.fit(valet)
				pivot.set_meta("skates",wheels0)
				Hotel.footprint(pivot,V(-1.313*axis,.009,.0),Vector2(.68,.59),true)
			elif j==0 or ((i+j)%3==0):
				var bird=_art(pivot,"Swan",Vector3.ZERO,.184 if axis<.0 else -.157)
				if axis>.0:bird.rotation.y=PI-.131
			else:_art(pivot,"Plinth",Vector3.ZERO,float(i)*.657)
			plinths.append([pivot,pivot.position,moving,axis,i,false])
		for k in 6:
			var a=k/6.
			var origin=V(.0,.0,-10.921) if i==0 else follow_points[i-1]
			var next:Vector3=origin.lerp(follow_points[i],smoothstep(.0,1.,a))
			var token=_tailor(rink,"Leaf",next+Y()*.012)
			token.rotation.y=atan2(-follow_points[i].x+origin.x,-follow_points[i].z+origin.z)
			token.scale=V(1.782,.9,1.94)
			markers.append(token)
		_lamp(rink,V(x,3.48,z),"abe4ff",6.281,2.619)
	_portico(rink,TRAVEL,14.6,4.177)
	# The long room ends in a pair of full-height velvet drops. They
	# leave the central 8.3 m carriage route and side doors untouched.
	for wing in [-1.,1.]:
		var curtain=_art(rink,"Cabana",V(wing*6.752,-.048,-10.921),PI,.0)
		curtain.scale=V(1.784,2.111,1.783)
		var frame=_art(rink,"Swag",V(wing*2.293,0.,-11.253),PI,.0)
		frame.scale=V(.961,.987,1.154)
	# Double velvet curtains screen the empty vista at either end when
	# the adjoining wing is out of sight. The carriage never touches them.
	for at_z in [-10.642,TRAVEL+.497]:
		var house=group(rink,V(.0,.0,at_z))
		winter_drops.append(house)
		for side in [-1.,1.]:
			var leaf=_art(house,"Cabana",V(2.162*side,-.082,.034*side),PI if at_z> -40. else .0,.0)
			leaf.scale=V(1.967,1.784,1.619)
			var lantern=_lamp(house,V(2.024*side,3.72,(-1.475 if at_z> -40. else 1.475)),"ffbc74",4.181,1.434)
			lantern.light_specular=.201
	for x in [-1.,1.]:
		_wood(rink,V(7.112*x,.008,-47.4),V(.118,.016,73.924),LACE,"metal")
		for j in 41:
			var source=V(7.139*x,.026,-11.912-j*1.757)
			var strip=bar(rink,source,source+V(-.254*x,.0,-.412),.018,"ade3ff",1.031)
		for j in 5:
			var z=-20.-14.4*j
			var glow=_lamp(rink,V(7.623*x,2.79,z),"ae9ff6",6.61,2.036)

func _carriage():
	cart=group(root,DOLLY)
	rig=_art(cart,"Cart")
	for i in rig.mesh.get_surface_count():
		if rig.mesh.surface_get_material(i)==Silk.stone(3):rig.set_surface_override_material(i,Silk.stone(4))
	cake=group(cart,V(.0,.97658,0))
	_art(cake,"Sweets")
	doll=_actor(cake,"plush",V(-.25,.123,.177),.175)
	lap_pad=Art.put(doll,"Ruby",V(.0,.05258,.0595),.021,"res://episodes/gala/palace/Ruby.case")
	Silk.finish(lap_pad)
	host.perform(doll,"wave",2.119,cam.position)
	var handle=group(cart,V(.0,1.116,.657))
	spot("cart",handle,1.178,3.77,"")
	push=group(cart)
	for d in [-1.,1.]:
		var grip=group(push,V(d*.19,1.158,.738))
		grip.basis=Basis.from_scale(V(d,1.,1.))*Basis(Vector3.RIGHT,1.418)*Basis(Vector3.BACK,PI*.5)
		preload("res://episodes/gala/palace/grip.gd").wear(grip)
	push.hide()
	frost=[]
	for s in [-1.,1.]:
		var p=CPUParticles3D.new()
		cart.add_child(p)
		p.position=V(s*.424,.072,.121)
		p.amount=41
		p.lifetime=.451
		p.emitting=false
		p.direction=V(s*.671,.332,.722)
		p.gravity=V(.0,-4.421,1.04)
		p.spread=29.
		p.initial_velocity_min=1.14
		p.initial_velocity_max=3.561
		p.scale_amount_min=.01
		p.scale_amount_max=.031
		var diamond=PrismMesh.new()
		diamond.material=mat("c6f6ff",.722)
		p.mesh=diamond
		frost.append(p)

func _palm_props():
	tray=group(cam)
	var hand=group(tray)
	# Contact patch centroid of ServicePalm, under the plate centre.
	hand.position=V(.002,.0,.036)
	hand.basis=Basis(Vector3.UP,-.178)*Basis.from_scale(Vector3(-1,1,1))
	preload("res://episodes/gala/palace/grip.gd").wear(hand,"res://episodes/gala/palace/ServicePalm.case")
	plate=_art(tray,"Service")
	held=_art(tray,"Cover",V(.0,.012,.0))
	tray.scale=Vector3.ONE*.675
	tray.hide()
	# Only local first-person props belong to the view layer. No actor,
	# furnishing, curtain, moving cart or stage instrument inherits this mask.
	for mount in [handed,tray,push]:
		for n in mount.find_children("*","MeshInstance3D",true,false):
			n.layers=Hands.VIEW
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var glimmer=OmniLight3D.new()
	cam.add_child(glimmer)
	glimmer.position=V(-.272,.261,-.522)
	glimmer.light_cull_mask=1<<19
	glimmer.light_color=Color("ffddb8")
	glimmer.light_energy=.647
	glimmer.omni_range=1.039

func _tailor(parent:Node3D,id:String,offset:=Vector3.ZERO)->MeshInstance3D:
	var n=Art.put(parent,id,offset,.0,SOCIETY)
	n.visibility_range_end=26.4
	n.visibility_range_end_margin=1.86
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Silk.finish(n)
	return n

func _ensemble(parent:Node3D,kind:String,k:int,duet:=false):
	var coat=_tailor(parent,("Waltz" if duet else "")+kind+"_Gown")
	coat.name="Gown"
	coat.visibility_range_end=61.
	var head=_tailor(parent,kind+"_Visage",V(.0,1.442,.0))
	head.name="Visage"
	head.visibility_range_end=61.
	for side in [-1.,1.]:
		var key="BootL" if side<0. else "BootR"
		var foot=_tailor(parent,kind+"_"+key,V(side*.074,.835,.0))
		foot.name=key
		foot.visibility_range_end=61.
	if kind=="Marshal":
		# Lantern glass and flame are integral to the tailored shoulder.
		coat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	if k>0:
		for i in coat.mesh.get_surface_count():
			var material=coat.mesh.surface_get_material(i)
			if material is ShaderMaterial and material.shader==Silk.TEXTILE:
				var c=material.get_shader_parameter("color")
				if c is Color and c.b>c.r*1.29:
					var dyes=["544578","622d53","225858","2b335e","822642","474372","144e65","372844","644334"]
					coat.set_surface_override_material(i,Silk.dyed("velvet",Color(dyes[(k*7)%dyes.size()])))

func _guest(parent:Node3D,i:int,duet:=false):
	var n=group(parent)
	_ensemble(n,"Lily" if i%2==0 else "Thorn",i,duet)
	if not duet:n.scale=Vector3.ONE*(.959+.038*float(i%3))
	return n

# The lacquer top, underskirt, candle and nav hull must move as one.
# Preserve the glassware and fruit proportions on the serving plane.
const DINING:=.846
func _napery(pivot:Node3D,recipe:int):
	var table=_art(pivot,"Table")
	table.scale.y=DINING
	# Distinguish the cloth surface from warm, ivory china at grazing angles.
	for i in table.mesh.get_surface_count():
		var m=table.mesh.surface_get_material(i)
		if not m is ShaderMaterial or m.shader!=Silk.TEXTILE:continue
		if m.get_shader_parameter("kind")!=0:continue
		var c=m.get_shader_parameter("color")
		if c is Color and c.g>.714 and c.r>.814:
			var dyes=["5a2b3d","734247","34455a","543551","825b54"]
			table.set_surface_override_material(i,Silk.dyed("velvet",Color(dyes[recipe%dyes.size()])))

func _reception_seat(center:Vector3,angle:float,key:int):
	var direction=Vector3.BACK.rotated(Vector3.UP,angle)
	var p=center+1.977*direction
	var heading=angle+PI
	var chair=_art(salon,"Fauteuil",p,heading,23.)
	chair.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Art.solid(salon,p+V(.0,.53,.0),V(.591,1.06,.589))
	Hotel.footprint(chair,V(.0,.011,.0),Vector2(.746,.721),true)
	_supper(p,heading,key)

func _supper(p:Vector3,heading:float,key:int):
	var place=group(salon,p)
	place.rotation.y=heading
	var kind="Thorn" if key%2 else "Lily"
	_tailor(place,"Seat"+kind)
	var face=_tailor(place,kind+"_Visage",V(.0,1.185,.0))
	var toast=_tailor(place,"SeatToast",V(-.228,.837,.151))
	seated.append([place,face,toast,float(key)*1.341])

const GLOW_AT=Vector3(-.251,.862,.334)
func _attendant(where:Vector3,row:int,seed:float):
	var n=group(salon,where)
	var body0=group(n)
	body0.name="Hotel"
	_ensemble(body0,"Marshal",0)
	var wheels0=Skates.new()
	wheels0.fit(body0)
	n.set_meta("skates",wheels0)
	Hotel.footprint(n,V(.0,.013,.0),Vector2(.734,.632),true)
	var fire=_lamp(n,GLOW_AT,"ffc465",3.24,1.834)
	fire.name="Follow"
	fire.light_size=.091
	fire.light_specular=.242
	fire.shadow_enabled=false
	fire.distance_fade_begin=12.1
	fire.distance_fade_length=5.87
	fire.light_volumetric_fog_energy=.0
	guards.append([n,where,row,seed])

func _dining_room():
	var ballroom:=_wall(salon,V(.0,-.188,-108.4),V(29.28,.376,48.),0,true)
	ballroom.material_override=spectacle.polished(bool(host.controls.prefs.reduced))
	# The gallery sits well above the vault at the start of the floor.
	# Close only the high tympana above the adjoining rooms' actual roofs.
	Art.solid(salon,V(0.,14.578,-108.4),V(29.35,.256,48.031))
	for end in [[-84.4,7.228],[-132.4,FLOOR+7.228]]:
		var h:float=14.59-end[1]
		Art.solid(salon,V(0.,end[1]+h*.5,end[0]),V(29.35,h,.16))
	level_two=preload("res://episodes/gala/tiers.gd").new()
	level_two.build(self,salon)
	# Seats are staggered around the two aisles. Keep both floor-level
	# cross passages and both steps entirely clear of furniture.
	for j in 5:
		await preload("res://set/reel_stock.gd").next_frame(.44+.019*j)
		var z=-94.23-j*7.193
		for side in [-1.,1.]:
			for k in 2:
				if k==1 and (j+int(side>0.)*2)%4==0:continue
				var x=side*(5.79+.187*sin(j*3.75+side) if k==0 else 9.946+.087*cos(j*4.1-side))
				var axis=z+side*.434*sin(j*1.853+k*.575+.258)+.79*k
				var pivot=group(salon,V(x,.0,axis))
				pivot.rotation.y=-1.061*side+.827*sin(1.874*j+side*.86+k)
				_napery(pivot,j*3+k+int(side>.0))
				var skirts=[]
				for d in [-1.,1.]:
					var half=group(pivot)
					var sk=_art(half,"Skirt")
					sk.scale=V(d,DINING,1.)
					sk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					skirts.append(half)
				var hull=StaticBody3D.new()
				pivot.add_child(hull)
				var collision=CollisionShape3D.new()
				var shape=CylinderShape3D.new()
				shape.height=1.092*DINING
				shape.radius=1.396
				collision.shape=shape
				collision.position=Vector3.UP*.546*DINING
				hull.add_child(collision)
				tables.append([pivot,skirts,.0])
				var cover_id=j*7+k*3+int(side>0.)*11
				var pattern=["DinnerTower","DinnerGlace","DinnerGateau"][cover_id%3]
				var dinner=_tailor(pivot,pattern,Y()*(DINING-1.)*1.084)
				dinner.visibility_range_end=23.417
				for end in [-1.,1.]:
					var just_one=(cover_id+int(end>.0)*2)%4==2
					var spin=(PI if end<.0 else .0)+.037*sin(cover_id*3.67+end)
					var key=cover_id+int(end>.0)
					if just_one:
						_reception_seat(pivot.position,spin+.036*side,key)
					else:
						for seat_side in [-1.,1.]:
							if k==1 and seat_side*side*end>0. and absf(x)>10.031:continue
							_reception_seat(pivot.position,spin+seat_side*(.343+.027*sin(j+end*side)),key+int(seat_side>.0))
				Hotel.footprint(pivot,V(.0,.018,.0),Vector2(3.416,3.416),true)
				if k==0:
					var rim=_lamp(pivot,V(.0,1.886*DINING,.0),"ffc984",4.2,1.68)
					rim.light_volumetric_fog_energy=.0
					rim.light_size=.241
					rim.light_specular=.393
					rim.distance_fade_begin=11.
					rim.distance_fade_length=6.
			if j<4:
				# The screen and its returns fit between the occupied dining seats.
				var outer=(j+int(side>0.))%2==1
				var cubby=group(salon,V(side*(9.517 if outer else 6.101),0.,z-3.654+(.905 if outer else .0)))
				cubby.rotation.y=side*.133
				_art(cubby,"Cabana")
				Art.solid(cubby,V(.0,1.69,.0),V(2.258,3.391,.247))
				_dressing(cubby)
	await preload("res://set/reel_stock.gd").next_frame(.543)
	var stand=group(salon,V(13.984,4.86,-103.36))
	var stand_top=_art(stand,"Table")
	stand_top.scale=V(.374,.849,.374)
	Art.solid(stand,V(.0,.465,.0),V(.765,.913,.762))
	var detail=preload("res://actors/trail.gd").new()
	stand.add_child(detail)
	detail.dress(5,V(-.215,.92,.236),.714)
	cat=_actor(salon,"raana",V(13.68,4.86,-109.28),-.971)
	host.cat_song(5,cat)
	_lamp(cat,V(.079,1.58,.517),"ffc679",2.54,1.36)
	for i in 10:
		var guest=_guest(salon,i)
		guests.append(guest)
		Hotel.footprint(guest,V(.0,.014,.0),Vector2(.82,.786),true)
	for i in 7:
		var pivot=group(salon,V((2.577 if i%2==0 else -2.539),.0,-93.718-i*4.891))
		dancers.append([pivot,pivot.position])
		if i%2==0:
			var reflection=_lamp(salon,pivot.position+V(-1.122,2.651,.554),"dce9ff",4.2,1.65)
			reflection.light_volumetric_fog_energy=.0
			reflection.light_specular=.213
			reflection.light_size=.56
		for j in 2:
			var n=_guest(pivot,i*2+j,true)
			n.position=V(-.335 if j==0 else .335,.0,.0)
			n.rotation.y=PI*.5 if j==0 else -PI*.5
			Hotel.footprint(n,V(.0,.014,.0),Vector2(.781,.691),true)
	for k in 6:
		for sign0 in [-1.,1.]:
			var at=V(sign0*(3.68 if k%2==1 else 3.924),.0,-90.751-k*7.148)
			_attendant(at,k,float(guards.size())*1.249)
	for sign0 in [-1.,1.]:
		for k in 2:_attendant(V(sign0*7.986,.0,-98.12-18.36*k),k+2,float(k)+sign0*.216)
	await preload("res://set/reel_stock.gd").next_frame(.566)
	carillon=preload("res://episodes/gala/carillon.gd").new()
	carillon.hang(self)
	var rack2=group(salon,V(-5.137,.0,-89.243))
	rack2.rotation.y=.526
	_art(rack2,"Tree")
	var item0=_art(rack2,"Waistcoat",V(-.484,1.411,.018),.129)
	var item1=_art(rack2,"Photographer",V(.474,1.411,.018),-.084)
	spot("vest2",group(item0,V(0.,.0,.172)),.475,3.413,"")
	spot("fur2",group(item1,V(0.,.0,.172)),.475,3.413,"")
	Art.solid(rack2,V(.0,.872,.0),V(2.154,1.744,.539))


func _dressing(cubby:Node3D):
	curtains.append(cubby)
	var leaves=[]
	for facing in [-1.,1.]:
		for side in [-1.,1.]:
			var lace=_art(cubby,"Return",Vector3.ZERO,.0,29.)
			lace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lace.scale=V(side,1.,facing)
			leaves.append([lace,side,facing])
	hems[cubby]=leaves

const Folio=preload("res://prologue/campus/scores/folio.gd")
static var lid_assembly:ArrayMesh

func _music_stand(piano:MeshInstance3D):
	# The stand already has two ivory leaves. Remove only the placeholder
	# raised rulings from the local instrument, retaining the surrounding wood.
	if not lid_assembly:
		lid_assembly=ArrayMesh.new()
		var body_mesh:=piano.mesh
		for i in body_mesh.get_surface_count():
			var a:=body_mesh.surface_get_arrays(i)
			var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var box:=AABB(points[0],Vector3.ZERO)
			for vtx in points:box=box.expand(vtx)
			if box.position.y>1.15 and box.end.y<1.36 and box.position.z>.337 and box.end.z<.351 and box.size.x>.68:continue
			# Lower the touring piano's trestles to concert key height. Keep
			# the cabinet, score stand, key thickness and feet undistorted.
			for j in points.size():
				points[j].y-=.133*smoothstep(.134,.649,points[j].y)
			a[Mesh.ARRAY_VERTEX]=points
			lid_assembly.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			lid_assembly.surface_set_material(lid_assembly.get_surface_count()-1,body_mesh.surface_get_material(i))
	piano.mesh=lid_assembly
	for page in 2:
		var side:=float(page)*2.-1.
		# A cropped non-text passage from the project's existing Mutopia prop.
		var paper:=Folio.put(piano,5+page,V(side*.198,1.129,.3356),.381,.319)
		var score:ShaderMaterial=paper.material_override.duplicate()
		score.set_shader_parameter("excerpt",true)
		score.set_shader_parameter("curl",.0073)
		paper.material_override=score
		paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paper.visibility_range_end=18.78
		paper.visibility_range_end_margin=1.52

func _stage():
	_vault(scene,-14.6,14.6,-132.4,-153.4,FLOOR)
	_vault(scene,-14.6,14.6,-183.4,-196.4,FLOOR)
	_portico(scene,-183.4,14.6,3.5,FLOOR)
	# The apron carries an invisible ramp and an uninterrupted golden stair tread.
	var grade=group(scene,V(.0,.0,-132.4))
	var length:=4.27
	for i in 9:
		var d=length/9.
		var h=FLOOR*(i+1)/9.
		_wall(grade,V(.0,h*.5,length-d*(i+.5)),V(17.61,h,d),2)
		_wood(grade,V(.0,h-.018,length-d*i),V(17.624,.038,.043),LACE,"metal")
	var slope=Art.solid(grade,V(.0,FLOOR*.5-.049,length*.5),V(17.62,.141,sqrt(length*length+FLOOR*FLOOR)))
	slope.rotation.x=atan(FLOOR/length)
	for side in [-1.,1.]:
		_wall(grade,V(side*11.689,FLOOR*.5,.53),V(5.822,FLOOR,1.06),2,true)
		for i in 4:
			var h=FLOOR*i/3.
			var z=length*(1.-i/3.)
			drum(grade,V(side*8.812,h+.5,z),.067,1.048,LACE)
			oval(grade,V(side*8.812,h+1.057,z),V(.246,.238,.241),CHAMPAGNE,.393)
		bar(grade,V(side*8.812,1.,length),V(side*8.812,FLOOR+1.,.0),.063,LACE,.217)
		Art.solid(grade,V(side*8.813,1.37,length*.5),V(.084,2.71,length))
		_wall(grade,V(side*11.71,2.487,.0),V(6.036,4.978,.19),2,true)
		_art(grade,"Cabana",V(side*10.274,FLOOR,.138)).scale=V(1.219,1.85,1.)
		_art(grade,"Column",V(side*9.241,FLOOR,.179))
	for i in 4:
		var pair=group(scene,V((-1. if i%2 else 1.)*(11.617 if i<2 else 6.643),FLOOR,-143.182 if i<2 else -137.816))
		duets.append(pair)
		for j in 2:
			var guest=_guest(pair,2*i+j,true)
			guest.position=V(-.335 if j==0 else .335,.0,.0)
			guest.rotation.y=PI*.5 if not j else -PI*.5
			Hotel.footprint(guest,V(.0,.014,.0),Vector2(.968,.84),true)
	var center=group(scene,V(.0,FLOOR,-142.2))
	var rug=drum(center,V(.0,.011,.0),6.344,.021,VELVET,.0,1.,68)
	rug.material_override=Silk.dyed("velvet",Color("491823"))
	# Continuous stitched borders. Keep the table-to-curtain lane clear.
	for r in [5.852,6.174]:ring(center,V(.0,.023,.0),r,.007,LACE,.0)
	uika=_actor(scene,"uika",V(1.034,FLOOR+.02265,-141.86))
	for guest in [uika,soyo]:
		for side in [-1.,1.]:
			Hotel.footprint(guest,V(.061*side,.0007,.043-.016*side),Vector2(.211,.468),true)
	Art.solid(center,V(1.034,.742,.34),V(.524,1.48,.427))
	grand=_art(center,"Piano",V(-4.332,0,-1.258),1.644,63.)
	_music_stand(grand)
	Hotel.footprint(center,V(-3.094,.0228,-1.335),Vector2(1.46,1.74),true)
	Art.solid(grand,V(.0,.501,-.052),V(1.891,1.002,1.881))
	_key(center,V(-1.735,4.626,1.811),V(-3.44,.987,-1.416),24.,2.68,"f7c796")
	anon=_actor(scene,"anon",V(4.017,FLOOR+.017,-141.543),-1.14)
	host.perform(anon,"idle",249.,V(0,FLOOR+1.3,-139.))
	keys=group(scene,V(3.429,FLOOR,-142.033))
	keys.rotation.y=.876
	_art(keys,"Flight",V(.0,.816,.0))
	_art(keys,"Switchpost").scale.y=1.191
	lever=_art(keys,"Lever",V(.0,1.162,.265))
	lever.rotation.x=-.676
	Art.solid(keys,V(.0,.762,.0),V(.464,1.524,.448))
	spot("disco",group(keys,V(.0,1.162,.399)),.705,3.576,"")
	await preload("res://set/reel_stock.gd").next_frame(.611)
	bronze=group(scene,V(.0,FLOOR,-136.099))
	_art(bronze,"Stand")
	cloche=_art(bronze,"Cover",V(.0,1.063,.0))
	cloche.scale=Vector3.ONE*2.246
	spot("cover",group(bronze,V(.0,1.288,.0)),.714,3.14,"")
	Art.solid(bronze,V(.0,.501,.0),V(.831,1.002,.831))
	_lamp(bronze,V(.0,2.232,.756),"ffcc8b",3.796,2.046)
	for s in [-1.,1.]:
		_art(center,"Cabana",V(s*7.807,.0,-1.822)).scale=V(1.145,1.753,.858)
		_art(center,"Column",V(s*9.743,.0,-3.527))
	_portico(scene,-150.21,14.6,3.5,FLOOR)
	servo=group(scene,V(.0,FLOOR,-150.063))
	for s in [-1.,1.]:
		var cloth=group(servo,V(1.789*s,.0,.0))
		_art(cloth,"Cabana").scale=V(1.576,1.599,1.)
		Art.solid(cloth,V(.0,2.96,.0),V(3.657,5.918,.246))
		curtains_hi.append(cloth)
	cord=_art(servo,"Cord",V(-2.841,.0,.958))
	# The passage continues through the moonlit glass of the orrery.
	_wall(scene,V(.0,FLOOR+3.564,-196.47),V(29.4,7.438,.182),2,true)
	var anchor=V(.0,FLOOR+3.29,-191.461)
	_art(scene,"Nocturne",anchor)
	ecliptic=_art(scene,"Ecliptic",anchor+V(.0,.0,.195))
	var moon=oval(scene,anchor+V(.0,.0,-.521),V(5.261,5.261,1.978),"bad9ff",.0)
	var horizon=ShaderMaterial.new()
	horizon.shader=preload("res://episodes/gala/palace/limelight.gdshader")
	horizon.set_shader_parameter("river",luna_texture)
	moon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.material_override=horizon
	_lamp(scene,V(.0,FLOOR+3.281,-186.61),"90c2ff",9.451,4.919)
	warm_cone=_beam(scene,uika.position,1.971)
	for s in [-1.,1.]:
		for j in 3:
			var n=_beam(scene,V(s*(1.071+j*2.421),FLOOR,-144.26),1.246)
			stage_beams.append(n)
	disco=_art(scene,"Ball",V(.0,FLOOR+5.136,-142.462))
	drum(scene,disco.position+Y()*1.24,.042,2.479,LACE)
	for side in [-1.,1.]:
		_lamp(scene,V(side*3.726,FLOOR+2.432,-141.321),"ffcc91",5.827,1.304)
	keyhole=group(scene,V(.0,FLOOR+1.165,-150.027))
	spot("exit",keyhole,2.78,4.92,"")
	var column=CylinderMesh.new()
	column.height=1.
	column.top_radius=.251
	column.bottom_radius=.013
	column.cap_bottom=false
	column.cap_top=false
	column.radial_segments=32
	reflection=mesh(scene,column,Vector3.ZERO,Vector3.ONE,"ffefcf",.237)
	var gold=ShaderMaterial.new()
	gold.shader=preload("res://episodes/gala/spot.gdshader")
	gold.set_shader_parameter("hue",Color("ffe6ac"))
	gold.set_shader_parameter("gain",1.571)
	reflection.material_override=gold
	reflection.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflection.hide()

func _beam(parent:Node3D,p:Vector3,radius:float)->Node3D:
	var item=group(parent,p)
	var light=SpotLight3D.new()
	item.add_child(light)
	light.name="Follow"
	light.light_color=Color("ffe7ab")
	light.light_energy=5.17
	light.shadow_enabled=true
	light.shadow_opacity=.771
	light.shadow_normal_bias=.388
	light.shadow_bias=.027
	light.light_size=.184
	light.light_volumetric_fog_energy=.814
	light.distance_fade_shadow=13.
	light.spot_range=12.1
	light.spot_attenuation=.513
	light.spot_angle_attenuation=1.162
	light.spot_angle=rad_to_deg(atan(radius/4.62))
	light.light_cull_mask=(1<<19)-1
	light.distance_fade_enabled=true
	light.distance_fade_begin=26.
	light.distance_fade_length=9.
	item.set_meta("radius",radius)
	return item

func _beam_to(n:Node3D,at:Vector3,p:Vector3,_locked:=false,tint:="#ffd197"):
	n.position=p
	var d=at-p
	var glow=n.get_node("Follow") as SpotLight3D
	glow.light_color=Color(tint)
	glow.light_energy=9.09
	glow.spot_angle=rad_to_deg(atan(1.39*float(n.get_meta("radius"))/maxf(.01,d.length())))
	glow.position=d
	glow.look_at(n.global_position,Vector3.RIGHT)
	if n==warm_cone:spectacle.track(at,p)
