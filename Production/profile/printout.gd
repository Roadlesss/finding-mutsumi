extends RefCounted
# User-initiated exports are separate copies. Never edit album records or
# derive paths from player captions. Use the original pixel dimensions.
const COPY=preload("res://wording.gd")
static func allowed(parent:String,leaf:String)->bool:
	var root:=parent.replace("\\","/").simplify_path()
	if root.is_empty() or not root.is_absolute_path() or root.to_lower().begins_with("c:"):return false
	if OS.get_name()=="Windows" and (root.length()<3 or root.substr(1,2)!=":/"):return false
	return leaf.is_valid_filename() and leaf==leaf.get_file() and not leaf.begins_with(".")

static func save(plate:Texture2D)->String:
	if not is_instance_valid(plate):return ""
	var parent:=OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"):
		parent=ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var leaf:=COPY.text("album.folder")
	if not allowed(parent,leaf):return ""
	var dir:=DirAccess.open(parent)
	if not dir:return ""
	var folder:=parent.path_join(leaf)
	if not dir.dir_exists(leaf) and dir.make_dir(leaf)!=OK:return ""
	if dir.is_link(leaf):return ""
	var image:=plate.get_image()
	if not image or image.is_empty():return ""
	if image.is_compressed() and image.decompress()!=OK:return ""
	var when:=Time.get_datetime_string_from_system().replace(":","").replace("T","_")
	var root:=folder.path_join("Print_%s_%06d"%[when,Time.get_ticks_usec()%1000000])
	var file:=root+".png"
	var n:=1
	while FileAccess.file_exists(file):
		n+=1
		file=root+"_%02d.png"%n
	var temporary:=file+".part"
	if FileAccess.file_exists(temporary):return ""
	if image.save_png(temporary)!=OK:return ""
	if FileAccess.file_exists(file) or DirAccess.rename_absolute(temporary,file)!=OK:
		DirAccess.remove_absolute(temporary)
		return ""
	return file
