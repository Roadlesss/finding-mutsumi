extends RefCounted
const Film=preload("res://episodes/develop/argent/perforation.gdshader")
const Paper=preload("res://episodes/develop/argent/plates.gd")
static func hang(p:Node3D,points:Array,width:float,normal:Vector3,twist:float,id:int,negative:=true)->MeshInstance3D:
	var arc=Curve3D.new()
	arc.bake_interval=.053
	for i in points.size():
		var v=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])*.179
		arc.add_point(points[i],-v,v)
	var length=arc.get_baked_length()
	var pieces=clampi(ceili(length/.078),32,420)
	var count=roundf(length/maxf(.067,.487*width))
	var geometry=SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous=Vector3.ZERO
	for i in pieces+1:
		var t=float(i)/pieces
		var s=length*t
		var q=arc.sample_baked(s,true)
		var dir=(arc.sample_baked(minf(s+.028,length),true)-arc.sample_baked(maxf(s-.028,.0),true)).normalized()
		var side=dir.cross(normal)
		if side.length_squared()<.00001:side=previous
		side=side.normalized()
		if i>0 and side.dot(previous)<0:side=-side
		previous=side
		side=side.rotated(dir,twist*sin(PI*t)+.118*sin(3.632*t+id))
		for j in 2:
			geometry.set_uv(Vector2(j,t*count))
			geometry.add_vertex(q+side*(j-.5)*width)
		if i>0:
			var a=i*2-2
			for k in [0,2,1,1,2,3]:geometry.add_index(a+k)
	geometry.generate_normals()
	var ob=MeshInstance3D.new()
	ob.mesh=geometry.commit()
	var m=ShaderMaterial.new()
	m.shader=Film
	for n in 3:m.set_shader_parameter(["a","b","c"][n],Paper.archive((id+2*n)%9))
	m.set_shader_parameter("phase",float(id))
	m.set_shader_parameter("polarity",.943 if negative else .104)
	m.set_shader_parameter("intensity",.41 if negative else .27)
	ob.material_override=m
	ob.extra_cull_margin=.112
	p.add_child(ob)
	return ob
