extends Node3D
const COPYBOOK=preload("res://wording.gd")

# Dressing unit. The mirror uses a reflected observer, never the gameplay viewport.
const MZ = -0.10
const REF_LAYER = 1 << 18
const GLASS_SIZE:=Vector2(2.45,1.64)
const GLASS_WIDTH:=[918,1470,1960]
const Fabrics=preload("res://set/surface.gd")
const Joinery=preload("res://prologue/salon_trim.gd")
var game
var reflection: SubViewport
var eye: Camera3D
var mirror: MeshInstance3D
var silver_live:=false
var reflected_pose:=Transform3D.IDENTITY
var silver_quality:=-1
var fixed_rows:={}
var waiting := true
var taken := {}

var switch_light: OmniLight3D
var led: MeshInstance3D
var angle := 0.0

func setup(g):
	game=g
	name="Dressing"
	_load_millwork()
	await preload("res://set/reel_stock.gd").next_frame(12.0/100.)
	_shell()
	_window()
	await preload("res://set/reel_stock.gd").next_frame(16.0/100.)
	_mirror()
	await preload("res://set/reel_stock.gd").next_frame(21.0/100.)
	_vanity()
	await preload("res://set/reel_stock.gd").next_frame(27.0/100.)
	_headset()
	await preload("res://set/reel_stock.gd").next_frame(32.0/100.)
	_cases()
	_instance_trim()

# The shell and every visible fitting are shared evaluated Blender meshes.
# Collision volumes have no visual representation.
static var pieces:={}
func _load_millwork():
	if not pieces.is_empty():return
	var model:=preload("res://set/reel_stock.gd").model("res://set/marina.case")
	if not model:return
	var paints:={}
	for part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for s in part.mesh.get_surface_count():
			var dye:StandardMaterial3D=part.mesh.surface_get_material(s)
			var family:=dye.resource_name.get_slice(".",0)
			var id:=family+dye.albedo_color.to_html()
			if not paints.has(id):paints[id]=_varnish(dye,family)
			part.mesh.surface_set_material(s,paints[id])
		pieces[String(part.name)]=Joinery.palette(String(part.name),part.mesh)
	model.free()

func _varnish(p:StandardMaterial3D,family:String)->Material:
	var dye:=p.albedo_color
	match family:
		"Fibre","CostumeStill","BayStill":return _print(p,family)
		"gilt","gilded","cane","copper","brass","gold":return Fabrics.pigment("metal",dye)
		"lacquer","walnut","darkoak","pine","cedar","midnight","sea":return Fabrics.pigment("oak",dye)
		"canvas","linen","paint":return Fabrics.pigment("linen",dye)
		"velvet","merlot":return Fabrics.pigment("velvet",dye)
		"petrol":return Fabrics.pigment("hide",dye)
		"shore":return Fabrics.pigment("parquet",Color.WHITE)
		"peach","hot","diffuser","bulb":
			p.emission_enabled=true
			p.emission=dye
			p.emission_energy_multiplier={"peach":.53,"hot":1.26,"diffuser":.79,"bulb":.69}[family]
		"alabaster","mint","glaze","darkglass","blush","powderblue","pearl","rouge":
			p.roughness=.211
			p.clearcoat_enabled=true
			p.clearcoat=.639
			p.clearcoat_roughness=.171
		_:
			p.roughness=.349
	p.cull_mode=BaseMaterial3D.CULL_DISABLED
	return p

func _fit(key:String,pt:Vector3,az:=.0,scope:Node=null)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=key
	n.mesh=pieces[key]
	(scope if scope else self).add_child(n)
	n.position=pt
	n.rotation.y=az
	if key in ["Silver","Socket","Opal"]:n.layers=REF_LAYER
	if key in ["Silver","Socket","Opal","Jardin","MouldedWall","Pendant","Ceiling","Carpet","Floor","Pilaster","WallLamp","Niche"]:
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if key in ["Socket","Opal","Jade","Pendant","MouldedWall","Pilaster","WallLamp"]:
		# Keep each wall in its own culling cell and every socket on the
		# mirror's private layer. No props with a hinge, switch or focus.
		var zone:=key+str(signf(az) if key in ["MouldedWall","Pilaster","WallLamp"] else 0.)
		if not fixed_rows.has(zone):fixed_rows[zone]=[]
		fixed_rows[zone].append(n)
	return n

