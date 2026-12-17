extends RefCounted

# One roll of the toy valley. Only the rail and route are collidable. Field
# rows originate at the existing moss rim, well beyond the playable channel.
const WHEAT:=preload("rye.gdshader")
const PBR:=preload("veneer.gd")
var rotors:Array[Node3D]=[]
var coast:Node3D
var clover:ShaderMaterial
var cereal:ShaderMaterial

func _light(s:float,x:float,base:float)->float:
	var ridge:=.49*sin(.416*x+.22*s)+.33*sin(.486*s-.126*x)+.128*cos(x*.933+.24*s)
	var swell:=-.273+.528*smoothstep(1.,8.,s)+.167*sin(.033*s*s)
	var peak:=smoothstep(8.,25.,absf(x)+absf(s)*.36)
	var layer:=ridge*(.94+1.15*peak)+peak*1.13+swell
	return lerpf(base-.144,layer,smoothstep(1.73,3.,absf(x)))

func _root(p,s:float,d:float)->Vector3:
	var side:=signf(d)
	var at:Vector3=p._at(s,1.557*side)
	return Vector3(at.x-1.557*side+d,_light(s,d,at.y),-s)

# Keep one continuous mesh and seed stream per bank. Build it a few
# furrows at a time, so no step in the dance runs 25,000 plant placements.
var rng:=RandomNumberGenerator.new()
var surf:SurfaceTool
var grains:Array[Transform3D]=[]
var cursor:=0
var bank:=-1.
var done:=false

func _pasture(p,side:float):
	if cursor==0:
		rng.seed=753563 if side>0 else 24601
		surf=SurfaceTool.new()
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		grains.clear()
	var cols:=64
	var rows:=110
	var end:=mini(cursor+6,rows)
	for i in range(cursor,end):
		var s:=-4.+i*.394
		var rim:Vector3=p._at(s,1.557*side)
		var ox:=rim.x-1.557*side
		for j in cols:
			var d:=(1.718+j*.165+.0059*j*j)*side
			var pt:=Vector3(ox+d,_light(s,d,rim.y),-s)
			surf.set_uv(Vector2(pt.x,pt.z))
			surf.add_vertex(pt)
			if j>0 and i>0:
				var a:=i*cols+j-1
				if side>0:
					for k in [a-cols,a+1-cols,a,a,a+1-cols,a+1]:surf.add_index(k)
				else:
					for k in [a-cols,a,a+1-cols,a,a+1,a+1-cols]:surf.add_index(k)
		if s>22.:continue
		# Jittered furrows keep the silhouette alive; far stalks form larger tufts.
		for lane in 3:
			var st:=s+lane*.131
			var root:Vector3=p._at(st,1.557*side)
			for j in (83 if side>0 else 43):
				var d:=(1.813+j*.104+.00154*j*j+rng.randf_range(-.054,.054))*side
				var at:=Vector3(root.x-1.557*side+d,_light(st,d,root.y)-.043,-st)
				at.z+=rng.randf_range(-.066,.066)
				var plant:=rng.randf_range(.197,.39)+smoothstep(2.,13.,absf(d))*.302
				var b:=Basis.from_euler(Vector3(rng.randf_range(-.098,.093),rng.randf()*TAU,rng.randf_range(-.141,.147)))
				grains.append(Transform3D(b.scaled(Vector3.ONE*plant),at))
	cursor=end
	if cursor<rows:return
	cursor=0
	bank+=2.
	surf.generate_normals()
	var hill:=MeshInstance3D.new()
	hill.mesh=surf.commit()
	hill.material_override=clover
	hill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coast.add_child(hill)
	var stalk:=SurfaceTool.new()
	stalk.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var u:=Vector3.RIGHT if i==0 else Vector3.FORWARD
		for row in [[.0,.012,.69,.011],[.68,.018,.782,.048],[.782,.048,.926,.032],[.926,.032,1.018,.003]]:
			var a:=Vector3.UP*float(row[0])
			var b:=Vector3.UP*float(row[2])
			for v in [a-u*row[1],a+u*row[1],b-u*row[3],b-u*row[3],a+u*row[1],b+u*row[3]]:stalk.add_vertex(v)
		for sign_x in [1.,-1.]:
			var tip:=u*float(sign_x)
			for j in 3:
				var a:=Vector3.UP*(.706+j*.069)
				for v in [a,a+tip*.069+Vector3.UP*.079,a+tip*.087+Vector3.UP*.217]:stalk.add_vertex(v)
			for v in [Vector3.UP*.271,Vector3.UP*.517+tip*.139,Vector3.UP*.478+tip*.218]:stalk.add_vertex(v)
	stalk.generate_normals()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=stalk.commit()
	mm.instance_count=grains.size()
	for i in grains.size():mm.set_instance_transform(i,grains[i])
	var rye:=MultiMeshInstance3D.new()
	rye.multimesh=mm
	rye.material_override=cereal
	rye.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coast.add_child(rye)

