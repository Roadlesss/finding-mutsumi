extends "res://episodes/orbit/reunion.gd"

var gallery=preload("panorama.gd").new()
# A synchronous callback denotes a missing clip. Preserve the existing in-game
# end move in that case. A deferred callback hands off directly to the reunion.
var warmed_for:=""
var inserted:=""
var awaiting:=""
var film_on_screen:=false
func _warm_reel(id:String):
	if warmed_for==id or inserted==id or not host.has_method("prepare_film"):return
	warmed_for=id
	host.prepare_film(id)

func _leave_reel(id:String):
	if awaiting!=id:return
	awaiting=""
	if gone or not is_inside_tree():return
	if id=="A6-01" and section==1 and go_to==2:
		_open(2)
		if film_on_screen:
			fade=.0
			glow_pulse=.509
	elif id=="A6-02" and film_on_screen and section==3:
		_open(4)
		glow_pulse=.926
	film_on_screen=false

func _insert_reel(id:String):
	if inserted==id or not awaiting.is_empty():return
	inserted=id
	awaiting=id
	film_on_screen=false
	if host.has_method("insert_film"):
		film_on_screen=host.insert_film(id,_leave_reel.bind(id))
	else:_leave_reel(id)

func objective_cue()->String:
	if clash_live:return ""
	if section==4:return "6.gangway_goal" if epilogue==3 else ""
	if section==1 and (wings.radio.active or wings.radio.waiting_picture or wings.radio.queued>.0):return ""
	if section==2 and promenade.active:return promenade.goal(self)
	if section==2 and (broadside.active or broadside.near()):return "6.turret_goal"
	if section==1 and wings.inside and wings.radio.told and not wings.radio.done and pos.x< -14.:
		BOOK.ready()
		if BOOK._bank.has("6.west_goal"):return "6.west_goal"
	if section==2 and ((active_pad==FLY_DECK and fly_ring<FLY_SCORE.size()) or (on_lenses and links[1]<3 and pos.x>LENS_ORIGIN.x-1.54)):return "6.platform_goal"
	if section==1:
		if not held_board:return "6.s1_blade"
		if wings.inside:
			if not wings.has(wings.SPRING):return "6.s1_west"
			if not wings.has(wings.SILK):return "6.s1_east"
			return "6.s1_back"
		if clasp_open:return "6.s1_portal"
		if roll==0 and not wings.has(3):return "6.s1_tower"
		if roll==2 and (seam>=5 or absf(pos.x)<16.):return "6.s1_bridge"
		return "6.s1_advance"
	if section==2:
		if summit:return "6.s2_raana" if pos.x>4.2 else "6.s2_dive"
		return "6.s2_climb"
	if section==3:
		if action_name=="finish" or (phase==3 and action_name=="down"):return "6.core_goal"
		if phase==0:return "6.cover_goal"
		if action_name=="advance":return "6.duel"
		if phase==3 and (desperation or action_name in ["rush","rush_live"]):return "u22e9e1b920"
		if wingside.charged or deck_height>.312:
			BOOK.ready()
			if BOOK._bank.has("6.flank_goal"):return "6.flank_goal"
		return "6.duel_goal"
	return ""

func in_panel()->bool:
	return gone or jamming or broadside.active or wings.radio.active or go_to!=0 or (section==1 and wings.inside and Input.is_physical_key_pressed(KEY_M))

func in_cg()->bool:
	return section==1 and wings.radio.picture_age>=.0

func subtitle_side()->int:
	# Leave the parry timing and the needle-point bullet collider in full view.
	if section==3:return 1
	if section==2 and eclipse.active:return 1
	return 0

func defer_awards()->bool:
	return jamming or broadside.active or wings.radio.active or wings.radio.waiting_picture or section==3 or go_to!=0 or (section==4 and epilogue!=3)

func begin(h:Node,part:int):
	add_crew(h)
	await preload("res://set/reel_stock.gd").next_frame(27.0/100.)
	await _open(clampi(part,1,4))

