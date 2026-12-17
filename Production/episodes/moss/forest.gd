extends Node3D

const PIGMENT:=preload("res://episodes/moss/veneer.gd")
const TRANSLUCENT:=preload("res://episodes/moss/dome.gdshader")
const SUN:=preload("res://episodes/moss/wash.gdshader")
const WATER:=preload("res://episodes/moss/stream.gdshader")
const NAP:={
	"Hood":1,"Ruffle":1,"Flake":2,"Gill":3,"Lamella":3,"Ridge":3,"Stipe":4,
	"FeltWhite":5,"FeltAmber":5,"FeltIris":5,"FeltCoral":5,
	"Canary":6,"Filament":6,"Saffron":6,"Seed":6,"bell":6,"blossoms":6,"cherry":6,"cloud":6
}
const SHADOW:=preload("res://episodes/moss/shade.gdshader")
const FLOWERS:=["Daisy","Poppy","Buttercup","Iris"]
const CAKES:=["Macaron","MacaronMint","MacaronViolet"]
const BOOKS:=["RedBook","BlueBook","GreenBook"]
const FIBRES:={
	"cherry":["walnut","ebony","teak","pear","scotch"],
	"brass":["brass","gold","gilded","cane"],
	"case":["shellac","indigo","tuscan","amber","plum","damask"],
	"brocade":["silk","curtain","stamp","mulberry"],
	"paper":["paper","vellum","cake","flake","cotton"],
	"ink":["paperink","sole","chalk"],
	"glaze":["porcelain","brim","coral","custard","sky","mint","iris","dusky","berry","icing","candy"],
	"sugar":["baked","sugar"],
	"cocoa":["cassia","chocolate","ash"],
	"plaster":["stucco","slate"]
}

static var masters:={}
static var dyes:={}
var clusters:={}
var bobbing:=[]
var butterflies:=[]
var sway:=[]
var rng:=RandomNumberGenerator.new()
var time:=.0
var sky:WorldEnvironment
var moving:=false
# The miniature walker has an explicit step solver, whereas raycasts
# need static shapes. Both take their dimensions from these same posts.
var uprights:Array[Vector4]=[]
var post_tops:Array[float]=[]
var posts:StaticBody3D

func pillar(base:Vector3,radius:float,rise:float):
	if not posts:
		posts=StaticBody3D.new()
		posts.name="CarvedUprights"
		add_child(posts)
	var body:=CollisionShape3D.new()
	var drum:=CylinderShape3D.new()
	drum.radius=radius
	drum.height=rise
	body.shape=drum
	body.position=base+Vector3.UP*(rise*.5)
	posts.add_child(body)
	uprights.append(Vector4(base.x,base.z,radius,base.y))
	post_tops.append(base.y+rise)

func stop_at_posts(pos:Vector3,prior:Vector3,radius:float,rise:float)->Vector3:
	var flat:=Vector2(pos.x,pos.z)
	for j in uprights.size():
		var post:=uprights[j]
		if pos.y+rise<post.w or pos.y>post_tops[j]:continue
		var centre:=Vector2(post.x,post.y)
		var delta:=flat-centre
		var limit:=radius+post.z
		if delta.length_squared()>=limit*limit:continue
		if delta.length_squared()<.0000001:
			delta=Vector2(prior.x,prior.z)-centre
			if delta.is_zero_approx():delta=Vector2.RIGHT
		flat=centre+delta.normalized()*(limit+.0001)
	return Vector3(flat.x,pos.y,flat.y)
var host

func prepare(owner_game):
	host=owner_game
	rng.seed=81720126
	if not masters.is_empty():return
	var props:=preload("res://set/reel_stock.gd").model("res://episodes/moss/moss.cast")
	if not props:return
	for ob:MeshInstance3D in props.find_children("*","MeshInstance3D",true,false):
		var shape:=ob.mesh
		for i in shape.get_surface_count():
			var dye:StandardMaterial3D=shape.surface_get_material(i)
			var key:=dye.resource_name.get_slice(".",0)
			if ob.name=="Key" and key=="porcelain":key="ivory"
			if ob.name=="Black" and key in ["ebony","sole"]:key="black"
			if ob.name in ["Fleece","Island"] and key in ["thyme","moss","sorrel"]:key="tuft_"+key
			if not dyes.has(key):dyes[key]=finish(key,dye)
			shape.surface_set_material(i,dyes[key])
		masters[String(ob.name)]=shape
	props.free()

