extends RefCounted

# All grains in fittings.gdshader use the original object coordinates.
# Keep those coordinates (and texture LODs) unchanged: only concatenate
# triangles WITHIN a mesh. Never bake a world transform into the vertices.
const STOCK=preload("res://set/fittings.gdshader")
const SHARE=["grain","wave","wear","span","luma","emboss","rough","metal","floorboards"]
const STATIC=["MouldedWall","WallLamp","Pilaster","Armoire","Screen","Bureau",
	"Perfumery","PowderBrush","Niche","Jardin","Jade","Ceiling","Pendant",
	"Silver","Socket","Carpet"]
static var enamels:Shader

static func _finish()->Shader:
	if enamels:return enamels
	# Derive the material from the live fitting program. Keep all source
	# colours as uniforms: converting the actual RGB into an 8-bit vertex
	# attribute would round off the dark shades. Only the *index* is stored.
	var declaration:="varying flat vec3 enamel;\n"
	for slot in 8:declaration+="uniform vec4 swatch%d:source_color;\n"%slot
	var choice:="""void vertex(){
	enamel = COLOR.b > .5 ?
		(COLOR.g > .5 ? (COLOR.r > .5 ? swatch7.rgb : swatch6.rgb) : (COLOR.r > .5 ? swatch5.rgb : swatch4.rgb)) :
		(COLOR.g > .5 ? (COLOR.r > .5 ? swatch3.rgb : swatch2.rgb) : (COLOR.r > .5 ? swatch1.rgb : swatch0.rgb));
"""
	enamels=Shader.new()
	enamels.code=STOCK.code.replace("uniform vec4 hue:source_color;",declaration).replace("void vertex(){",choice).replace("hue.rgb","enamel")
	return enamels

static func palette(piece:String,base:ArrayMesh)->ArrayMesh:
	if piece not in STATIC or base.get_blend_shape_count()>0:return base
	var sets:={}
	for s in base.get_surface_count():
		var m:=base.surface_get_material(s) as ShaderMaterial
		var fmt:=base.surface_get_format(s)
		var group:Array=[s]
		if m and m.shader==STOCK and not m.next_pass and not (fmt & Mesh.ARRAY_FORMAT_COLOR) and (fmt & Mesh.ARRAY_FORMAT_INDEX):
			group=[fmt,m.render_priority]
			for k in SHARE:group.append(m.get_shader_parameter(k))
		if not sets.has(group):sets[group]=[]
		sets[group].append(s)
	if sets.size()==base.get_surface_count():return base
	var result:=ArrayMesh.new()
	result.resource_name=base.resource_name
	for ids:Array in sets.values():
		if ids.size()==1 or ids.size()>8:
			for i in ids:
				result.add_surface_from_arrays(base.surface_get_primitive_type(i),base.surface_get_arrays(i))
				result.surface_set_material(result.get_surface_count()-1,base.surface_get_material(i))
			continue
		var shader:=ShaderMaterial.new()
		shader.shader=_finish()
		var source:=base.surface_get_material(ids[0]) as ShaderMaterial
		shader.render_priority=source.render_priority
		for key in SHARE:shader.set_shader_parameter(key,source.get_shader_parameter(key))
		var vertices:=PackedVector3Array()
		var normals:=PackedVector3Array()
		var tangents:=PackedFloat32Array()
		var uv:=PackedVector2Array()
		var uv2:=PackedVector2Array()
		var colors:=PackedColorArray()
		var indices:=PackedInt32Array()
		for slot in ids.size():
			var arrays:=base.surface_get_arrays(ids[slot])
			var first:=vertices.size()
			var paint:=base.surface_get_material(ids[slot]) as ShaderMaterial
			shader.set_shader_parameter("swatch%d"%slot,paint.get_shader_parameter("hue"))
			var section:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			if first:
				for j in section.size():section[j]+=first
			indices.append_array(section)
			var labels:=PackedColorArray()
			labels.resize(arrays[Mesh.ARRAY_VERTEX].size())
			labels.fill(Color(slot&1,(slot>>1)&1,(slot>>2)&1,1.))
			colors.append_array(labels)
			vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
			normals.append_array(arrays[Mesh.ARRAY_NORMAL])
			if arrays[Mesh.ARRAY_TANGENT]!=null:tangents.append_array(arrays[Mesh.ARRAY_TANGENT])
			if arrays[Mesh.ARRAY_TEX_UV]!=null:uv.append_array(arrays[Mesh.ARRAY_TEX_UV])
			if arrays[Mesh.ARRAY_TEX_UV2]!=null:uv2.append_array(arrays[Mesh.ARRAY_TEX_UV2])
		var finished:=[]
		finished.resize(Mesh.ARRAY_MAX)
		finished[Mesh.ARRAY_VERTEX]=vertices
		finished[Mesh.ARRAY_NORMAL]=normals
		finished[Mesh.ARRAY_COLOR]=colors
		finished[Mesh.ARRAY_INDEX]=indices
		if not tangents.is_empty():finished[Mesh.ARRAY_TANGENT]=tangents
		if not uv.is_empty():finished[Mesh.ARRAY_TEX_UV]=uv
		if not uv2.is_empty():finished[Mesh.ARRAY_TEX_UV2]=uv2
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,finished)
		result.surface_set_material(result.get_surface_count()-1,shader)
	return result

# Use a single immutable visual for the three trunks along the east wall.
# Their three original bodies and pressure points stay put. The corner
# case remains separate so the east pack never straddles two room cells.
static func luggage(room:Node3D,cases:Array[Node3D])->void:
	var row:Array[MeshInstance3D]=[]
	for stand in cases:
		var face:=stand.find_child("Trunk_surface",true,false) as MeshInstance3D
		if not face or face.get_child_count() or face.skin:return
		if row and (face.mesh!=row[0].mesh or face.layers!=row[0].layers or face.cast_shadow!=row[0].cast_shadow):return
		row.append(face)
	if row.size()<2:return
	var first:=row[0]
	var stock:=first.mesh.duplicate(false) as ArrayMesh
	for i in stock.get_surface_count():
		var active:=first.get_active_material(i)
		for leaf in row:
			if leaf.get_active_material(i)!=active:return
		stock.surface_set_material(i,active)
	var pack:=MultiMesh.new()
	pack.transform_format=MultiMesh.TRANSFORM_3D
	pack.mesh=stock
	pack.instance_count=row.size()
	var batch:=MultiMeshInstance3D.new()
	batch.name="TrunksEast"
	batch.layers=first.layers
	batch.cast_shadow=first.cast_shadow
	batch.gi_mode=first.gi_mode
	var flat:=room.global_transform.affine_inverse()
	for i in row.size():pack.set_instance_transform(i,flat*row[i].global_transform)
	batch.multimesh=pack
	room.add_child(batch)
	for leaf in row:leaf.free()