func _instance_trim():
	for key in fixed_rows:
		var row:Array=fixed_rows[key]
		if row.size()<2:continue
		var first:MeshInstance3D=row[0]
		var parent:=first.get_parent()
		var pack:=MultiMesh.new()
		pack.transform_format=MultiMesh.TRANSFORM_3D
		pack.mesh=first.mesh
		pack.instance_count=row.size()
		var batch:=MultiMeshInstance3D.new()
		batch.name="Fixed"+str(key).replace(".","_")
		batch.layers=first.layers
		batch.cast_shadow=first.cast_shadow
		batch.gi_mode=first.gi_mode
		for i in row.size():
			var item:MeshInstance3D=row[i]
			assert(item.get_parent()==parent and item.mesh==first.mesh and not item.get_child_count())
			pack.set_instance_transform(i,item.transform)
		batch.multimesh=pack
		parent.add_child(batch)
		for item in row:item.free()
	fixed_rows.clear()

func _solid(n:Node3D,p:Vector3,size:Vector3):
	var body:=StaticBody3D.new()
	n.add_child(body)
	body.position=p
	var collider:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	collider.shape=shape
	body.add_child(collider)


func _group(n:Node3D,p:Vector3)->Node3D:
	var k=Node3D.new()
	n.add_child(k)
	k.position=p
	return k

func _geo(n:Node3D,mesh:Mesh,p:Vector3,c:String,e:=0.0)->MeshInstance3D:
	var vis=MeshInstance3D.new()
	n.add_child(vis)
	vis.position=p
	vis.mesh=mesh
	vis.material_override=game.mat(c,e)
	return vis

func _ball(n:Node3D,p:Vector3,r:float,c:String,e:=0.0)->MeshInstance3D:
	var m=SphereMesh.new()
	m.radius=r
	m.height=2*r
	m.radial_segments=18
	m.rings=9
	return _geo(n,m,p,c,e)

func _lamp(p:Vector3,c:String,power:float,distance:float):
	var light=OmniLight3D.new()
	add_child(light)
	light.position=p
	light.light_energy=power
	light.light_color=Color(c)
	light.omni_range=distance
	light.omni_attenuation=.8
	if (p.y>2. and p.z>0. and p.x<-1.) or p.z<-4.:
		light.shadow_enabled=true
		light.omni_shadow_mode=OmniLight3D.SHADOW_CUBE
		light.shadow_opacity=.42
		light.light_size=.045
	return light

func _shell():
	_fit("Floor",Vector3(.0,.0,-1.))
	_solid(self,Vector3(.0,-.1,-1.),Vector3(10.,.2,10.))
	_fit("Ceiling",Vector3(.0,4.501,-1.))
	# Close the whole volume, including the return over the two door jambs.
	# The oak stops leave 2.646 m clear beneath a 3.407 m high soffit.
	_solid(self,Vector3(.0,4.60,-1.),Vector3(10.36,.24,10.39))
	_solid(self,Vector3(.0,3.9655,-6.042),Vector3(3.39,1.117,.3))
	for x in [-2.32,2.32]:
		for z in [-3.426,1.161]:_fit("Pendant",Vector3(x,4.478,z))
	for d in [-1.,1.]:
		_solid(self,Vector3(d*5.1,2.25,-1.),Vector3(.2,4.5,10.))
		_solid(self,Vector3(d*3.25,2.25,-6.07),Vector3(3.5,4.5,.145))
		_solid(self,Vector3(d*1.5085,1.734,-6.042),Vector3(.371,3.468,.3))
		var back:=_fit("MouldedWall",Vector3(d*3.25,.0,-6.04))
		back.scale.x=1.4003
		_fit("WallLamp",Vector3(d*3.25,2.183,-5.975))
		for j in 4:
			var p:=Vector3(d*5.041,.0,-4.75+2.5*j)
			var turn:float=-d*PI*.5
			_fit("MouldedWall",p,turn)
			_fit("Pilaster",p+Vector3.BACK*1.25,turn)
			if d>0. and j==1:continue
			_fit("WallLamp",p+Vector3(-d*.096,2.137,.0),turn)
	_fit("Carpet",Vector3(-2.2,.0,.83))
	_fit("Niche",Vector3(.0,.0,-5.926))
	_fit("Armoire",Vector3(4.415,.0,-2.309),-PI*.5)
	_solid(self,Vector3(4.447,1.436,-2.309),Vector3(1.041,2.872,2.174))
	_lamp(Vector3(1.2,2.85,-3.8),"b8eaff",1.02,5.4)
	_lamp(Vector3(-1.4,2.75,2.8),"ff8875",.68,3.3)

