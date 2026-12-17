extends "res://episodes/rail/atelier.gd"
# Positions use the physical feet of the player. The darkroom runs north (-Z).
const Plate=preload("res://episodes/develop/argent/plates.gd")
const J=preload("res://prologue/joinery.gd")
const INLETS=[-8.]
var optics=preload("printshop.gd").new()
var exchange=preload("exchange.gd").new()
const BANKS=[[8.,-8.],[-14.,-94.]]
const REVIVE=Vector3(.0,.0,-80.86)
const SUNSET=Vector3(.0,1.409,-91.762)
const BOOTH=Vector3(-4.778,1.157,-25.32)
const TRACE="ff282c"
const PARCHMENT="f8eae6"
const ALTAR=Vector3(.0,.8665,-80.86)
var body:CharacterBody3D
var capsule:CapsuleShape3D
var stage:=1
var phase:="walk"
var timer:=.0
var assist:=false
var drying_line=preload("silverstrings.gd").new()
var handheld=preload("res://episodes/develop/shoulder.gd").new()
var equipment:=[]
var light_zones:=[]
var sources:=[]
var walls:=[]
var pier:=[]
var loose:=[]
var moving_rolls:=[]
var hung:=[]
var prints:=[]
var tapes:=[]
var contact
var cat
var girl
var doll
var carriage
var paper
var desk
var lightpool
var projection
var screen_gate
var handoff=preload("res://episodes/develop/handback.gd").new()
var camera_loop
var mutsumi
var lifted:=false
var tomori
var shutter_post
var plates_on_wire:=[]
var _focal_index:=-2000
var _focal_section:=-1
var _user_album:=[]
func _metal(p,id:String,at:=Vector3.ZERO,turn:=.0)->MeshInstance3D:
	return Plate.metal(p,id,at,turn)
func _solid(p,q:Vector3,d:Vector3)->StaticBody3D:
	return J.solid(p,q,d)
func _pool(p,q:Vector3,c:String,radius:float,power:float,shadows:=false)->OmniLight3D:
	var orb=lamp(p,q,c,radius,power)
	orb.light_size=.214
	orb.light_specular=.241
	orb.shadow_enabled=shadows
	orb.shadow_normal_bias=.312
	orb.shadow_bias=.038
	orb.distance_fade_enabled=true
	orb.distance_fade_begin=12.
	orb.distance_fade_length=7.
	orb.distance_fade_shadow=8.
	return orb

const Exposure=preload("res://set/lighting.gd")
func _reflections():
	Exposure.zone(root,V(0.,3.41,.01),V(13.9,6.94,16.34),true,.576,V(-.21,-1.45,1.78))
	Exposure.zone(root,V(0.,3.41,-22.),V(13.9,6.94,16.34),true,.423,V(-.36,-1.31,-1.4))
	Exposure.zone(root,V(0.,3.41,-44.),V(13.9,6.94,16.34),true,.291,V(.171,-1.33,-.46))
	Exposure.zone(root,V(0.,3.41,-76.),V(13.9,6.94,36.61),true,.627,V(.232,-1.58,-2.52))

