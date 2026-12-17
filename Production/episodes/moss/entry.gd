extends Node3D
const REVIEW=preload("res://set/review.gd")

# All distances in the four sets are metres. The same 20 cm embroidered
# performer stands under the dome, on the keys, in the boat and on the leaf.
const SETS:=["","casket","octave","current","current"]
var host
var section:=1
var dancing:=false
var party_assets:={}
var mill_stock:PackedScene
var cam:Camera3D
var page
var book
var layer:CanvasLayer
var grain:ShaderMaterial
var controls
var signs
var fallen:=false
var finished:=false
var change:=0
var pending:={}
var edge_tick:={}
const EDGE_KEYS:=["action","jump","photo","extra","alt_action","retry","lens"]
var age:=.0
var state:={}
var flower:={}
var unlit:=false
var keys:={}
var next_set
var next_is_hall:=false
var next_section:=0

# Prepare only the upcoming playable set. Nothing under this branch
# acquires an environment, listener, camera, actor or input while hidden.
func _process(_dt:float):
	if finished or unlit or not is_instance_valid(page) or change!=0 or age<.85:return
	if section!=2 and section!=3 and not dancing:return
	if is_instance_valid(next_set) and next_set.prepared:return
	if not is_instance_valid(next_set):
		next_is_hall=section==3
		next_section=3 if section==2 else 4
		next_set=preload("spool/ballroom.gd").new() if next_is_hall else preload("current.gd").new()
		next_set.visible=false
		next_set.process_mode=Node.PROCESS_MODE_DISABLED
		add_child(next_set)
		next_set.prepare(self)
		REVIEW.mark("moss.prebuild",[section,next_section,next_is_hall])
		return
	if next_is_hall:next_set.prepare_slice()
	else:next_set.prepare_slice(next_section==4)
	if next_set.prepared:REVIEW.mark("moss.prebuilt",[next_section,next_is_hall])

func begin(game,part:int):
	host=game
	controls=host.controls if "controls" in host else {"prefs":{"reduced":false,"quality":0,"fx":.0,"bob":.0}}
	if "signs" in host:signs=host.signs
	else:signs={"label":SystemFont.new(),"font":SystemFont.new()}
	if DisplayServer.get_name()!="headless":_engrave(self)
	await preload("res://set/reel_stock.gd").next_frame(11.0/100.)
	layer=CanvasLayer.new()
	layer.layer=24
	add_child(layer)
	book=preload("res://episodes/moss/leaf_book.gd").new()
	layer.add_child(book)
	book.setup(self)
	var saved:Dictionary=host.resume_state()
	state=saved.get("glasshouse",{})
	# The stockroom flushes unclaimed preparations once the first scene
	# mounts. Keep the five pre-decoded dolls and mechanism packs on this
	# entry only, until the live boat actually reaches the party.
	if part<4 or not state.has("buoy"):
		var warm:Dictionary=preload("res://set/reel_stock.gd").warm
		for f in ["episodes/moss/spool/cotton.cast","episodes/moss/spool/carillon.cast","actors/mutsumi_doll.cast","actors/nyamu_doll.cast","actors/rana_doll.cast"]:
			var id:String="res://"+f
			if warm.has("m"+id):party_assets[id]=warm["m"+id]
			elif "actors" in host and host.actors.local.has(id):party_assets[id]=host.actors.local[id]
	mill_stock=preload("res://set/reel_stock.gd").warm.get("mres://episodes/moss/pastorale.cast")
	flower=state.get("flowers",{}).duplicate(true)
	fallen=bool(saved.get("moss",{}).get("fallen",false)) or bool(state.get("fallen",false))
	await preload("res://set/reel_stock.gd").next_frame(31.0/100.)
	turn(clampi(part,1,4),state)
	await preload("res://set/reel_stock.gd").next_frame(91.0/100.)
	host.capture(true)

func _engrave(parent:Node,source:Camera3D=null):
	var sheet:=CanvasLayer.new()
	sheet.layer=1
	parent.add_child(sheet)
	var wash:=ColorRect.new()
	wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var look:=ShaderMaterial.new()
	look.shader=preload("woodcut.gdshader")
	wash.material=look
	if parent==self:grain=look
	else:
		if page.has_meta("portrait"):page.get_meta("portrait").reserve(look)
		preload("res://actors/matte.gd").bind(source,[look])

func line(id:String)->String:
	return host.line(id) if host.has_method("line") else ""

func prompt_label(id:String)->String:return host.prompt_label(id)

func speak(id:String,duration:=2.8):
	if host.has_method("voice") and line(id)!="":host.voice(id,duration)

func save(data:Dictionary={}):
	state=data.duplicate(true)
	state["fallen"]=fallen
	if section==2 and not flower.is_empty():state["flowers"]=flower.duplicate(true)
	host.checkpoint(section,{"glasshouse":state})