func _window():
	_solid(self,Vector3(.0,2.25,4.1),Vector3(10.,4.5,.2))
	_fit("Jardin",Vector3(.0,.0,4.031))
	for x in [-4.296,-3.918,-1.368,1.261,3.027]:
		_fit("Jade",Vector3(x,.63959,4.027),x)
	var parcel=preload("res://prologue/window_parcel.gd").new()
	add_child(parcel)
	parcel.place(game)

func _mirror():
	var unit:=_group(self,Vector3(-2,1.715,MZ))
	game.cam.cull_mask=(game.cam.cull_mask|REF_LAYER)&~(1<<17)
	_fit("Silver",Vector3.ZERO,.0,unit)
	_solid(unit,Vector3(.0,.14,-.167),Vector3(3.68,2.54,.22))
	for d in [-1.,1.]:
		for j in 7:
			var p:=Vector3(d*1.55,-.64+j*.244,.066)
			_fit("Socket",p,.0,unit)
			_fit("Opal",p,.0,unit)

	_lamp(Vector3(-2.7,2.14,.66),"ffd5a4",.52,3.05)
	_lamp(Vector3(-.55,1.72,.55),"ffcbac",.47,2.6)
	if DisplayServer.get_name()=="headless":
		return
	reflection=SubViewport.new()
	reflection.name="Silver"
	reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
	reflection.size=_silver_size(int(game.controls.prefs.quality))
	reflection.world_3d=get_viewport().world_3d
	reflection.msaa_3d=Viewport.MSAA_DISABLED
	reflection.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	reflection.use_taa=false
	reflection.gui_disable_input=true
	reflection.canvas_cull_mask=0
	add_child(reflection)
	eye=Camera3D.new()
	reflection.add_child(eye)
	eye.current=true
	var quad=QuadMesh.new()
	quad.size=GLASS_SIZE
	mirror=MeshInstance3D.new()
	mirror.mesh=quad
	unit.add_child(mirror)
	mirror.position.z=.025
	mirror.layers=REF_LAYER
	mirror.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var surface=ShaderMaterial.new()
	surface.shader=preload("res://dressing_mirror.gdshader")
	surface.set_shader_parameter("silver",reflection.get_texture())
	mirror.material_override=surface
	game.cam.cull_mask = (game.cam.cull_mask|REF_LAYER)&~(1<<17)

func _silver_size(tier:int)->Vector2i:
	var w:int=GLASS_WIDTH[tier]
	return Vector2i(w,roundi(w*GLASS_SIZE.y/GLASS_SIZE.x))

func _silver_environment(source:Environment)->Environment:
	# Inherit the shot's sky, grading and practical lights. The reflected
	# camera must not start a second GI solver or trace the mirror again.
	var plate:=source.duplicate(false) as Environment
	plate.fog_enabled=false
	plate.volumetric_fog_enabled=false
	plate.sdfgi_enabled=false
	plate.ssil_enabled=false
	plate.ssr_enabled=false
	plate.ssao_enabled=false
	return plate