func _make_world(h):
	init_world(h,70921,true)
	sun.light_color=Color("d6dcdd")
	sun.light_energy=.092
	sun.rotation=V(-1.,.363,-.127)
	sun.shadow_enabled=false
	var e=cam.environment
	e.background_color=Color("0f0a0d")
	e.ambient_light_color=Color("d7cfd3")
	e.ambient_light_energy=.265
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	e.tonemap_exposure=1.146
	e.fog_light_color=Color("493039")
	e.fog_light_energy=.446
	e.fog_density=.018
	e.fog_sky_affect=.41
	e.volumetric_fog_enabled=true
	e.volumetric_fog_density=.027
	e.volumetric_fog_albedo=Color("978d8d")
	e.volumetric_fog_length=27.4
	e.volumetric_fog_anisotropy=.247
	e.volumetric_fog_ambient_inject=.221
	e.volumetric_fog_temporal_reprojection_enabled=true
	e.volumetric_fog_temporal_reprojection_amount=.821
	e.adjustment_saturation=.967
	e.adjustment_contrast=1.089
	e.ssao_radius=.487
	e.ssao_intensity=2.26
	e.ssao_detail=1.46
	e.ssao_light_affect=.6
	e.ssr_enabled=true
	e.ssr_fade_in=.181
	e.ssr_max_steps=39
	e.glow_intensity=.531
	e.glow_hdr_threshold=1.58
	cam.far=96.
	cam.near=.012
	handheld.attach(cam)
	host.capture(true)
	# Hold on to the first six chapters. Pictures shot in this room
	# develop on their own wire and cannot replace the earlier memories.
	var book=host.get("journal")
	if book and book.has_method("album_selection"):
		for key in book.album_selection(4,6,false):
			var picked:Texture2D=book.album_texture(key)
			if picked:_user_album.append(picked)
	else:_user_album=host.album_prints(4)
	await preload("res://set/reel_stock.gd").next_frame(15.0/100.)
	_build_hall()
	await preload("res://set/reel_stock.gd").next_frame(34.0/100.)
	_workstations()
	await preload("res://set/reel_stock.gd").next_frame(43.0/100.)
	_tour()
	await preload("res://set/reel_stock.gd").next_frame(51.0/100.)
	_reunion()
	_suspension()
	drying_line.install(self)
	await preload("res://set/reel_stock.gd").next_frame(61.0/100.)
	_reflections()
	body=CharacterBody3D.new()
	body.collision_layer=8
	body.collision_mask=1
	body.floor_snap_length=.197
	body.safe_margin=.001
	body.floor_stop_on_slope=true
	body.floor_max_angle=.718
	add_child(body)
	var shape=CollisionShape3D.new()
	capsule=CapsuleShape3D.new()
	capsule.radius=.269
	capsule.height=1.736
	shape.shape=capsule
	shape.position.y=.868
	body.add_child(shape)
	host.capture(true)

func _gallows(p:Node3D,at:Vector3,small:=false):
	var holder=group(p,at)
	var scale_beam=.673 if small else 1.
	_metal(holder,"Cage").scale=Vector3.ONE*scale_beam
	var mount=Plate.beam(holder,V(.0,-.618*scale_beam-1.525,.0),3.05,.09,1.168,"ff2a2c",.121)
	var cord=drum(holder,V(.0,2.09,.0),.009,4.196,"281d21")
	cord.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var redden=_pool(holder,V(.0,-.583*scale_beam,.0),"ff291e",5.7,2.89,true)
	redden.light_volumetric_fog_energy=1.173
	light_zones.append([holder,redden,mount])
	return holder