func next():
	if finished or change!=0:return
	change=section+1

func turn(part:int,data:Dictionary={}):
	REVIEW.mark("moss.turn",[section,part,dancing])
	if part>=5:
		finished=true
		if not fallen:host.mark("ACH_SKILL_04")
		host.advance()
		return
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	REVIEW.mark("moss.detached",part)
	section=part
	age=.0
	pending.clear()
	edge_tick.clear()
	change=0
	# The fixed cotton performance sits between the two rides. A save made
	# at a buoy, including an older release's buoy, resumes on the slide.
	dancing=part==4 and not data.has("buoy")
	if is_instance_valid(next_set) and next_section==part and next_is_hall==dancing:
		page=next_set
		page.process_mode=Node.PROCESS_MODE_INHERIT
		page.visible=true
		REVIEW.mark("moss.promote",[part,page.prepared])
	else:
		if is_instance_valid(next_set):
			remove_child(next_set)
			next_set.queue_free()
		page=preload("spool/ballroom.gd").new() if dancing else load("res://episodes/moss/"+SETS[part]+".gd").new()
		add_child(page)
		page.prepare(self)
	next_set=null
	REVIEW.mark("moss.prepare",part)
	cam=Camera3D.new()
	page.add_child(cam)
	cam.near=.011 if section!=2 else .005
	cam.far=82.
	cam.fov=63.
	cam.current=true
	book.now=-1.
	book.vanishing=false
	book.aim=false
	book.marker=Vector2.INF
	book.target=Vector2.INF
	book.energy=-1.
	REVIEW.mark("moss.enter",part)
	page.enter(self,data)
	REVIEW.mark("moss.entered",part)
	if dancing:party_assets.clear()
	if section==4 and not dancing:mill_stock=null
	if grain:preload("res://actors/matte.gd").bind(cam,[grain])
	# Keep the real 3D stitched cotton doll in 3D sections; pixel sprites stay inside dell.gd.
	# Place each one-shot probe between the objects in its room, or above
	# the centre of the winding outdoor course. It dies with that page.
	var lights=preload("res://set/lighting.gd")
	if section==1:
		lights.zone(page,Vector3(.0,2.172,0.),Vector3(9.49,4.429,9.49),true,.619,Vector3(.13,-.184,.973))
	elif dancing:
		lights.zone(page,Vector3(.0,.436,.055),Vector3(3.5,1.82,3.2),true,.65,Vector3(.081,.12,.639))
	elif section==2:
		lights.zone(page,Vector3(.0,1.153,-13.87),Vector3(9.46,4.417,32.944),true,.78,Vector3(-.138,.566,1.817))
	else:
		lights.zone(page,page._center(61.)+Vector3.UP*1.428,Vector3(19.83,27.11,133.68),false,.534)

func point(at:Vector3):
	if not at.is_finite():book.target=Vector2.INF
	elif not cam.is_position_behind(at):book.target=cam.unproject_position(at)
	else:
		var v:=cam.to_local(at)
		book.target=book.size*.5+Vector2(signf(v.x)*book.size.x,-v.y*82.)

func facing(at:Vector3,threshold:=.62)->bool:
	return cam.global_position.direction_to(at).dot(-cam.global_basis.z)>threshold

func _input(event:InputEvent):
	# A spot photograph and a free shot must never consume the same F key.
	# The cave has its own pixel viewport. A 3D capture there would show
	# the empty piano underneath the player's actual view.
	if finished or change>0 or not is_instance_valid(page):return
	if not event.is_action_pressed("photo") or not host.get("captured"):return
	if get_tree().paused or host.get("changing"):return
	if section==2 and page.dell.live:
		get_viewport().set_input_as_handled()
		page.dell.free_photo()
		return
	if section!=1:return
	get_viewport().set_input_as_handled()
	pending["photo"]=true

