extends RefCounted
const Silk=preload("res://episodes/gala/palace/silk.gd")
const PRISM=preload("res://episodes/gala/ci_prism.gdshader")
const CONE=preload("res://episodes/gala/ci_godray.gdshader")
const VARNISH=preload("res://episodes/gala/ci_varnish.gdshader")
const BEACON=Vector3(.0,7.858,-145.145)
const LEAD=Vector3(1.034,1.318,-141.86)

var random:=RandomNumberGenerator.new()
var movement:=1.
var shafts:Array[MeshInstance3D]=[]
var chase:MeshInstance3D
var under:SpotLight3D
var lamps:Array[SpotLight3D]=[]
var point:Vector3=LEAD
var _power:=1.
var _ready:=false
var floor_finish:ShaderMaterial

func polished(low_motion:bool)->ShaderMaterial:
	movement=.0 if low_motion else 1.
	random.seed=226811132
	floor_finish=ShaderMaterial.new()
	floor_finish.shader=VARNISH
	Silk._apply(floor_finish,"Marble012")
	Silk._apply(floor_finish,"Marble006","obsidian_")
	return floor_finish

func _stars(where:Node3D,seeds:PackedVector3Array)->MultiMeshInstance3D:
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	var finish:=ShaderMaterial.new()
	finish.shader=PRISM
	finish.set_shader_parameter("movement",movement)
	finish.set_shader_parameter("honey",Color("ffd886"))
	finish.set_shader_parameter("gain",.51)
	quad.material=finish
	var field:=MultiMesh.new()
	field.transform_format=MultiMesh.TRANSFORM_3D
	field.use_custom_data=true
	field.mesh=quad
	field.instance_count=seeds.size()
	for j in seeds.size():
		field.set_instance_transform(j,Transform3D(Basis.IDENTITY,seeds[j]))
		var flake:float=random.randf_range(.234,.934)
		if j%13==0:flake=1.056
		var blue:float=.0 if j%9!=0 else .89
		field.set_instance_custom_data(j,Color(random.randf(),random.randf(),flake,blue))
	var dots:=MultiMeshInstance3D.new()
	dots.name="PendantRefractions"
	where.add_child(dots)
	dots.multimesh=field
	dots.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dots.extra_cull_margin=1.711
	dots.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	return dots

func fixture(n:MeshInstance3D):
	# Collect distinct candle crowns and cut-glass tips from the existing sculpt.
	var geo:=n.mesh
	var seeds:PackedVector3Array
	if geo.has_meta("facet_points"):
		seeds=geo.get_meta("facet_points")
	else:
		var seen:Dictionary={}
		for surface in [int(geo.get_meta("wicks",-1)),int(geo.get_meta("pendants",-1))]:
			if surface<0:continue
			var v:PackedVector3Array=geo.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var hop:=1 if v.size()<10000 else 643
			for k in range(0,v.size(),hop):
				var p:=v[k]
				var bucket:=Vector3i((p*4.27).round())
				if seen.has(bucket) and (hop>1 or p.y<seeds[seen[bucket]].y):continue
				if seen.has(bucket):
					seeds[seen[bucket]]=p
					continue
				seen[bucket]=seeds.size()
				seeds.append(p)
		geo.set_meta("facet_points",seeds)
	if not seeds.is_empty():_stars(n,seeds)

func _beam(parent:Node3D,top:float,bottom:float,c:String,intensity:float)->MeshInstance3D:
	var ob:=MeshInstance3D.new()
	var silhouette:=CylinderMesh.new()
	silhouette.height=1.
	silhouette.rings=1
	silhouette.radial_segments=40
	silhouette.top_radius=top
	silhouette.bottom_radius=bottom
	ob.mesh=silhouette
	ob.name="Shaft"
	ob.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=CONE
	mat.set_shader_parameter("tint",Color(c))
	mat.set_shader_parameter("gain",intensity)
	mat.set_shader_parameter("movement",movement)
	mat.set_shader_parameter("crisp",.66 if intensity<.5 else 1.)
	mat.set_shader_parameter("opening",Vector2(top,bottom))
	ob.material_override=mat
	ob.set_meta("gain",intensity)
	parent.add_child(ob,true)
	shafts.append(ob)
	return ob

static func _span(n:Node3D,a:Vector3,b:Vector3):
	var length:=a.distance_to(b)
	if length<.009:return
	var heading:=Basis(Quaternion(Vector3.UP,b.direction_to(a)))
	n.transform=Transform3D(heading.scaled_local(Vector3(1.,length,1.)),(a+b)*.5)

