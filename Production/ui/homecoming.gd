extends RefCounted
# The darkroom's contact frame, ballroom music box and paper-boat doll
# share the same Riva desk. Opening the title never writes to the journal.
const Art=preload("res://prologue/joinery.gd")
const Music=preload("res://episodes/gala/carillon.gd")
const FRAME="res://episodes/develop/Argent.case"

static func place(setup,game):
	var desk:Node3D=setup.group(setup)
	desk.name="Homecoming"
	_mount(setup,desk,game)
	_carillon(setup,desk)
	var girl:Node3D=game.actor("plush")
	desk.add_child(girl)
	girl.position=Vector3(1.224,.019,.286)
	girl.rotation.y=-.33
	girl.scale=Vector3.ONE*2.73
	if girl.has_method("set_gel"):girl.set_gel(Color("ffe2bd"),.97,.03)
	if girl.has_method("play"):girl.play("idle",5.)

static func _mount(setup,parent:Node3D,game):
	var plate:Texture2D=game.journal.album_texture("08:selfie")
	if not plate:
		# The capped-lens ending never captured a selfie. Mount its dawn
		# illustration instead, without manufacturing a new photo.
		var still:=Image.new()
		var source:String=game.menu.ART_LEAVES["plate:08"][2]
		if still.load_png_from_buffer(FileAccess.get_file_as_bytes(source))!=OK:return
		still.generate_mipmaps()
		plate=ImageTexture.create_from_image(still)
	var stand:Node3D=setup.group(parent,Vector3(.74,.634,-.712))
	stand.name="Print" # The lower edge touches the stack of prints.
	stand.rotation.x=-.238
	stand.scale=Vector3.ONE*2.29
	var frame:=Art.put(stand,"Frame",Vector3.ZERO,.0,FRAME)
	var mount:=StandardMaterial3D.new()
	mount.albedo_color=Color("e6d5af")
	mount.roughness=.78
	frame.set_surface_override_material(0,mount)
	var trim:=StandardMaterial3D.new()
	trim.albedo_color=Color("b57a40")
	trim.roughness=.29
	trim.metallic=.4
	frame.set_surface_override_material(1,trim)
	var shape:=QuadMesh.new()
	var pixels:=plate.get_size()
	shape.size=pixels*minf(.842/pixels.x,.466/pixels.y)
	var image:=MeshInstance3D.new()
	image.name="Emulsion"
	stand.add_child(image)
	image.mesh=shape
	image.position.z=.0079
	image.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var silver:=StandardMaterial3D.new()
	silver.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	silver.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	silver.albedo_texture=plate
	silver.albedo_color=Color("fffaf3")
	image.material_override=silver

static func _carillon(setup,parent:Node3D):
	var base:Node3D=setup.group(parent,Vector3(.733,.019,.439))
	base.name="Carillon"
	base.rotation.y=-.21
	base.scale=Vector3.ONE*.732
	var jewellery=Music.new()
	jewellery.cut(base,"Coffer")
	var lid:Node3D=jewellery.cut(base,"Lid",Vector3(.0,.127,-.159))
	lid.rotation.x=-.258
	jewellery.cut(base,"Barrel",Vector3(.0,.183,.021))
	for k in 2:
		var pin:Node3D=jewellery.cut(base,"Gear",Vector3(-.084+.168*k,.18,-.039))
		pin.scale=Vector3.ONE*.629
		pin.rotation.x=-PI*.5
	jewellery.free()