func finish(key:String,dye:StandardMaterial3D)->Material:
	if NAP.has(key):
		var cloth:=ShaderMaterial.new()
		cloth.shader=PIGMENT.FINISH
		cloth.set_shader_parameter("style",13)
		cloth.resource_name=key
		cloth.set_shader_parameter("hue",dye.albedo_color)
		cloth.set_shader_parameter("kind",NAP[key])
		cloth.set_shader_parameter("grain",PIGMENT.sample("felt","tone"))
		cloth.set_shader_parameter("ridge",PIGMENT.sample("felt","normal"))
		cloth.set_shader_parameter("gloss",PIGMENT.sample("felt","rough"))
		return cloth
	if key=="ivory":return PIGMENT.pigment(key,Color("fff5ed"))
	if key=="black":return PIGMENT.pigment(key,Color("1a151d"))
	if key=="window":
		dye.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		dye.albedo_color=Color(.94,.92,.71,.064)
		dye.cull_mode=BaseMaterial3D.CULL_BACK
		dye.roughness=.19
		return dye
	if key=="jar":
		var clear:=ShaderMaterial.new()
		clear.shader=TRANSLUCENT
		clear.resource_name="GlassDome"
		clear.set_shader_parameter("tooth",PIGMENT.sample("paper","normal"))
		clear.set_shader_parameter("glaze",PIGMENT.sample("paper","rough"))
		return clear
	if key.begins_with("tuft_") or key in ["thyme","moss","sorrel","jade","stem","starfruit","willow","Shamrock","Floss","Verge","LeafLine","fir","lime","willow2"]:
		var leaf:=ShaderMaterial.new()
		leaf.shader=PIGMENT.FINISH
		leaf.set_shader_parameter("style",13)
		leaf.resource_name=key
		var tufts:=key.begins_with("tuft_")
		var swatch:="moss" if tufts else "soil"
		leaf.set_shader_parameter("cushion",tufts)
		leaf.set_shader_parameter("blade",key in ["Shamrock","Floss","Verge","LeafLine"])
		leaf.set_shader_parameter("hue",dye.albedo_color)
		leaf.set_shader_parameter("grain",PIGMENT.sample(swatch,"tone"))
		leaf.set_shader_parameter("ridge",PIGMENT.sample(swatch,"normal"))
		leaf.set_shader_parameter("gloss",PIGMENT.sample(swatch,"rough"))
		leaf.set_shader_parameter("breeze",.007 if key in ["willow","starfruit","jade","Shamrock","Floss","Verge","LeafLine"] else .0017)
		leaf.set_shader_parameter("contrast",.72 if key in ["jade","willow","stem"] else 1.31)
		return leaf
	for family in FIBRES:
		if key in FIBRES[family]:return PIGMENT.pigment(family,dye.albedo_color)
	if key in ["torch","honey","dew","pollen","glassband","poppy"]:
		var light_glass:=PIGMENT.pigment("glaze",dye.albedo_color).duplicate() as ShaderMaterial
		light_glass.resource_name=key
		light_glass.set_shader_parameter("wick",{"torch":4.25,"honey":1.26,"dew":.29,"glassband":.29}.get(key,.14))
		return light_glass
	return PIGMENT.pigment("glaze",dye.albedo_color)

func branch(at:=Vector3.ZERO,az:=0.,where:Node=null)->Node3D:
	var n:=Node3D.new()
	(where if where else self).add_child(n)
	n.position=at
	n.rotation.y=az
	return n

func make(key:String,at:=Vector3.ZERO,az:=0.,amount:=1.,where:Node=null)->MeshInstance3D:
	var thing:=MeshInstance3D.new()
	thing.name=key
	thing.mesh=masters[key]
	(where if where else self).add_child(thing)
	thing.position=at
	thing.rotation.y=az
	thing.scale=Vector3.ONE*amount
	if key in ["Cloche","Window","Vault","Panel","Library","Curtain","Floor"]:thing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return thing

func instance(key:String,at:Vector3,size:=1.,az:=.0,pitch:=.0,roll:=.0):
	var id:=key+"_"+str(floori(at.z/6.))
	if not clusters.has(id):clusters[id]=[key,[]]
	var b:=Basis.from_euler(Vector3(pitch,az,roll))
	var x:=Transform3D(b.scaled(Vector3.ONE*size),at)
	clusters[id][1].append(x)

func season(distance:=22.):
	for id in clusters:
		var key:String=clusters[id][0]
		var copies:Array=clusters[id][1]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=masters[key]
		mm.instance_count=copies.size()
		for i in copies.size():mm.set_instance_transform(i,copies[i])
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=mm
		add_child(batch)
		batch.name=id
		batch.visibility_range_end=minf(distance,{"Sprig":8.3,"Cushion":6.42,"Stock":14.4,"Frond":8.1,"Daisy":14.4,"Poppy":14.4,"Iris":14.4,"Buttercup":14.4,"Toadstool":17.3}.get(key,distance))
		if key in ["Sprig","Frond","Cushion","Stock","Fern","Daisy","Buttercup","Poppy","Iris","Fleece","Clover","Acorn","Toadstool","Petal"]:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clusters.clear()