func _sees_silver(observer:Camera3D,center:Vector3)->bool:
	var p:=observer.get_camera_transform().origin
	if p.z-center.z<=.03 or p.z>4.11 or absf(p.x)>5.12 or p.y<-.04 or p.y>4.56:return false
	if (observer.cull_mask&REF_LAYER)==0:return false
	# Clip the actual rectangle. A tight crop may miss all four corners,
	# its centre and the midpoints, yet still contain a sliver of silver.
	var r:=GLASS_SIZE*.5+Vector2(.012,.012)
	var rim:=PackedVector3Array([center+Vector3(-r.x,-r.y,0.),center+Vector3(r.x,-r.y,0.),
		center+Vector3(r.x,r.y,0.),center+Vector3(-r.x,r.y,0.)])
	for plane:Plane in observer.get_frustum():
		var next:=PackedVector3Array()
		var a:=rim[-1]
		var at:=plane.distance_to(a)
		for b in rim:
			var bt:=plane.distance_to(b)
			if (at>.0)!=(bt>.0):next.append(a.lerp(b,at/(at-bt)))
			if bt<=.0:next.append(b)
			a=b
			at=bt
		if next.is_empty():return false
		rim=next
	return true

func _process(dt):
	angle+=dt
	if waiting and led:
		var size=1+.18*sin(angle*5)
		led.scale=Vector3.ONE*size
	if not reflection:return
	var observer: Camera3D=game.cam
	var center:=mirror.global_position
	if not is_instance_valid(observer) or not observer.current or game.chapter!=1 or not mirror.is_visible_in_tree() or not _sees_silver(observer,center):
		if silver_live:reflection.render_target_update_mode=SubViewport.UPDATE_DISABLED
		silver_live=false
		return
	var pose:=observer.get_camera_transform()
	var p:=pose.origin
	var dz:=p.z-center.z
	var tier:=int(game.controls.prefs.quality)
	var moved:=p.distance_squared_to(reflected_pose.origin)>.00000225 or pose.basis.z.distance_squared_to(reflected_pose.basis.z)>.000001
	# Odd frames at rest, opposite the handset. Movement, a newly visible
	# surface, a new quality setting and low frame rates never wait a turn.
	if silver_live and not moved and tier==silver_quality and Engine.get_frames_per_second()>=60 and Engine.get_process_frames()%2==0:return
	if tier!=silver_quality:
		if reflection.size!=_silver_size(tier):reflection.size=_silver_size(tier)
		eye.environment=_silver_environment(game.env)
		silver_quality=tier
	silver_live=true
	reflected_pose=pose
	eye.cull_mask=(observer.cull_mask & ~(REF_LAYER | (1 << 19))) | (1<<17)
	eye.global_transform=Transform3D(Basis(Vector3.UP,PI),Vector3(p.x,p.y,center.z-dz))
	var z_near:=maxf(.018,dz-.003)
	var f:=z_near/dz
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	eye.set_frustum(GLASS_SIZE.y*f,Vector2(p.x-center.x,center.y-p.y)*f,z_near,180.)
	reflection.render_target_update_mode=SubViewport.UPDATE_ONCE

func _load_set(path:String)->Node3D:
	var model:=preload("res://set/reel_stock.gd").model(path)
	if not model:return Node3D.new()
	for ob in model.find_children("*","MeshInstance3D",true,false):
		# Keep the hand-linked vanity accessories and curtain anchors. The old
		# table, bottles and mirror casing have their own replacement meshes.
		if ob.name in ["Apolline_surface","Brushes_surface","Console_surface","Proscenium_surface","CallBoard_surface","CallLeaf_surface"]:
			ob.free()
			continue
		for i in ob.mesh.get_surface_count():
			var material=ob.mesh.surface_get_material(i)
			if material is StandardMaterial3D:
				material.cull_mode=BaseMaterial3D.CULL_DISABLED
				Fabrics.customize(ob,i,material)
				if material.resource_name=="glow":
					ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model

