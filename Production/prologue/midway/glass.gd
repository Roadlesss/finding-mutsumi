extends RefCounted
const CD=preload("phosphor.gdshader")
const ART=preload("raster.gd")
const BOOK=preload("res://wording.gd")
const SHAPE="res://prologue/midway/regent.cast"
var lever:Node3D
var pads:=[null,null,null]
var lights:=[null,null,null]
var phosphor:ShaderMaterial
var display:SubViewport
var raster:Control
var lamp:OmniLight3D
var arc:=Vector2.ZERO
func install(cabinet:Node3D,game):
	if DisplayServer.get_name()=="headless":return
	var chassis:Node3D=preload("res://set/reel_stock.gd").model(SHAPE)
	if not chassis:return
	cabinet.add_child(chassis)
	for m in chassis.find_children("*","MeshInstance3D",true,false):
		var id:=str(m.name).get_slice("__",0)
		if id=="Lever":
			if not lever:
				lever=Node3D.new()
				lever.position=Vector3(-.166,.989,.304)
				chassis.add_child(lever)
			m.owner=null
			m.reparent(lever,false)
		elif id.begins_with("Button"):
			var j:=int(id.right(1))
			if not pads[j]:
				var p:=Node3D.new()
				p.position=Vector3(.068+.097*j,.994,.303-.024*j)
				pads[j]=p
				chassis.add_child(p)
			m.owner=null
			m.reparent(pads[j],false)
			var mat:StandardMaterial3D=m.mesh.surface_get_material(0).duplicate()
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
			m.material_override=mat
			lights[j]=mat
	_marquee(cabinet)
	lamp=OmniLight3D.new()
	lamp.light_color=Color("6ff7fa")
	lamp.light_energy=.377
	lamp.light_specular=.392
	lamp.omni_range=1.682
	lamp.position=Vector3(.0,1.281,.477)
	cabinet.add_child(lamp)
	display=SubViewport.new()
	display.size=Vector2i(640,480)
	display.disable_3d=true
	display.render_target_update_mode=SubViewport.UPDATE_ONCE
	cabinet.add_child(display)
	raster=ART.new()
	display.add_child(raster)
	raster.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	raster.size=Vector2(640.,480.)
	raster.install(game)
	var plate:=MeshInstance3D.new()
	plate.mesh=_bow()
	plate.position=Vector3(.0,1.261,.236)
	plate.cast_shadow=0
	phosphor=ShaderMaterial.new()
	phosphor.shader=CD
	phosphor.set_shader_parameter("raster",display.get_texture())
	plate.material_override=phosphor
	cabinet.add_child(plate)
func _bow()->ArrayMesh:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var verts:=PackedVector3Array()
	var idx:=PackedInt32Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	const COLS=40
	const ROWS=30
	for y in ROWS+1:
		for x in COLS+1:
			var f:=Vector2(float(x)/COLS,float(y)/ROWS)
			var p:=(f-.5*Vector2.ONE)*2.
			verts.append(Vector3(.317*p.x,-.238*p.y,.024-.013*p.x*p.x-.009*p.y*p.y))
			normals.append(Vector3(.082*p.x,-.076*p.y,1.).normalized())
			uv.append(f)
			if x==COLS or y==ROWS:continue
			var a:=x+y*(COLS+1)
			idx.append_array(PackedInt32Array([a,a+1,a+COLS+2,a,a+COLS+2,a+COLS+1]))
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
func _marquee(cabinet:Node3D):
	var canvas:=SubViewport.new()
	canvas.size=Vector2i(672,180)
	canvas.disable_3d=true
	canvas.transparent_bg=true
	canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
	cabinet.add_child(canvas)
	var title:=Label.new()
	title.text=BOOK.text("1.cabinet")
	title.size=Vector2(672.,180.)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var face:=SystemFont.new()
	face.font_names=PackedStringArray(["SimHei","Microsoft YaHei UI","Noto Sans CJK SC"])
	face.font_weight=900
	title.add_theme_font_override("font",face)
	title.add_theme_font_size_override("font_size",94)
	title.add_theme_constant_override("outline_size",19)
	title.add_theme_color_override("font_outline_color",Color("17244a"))
	title.add_theme_color_override("font_color",Color("ffe5a4"))
	title.add_theme_color_override("font_shadow_color",Color("d9453e"))
	title.add_theme_constant_override("shadow_offset_y",12)
	title.add_theme_constant_override("shadow_offset_x",8)
	canvas.add_child(title)
	var faceplate:=MeshInstance3D.new()
	faceplate.position=Vector3(.0,1.749,.398)
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.458,.1227)
	faceplate.mesh=mesh
	var label:=StandardMaterial3D.new()
	label.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	label.albedo_texture=canvas.get_texture()
	label.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	label.alpha_scissor_threshold=.34
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	faceplate.material_override=label
	faceplate.cast_shadow=0
	cabinet.add_child(faceplate)
func paint(state,dt:float):
	if not is_instance_valid(display):return
	display.render_target_update_mode=SubViewport.UPDATE_ONCE
	raster.queue_redraw()
	var idle:bool=state.mode==0
	var clock:float=state.life
	var blink:float=state.bloom
	var desired:Vector2=state.motion if not idle else Vector2(sin(clock*2.),sin(clock*3.))
	arc=arc.lerp(desired,1.-exp(-dt*13.))
	if is_instance_valid(lever):lever.rotation=Vector3(.293*arc.y,.0,-.312*arc.x)
	for i in 3:
		if not pads[i]:continue
		var flash:float=clampf(.35+sin(clock*6.8-i*1.81)*.48,.0,1.) if idle else ([float(state.shooting),state.muzzle,state.bloom][i])
		pads[i].position.y=.994-.006*flash
		lights[i].emission_energy_multiplier=.17+flash*1.83
	lamp.light_energy=.324+.057*sin(clock*4.7)+.264*blink
	phosphor.set_shader_parameter("afterglow",blink)