func lamp(at:Vector3,strength:=1.,radius:=2.,tint:="ffbc68")->OmniLight3D:
	var light:=OmniLight3D.new()
	light.light_color=Color(tint)
	light.light_energy=strength
	light.omni_range=radius
	light.omni_attenuation=1.34
	add_child(light)
	light.position=at
	return light

func glaze(ink:Color,flare:=false,seed_value:=.0)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=SUN
	m.set_shader_parameter("ink",ink)
	m.set_shader_parameter("spark",flare)
	m.set_shader_parameter("offset",seed_value)
	return m

func shadow(where:Node,at:Vector3,size:Vector2,weight:=.68)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	var q:=PlaneMesh.new()
	q.size=size
	var m:=ShaderMaterial.new()
	m.shader=SHADOW
	m.set_shader_parameter("weight",weight)
	q.material=m
	n.mesh=q
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	where.add_child(n)
	n.position=at
	return n

func stream(fall:=false)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=WATER
	m.set_shader_parameter("bumps",PIGMENT.sample("brass","normal"))
	m.set_shader_parameter("fall",fall)
	return m

func shaft(at:Vector3,width:float,length:float,rot:Vector3,strength:=.125):
	var q:=QuadMesh.new()
	q.size=Vector2(width,length)
	q.material=glaze(Color(1.,.86,.57,strength),false,rng.randf()*9.)
	var n:=MeshInstance3D.new()
	n.mesh=q
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.position=at
	n.rotation=rot
	n.visibility_range_end=26.
	return n

func weather(ride:=false,low:=false):
	moving=ride
	sky=WorldEnvironment.new()
	var air:=Environment.new()
	sky.environment=air
	add_child(sky)
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("9bcbd4")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("f8eadf") if not low else Color("deebeb")
	air.ambient_light_energy=.374 if not ride else .449
	air.fog_enabled=true
	air.fog_light_color=Color("ffeab9") if not low else Color("e4cb9b")
	air.fog_light_energy=.65
	air.fog_density=.015 if ride else .009
	air.fog_sun_scatter=.12
	air.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure=1.08
	air.tonemap_white=5.33
	var quality:int=host.controls.prefs.quality
	air.ssao_enabled=quality>0
	air.ssao_radius=.37 if not ride else .63
	air.ssao_intensity=2.19
	air.ssao_power=1.47
	air.ssao_detail=1.1
	air.volumetric_fog_enabled=quality>0
	air.volumetric_fog_density=.0065 if ride else .0055
	air.volumetric_fog_length=15.
	air.volumetric_fog_albedo=Color("ffdbac")
	air.volumetric_fog_temporal_reprojection_enabled=not ride
	if quality>0:
		var optics:=CameraAttributesPractical.new()
		optics.dof_blur_far_enabled=true
		optics.dof_blur_near_enabled=true
		optics.dof_blur_near_distance=.23
		optics.dof_blur_near_transition=.21
		optics.dof_blur_far_distance=2.5
		optics.dof_blur_far_transition=5.21
		optics.dof_blur_amount=.047
		host.cam.attributes=optics
	air.glow_enabled=true
	air.glow_intensity=.61
	air.glow_strength=.87
	air.glow_bloom=.014
	air.glow_hdr_threshold=1.18
	var sun:=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation=Vector3(-.84,-1.21,0.)
	sun.light_color=Color("ffdd9a")
	sun.light_energy=1.16
	sun.shadow_enabled=host.controls.prefs.quality>0
	sun.directional_shadow_max_distance=12. if not ride else 18.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur=1.72
	sun.light_angular_distance=.58
	sun.shadow_bias=.052
	sun.shadow_normal_bias=1.1
	var fill:=DirectionalLight3D.new()
	add_child(fill)
	fill.rotation=Vector3(-.31,2.41,.0)
	fill.light_color=Color("c4e5f4")
	fill.light_energy=.28 if not low else .47