func _vanity():
	var n=_group(self,Vector3(-2,0,.32))
	var suite=_load_set("res://set/sunset.case")
	n.add_child(suite)
	_fit("Bureau",Vector3.ZERO,.0,n)
	# Seat the feet on the lacquer and the raised writing pad, away from
	# its two rounded metal inlays. Move interactive assemblies as a unit.
	_fit("Perfumery",Vector3(1.330,.82209,.116),.0,n)
	_fit("PowderBrush",Vector3(-1.522,.82209,.141),.0,n)
	suite.find_child("LampFoot",true,false).position+=Vector3(-.037,-.00191,.0)
	suite.find_child("Carryall",true,false).position.y-=.00101
	suite.find_child("Rouge",true,false).position.y-=.00101
	suite.find_child("CallBoard",true,false).position.z-=.071
	_solid(n,Vector3(0,.772,0),Vector3(3.75,.10,.92))
	for j in [-1,1]:
		_solid(n,Vector3(1.45*j,.365,0),Vector3(.76,.71,.83))
	var cap=suite.find_child("Snapcap",true,false)
	cap.scale=Vector3.ONE*.52
	cap.set_meta("focus",COPYBOOK.text("ubf2a1cda53"))
	cap.set_meta("pickup_key","cap")
	game.hot(cap,Vector3.ZERO,.155,func():_collect(cap,"cap"),2.72)
	var compact=suite.find_child("Rouge",true,false)
	var lid=suite.find_child("Lid",true,false)
	compact.set_meta("focus",COPYBOOK.text("u728f8085bb"))
	game.hot(compact,Vector3(0,.09,0),.145,func():_tilt(lid,Vector3(-1.92,0,0)),2.36)
	var papers=suite.find_child("CallBoard",true,false)
	var leaf=suite.find_child("CallLeaf",true,false)
	var spine := _fit("Binder",Vector3.ZERO,.0,papers)
	var sheet := _fit("CallPage",Vector3.ZERO,.0,leaf)
	# Include lettering and staples, not just the centre of the paper mesh.
	_leaf_rest = spine.get_aabb().end.y - sheet.get_aabb().position.y + .0022
	_set_leaf(0.,leaf)
	papers.set_meta("focus",COPYBOOK.text("ueeb9580d02"))
	game.hot(papers,Vector3(0,.025,0),.161,_flip.bind(leaf))
	var lamp=suite.find_child("Lamp",true,false)
	switch_light=_lamp(Vector3(-3.08,1.15,.48),"ffd6ac",.32,1.43)
	lamp.set_meta("focus",COPYBOOK.text("udb6fd58f84"))
	game.hot(lamp,Vector3.ZERO,.185,func():
		_tilt(lamp,Vector3.ZERO,Vector3(0,0,.57))
		switch_light.light_energy=.85 if lamp.has_meta("up") and lamp.get_meta("up") else .32
	)

# Reversals continue from the current bend. Back easing is reserved for
# hard props; on a 365 mm page its negative overshoot cut through the spine.
var _leaf_rest:=.0
var _leaf_phase:=.0
var _leaf_motion:Tween

func _set_leaf(value:float,leaf:Node3D):
	_leaf_phase=clampf(value,0.,1.)
	leaf.position.y=_leaf_rest+.006*4.*_leaf_phase*(1.-_leaf_phase)
	leaf.rotation.z=1.34*_leaf_phase

