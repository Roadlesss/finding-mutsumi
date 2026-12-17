extends RefCounted
# Scale in metres. The handrail, nosing, slide plane and upper gallery share
# these hinge stations. The corridor is navigable without a jump in either direction.
const Art=preload("res://prologue/joinery.gd")
const Loggia=preload("res://episodes/gala/ci_loggia.gd")
const RUN:=8.64
const RISE:=4.86
const START:=-89.
const END:=-126.5
const HALL:=-107.75
const AXIS:=12.96

func build(_room,salon:Node3D):
	var pitch:=atan2(RISE,RUN)
	var flight:=Vector2(RUN,RISE).length()
	var span:=START-END-2.*RUN
	for side in [-1.,1.]:
		var x:float=AXIS*side
		Art.solid(salon,Vector3(side*14.768,7.3,-108.4),Vector3(.416,14.7,48.0))
		Art.solid(salon,Vector3(x,RISE-.187,HALL),Vector3(3.12,.374,span+.064))
		Loggia.install(salon,side)
		Art.solid(salon,Vector3(side*11.667,2.192,HALL),Vector3(.114,4.418,span))
		for sign0 in [-1.,1.]:
			var z:float=HALL+sign0*(span+RUN)*.5
			var a:float=sign0*pitch
			var vec:=Vector3.UP.rotated(Vector3.RIGHT,a)
			var plane:=Art.solid(salon,Vector3(x,RISE*.5+.067,z)-vec*.098,Vector3(2.97,.196,flight+.026))
			plane.rotation.x=a
			var rail:=Art.solid(salon,Vector3(side*11.652,RISE*.5+.493,z),Vector3(.157,.92,flight+.11))
			rail.rotation.x=a
			Art.solid(salon,Vector3(side*11.66,RISE*.25,z),Vector3(.15,RISE*.5,RUN+.034))
	_furnish(_room,salon)

const Silk=preload("res://episodes/gala/palace/silk.gd")
const ATELIER="res://episodes/gala/vesper.case"
const WINDOW="res://episodes/gala/palace/Vesper.png"
const ASHLAR=preload("res://episodes/gala/palace/ashlar.gdshader")
const VITRAIL=preload("res://episodes/gala/palace/vitrail.gdshader")
static var finishes:={}
static var discs:Texture2D

static func _leaded_glass():
	if is_instance_valid(discs):return discs
	discs=preload("res://set/reel_stock.gd").texture(WINDOW)
	return discs

func _die(s:String,mat:StandardMaterial3D)->Material:
	if finishes.has(s):return finishes[s]
	var painted:Material
	if s=="Rosace":
		var enamel=ShaderMaterial.new()
		enamel.shader=VITRAIL
		enamel.set_shader_parameter("window",_leaded_glass())
		enamel.set_shader_parameter("luminance",1.827)
		painted=enamel
	elif s=="Prism":
		var pendant:=ShaderMaterial.new()
		pendant.shader=preload("res://episodes/gala/ci_cutglass.gdshader")
		Silk._apply(pendant,"Ice001")
		painted=pendant
	elif s in ["Ember","Wick","Boule"]:
		var crystal=mat.duplicate()
		crystal.emission_enabled=true
		crystal.emission=Color("ffd698")
		crystal.emission_energy_multiplier=15.14 if s=="Wick" else (1.731 if s=="Boule" else .289)
		crystal.metallic=.0
		painted=crystal
	elif s in ["Sun","Ormolu","Blackgold","Azure"]:
		painted=Silk.dyed("metal",mat.albedo_color)
	elif s=="Rhone":
		painted=Silk.dyed("velvet",Color("6e161e"))
	else:
		var stone=ShaderMaterial.new()
		stone.shader=ASHLAR
		stone.set_shader_parameter("color",mat.albedo_color)
		stone.set_shader_parameter("joints",s in ["Chapel","Porphyry"])
		Silk._apply(stone,"Marble006" if s=="Pearl" else "Marble012")
		painted=stone
	finishes[s]=painted
	return painted

