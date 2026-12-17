extends RefCounted
# Tailored trims for the prop car and the moving banquet set.
func _stitch(s:SurfaceTool,w:int,h:int,flip:=false):
	for i in w:
		for j in h:
			var a:=i*(h+1)+j
			var b:=a+h+1
			for index in ([a,a+1,b,b,a+1,b+1] if flip else [a,b,a+1,b,b+1,a+1]):
				s.add_index(index)
func _dress(parent:Node3D,stream:SurfaceTool,matte:=false)->MeshInstance3D:
	var m:=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo=true
	m.roughness=.831 if matte else .356
	m.metallic=.057 if matte else .138
	m.rim_enabled=not matte
	m.rim=.34
	stream.generate_normals()
	stream.set_material(m)
	var obj:=MeshInstance3D.new()
	obj.mesh=stream.commit()
	parent.add_child(obj)
	return obj

func sail(p:Node3D):
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 25:
		var u:=j/24.
		for k in 14:
			var v:=k/13.
			var sway:=sin((u+.063)*TAU*3.)*(1.-v)*.112
			var pt:=Vector3(-.285-.47*sin(PI*u)*sin(PI*v)+sway,.288+v*1.421-.232*sin(PI*u),-1.12+2.24*u)
			var c:=Color("b53950") if j%4!=1 else Color("8d384f")
			if j in [1,23] or k<2:c=Color("dfb768")
			s.set_color(c.srgb_to_linear())
			s.add_vertex(pt)
	_stitch(s,24,13)
	_dress(p,s,true)