func puff(at:Vector3,count:=23,reach:=1.,mist:=false,ink:=Color("ffe06c")):
	var p:=CPUParticles3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2.ONE*reach*.112
	q.material=glaze(Color(ink.r*1.45,ink.g*1.23,ink.b*1.21,1.),not mist)
	p.mesh=q
	p.amount=count
	p.lifetime=.72
	p.one_shot=true
	p.explosiveness=.79
	p.direction=Vector3.UP
	p.spread=77.
	p.gravity=Vector3.DOWN*3.6*reach
	p.initial_velocity_min=.41*reach
	p.initial_velocity_max=1.51*reach
	p.scale_amount_min=.15
	p.scale_amount_max=1.21
	p.angle_max=6.27
	p.angular_velocity_max=2.5
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position=at
	p.finished.connect(p.queue_free)

func nook(at:Vector3,scale_factor:=1.,lit:=true):
	var shelf:=make("Library",at,.0,scale_factor)
	shelf.visibility_range_end=18.
	var place:=at+Vector3(0,0,1.58)*scale_factor
	if lit:
		make("Chair",place,.34,scale_factor)
		make("Table",place+Vector3(-1.08,0,.17)*scale_factor,1.37,.58*scale_factor)
		make("Lamp",place+Vector3(-1.06,.489,.27)*scale_factor,0.,.92*scale_factor)
		lamp(place+Vector3(-1.06,.92,.27)*scale_factor,.53,1.9*scale_factor)

func walls(first_z:float,last_z:float,bottom:float,narrow:=false):
	# Every bay is a moulded arch, two fitted curtains and a pair of carved
	# oak pilasters. Keep an unbroken shell, even when looking backwards.
	var bays:=ceili((first_z-last_z)/2.4)
	var x:=4.8
	for i in bays:
		var z:=first_z-(float(i)+.5)*2.4
		make("Vault",Vector3(.0,bottom+4.48,z))
		for sign_x in [-1.,1.]:
			var window:bool=(i+(0 if sign_x<0 else 2))%3==0 or narrow and sign_x<0
			var rot:float=-sign_x*PI*.5
			var p:=Vector3(sign_x*x,bottom,z)
			make("Window" if window else "Panel",p,rot)
			if window:
				_outside(p,rot,i)
				var curtain:=make("Curtain",p,rot)
				if i%2==1:curtain.scale.x=-1.
				shaft(Vector3(sign_x*1.99,bottom+1.6,z-.21),1.21,8.0,Vector3(-.19,.06,-sign_x*.95))
				shaft(Vector3(sign_x*1.51,bottom+1.71,z+.32),.44,7.7,Vector3(-.19,.06,-sign_x*.95),.21)
			make("Pilaster",p+Vector3.BACK*1.2,rot)
	for reverse in 2:
		var end:=first_z if reverse==1 else first_z-bays*2.4
		for j in 4:
			var p:=Vector3((float(j)-1.5)*2.4,bottom,end)
			var rot:=0. if reverse==0 else PI
			make("Window" if j==2 else "Panel",p,rot)
			if j==2:_outside(p,rot,reverse+7)
			make("Pilaster",p+Vector3.LEFT*1.2,rot)
	for i in ceili(bays*2.4/13.2):
		var floorboards:=make("Floor",Vector3(.0,bottom,first_z-6.6-i*13.2))
		floorboards.material_override=PIGMENT.pigment("floor",Color.WHITE)

func bloom(key:String,at:Vector3,k:float,az:float,pitch:float,root_depth:float,roll:=.0):
	instance("Stock",at,root_depth/.19,az)
	instance(key,at,k,az,pitch,roll)

func flora(at:Vector3,magnitude:=1.,hero:=false,caps:=true):
	var factor:=0.8 if hero else .53
	instance("Fleece",at,magnitude,rng.randf()*TAU)
	for i in (12 if hero else 4):
		var a:=i*2.399
		var r:=sqrt(rng.randf())*.43*magnitude
		var pt:=at+Vector3(r*cos(a),magnitude*.046,r*sin(a))
		var k:=rng.randf_range(.49,1.06)*magnitude
		instance("Sprig",pt,k,a)
		if i%2==0:instance("Cushion",pt,k,a)
		if i%3==1:instance("Frond",pt,k*.962,a)
		if i%4==2:instance("Fern",pt,k,a)
		if i%8==3:instance("Clover",pt,k*factor,a)
		if i==5 and caps:instance("Toadstool",pt,k,a)
		if i%6==0:bloom(FLOWERS[rng.randi()%4],pt+Vector3.UP*.169*k,k*factor,a,.37+rng.randf()*.51,.226*k,rng.randf()*.53-.26)

