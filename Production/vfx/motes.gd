extends RefCounted
# Raw PNG files are brought into the same cache in development and release.
static var atlas:Dictionary={}
static func stamp(name:String)->Texture2D:
	if not atlas.has(name):
		var image=Image.new()
		var err=image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://vfx/kenney/"+name+".png"))
		if err!=OK:
			push_error("Missing particle "+name)
			return null
		image.generate_mipmaps()
		atlas[name]=ImageTexture.create_from_image(image)
	return atlas[name]