func _build_hall():
	for i in 26:
		var z=6.-i*4.
		var piece=group(root,V(0,0,z))
		for s in [-1.,1.]:
			if s>0. and i in [7,8]:continue
			_metal(piece,"Wall",V(7.327*s,-.08,0),-s*PI*.5)
		if i%2==0:_metal(piece,"Vault")
		if i%3==0:
			var sign_lamp=_metal(piece,"Louver",V(0,6.507,0))
			sign_lamp.rotation.x=-PI*.5
			_pool(piece,V(.0,5.77,.0),"f4f6ff",8.45,1.128).light_volumetric_fog_energy=.379
		var lid=_metal(piece,"Floor",V(0,8.517,.0))
		lid.scale=V(3.69,.63,1.)
		walls.append(piece)
	for span in BANKS:
		for i in int((span[0]-span[1])/4.):
			var strip=group(root,V(.0,.0,span[0]-2.-4.*i))
			for sx in [-6.,-2.,2.,6.]:_metal(strip,"Floor",V(sx,.0,.0))
			walls.append(strip)
		_solid(root,V(0,-.147,(span[0]+span[1])*.5),V(14.17,.294,span[0]-span[1]))
	# Preserve the photographic gaps at floor height and the deliberate
	# opening into the side loft. The lid belongs to the room, not a print.
	_solid(root,V(0.,8.51,-43.),V(14.77,.241,103.))
	_solid(root,V(-6.812,3.946,-43.),V(.18,9.102,103.))
	for bounds in [[8.5,-21.48],[-26.28,-94.5]]:
		_solid(root,V(6.812,3.886,(bounds[0]+bounds[1])*.5),V(.18,9.22,bounds[0]-bounds[1]))
	for end in [8.1,-94.1]:
		_solid(root,V(0,4.121,end),V(14.6,8.762,.25))
		for x in [-6.,-2.,2.,6.]:_metal(root,"Wall",V(x,-.05,end),PI if end>0. else .0)
	for i in INLETS.size():
		var z:float=INLETS[i]
		var recess=group(root,V(.0,.0,z-3.))
		for side in [-1.,1.]:
			for x in [-6.,-2.,2.,6.]:_metal(recess,"Cornice",V(x,.0,3.031*side),PI if side>0. else .0)
			for sign_x in [-1.,1.]:
				var loc=V(sign_x*5.95,.0,side*3.4)
				_metal(recess,"Safety",loc)
				_pool(recess,loc+V(.0,.2,.0),TRACE,3.2,1.41)
				var spool=_metal(recess,"Spool",V(sign_x*5.99,-.34,side*2.74))
				spool.scale=Vector3.ONE*2.2
				moving_rolls.append(spool)
		var water=Plate.tray(recess,V(.0,-2.193,.0),true)
		water.scale=V(32.6,4.65,22.32)
		_pool(recess,V(.0,-.588,.0),"ff281d",8.11,3.271)
		for s in [-1.,1.]:
			var lamp_r=_gallows(recess,V(s*3.976,3.69,-2.131))
			lamp_r.rotation.y=PI*.5
		pier.append(recess)
	for xz in [Vector2(.0,1.81),Vector2(-4.338,-17.106),Vector2(3.94,-40.218),Vector2(-2.166,-61.19),Vector2(2.41,-73.787),Vector2(-2.893,-83.413),Vector2(3.107,-89.182)]:
		_gallows(root,V(xz.x,3.816,xz.y))

func _positive(n:MeshInstance3D,kind:int):
	# Recoat this physical copy, never the common mesh. The source prop
	# carries its own dye into the photograph; the finder sees all hues.
	var dye=["0e9ea5","166fcd","1ba796"][kind]
	var opal=["ffcf5e","ffae3e","ffc783"][kind]
	for i in n.mesh.get_surface_count():
		var source=n.mesh.surface_get_material(i)
		if source is ShaderMaterial:
			var k=int(source.get_shader_parameter("mode"))
			var tint=Color(dye if k in [0,3] else ("394e88" if k==2 else opal))
			var varnish=Plate.coating(k,tint).duplicate()
			varnish.set_shader_parameter("emboss",.68 if k!=2 else .397)
			n.set_surface_override_material(i,varnish)
		elif source is StandardMaterial3D and source.emission_enabled:
			var enamel=source.duplicate()
			enamel.emission=Color("ffe4a4")
			enamel.albedo_color=Color(opal)
			enamel.emission_energy_multiplier=1.641
			n.set_surface_override_material(i,enamel)
func _lane(parent:Node3D,kind:int,width:float,length:float,ghost:=false,side_door:=false):
	var p=group(parent)
	p.scale=V(width,1.,length)
	var deck=_metal(p,"Walk")
	if kind>0:
		for direction in [-1.,1.]:
			if side_door and direction>0.:
				_metal(p,"Rail",V(1.181,0,-2.151)).scale.z=.369
			else:_metal(p,"Rail",V(1.181*direction,0,0))
	if kind==2:_metal(p,"Tunnel")
	for piece in p.get_children():
		if piece is MeshInstance3D:_positive(piece,kind)
	if not ghost:
		_solid(parent,V(0,-.103,0),V(2.517*width,.206,7.667*length))
		if kind>0:
			for direction in [-1.,1.]:
				if side_door and direction>0.:
					_solid(parent,V(1.18*width,.45,-2.151),V(.077,.94,2.63))
				else:_solid(parent,V(direction*1.18*width,.45,.0),V(.077,.94,7.12*length))
		if kind==2:
			_solid(parent,V(.0,2.626,.0),V(2.327*width,.161,6.1*length))
	return deck