func arch(at:Vector3,angle:=.0,s:=1.):
	instance("Briar",at,s,angle)
	if not moving:
		for sign_x:float in [-1.,1.]:
			pillar(at+Vector3(.613*sign_x,-.018,-.003).rotated(Vector3.UP,angle)*s,.079*s,.664*s)
	for j in 9:
		var a:=.21+j*.339
		var f:=Vector3(.613*cos(a),.307+.616*sin(a),.07+.06*sin(j))*s
		instance(FLOWERS[j%4],at+f.rotated(Vector3.UP,angle),s*(.63 if j%2==0 else .48),angle,1.04+.48*cos(a),.54*sin(a))
	for sign_x in [-1.,1.]:
		var pt:Vector3=at+Vector3.RIGHT*sign_x*.62*s
		flora(pt,.57*s,true,false)
		instance("Toadstool",pt+Vector3(sign_x*.147,.0,.12)*s,1.25*s,angle+sign_x*.417,sign_x*.109,-sign_x*.123)

func wing(at:Vector3,size:=1.):
	var bird:=make("Butterfly",at,.0,size)
	butterflies.append([bird,at,rng.randf()*TAU,size])
	return bird

func step(dt:float,center:Vector3):
	time+=dt
	_focus(dt)
	for fly in butterflies:
		var n:MeshInstance3D=fly[0]
		if center.distance_squared_to(fly[1])>105.:continue
		var t:float=time+fly[2]
		n.position=fly[1]+Vector3(.19*sin(t*2.),.067*cos(t*6.),.281*cos(t*1.23))*fly[3]
		n.rotation.y=atan2(-cos(t*2.),-sin(t*1.23))
		n.rotation.z=sin(t*7.)*.29
		n.scale.x=(.32+.63*absf(sin(t*12.)))*fly[3]
	for pad in bobbing:
		if absf(center.z-pad[0].position.z)>9.:continue
		pad[0].position.y=pad[1]+sin(time*1.72+pad[2])*.021
		pad[0].rotation.z=.048*sin(time*2.27+pad[2])
	for lampion in sway:
		lampion.rotation.z=sin(time*.84+lampion.position.z)*.076


func _outside(p:Vector3,angle:float,index:int):
	var front:=Vector3.FORWARD.rotated(Vector3.UP,angle)
	var side:=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var sign_x:float=-1. if index%2 else 1.
	instance("Banks",p+front*6.46-Vector3.UP*.82,1.,angle)
	for k in [-1.,1.]:
		instance("PeachTree",p+front*(2.6+k*.49)+side*k*1.72-Vector3.UP*.81,1.09+k*sign_x*.17,angle+k)
		instance("WhiteCloud",p+front*(8.5-k*1.2)+side*k*2.71+Vector3.UP*(4.46+k*.89),1.16,angle)
		instance("Tower",p+front*(6.6+k*.41)+side*k*1.93,.49+k*sign_x*.11,angle)
	instance("PeachTree",p+front*4.34-Vector3.UP*.98,.72,angle+.73)


func _focus(dt:float):
	var optics:CameraAttributesPractical=host.cam.attributes
	if not optics:return
	var distance:=1.61
	var strength:=.044
	var companion:=.0
	match host.section:
		1:
			distance=1.98 if host.page.stage==0 else 1.18
			var hand_focus:float=host.page.palm_focus
			distance=lerpf(distance,.423,hand_focus)
			strength=lerpf(.058 if host.page.stage==2 else .062,.091,hand_focus)
		2:
			var pos:Vector3=host.page.position_on_top+Vector3.UP*.11
			distance=clampf(host.cam.global_position.distance_to(pos),.398,1.616)
			strength=.079 if host.page.large else .044
			if not host.page.large and is_instance_valid(host.page.giant):
				var face:Vector3=host.page.giant.global_position+Vector3.UP*1.923
				var look:Vector3=host.cam.global_position.direction_to(face)
				var depth:float=host.cam.global_position.distance_to(face)
				companion=smoothstep(.903,.966,look.dot(-host.cam.global_basis.z))*minf(depth*.851,4.28)
		3,4:
			distance=2.687
			strength=.078 if host.section==4 else .045
	if host.section==4 and moving and is_instance_valid(host.page):
		companion=18.*(1.-smoothstep(.0,4.1,host.page.since))
	var a:=1.-exp(-dt*8.)
	optics.dof_blur_near_distance=lerpf(optics.dof_blur_near_distance,.20 if host.section==1 else distance*.29,a)
	optics.dof_blur_near_transition=optics.dof_blur_near_distance
	optics.dof_blur_far_distance=lerpf(optics.dof_blur_far_distance,maxf(distance,companion)*1.24,a)
	optics.dof_blur_far_transition=distance*3.5
	optics.dof_blur_amount=lerpf(optics.dof_blur_amount,strength,a)