func photo(id:String):
	if unlit:return
	if DisplayServer.get_name()=="headless" or not "journal" in host:
		if host.photo(id):host.sfx("camera")
		return
	# Take an independent negative in the same 3D world. A HUD, subtitle
	# or preceding toast never reaches this texture, even on a repeated shot.
	unlit=true
	var negative:=SubViewport.new()
	var ratio:=get_viewport().get_visible_rect().size.aspect()
	negative.size=Vector2i(1920,clampi(roundi(1920./maxf(.1,ratio)),540,1680))
	negative.world_3d=cam.get_world_3d()
	negative.msaa_3d=get_viewport().msaa_3d
	negative.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(negative)
	var eye:=Camera3D.new()
	negative.add_child(eye)
	_engrave(negative,eye)
	eye.global_transform=cam.global_transform
	eye.cull_mask=cam.cull_mask
	eye.projection=cam.projection
	eye.keep_aspect=cam.keep_aspect
	eye.fov=cam.fov
	eye.near=cam.near
	eye.far=cam.far
	eye.environment=cam.environment
	eye.attributes=cam.attributes
	eye.current=true
	# Let the mask allocate its depth attachment, then expose the plate.
	await RenderingServer.frame_post_draw
	if not is_instance_valid(negative):return
	await get_tree().process_frame
	if not is_instance_valid(negative):return
	negative.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(negative):return
	var image:=negative.get_texture().get_image()
	negative.queue_free()
	unlit=false
	if not is_inside_tree() or image==null or image.is_empty():return
	# Once the keepsake has been logged, further releases are new album
	# prints. Preserve the pixel material from this same negative.
	var filed:bool=host.journal._album.has_photo(id)
	var saved:bool=host.journal.free_print(4,image) if filed else host.journal.photo(id,image)
	if saved:
		host.photo_saved()
		host.sfx("camera")

func note(index:int,gain:=-1.,semitone:=false):
	if not is_instance_valid(host) or not "foley" in host or not is_instance_valid(host.foley):return
	host.foley.mallet(index,gain,semitone)

func press(action:String)->bool:
	return pending.has(action)

func _unhandled_input(event:InputEvent):
	if not is_instance_valid(page) or finished:return
	if event is InputEventMouseMotion:
		page.look(event.relative*host.sensitivity())
		return
	if event is InputEventKey and event.echo:return
	if dancing:
		for key in ["left","right","jump","action"]:
			if event.is_action_pressed(key):
				page.strike(key)
				break
	for act in EDGE_KEYS:
		if event.is_action_pressed(act):pending[act]=true

# Resolve the click after the current physics tick has checked the ribbon,
# musician, boat launch and piano. Their press() must win over a snapshot.
func _walk_photo():
	if finished or change>0 or dancing or unlit:return
	if section==2 and (page.dell.live or page.depart>=.0 or page.fall>.0 or page.large):return
	if section==3 and (page.capsize>=.0 or page.runout>=.0):return
	preload("res://actors/shutter.gd").take(host)

func _physics_process(dt:float):
	if not is_instance_valid(page) or finished:return
	if change>0:
		var handoff:Dictionary={"buoy":0} if dancing and change==4 else {}
		turn(change,handoff)
		REVIEW.mark("moss.save",section)
		if not finished:save(handoff)
		REVIEW.mark("moss.saved",section)
		return
	age+=dt
	if unlit:return
	# One physical press can appear first in unhandled_input and then one
	# physics tick later in Input. Share a single, per-action edge for
	# camera, object and overlay, even in a catch-up frame.
	var frame:=Engine.get_physics_frames()
	for action in EDGE_KEYS:
		if not pending.has(action) and not Input.is_action_just_pressed(action):continue
		if frame-int(edge_tick.get(action,-8))<=1:
			pending.erase(action)
		else:
			pending[action]=true
			edge_tick[action]=frame
	var axes:=Input.get_vector("left","right","forward","back")
	var shutter:=false
	if section==2 and not page.dell.live and page.fall<=.0 and page.depart<.0 and not page.large:
		shutter=pending.has("photo") or (pending.has("action") and page.peeking<=.0)
	if section==3 and page.capsize<.0 and page.runout<.0:
		shutter=pending.has("photo") or (pending.has("action") and page.sailing)
	var knew:bool=section==2 and page.known
	page.tick(minf(dt,.056),axes)
	if shutter and (section!=2 or knew==page.known):_walk_photo()
	page.step(minf(dt,.056),cam.global_position)
	book.failed=book.failed or press("retry")
	book.learn(minf(dt,.056))
	pending.clear()


func objective_cue()->String:
	if not is_instance_valid(book) or finished or unlit:return ""
	if dancing:return "4.feast" if page.pm.mode==page.SOUND.BOW else "4.dance"
	if section==1 and is_instance_valid(page) and page.stage==page.LISTEN:
		if page.listening_record or (is_instance_valid(page.echo) and page.echo.paused):return "4.jukebox_tip"
		if is_instance_valid(page.echo) and not page.echo.ready_to_open:return "4.break_free_goal"
		return "4.palm"
	if section==2 and is_instance_valid(page) and page.dell.live:
		if page.dell.tea>=.0 or page.dell.opened:return ""
		if not line("4.cave").is_empty():return "4.cave"
		return ""
	var index:=clampi(section,0,4)
	var cue:String=["","4.room","4.piano","4.river","4.feast"][index]
	if not line(cue).is_empty():return cue
	return ["","4.watch","4.key","4.boat","4.glide"][index]