func _open(part:int):
	if part==2 and is_instance_valid(cloth):
		gallery.depart(self)
		cloth.hide()
		cloth.queue_free()
	if part==3 and is_instance_valid(night_set):
		# A reload inside the observatory still holds its starting light in mem.
		# Use the earned modules when crossing to the arena in the same session.
		mem={"light":boss_light}
		broadside.save(mem)
		if is_instance_valid(broadside.ui):broadside.ui.queue_free()
		if eclipse.wind:mem["tailwind"]=true
		night_set.hide()
		night_set.queue_free()
	section=part
	stop_dance()
	stage_age=0.
	readout=""
	hint_fade=0.
	jump_hold=0.
	hud_line=""
	hud_note=""
	cue_t=0.
	go_to=0
	block_cd=0.
	action_cd=0.
	dash_t=0.
	lock=0.
	nyamu.rotation.z=0.
	match part:
		1:
			await enter_velvet()
			gallery.mount(self)
		2:enter_night()
		3:enter_duel()
		4:enter_reunion()
	if part!=4:sweep.warm(cam)
var shoulder_zoom:=.0

func _can_frame()->bool:
	return section==1 and not held_board and not wings.inside and lost_time<=.0 and spun<=.0 and pull_time<=.0 and wings.lift_move<=.0

func _unhandled_input(e:InputEvent):
	if gone or go_to or get_tree().paused or jamming or not awaiting.is_empty():return
	if clash_live:
		clash.react(self,e)
		return
	if broadside.active:
		broadside.input(e)
		return
	if wings.radio.active:
		wings.radio.command(e)
		return
	if section==2 and promenade.active:
		promenade.press(self,e)
		return
	if section==2 and eclipse.active:
		eclipse.press(self,e)
		return
	if e.is_action_pressed("retry"):
		if section==1 and pull_time<=0. and spun<=0. and wings.lift_move<=0.:_reset_cloth()
		elif section==2:reset_air()
		elif section==3 and action_name!="finish":_retry_boss()
		return
	if section==2 and _fly_press(e):return
	if section==2 and activate_drone(e):return
	if e.is_action_pressed("jump"):jump_hold=.164
	if section==1:
		if _can_frame() and (e.is_action_pressed("photo") or e.is_action_pressed("action")):
			preload("res://actors/shutter.gd").take(host)
			return
		swing_velvet(e)
	elif section==3:press_duel(e)
	elif section==4 and epilogue==3 and (e.is_action_pressed("extra") or e.is_action_pressed("action")):door_tap=.16

func _physics_process(dt:float):
	if gone or not awaiting.is_empty():return
	if broadside.active:
		broadside.tick(dt)
		return
	if wings.radio.active:
		wings.radio.tune(dt)
		return
	if jamming:
		bells.step(self,dt)
		return
	if tower_freeze>0.:
		tower_freeze=maxf(0.,tower_freeze-dt)
		return
	fx_step(dt)
	hud_line=""
	hud_note=""
	if go_to>0:
		if go_to==4:
			_open(4)
			return
		if go_to==2 and is_instance_valid(hatch):
			_warm_reel("A6-01")
			if gallery.unfold(self,dt):_insert_reel("A6-01")
			return
		fade=minf(1.,fade+dt*5.14)
		if fade>=1.:_open(go_to)
		return
	fade=maxf(0.,fade-dt*4.22)
	match section:
		1:
			cloth_tick(dt)
			gallery.foreground(self)
			gallery.tick(self,dt)
			# The paper theatre uses orthographic projection. Zoom the lens
			# and its border together, leaving the band's gameplay span intact.
			if shoulder_zoom>.0 or _can_frame():
				var held:bool=_can_frame() and Input.is_action_pressed("lens")
				shoulder_zoom=move_toward(shoulder_zoom,1. if held else .0,dt*4.9)
				var scale0:=1.-.318*smoothstep(.0,1.,shoulder_zoom)
				cam.size*=scale0
				if is_instance_valid(gallery.frame_layer):
					gallery.frame_layer.scale*=Vector3(scale0,scale0,1.)
			if clasp_open and not wings.inside and pos.x>14.:_warm_reel("A6-01")
		2:air_tick(dt)
		3:
			duel_tick(dt)
			if phase==3 and desperation:
				_warm_reel("A6-02")
				if action_name=="finish":_insert_reel("A6-02")
		4:reunion_tick(dt)
