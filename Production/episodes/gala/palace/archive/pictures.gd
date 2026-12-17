extends RefCounted
# The Met Open Access. The image files are unmodified museum JPEGs.
const SILK=preload("res://episodes/gala/palace/silk.gd")
const ART=[436141,436140,436139,436138]
static var paintings:={}
static func canvas(pic:int)->Array:
	var id=ART[posmod(pic,4)]
	if paintings.has(id):return paintings[id]
	var path="res://episodes/gala/palace/archive/Met%d.jpg"%id
	var source=Image.new()
	if source.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
		push_error("Missing Degas "+path)
		return []
	var shape=float(source.get_width())/source.get_height()
	source.generate_mipmaps()
	var m=ShaderMaterial.new()
	m.shader=preload("res://episodes/gala/palace/archive/canvas.gdshader")
	m.set_shader_parameter("painting",ImageTexture.create_from_image(source))
	SILK._apply(m,"Fabric028")
	paintings[id]=[m,shape]
	return paintings[id]