func _pool(parent:Node3D,src:Vector3,aim:Vector3,spread:float,tint:String,watts:float)->SpotLight3D:
	var p:=SpotLight3D.new()
	p.name="Lustre"
	parent.add_child(p,true)
	p.position=src
	p.look_at(parent.to_global(aim),Vector3.UP)
	p.spot_angle=spread
	p.spot_range=src.distance_to(aim)+4.86
	p.spot_angle_attenuation=1.61
	p.spot_attenuation=.691
	p.light_color=Color(tint)
	p.light_energy=watts
	p.light_volumetric_fog_energy=.08
	p.light_specular=.351
	p.light_cull_mask=(1<<19)-1
	p.light_size=.244
	p.set_meta("watts",watts)
	lamps.append(p)
	return p

func rig(g):
	var site:Node3D=g.scene
	# Fixed moonlit glass and the pools on the ballroom floor.
	for item in [
		[Vector3(-14.1,12.46,-112.05),Vector3(4.916,.116,-103.96)],
		[Vector3(-14.1,12.41,-100.02),Vector3(5.566,.107,-91.9)],
		[Vector3(14.15,12.84,-120.62),Vector3(-7.81,.113,-111.608)]]:
		var side:float=signf(item[0].x)
		_span(_beam(g.salon,1.413,2.784,"568ae3",.0426),item[0],item[1])
		_span(_beam(g.salon,.19,.573,"a0c4ff",.0116),item[0]+Vector3(.0,-1.372,side*.69),item[1]+Vector3(.0,.0,side*.968))
		_pool(g.salon,item[0],item[1],16.254,"97caff",4.03)
	_span(_beam(g.salon,2.842,4.82,"cca3ff",.0166),Vector3(.0,13.214,-131.41),Vector3(2.56,.16,-106.45))
	for x in [-1.,1.]:
		_pool(g.salon,Vector3(8.982*x,10.89,-117.6),Vector3(2.354*x,16.34,-130.06),37.3,"829fec",4.17)
		_pool(g.salon,Vector3(9.86*x,7.792,-100.86),Vector3(11.472*x,5.757,-111.39),32.647,"ffe0a7",4.418)
		_pool(site,Vector3(9.638*x,7.63,-147.752),Vector3(9.433*x,4.297,-149.9),33.79,"eebe95",2.141)
		_pool(site,Vector3(4.42*x,7.51,-145.67),Vector3(2.89*x,4.46,-149.82),40.22,"ff8061",3.416)
	# A single follow spot, its visible air cone and its pool use the same point.
	chase=_beam(site,.161,2.14,"ffbf57",.149)
	under=_pool(site,BEACON,LEAD,16.1,"ffdb92",8.04)
	_pool(site,Vector3(-1.731,6.109,-138.258),Vector3(-3.318,2.162,-143.322),18.71,"efbf89",3.184)
	_pool(site,Vector3(-3.054,4.326,-146.04),Vector3(-3.481,2.677,-143.517),21.4,"7998ff",2.71)
	_pool(site,Vector3(2.945,4.927,-144.147),Vector3(.947,2.367,-141.945),23.41,"ffecae",3.427)
	_pool(site,Vector3(-2.29,4.371,-144.712),Vector3(-1.587,1.83,-142.184),19.27,"eebb85",2.94)
	# Grazing light keeps the ribbed upper stonework readable beyond the floor lamps.
	for side in [-1.,1.]:
		_pool(g.salon,Vector3(side*7.61,8.43,-124.51),Vector3(side*9.23,14.03,-132.196),33.1,"a7bbff",14.24)
		_pool(g.salon,Vector3(side*8.44,9.82,-97.11),Vector3(side*9.43,13.61,-84.81),31.48,"849eff",8.413)
		_pool(g.salon,Vector3(side*9.34,3.345,-114.92),Vector3(side*5.84,.096,-119.445),44.47,"efbc80",4.631)
		_pool(g.salon,Vector3(side*7.114,6.271,-126.63),Vector3(side*3.17,.71,-130.55),34.34,"f0b675",6.862)
		_pool(site,Vector3(side*2.53,6.745,-137.61),Vector3(side*1.48,2.702,-141.881),21.74,"ffce97",1.43)
	_ready=true
	track(BEACON,LEAD)

func track(origin:Vector3,goal:Vector3):
	if not _ready:return
	point=goal
	under.visible=false
	_span(chase,origin,goal)

func gallery():
	if not _ready:return
	if point!=LEAD:track(BEACON,LEAD)
	under.visible=true

func balance(gain:float):
	_power=clampf(gain,.0,1.44)
	for ob in shafts:ob.material_override.set_shader_parameter("gain",ob.get_meta("gain")*_power)
	for l in lamps:l.light_energy=l.get_meta("watts")*_power