func _mount_image(parent:Node3D,pos_r:Vector3,im:Texture2D,height:=.926):
	var ob=group(parent,pos_r)
	ob.scale=Vector3.ONE*height
	_metal(ob,"Frame")
	var image=Plate.photo(ob,V(0,0,.007),im,Vector2(.853,.474),.182)
	for x in [-.256,.256]:_metal(ob,"Clip",V(x,.318,.003))
	hung.append([ob,image])
	return ob
func _wire(parent:Node3D,where:Vector3,turn:float,k:int,personal:=false,fresh:=false):
	var frame=group(parent,where)
	frame.rotation.y=turn
	_metal(frame,"Rack")
	_solid(frame,V(.0,1.06,.0),V(2.59,2.28,.194))
	for i in 4:
		var s=1. if i%2==0 else -1.
		var t:Texture2D=_user_album[i] if personal and i<_user_album.size() else Plate.archive((k+i)%9)
		var picture=_mount_image(frame,V(.531*s,1.918-.83*(i/2),.004),t,.897)
		picture.rotation.z=(.032+.023*sin(k+i))*s
		if fresh:plates_on_wire.append(picture)
	var beam=_pool(frame,V(.0,1.7,1.052),"ffddd7",2.82,.982)
	beam.light_volumetric_fog_energy=.25
	beam.light_specular=.047
	equipment.append(frame)
	return frame
func _dip(p:Node3D,x:float,z:float,n:int):
	var tray=group(p,V(x,.8665,z))
	_metal(tray,"Tray")
	Plate.tray(tray,Vector3.ZERO)
	var still=Plate.photo(tray,V(-.025,.043,.0),Plate.archive(n),Vector2(.312,.1755),.08)
	still.rotation=V(-PI*.5,.12,.0)
	still.material_override.set_shader_parameter("glow",.296)
	var tool=_metal(tray,"Tongs",V(.176,.092,-.055))
	tool.rotation=V(.145,-.117,.0)
	tapes.append([still,n])
	return tray
func _bench(p:Node3D,where:Vector3,turn:float,number:int,end:=false):
	var q=group(p,where)
	q.rotation.y=turn
	_metal(q,"Bench")
	_solid(q,V(.0,.436,.0),V(2.459,.881,.864))
	_metal(q,"Angle",V(-1.097,.864,.0),-1.796)
	var glint=_pool(q,V(-.821,1.523,-.061),PARCHMENT,3.62,.824,true)
	glint.light_volumetric_fog_energy=.091
	glint.light_specular=.121
	var base=_metal(q,"Enlarger",V(.0,.867,-.031))
	var head=_metal(q,"Carriage",V(.0,1.653,-.031))
	_solid(q,V(0,1.454,0),V(.467,1.117,.453))
	_metal(q,"Timer",V(-.493,.8665,.052),.163)
	_metal(q,"Chemistry",V(.828,.8665,-.203))
	_metal(q,"Chemistry",V(-.733,.141,.007))
	_metal(q,"Safety",V(1.093,.8665,-.143))
	_pool(q,V(1.097,1.018,-.126),TRACE,1.986,.371)
	_dip(q,.629,.184,number%9)
	_dip(q,-.804,.182,(number+2)%9).rotation.y=-.112
	var beam=Plate.beam(q,V(.0,1.127,.031),.387,.033,.216,"ff4b38",.416)
	var proof=Plate.photo(q,V(.0,.9361,.021),Plate.archive(9 if end else (number+4)%9),Vector2(.331,.186),.481)
	proof.rotation.x=-PI*.5
	proof.material_override.set_shader_parameter("glow",.422)
	var glow=SpotLight3D.new()
	q.add_child(glow)
	glow.position=V(.0,1.279,.041)
	glow.rotation.x=-PI*.5
	glow.light_color=Color("ff4738")
	glow.spot_range=.733
	glow.spot_angle=35.
	glow.spot_angle_attenuation=.816
	glow.light_specular=.28
	glow.light_energy=.618
	glow.shadow_enabled=end
	glow.shadow_bias=.009
	glow.shadow_normal_bias=.226
	glow.light_size=.056
	glow.light_volumetric_fog_energy=.03
	loose.append([q,head,beam,glow])
	if end:
		carriage=head
		projection=beam
		lightpool=glow
		paper=proof
	equipment.append(q)
	return q
