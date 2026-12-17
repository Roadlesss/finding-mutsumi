extends Node

# Both performers were keyed on the same stage. Their clips have the same
# sample times and draw from the same clock, even on the first frame after
# a checkpoint. Each take plays before the normal expression pass.
const STRIDE:Animation=preload("FirstLight.res")
const WARDROBE={
	"nyamu":preload("nyamu_sprint.res"),
	"mutsumi":preload("mutsumi_sprint.res")
}
var game
var players:Dictionary={}
var costume:Dictionary={}
var enabled:=false
var joined:=false
var phase:=.0
var sample:=.0

func install(owner_game):
	game=owner_game
	game.add_child(self)
	process_priority=-4

func _load_actor(a):
	var clip:=STRIDE.duplicate() as Animation
	for k in range(clip.get_track_count()-1,-1,-1):
		var track_path:=clip.track_get_path(k)
		if String(track_path.get_name(0))!=a.role:
			clip.remove_track(k)
			continue
		var bone:=String(track_path.get_subname(0))
		if a.sk.find_bone(bone)<0:
			clip.remove_track(k)
			continue
		clip.track_set_path(k,NodePath(".:"+bone))
	var library:=AnimationLibrary.new()
	library.add_animation("FirstLight",clip)
	var player:=AnimationPlayer.new()
	a.sk.add_child(player)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.add_animation_library("",library)
	players[a.role]=player
	var outfit=a.figure.find_child("Costume",true,false) as MeshInstance3D
	if outfit==null:return
	var tailored:=WARDROBE[a.role] as ArrayMesh
	var slots:PackedStringArray=tailored.get_meta("stitch_bones")
	var dyes:Array=tailored.get_meta("dyes")
	if slots.size()!=outfit.skin.get_bind_count() or outfit.mesh.get_surface_count()!=dyes.size():return
	for k in slots.size():
		var b:int=outfit.skin.get_bind_bone(k)
		var id:String=a.sk.get_bone_name(b) if b>=0 else outfit.skin.get_bind_name(k)
		if id!=slots[k]:return
	# A palette can survive a recut of the coat. Never switch to an older
	# pattern if a material name matches but the seam, UV or weight moved.
	var stamp:=PackedInt32Array()
	var shades:Array=[]
	for k in dyes.size():
		if outfit.mesh.surface_get_material(k).resource_name!=dyes[k]:return
		var arrays:Array=outfit.mesh.surface_get_arrays(k)
		for field in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
			stamp.append(hash(arrays[field]))
		shades.append(outfit.get_active_material(k))
	if stamp!=tailored.get_meta("source_cut",PackedInt32Array()):return
	costume[a.role]=[outfit,outfit.mesh,tailored,shades]

func _change(a,on:bool):
	if not costume.has(a.role):return
	var item:Array=costume[a.role]
	var outfit:=item[0] as MeshInstance3D
	outfit.mesh=item[2] if on else item[1]
	for k in item[3].size():outfit.set_surface_override_material(k,item[3][k])

func _finish():
	if not joined:return
	for a in [game.nyamu,game.mutsu]:
		if not is_instance_valid(a):continue
		if a.portrait_pose==_take:a.portrait_pose=Callable()
		var player:AnimationPlayer=players.get(a.role)
		if is_instance_valid(player):player.stop(true)
		if not game.assembled:
			a.set_meta("custom_fingers",false)
			if not game.driving:a.set_meta("contact_wrists",false)
		_change(a,false)
	joined=false

func _process(dt:float):
	if not enabled or game.gone or game.engaged or game.assembled or game.driving or game.race_done:
		_finish()
		return
	if not joined:
		for a in [game.nyamu,game.mutsu]:
			if not a.get("sk") or not a.motions or not a.motions.articulation.finger_ids.has(".L"):return
		for a in [game.nyamu,game.mutsu]:
			if not players.has(a.role):_load_actor(a)
			a.set_meta("custom_fingers",true)
			a.set_meta("contact_wrists",true)
			a.portrait_pose=_take
			_change(a,true)
			players[a.role].play("FirstLight")
		joined=true
		phase=.0
	var speed:=clampf(game.pace/6.52,.84 if game.sprinting else .0,1.553)
	if game.frozen>0.:speed=.0
	phase=fposmod(phase+dt*speed,STRIDE.length)
	sample=roundf(phase/STRIDE.step)*STRIDE.step

func _take(a):
	var player:AnimationPlayer=players[a.role]
	player.seek(sample,true,true)