func _flip(leaf:Node3D):
	var up:=not bool(leaf.get_meta("up",false))
	leaf.set_meta("up",up)
	if _leaf_motion and _leaf_motion.is_valid():_leaf_motion.kill()
	var target:=1. if up else .0
	var duration:=maxf(.06,.386*sqrt(absf(target-_leaf_phase)))
	_leaf_motion=leaf.create_tween()
	_leaf_motion.tween_method(_set_leaf.bind(leaf),_leaf_phase,target,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	game.sfx("click")

func _tilt(item:Node3D,high:Vector3,low:=Vector3.ZERO):
	var turn=not item.get_meta("up",false)
	item.set_meta("up",turn)
	var tween=item.create_tween()
	tween.tween_property(item,"rotation",high if turn else low,.33).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	game.sfx("click")

var case_prototype:Node3D
var cold_table:Node3D
func _headset():
	var desk=_group(self,Vector3(1.80,0,-4.78))
	var kit=_load_set("res://set/broadcast.case")
	desk.add_child(kit)
	case_prototype=kit.find_child("Trunk",true,false)
	cold_table=kit.find_child("Service",true,false)
	_solid(desk,Vector3(0,.47,0),Vector3(1.49,.94,.73))
	var phones=kit.find_child("Receiver",true,false)
	led=_ball(phones,Vector3(.19,-.082,-.017),.009,"63ffcb",1.44)
	_lamp(Vector3(1.58,1.65,-4.1),"ffe6c9",.39,1.75)
	phones.set_meta("focus",COPYBOOK.text("u7557a47ce9"))
	phones.set_meta("pickup_key","headset")
	waiting=false
	led.material_override=game.mat("315751")

func _collect(item:Node3D,what:String):
	if taken.has(what):
		return
	taken[what]=true
	if what=="headset":
		waiting=false
	game.flag(what)
	game.sfx("click")
	var tween=item.create_tween().set_parallel()
	tween.tween_property(item,"position",item.position+Vector3.UP*.22,.24).set_trans(Tween.TRANS_SINE)
	tween.tween_property(item,"scale",Vector3.ONE*.01,.175).set_delay(.125)
	tween.chain().tween_callback(item.hide)
	
func _cases():
	# Rubber soles and lid planes measured on the evaluated Trunk mesh.
	# All four pads bear on the flat panel, clear of the rounded edge.
	const SOLE:=.0285
	const LID:=.8295
	const GUARD:=.8455
	var anchor_pos:=[Vector3(4.23,0,1.62),Vector3(4.23,0,.28),Vector3(4.23,LID-SOLE,.28),Vector3(-4.12,0,-3.92)]
	var east:Array[Node3D]=[]
	for i in anchor_pos.size():
		var truck:Node3D=case_prototype if i==0 else case_prototype.duplicate()
		if i==0:truck.reparent(self,false)
		else:add_child(truck)
		truck.position=anchor_pos[i]-Vector3.UP*SOLE
		truck.rotation.y=.26 if i==3 else -PI*.5
		if i<3:east.append(truck)
		if i==0:_solid(truck,Vector3.UP*((GUARD+SOLE)*.5),Vector3(1.18,GUARD-SOLE,1.17))
	Joinery.luggage(self,east)
	cold_table.reparent(self,false)
	cold_table.position=Vector3(-3.41,0,-1.88)
	_solid(cold_table,Vector3(0,.499,0),Vector3(1.84,.986,.943))
	_fit("Screen",Vector3(-1.81,.0,-1.79),PI*.5)
	_solid(self,Vector3(-1.81,1.02,-1.79),Vector3(.42,2.04,1.56))

var foyer

func hatch(mount:Node3D):
	foyer=preload("res://prologue/salon_pair.gd").new()
	foyer.name="HingedEntrance"
	mount.add_child(foyer)
	foyer.position=-mount.position
	foyer.build(self)

func open_hatch(spread:float):
	if is_instance_valid(foyer):foyer.open(spread)

func seal(mount:Node3D):
	_fit("Seal",Vector3.ZERO,.0,mount)

func stool(mount:Node3D):
	_fit("Stool",Vector3.DOWN*.01,.0,mount)


func _stock_image(id:String)->ImageTexture:
	return preload("res://set/reel_stock.gd").texture("res://set/ivory/"+id+".jpg",id.ends_with("_normal"))

func _print(p:StandardMaterial3D,family:String)->Material:
	var clean:=family=="Fibre"
	p.albedo_texture=_stock_image("ivory_tone" if clean else ("costume" if family=="CostumeStill" else "veranda"))
	p.cull_mode=BaseMaterial3D.CULL_DISABLED
	p.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	p.roughness=.881 if clean else .592
	p.metallic=.0
	p.metallic_specular=.21
	if clean:
		p.uv1_triplanar=true
		p.uv1_scale=Vector3.ONE*1.74
		p.normal_enabled=true
		p.normal_texture=_stock_image("ivory_normal")
		p.normal_scale=.443
		p.roughness_texture=_stock_image("ivory_rough")
		p.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	return p