func _workstations():
	_bench(root,V(2.681,0,-.776),-.381,1)
	_wire(root,V(-2.969,.0,-5.743),.179,2,true)
	_wire(root,V(3.21,.0,-5.957),-.153,5)
	_wire(root,V(5.659,.0,3.19),-1.418,3)
	_wire(root,V(-5.674,.0,4.121),1.4,7)
	_bench(root,V(-5.938,0,-17.098),1.413,1)
	_wire(root,V(-6.207,0,-21.106),1.529,6)
	_wire(root,V(5.623,0,-17.722),-1.304,0)
	_bench(root,V(2.981,.0,-20.498),-.178,3)
	_wire(root,V(5.886,.0,-28.847),-1.212,6)
	_wire(root,V(-2.443,.0,-38.918),.119,0)
	_wire(root,V(2.781,.0,-48.11),.351,1)
	_bench(root,V(5.78,.0,-50.09),-1.538,2)
	for i in 6:
		var z=-59.67-i*2.8
		var side=1 if i%2 else -1
		var pt=V(side*(2.744+.618*sin(i*2.138)),.0,z)
		if i%3==1:_bench(root,pt,-side*.517,3+i)
		else:_wire(root,pt,-side*.259,i)
func _tour():
	var loft=group(root,BOOTH)
	var platform=_metal(loft,"Floor",V(.0,.0,-.751))
	platform.scale=V(.797,1.,1.163)
	_solid(loft,V(.0,-.592,-.751),V(3.213,1.184,4.667))
	# Make the ramp surface meet the foremost edge of the platform.
	# Even a 6 cm lip here kept the capsule trapped on the upper floor.
	var low:=Vector3(-4.656,-.012,-18.786)
	var high:=Vector3(-4.656,BOOTH.y-.001,BOOTH.z-.751+4.667*.5)
	var ramp=group(root,low.lerp(high,.5))
	ramp.rotation.x=atan2(high.y-low.y,low.z-high.z)
	_lane(ramp,1,.87,low.distance_to(high)/7.667)
	_wire(loft,V(-.965,0,-.867),1.361,5)
	cat=actor(root,"raana",BOOTH+V(.04,.0,-1.46),-.257)
	if cat.has_method("place"):cat.place(7)
	host.perform(cat,"sit",90.)
	host.cat_song(7,cat)
	var lamp_cat=_pool(loft,V(.582,1.848,-.261),"fff1e2",3.,1.728)
	var shelf=group(root,V(-2.189,.0,-21.077))
	_metal(shelf,"Bench",V(0,0,0),PI*.5)
	_solid(shelf,V(.0,.426,.0),V(.873,.867,2.446))
	var trace=preload("res://actors/trail.gd").new()
	shelf.add_child(trace)
	trace.dress(7,V(.092,.867,.709),1.492)
	_metal(shelf,"Safety",V(.124,.867,-.811))
	_pool(shelf,V(.114,1.637,.503),"f2d5bc",2.574,1.155)
	_metal(shelf,"Timer",V(.062,.867,.008),1.343)
	girl=actor(root,"tomori",V(4.34,0,-18.613),-.714)
	host.perform(girl,"wave",1.408,cam.position)

