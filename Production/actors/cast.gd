extends RefCounted

const LIVE=preload("res://actors/scene_actor.gd")
var local:={}
var active:={}
func clear():
	active.clear()
static func role_file(key:String)->String:
	var asset:="mutsumi_doll" if key=="plush" else key
	var fitted:="res://actors/company/"+asset+".cast"
	if FileAccess.file_exists(fitted):return fitted
	var outfit:="res://actors/wardrobe/"+asset+".cast"
	return outfit if FileAccess.file_exists(outfit) else "res://actors/"+asset+".cast"
func spawn(key:String)->Node3D:
	var file:=role_file(key)
	var collectible:=key=="raana" and not FileAccess.file_exists(file)
	if collectible:file="res://actors/rana_doll.cast"
	if not FileAccess.file_exists(file):
		var spot=Marker3D.new()
		spot.name=key
		return spot
	var obj:Node3D
	if collectible:obj=preload("res://actors/raana.gd").new()
	elif key=="plush":obj=preload("res://actors/plush.gd").new()
	else:obj=LIVE.new()
	var model:Node3D
	if local.has(file):
		model=local[file].instantiate()
	else:
		model=preload("res://set/reel_stock.gd").model(file)
		if not model:
			obj.free()
			return Marker3D.new()
		if model:
			var shape=PackedScene.new()
			if shape.pack(model)==OK:local[file]=shape
	if not model:
		obj.free()
		return Marker3D.new()
	obj.prepare(key,model)
	active[key]=weakref(obj)
	return obj
func play(actor:Node3D,mood:String,seconds:float,look:Vector3):
	if is_instance_valid(actor) and actor.has_method("play"):actor.play(mood,seconds,look)
func cue(game,key:String,at:Node3D,stage:Node):
	var role:String=key.split(":")[0].get_slice("_",0)
	if role=="monitor":return
	if role=="mirror":role="nyamu"
	var person=at.get_node_or_null("Player_"+role)
	if not person:
		person=spawn(role)
		person.name="Player_"+role
		at.add_child(person)
		if key=="mirror" and person.has_method("layers"):person.layers(1<<17)
	if key.begins_with("raana:"):
		if person.has_method("place"):person.place(int(key.right(2)))
		game.cat_song(int(key.right(2)),person)
		play(person,"sit",90.,Vector3.INF)
	elif key=="mirror":play(person,"idle",4.,Vector3.INF)
	elif key=="sakiko_show":
		play(person,"nod",.82,stage.cam.global_position-Vector3.UP*.49)
	elif key=="anon":
		play(person,"wave",1.05,stage.cam.global_position)
	elif key=="tomori":
		play(person,"fold",1.84,Vector3.INF)
	elif key=="sakiko_photo":play(person,"angry",1.,stage.cam.global_position)
	elif key.ends_with("_leave"):play(person,"run",1.65,Vector3.INF)
	else:play(person,"talk",1.88,stage.cam.global_position)