func _mill(prototype:Node3D,origin:Vector3,angle:float,k:float):
	var mill:=prototype.duplicate() as Node3D
	coast.add_child(mill)
	mill.position=origin
	mill.rotation.y=angle
	mill.scale=Vector3.ONE*k
	for part in mill.find_children("*","MeshInstance3D",true,false):
		if part.name=="WindRose":rotors.append(part)
		for i in part.mesh.get_surface_count():
			var dye:Material=part.mesh.surface_get_material(i)
			if not dye is StandardMaterial3D:continue
			if dye.resource_name in ["Canvas","Gingham"]:dye.cull_mode=BaseMaterial3D.CULL_DISABLED
			var kind:="glaze"
			match dye.resource_name:
				"Candle","Canvas":continue
				"Gilt":kind="brass"
				"Pine","Amber":kind="cocoa"
				"Snow","Porcelain":kind="paper"
			part.set_surface_override_material(i,PBR.pigment(kind,dye.albedo_color))

func build(p):
	coast=p.branch()
	coast.name="Downland"
	cereal=ShaderMaterial.new()
	cereal.shader=WHEAT
	cereal.set_shader_parameter("fibre",PBR.sample("felt","tone"))
	clover=cereal.duplicate()
	clover.set_shader_parameter("meadow",true)

func prepare_slice(p):
	if bank<=1.:
		_pasture(p,bank)
		return
	var model:Node3D
	if p.host.mill_stock:model=p.host.mill_stock.instantiate()
	else:model=preload("res://set/reel_stock.gd").model("res://episodes/moss/pastorale.cast")
	if model:
		_mill(model,_root(p,11.93,3.21),-.408,1.087)
		_mill(model,_root(p,21.1,19.147),-.989,.874)
		_mill(model,_root(p,18.48,-7.9),.39,.73)
		model.free()
	grains.clear()
	surf=null
	done=true

func light(p):
	var air:Environment=p.sky.environment
	air.fog_density=.0056
	air.fog_sky_affect=.091
	air.volumetric_fog_sky_affect=.137
	air.fog_light_color=Color("ffb18a")
	air.sky.sky_material=ShaderMaterial.new()
	air.sky.sky_material.shader=preload("apricot.gdshader")
	for source in p.get_children():
		if source is DirectionalLight3D and source.light_energy>.95:
			source.rotation=Vector3(-.268,2.282,.0)
			source.light_color=Color("ffbb68")
			source.light_energy=1.473
			source.light_volumetric_fog_energy=1.73
		elif source is DirectionalLight3D:
			source.rotation=Vector3(-.824,-.587,.0)
			source.light_energy=.487
	for j in 3:
		p.shaft(Vector3(.9+j*.88,.882,-2.732),1.051 if j!=1 else 2.4,8.386,Vector3(.0,-.652,-1.226),.097 if j!=1 else .066)
	tick(p)

func tick(p):
	coast.visible=p.since<34.
	if not coast.visible:return
	for i in rotors.size():
		rotors[i].rotation.z=1.231+.726*i-p.time*(.187+.027*i)