func _reunion():
	desk=_bench(root,REVIVE,.0,4,true)
	_wire(root,REVIVE+V(3.751,.0,-.424),-.544,1,true)
	_wire(root,REVIVE+V(-3.636,.0,-.462),.632,6,false,true)
	for s in [-1.,1.]:
		_bench(root,V(5.94,.0,-85.502)*V(s,1.,1.),-s*PI*.5,1)
		_gallows(root,REVIVE+V(1.401*s,3.241,1.591),true)
	mutsumi=actor(root,"mutsumi",REVIVE+V(.863,.0,1.087),.0)
	mutsumi.visible=false
	host.perform(mutsumi,"reach",2.11,cam.position)
	camera_loop=handoff.build(self)
	handoff.bind(mutsumi)
	doll=actor(root,"plush",ALTAR+V(.0,.071,.034),-.14)
	doll.scale=Vector3.ONE*.623
	var night=group(root,SUNSET)
	_metal(night,"Frame").scale=V(6.32,6.34,3.)
	screen_gate=Plate.photo(night,V(.0,.0,.022),Plate.archive(9),Vector2(5.52,3.105),.843)
	screen_gate.material_override.set_shader_parameter("glow",.864)
	screen_gate.material_override.set_shader_parameter("frame_rect",Vector4(.668,.056,.332,.332))
	screen_gate.material_override.set_shader_parameter("develop",.0)
	var light=_pool(night,V(.0,.673,1.599),"ffcca6",6.68,1.427,true)
	light.light_volumetric_fog_energy=.583
	light.light_specular=.021
	_solid(night,V(.0,.0,.0),V(5.81,4.161,.149))

func _presentation(dt:float):
	drying_line.tick(pos,clock)
	var w=int(round(pos.z/3.))
	if w!=_focal_index or _focal_section!=stage:
		_focal_index=w
		_focal_section=stage
		for p in walls:p.visible=abs(p.position.z-pos.z)<44.
		for q in equipment:q.visible=abs(q.global_position.z-pos.z)<26.
		for q in pier:q.visible=abs(q.position.z-pos.z)<42.
		for q in sources:q[0].visible=abs(q[0].position.z-pos.z)<38.
		girl.visible=stage<=2 and abs(girl.position.z-pos.z)<19.9
		cat.visible=abs(cat.position.z-pos.z)<17.6
		doll.visible=not lifted and abs(desk.position.z-pos.z)<18.
		for q in light_zones:q[0].visible=abs(q[0].global_position.z-pos.z)<33.
	for q in moving_rolls:
		if q.is_visible_in_tree():q.rotation.z+=dt*.511
	for q in loose:
		if not q[0].visible or q[0]==desk:continue
		var f=sin(clock*.921+q[0].position.z)
		q[1].position.y=1.643+.037*f
		q[2].scale.y=.381+.037*f
		q[2].position.y=1.125+.0185*f
		q[3].light_energy=.713+.163*f
	for q in hung:
		if q[0].is_visible_in_tree():q[0].rotation.x=.031*sin(clock*1.241+q[0].global_position.x*.756)
	for q in tapes:
		if q[0].is_visible_in_tree():q[0].position.y=.045+.002*sin(clock*2.22+q[1])
	if girl.visible:
		var to=cam.position-girl.position
		girl.rotation.y=lerp_angle(girl.rotation.y,atan2(to.x,to.z),1.-exp(-dt*2.973))
	if stage==2 and pos.y>.932 and cat.visible and cat.in_shot(cam) and pos.distance_to(cat.position)<2.43 and not host.has_mark("raana:07"):
		var ray=PhysicsRayQueryParameters3D.create(cam.global_position,cat.face.global_position,1)
		ray.hit_from_inside=false
		var hit=get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or hit.position.distance_to(cat.face.global_position)<.35:
			host.mark("raana:07")
			host.perform(cat,"nod",1.42,cam.global_position)

