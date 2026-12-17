extends RefCounted

# The summit sits inside an observation blister. The split sill leaves the
# hairpin launch and the bell-pilot walkway clear at all times.
var clock:=.0
var beacon:OmniLight3D
var reflected:OmniLight3D
var pivot:Node3D
var planet:ShaderMaterial
var polished:StandardMaterial3D
var seam:StandardMaterial3D
var ports:StandardMaterial3D
var steel:=SurfaceTool.new()

func _curve(theta:float,ratio:float,deep:float)->Vector3:
	return Vector3(10.88*sin(theta)*ratio,cos(theta)*7.711*ratio,-3.621-2.815*cos(theta)+deep)

func _arch(batch:SurfaceTool,a:float,b:float,ratio:float,wide:float,deep:float,height:float):
	for i in 95:
		var t1:=lerpf(a,b,float(i)/95.)
		var t2:=lerpf(a,b,float(i+1)/95.)
		for c in 8:
			var l:=float(c)*PI*.25
			var h:=l+PI*.25
			var v1:=_curve(t1,ratio+wide*cos(l),deep+height*sin(l))
			var v2:=_curve(t1,ratio+wide*cos(h),deep+height*sin(h))
			var v3:=_curve(t2,ratio+wide*cos(h),deep+height*sin(h))
			var v4:=_curve(t2,ratio+wide*cos(l),deep+height*sin(l))
			for v in [v1,v2,v3,v1,v3,v4]:
				batch.set_uv(Vector2(v.x*.61,v.y*.73))
				batch.add_vertex(v)

func _trim(color:Color,shine:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.metallic=.732 if shine<=.0 else .212
	m.roughness=.284
	if shine>.0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=shine
	return m

func _assemble(st:SurfaceTool,m:StandardMaterial3D):
	st.generate_normals()
	st.set_material(m)
	var n:=MeshInstance3D.new()
	pivot.add_child(n)
	n.mesh=st.commit()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _lamp(at:Vector3,color:Color,dist:float)->OmniLight3D:
	var spot:=OmniLight3D.new()
	pivot.add_child(spot)
	spot.position=at
	spot.light_color=color
	spot.omni_range=dist
	spot.shadow_enabled=false
	return spot

func _shell():
	polished=_trim(Color("435779"),.0)
	seam=_trim(Color("9fc6e3"),.0)
	ports=_trim(Color("64d6ff"),1.652)
	var rim:=SurfaceTool.new()
	var strip:=SurfaceTool.new()
	for st in [rim,strip,steel]:st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_arch(steel,-1.71,1.71,1.,.043,.0,.218)
	_arch(steel,-1.68,1.68,1.082,.014,.264,.082)
	_arch(rim,-1.71,1.71,.968,.012,.134,.094)
	_arch(rim,-1.71,1.71,1.037,.011,.117,.086)
	_arch(strip,-1.69,1.69,.956,.0028,.094,.026)
	for j in range(-9,10):
		var theta:=.1745*j
		_arch(steel,theta-.017,theta+.017,1.022,.09,.157,.188)
		_arch(strip,theta-.052,theta+.052,1.004,.0051,.349,.027)
		_arch(rim,theta-.006,theta+.006,1.022,.091,.184,.191)
	_assemble(steel,polished)
	_assemble(rim,seam)
	_assemble(strip,ports)

func install(g,parent:Node3D):
	pivot=Node3D.new()
	parent.add_child(pivot)
	pivot.position=Vector3(.0,12.13,-.0)
	_shell()
	var body:=MeshInstance3D.new()
	pivot.add_child(body)
	var glass:=QuadMesh.new()
	glass.size=Vector2(129.6,93.6)
	body.mesh=glass
	body.position=Vector3(-18.55,10.764,-104.8)
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	planet=ShaderMaterial.new()
	planet.shader=preload("umbra.gdshader")
	body.material_override=planet
	beacon=_lamp(Vector3(-2.17,1.463,-1.481),Color("ff4c46"),4.623)
	reflected=_lamp(Vector3(1.351,1.455,-1.541),Color("68d9ff"),6.515)
	g.sun.light_color=Color("d7eaff")
	g.sun.rotation=Vector3(-.451,2.51,.0)
	g.sun.light_energy=1.641
	g.sun.shadow_enabled=true
	g.sun.shadow_blur=.682
	advance(.0,g.steady)

func advance(dt:float,steady:bool):
	if not is_instance_valid(beacon):return
	if not steady:clock+=dt
	beacon.light_energy=.476+2.415*pow(maxf(.0,sin(clock*2.52)),4.)
	reflected.light_energy=2.264+.641*sin(clock*2.74)
	planet.set_shader_parameter("phase",clock*.014)