func _m(parent:Node3D,k:String,p:Vector3,phi:=.0,mirror:=Vector3.ONE):
	var m=Art.put(parent,k+"_surface",p,phi,ATELIER)
	if mirror!=Vector3.ONE:m.scale=mirror
	if not m.mesh.has_meta("palette"):
		for j in m.mesh.get_surface_count():
			var r=m.mesh.surface_get_material(j) as StandardMaterial3D
			if r:
				if r.resource_name=="Wick":m.mesh.set_meta("wicks",j)
				if r.resource_name=="Prism":m.mesh.set_meta("pendants",j)
				m.mesh.surface_set_material(j,_die(r.resource_name,r))
		m.mesh.set_meta("palette",true)
	return m

func _shaft(parent:Node3D,at:Vector3,ground:Vector3,glass:bool):
	var source=SpotLight3D.new()
	parent.add_child(source)
	source.position=at
	source.look_at(parent.to_global(ground),Vector3.UP)
	source.spot_range=at.distance_to(ground)+8.25
	source.spot_angle=23.3 if glass else 12.51
	source.light_energy=5.36 if glass else 4.21
	source.spot_angle_attenuation=.827
	source.spot_attenuation=.639
	source.shadow_enabled=true
	source.shadow_opacity=.88
	source.shadow_bias=.017
	source.shadow_normal_bias=.15
	source.light_size=.194
	source.light_color=Color("ffcaba") if glass else Color("c0dcff")
	source.light_volumetric_fog_energy=.214 if glass else 1.39
	if glass:source.light_energy=1.96

func _furnish(room,salon:Node3D):
	for j in 8:
		var z:float=-87.4-j*6.
		_m(salon,"Oriflamme",Vector3(0,0,z))
		for f in [-1.,1.]:
			_m(salon,"Lisieux",Vector3(f*14.57,0,z),-f*PI/2.)
			if j%2==1:
				room._lamp(salon,Vector3(f*13.48,3.774,z+f*2.777),"ffb456",6.4,4.12).light_volumetric_fog_energy=.036
	for side in [-1.,1.]:
		var x:float=side*AXIS
		_m(salon,"Marche",Vector3(x,0,START),.0,Vector3(side,1.,1.))
		_m(salon,"Marche",Vector3(x,0,END),.0,Vector3(side,1.,-1.))
		for j in 6:
			var bay:MeshInstance3D=_m(salon,"Tribune",Vector3(x,RISE,START-RUN-3.37*j),.0,Vector3(side,1.,1.))
			if j>=2:Loggia.clear_rail(bay)
		for j in 3:
			var z:float=-95.75-j*12.
			room._lamp(salon,Vector3(side*12.04,8.658,z-.14),"ebb575",6.12,2.72).light_volumetric_fog_energy=.036
		for wall_z in [-130.442,-86.259]:
			# A little reflected candlelight across the projecting stone bosses.
			var wash=room._lamp(salon,Vector3(side*10.079,4.938,wall_z),"ffcc9f",4.628,3.48)
			wash.light_volumetric_fog_energy=.025
			wash.light_specular=.14
	_m(salon,"Vespers",Vector3(0,0,-132.353))
	_m(salon,"Vespers",Vector3(0,0,-84.44),PI)
	for j in 3:
		var z:float=-94.17-14.111*j
		var strand=_m(salon,"LaComete",Vector3(0,10.942+1.62*(1-abs(1-j)),z),.441*j)
		strand.scale=Vector3.ONE*[1.096,1.082,1.287][j]
		if j==2:strand.position.y=10.743
		room.spectacle.fixture(strand)
		room._lamp(salon,Vector3(.12,7.441,z),"ffa744",12.35,3.217).light_volumetric_fog_energy=.036
		room._lamp(salon,Vector3(.12,11.9,z),"ffb456",10.215,3.7).light_volumetric_fog_energy=.036
		room._lamp(salon,Vector3(.15,15.7,z),"e28742",9.45,3.2).light_volumetric_fog_energy=.036
		strand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft(salon,Vector3(0.,13.214,-131.41),Vector3(2.56,.16,-106.45),true)
	_shaft(salon,Vector3(-14.28,11.723,-112.05),Vector3(6.41,.087,-104.705),false)
	_shaft(salon,Vector3(-14.28,11.723,-100.024),Vector3(6.468,.087,-92.601),false)
	_shaft(salon,Vector3(14.27,12.276,-120.576),Vector3(-8.345,.20,-111.429),false)