func _suspension():
	var black_and_white=preload("res://episodes/develop/argent/ribbon.gd")
	for bench in [[.0,.0,-3.487,2],[.0,.0,-22.81,5],[.0,.0,-42.76,1],[.0,.0,-66.651,3],[.0,.0,-84.995,5]]:
		var rig=group(root,V(bench[0],bench[1],bench[2]))
		equipment.append(rig)
		for i in [-1.,1.]:
			var n=int(bench[3])
			var high=4.65+.43*sin(n*2.+i)
			var reel=V(i*4.531,high,.0)
			var out=V(i*6.81,3.871,-1.22)
			var left=_metal(rig,"Spool",reel,.0)
			left.scale=Vector3.ONE*2.647
			moving_rolls.append(left)
			var pin=drum(rig,reel+V(.0,.0,-.349),.031,.81,"595b5d")
			pin.rotation.x=PI*.5
			var axis=bar(rig,reel+V(.0,.0,-.644),V(i*6.991,high,-.644),.113,"706f73")
			black_and_white.hang(rig,[reel+V(-.522*i,.07,.0),reel+V(-.364*i,-.89,.13),V(i*4.991,high-1.616,.476),V(i*6.07,high-1.482,-.191),out],.426,Vector3.FORWARD,-i*1.49,n+int(i)+1,i>0)
			if n!=5:
				black_and_white.hang(rig,[V(i*6.807,3.482,1.614),V(i*5.36,3.871,2.019),V(i*3.94,3.148,3.311),V(i*2.89,3.763,2.744),V(i*2.181,6.943,3.031)],.333,Vector3.FORWARD,i*.806,n+4,i<0)
		black_and_white.hang(rig,[V(-4.271,4.461,.051),V(-3.346,4.721,1.433),V(-2.141,3.806,1.68),V(-.591,3.739,.861),V(1.981,4.708,.529),V(3.11,4.167,.246),V(4.372,4.551,.0)],.427,Vector3.FORWARD,-.843,bench[3]+1,true)
	for i in pier.size():
		var rig=pier[i]
		for s in [-1.,1.]:
			var wheel=_metal(rig,"Spool",V(5.911*s,-.06,.672),PI*.5)
			wheel.scale=Vector3.ONE*5.381
			moving_rolls.append(wheel)
			black_and_white.hang(rig,[V(5.843*s,.12,1.872),V(5.811*s,-.79,2.391),V(5.173*s,-1.141,1.522),V(3.91*s,-1.476,.488),V(5.119*s,-1.042,-.411),V(5.948*s,-.293,-2.881)],.722,Vector3.UP,-1.857*s,i*3+1,false)
			black_and_white.hang(rig,[V(6.46*s,3.183,.961),V(5.061*s,3.572,1.57),V(3.9*s,5.364,.989),V(4.711*s,6.94,.516),V(5.729*s,6.172,.317),V(5.93*s,.411,-.576)],.659,Vector3.BACK,-1.176*s,5+i,true)
	var spill=group(root,V(3.547,0,-27.913))
	spill.name="FallenReel"
	equipment.append(spill)
	var bearing=_metal(spill,"Spool",V(.0,1.239,.0),.186)
	bearing.scale=Vector3.ONE*4.907
	_solid(spill,V(.0,1.15,.0),V(2.365,2.317,.926))
	var axle=_metal(spill,"Spool",V(.963,.294,.46),.765)
	axle.rotation.x=PI*.5
	axle.scale=Vector3.ONE*3.768
	_solid(spill,V(.933,.28,.493),V(1.483,.574,1.548))
	var base=_metal(spill,"Spool",V(-.713,.287,.0),1.467)
	base.rotation.x=PI*.5
	base.scale=Vector3.ONE*3.262
	_solid(spill,V(-.738,.247,.0),V(1.486,.521,1.355))
	black_and_white.hang(spill,[V(-.873,1.726,.074),V(.0,2.193,-.012),V(1.127,1.967,.382),V(.683,1.136,1.1),V(.736,.648,1.292),V(.162,.206,1.711),V(-.64,.031,1.741)],.357,Vector3.BACK,1.483,4,false)
	black_and_white.hang(spill,[V(.289,2.053,.0),V(-.877,1.628,.419),V(-1.415,.236,.771),V(-1.485,.031,1.486),V(-.89,.56,1.41),V(-.382,.026,1.979)],.426,Vector3.BACK,1.279,6,true)
	_pool(spill,V(.132,2.91,1.592),PARCHMENT,4.74,1.32)
	for s in [-1.,1.]:
		var shade=V(s*2.322,.008,-29.593)
		_metal(root,"Safety",shade)
		_pool(root,shade+V(.0,.341,.0),TRACE,2.657,1.323)

