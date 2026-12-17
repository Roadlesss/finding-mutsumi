extends SceneTree
# Run in a disposable project copy. Refuse all writes outside a dedicated E: test directory.
const Journal := preload("res://journal.gd")
const Album := preload("res://profile/album.gd")
const Store := preload("res://profile/store.gd")
var assertions := 0
var errors:Array[String] = []
var root_path := ""
var img:Image

func _initialize():
	var parent := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if not parent.begins_with("E:/") or not parent.ends_with("/level_design"):
		printerr("Refusing profile test outside isolated level_design.")
		quit(2)
		return
	root_path = parent.path_join("qa_profile_%s_%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	img = Image.create(144,81,false,Image.FORMAT_RGBA8)
	img.fill(Color("#14243b"))
	img.fill_rect(Rect2i(13,0,34,81),Color("#a6ddc1"))
	walk.call_deferred()

func check(ok:bool, what:String):
	assertions += 1
	if not ok:
		errors.append(what)
		printerr("FAILED: ",what)

func fresh(name:String, sim:=false):
	var j := Journal.new()
	j.setup(sim,root_path.path_join(name))
	return j

func walk():
	var j = fresh("career")
	check(j.items.size()==25 and j.state(6)==["？？？","完成第七章",false] and j.state(-1)==[],"catalog")
	check(not j.started and not j.replay and not j.cleared and not j.start_replay(1),"locked")
	check(not j.mark("ACH_EXPLORE_01") and not j.mark("ACH_EXPLORE_06") and not j.stamp("ACH_GAG_01") and not j.mark("ACH_GAG_03") and not j.mark("ACH_GAG_05") and not j.mark("met:taki") and not j.mark("raana:09"),"no synthetic groups")
	check(not j.mark("album:01-1") and not j.mark("ACH_UNKNOWN") and not j.mark("bridge"),"no forged exposure / transient flags")
	check(j.new_game() and j.started and j.section==1 and j.chapter==1,"start")
	check(not j.checkpoint(5) and not j.checkpoint(1,{"pt":Vector3.ZERO}) and not j.checkpoint(1,{"bad":NAN}),"JSON only")
	check(j.save_settings({"speed":1.2,"assist":true,"music":.82},{"lens":KEY_C}),"settings save")
	check(not j.save_settings({"speed":0.}) and not j.save_settings({},{"lens":KEY_F}) and j.keys.lens==KEY_C,"reject invalid keys")
	check(j.set_assist(false) and j.set_assist(true),"assist toggle")
	var meta := {"flags":{"power":true},"drawn":{"bridge":"lower"},"x":.3274,"body":[1,2,3]}
	check(j.checkpoint(3,meta),"checkpoint")
	meta.flags.clear()
	j.resume_state().drawn.clear()
	j=fresh("career")
	check(j.resume_state().flags.power and j.resume_state().drawn.bridge=="lower" and j.section==3,"deep save")
	check(j.assist() and j.keys.lens==KEY_C and j.keys.action==-MOUSE_BUTTON_LEFT and j.prefs.speed==1.2 and j.prefs.quality is int,"settings reload")
	var no_render := Image.new()
	check(not j.photo("01-1",no_render) and not j.photo("07-4",img) and not j.photo("08:old:dressing",img) and not j.album_obj("01-1",img),"no bogus shots")
	for k in Album.NEGATIVES:
		check(j.album_obj(k,img) and not j.album_obj(k,img),"old "+k)
	check(j.album_keys(false).is_empty() and j.album_prints().is_empty() and not j.has_mark("ACH_EXPLORE_06"),"old prints excluded")
	var awards := [ ["ACH_SKILL_01","pedal","arcade_crown"],["ACH_SKILL_02","ACH_EXPLORE_02","ACH_GAG_02"],["valve","ACH_SKILL_03"],["ACH_SKILL_04"],["ACH_EXPLORE_03","ACH_EXPLORE_04"],["ACH_GAG_04","ACH_EXPLORE_05","ACH_SKILL_05"],[],["ACH_SKILL_06"] ]
	var encounters:={1:["mutsumi","sakiko"],2:["tomori"],5:["soyo"],7:["taki"]}
	for i in range(1,9):
		for actor in encounters.get(i,[]):
			check(j.mark("met:"+actor) and not j.mark("met:"+actor),"only count meeting once "+actor)
		check(j.has_mark("ACH_GAG_05")== (i>=7),"reunion "+str(i))
		for id in awards[i-1]:
			check(j.mark(id) and not j.mark(id),"first and duplicate "+id)
		check(j.mark("raana:%02d"%i) and j.cats_bitmask==((1<<i)-1),"cat "+str(i))
		check(j.has_mark("ACH_EXPLORE_01")== (i==8) and j.has_mark("ACH_GAG_01")== (i>=3),"cross-chapter "+str(i))
		for key in Album.SPOTS.slice(0,5):
			if not key.begins_with("%02d-"%i):continue
			check(j.photo(key,img) and not j.photo(key,img) and j.has_mark("album:"+key),"captured "+key)
			check(j.has_mark("ACH_EXPLORE_06")== (key=="04-3"),"unique count "+key)
		if i==8:check(j.mark("ACH_MAIN_08"),"stage final before advance")
		check(j.advance()==(i+1 if i<8 else 0),"handoff "+str(i))
		j=fresh("career")
		check(j.chapter==mini(8,i+1) and j.resume_state().is_empty(),"handoff durable "+str(i))
	check(j.cleared and not j.started and j.album_keys(false).size()==5 and j.album_keys().size()==9,"cycle")
	check(j.album_info("01-3").width==144 and j.album_info("08:old:dressing").old,"photo index")
	check(j.album_prints(4).size()==4 and j.album_texture("08:old:window").get_height()==81 and j.album_prints(99).size()==5,"valid prints")
	check(j.state(3)==["我想挣脱束缚","我渴望自由",true],"emphasis")
	for n in j.items.size():
		check(j.state(n)[0]!="？？？" and j.unlocked_at(j.items[n].id).ends_with("Z") and not j.pop_toast().is_empty(),"award "+str(n))
	check(j.pop_toast()==[] and fresh("career").pop_toast()==[],"delivered once")
	check(j.new_game() and j.card_number==2 and j.started and j.cleared and j.assist(),"new story / keep global trophies and settings")
	check(not j.cats_bitmask and not j.keycap_mask and j.album_keys().is_empty() and not j.story_print("ACH_MAIN_05") and not j.story_print("ACH_MAIN_08"),"fresh story is clean")
	check(j.checkpoint(2,{"camera":true}),"second story checkpoint")
	check(j.start_replay(5,2) and j.checkpoint(3,{"gala":1}),"chapter replay")
	j=fresh("career")
	check(j.replay and j.chapter==5 and j.section==3 and j.resume_state().gala==1,"resume replay")
	check(j.photo("05-4",img) and j.advance()==0 and j.chapter==1 and j.section==2 and j.resume_state().camera,"supplement and restore")
	check(j.start_replay(8,4) and j.photo("08:selfie",img) and j.leave_replay(),"optional selfie")
	check(j.album_prints(1).front()==j.album_texture("08:selfie"),"newest first")
	for ch in [2,8]:
		check(j.start_replay(ch,2),"replay extra")
		for spot in (["02-1"] if ch==2 else ["08-1","08-2"]):
			check(j.photo(spot,img) and not j.photo(spot,img),"one memory "+spot)
		check(j.leave_replay(),"restore after extra")
	check(j.album_keys().size()==5 and j.album_keys(false).size()==5,"second campaign independent photographs")
	check(j.select_film(1) and j.album_keys().slice(5)==Album.NEGATIVES and j.album_keys().size()==9 and j.cats_bitmask==255,"first campaign archive restored")
	test_empty()
	test_recovery()
	test_migration()
	if DisplayServer.get_name() != "headless":await capture_roundtrip()
	print("Profile ",assertions," checks, ",errors.size()," failed. Isolated ",root_path)
	quit(0 if errors.is_empty() else 1)

func test_empty():
	var j = fresh("empty",true)
	j.new_game()
	for i in 8:j.advance()
	check(j.cleared and not j.started and j.logbook.size()==8 and j.cats_bitmask==0 and j.album_keys()==[],"zero snaps zero finds")
	check(not j.start_replay(9) and not j.start_replay(4,5),"invalid chapter")
	for id in Journal.FULL_RUN:
		var ch = Journal.FULL_RUN[id]
		j.start_replay(ch,4)
		check(not j.mark(id) and j.leave_replay(), "late jump not clean "+id)
		j.start_replay(ch)
		check(j.mark(id) and j.leave_replay(),"full replay "+id)
	check(j.mark("valve") and j.mark("pedal") and j.has_mark("ACH_GAG_01"),"reverse order")
	check(j.photo("08:selfie",img) and j.album_texture("08:selfie")!=null and not DirAccess.dir_exists_absolute(j.path),"memory only")

func test_recovery():
	var j = fresh("recover")
	check(j.stamp("pedal") and j.stamp("ACH_SKILL_01") and j.stamp("ACH_GAG_02") and j.generation==3,"three durable generations")
	j.new_game()
	j.checkpoint(2,{"flags":{"x":true}})
	j.checkpoint(3,{"flags":{"x":false}})
	j.set_assist(true)
	Store.write_file(j.path+".1.json","{}".to_utf8_buffer())
	Store.write_file(j._route.prefix+".1.json","truncated".to_utf8_buffer())
	Store.write_file(j._route.prefix+".0.json.writing","partial".to_utf8_buffer())
	j = fresh("recover")
	check(j.generation==2 and not j.logbook.has("pedal") and j.state(8)[0]!="？？？" and not j.has_mark("ACH_GAG_02"),"prior achievement backup")
	check(j.assist() and j.section==2 and j.resume_state().flags.x and j.health().recovered.size()==2,"independent progress fallback")
	check(j.photo("01-1",img),"save after damage")
	var album := DirAccess.open(j.path.path_join("album"))
	var jpg := album.get_files()[0]
	Store.write_file(j.path.path_join("album").path_join(jpg),"broken".to_utf8_buffer())
	j=fresh("recover")
	check(not j.has_mark("album:01-1") and j.health().missing==["01-1"] and j.album_keys().is_empty() and j.photo("01-1",img),"corrupted photo repairable")
	var blocked := root_path.path_join("blocked")
	Store.write_file(blocked,"obstruction".to_utf8_buffer())
	j=fresh("blocked/session")
	check(not j.stamp("pedal") and not j.has_mark("pedal") and j.last_error!=OK,"failed write doesn't claim success")
	check(not j.photo("01-1",img) and j.album_keys().is_empty(),"failed image doesn't grant progress")
	var tmp := root_path.path_join("future.1.json")
	Store.write_file(tmp,JSON.stringify({"generation":3,"schema":99,"source":"journal"}).to_utf8_buffer())
	j=fresh("future")
	check(not j.mark("pedal") and j.health().read_only==["journal"] and j.new_game(),"future format protection")

func test_migration():
	var old := ["ACH_SKILL_01","album:01-3","pedal","ACH_MAIN_08"]
	var legacy := {"schema":"M1.1","generation":7,"items":old,"hash":JSON.stringify([7,old]).sha256_text()}
	Store.write_file(root_path.path_join("copy.1.json"),JSON.stringify(legacy).to_utf8_buffer())
	var j = fresh("copy")
	check(j.generation==7 and j.has_mark("ACH_SKILL_01") and j.has_mark("pedal") and not j.cleared and not j.has_mark("album:01-3"),"verified old marks only")
	check(j.mark("valve") and j.generation==8 and fresh("copy").has_mark("ACH_GAG_01"),"upgrade in next backup")


func capture_roundtrip():
	# Synthetic calibration frame: verify orientation, contrast and durable readback
	# against a real rendered front buffer, not a placeholder achievement stamp.
	var bg := ColorRect.new()
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#233556")
	var side := ColorRect.new()
	bg.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	side.anchor_right = .4
	side.anchor_bottom = .57
	side.color = Color("#cce29a")
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if not frame or frame.is_empty():
		check(false,"render returned no image")
		return
	var j = fresh("viewport")
	var before := Time.get_ticks_usec()
	check(j.photo("03-4",frame),"file from live viewport")
	var latency := Time.get_ticks_usec()-before
	var archive = fresh("viewport")
	var tex:Texture2D = archive.album_texture("03-4")
	if not tex:
		check(false,"viewport file unreadable")
		return
	var image := tex.get_image()
	check(image.get_size()==frame.get_size(),"full dimensions")
	var a := image.get_pixelv(image.get_size()/5)
	var b := image.get_pixelv(image.get_size()*4/5)
	check(a.g > b.g+.3 and a.g > a.b and b.b > b.r,"upright sRGB frame")
	print("Viewport ",image.get_size()," save ",latency," us")
	bg.free()

