extends "res://episodes/gala/masquerade.gd"
const Overlay=preload("res://episodes/gala/indicator.gd")
const WARDROBE=["vest","fur","vest2","fur2"]
const KNOWN=[[],["foyer"],["ice","ice_mid"],["foyer_steps","gallery","stalls","rose","pin_w","pin_e"],["landing","apron","curtain","terrazza","curtain_call"]]
var _near_set:=-1
var first_look:=false
var resume_music:=.0
var lower_tray:=.0
var tray_previous_yaw:=.0
var tray_roll:=.0
var balancing:=false
var carrying_for:=.0
var steady_for:=.0
var weary_since:=-100.

func begin(h:Node,part:int):
	process_priority=18
	await _floorplan(h)
	await preload("res://set/reel_stock.gd").next_frame(87.0/100.)
	var saved:Dictionary=h.resume_state()
	section=clampi(part,FOYER,APPLAUSE)
	var current=int(saved.get("gala_v",0))==3
	if current:carillon.restore(saved)
	var id=String(saved.get("gala_start","")) if current else ""
	save_id=id if id in KNOWN[section] else KNOWN[section][0]
	match save_id:
		"foyer":save_place=START
		"ice":save_place=DOLLY
		"ice_mid":save_place=COLLAR
		"foyer_steps":save_place=ARRIVE
		"rose","pin_w","pin_e":save_place=carillon.CHECKPOINTS[save_id]
		"gallery":save_place=_crossing(float(saved.get("x",.0)),-106.417)
		"stalls":save_place=_crossing(float(saved.get("x",.0)),-119.898)
		"landing":save_place=V(.0,.026,-129.217)
		"apron":save_place=V(.0,FLOOR+.038,-134.573)
		"terrazza":save_place=breakout.RESUME
		"curtain_call":save_place=breakout.DOOR
		"curtain":save_place=V(.0,FLOOR+.028,-145.861)
	clean=bool(saved.get("gala_clean",section==FOYER))
	var route=String(saved.get("gala_route",""))
	if route=="bridge":route="fur"
	if route not in ["fur","vest"]:route="vest" if section>FOYER else ""
	if current:
		retries=clampi(int(saved.get("retry",0)),0,999)
		if section==RIDE:missed_bends=clampi(int(saved.get("missed_bends",0)),0,2)
		if section==NIGHTFALL:caught_here=clampi(int(saved.get("caught_here",0)),0,4)
		colour=bool(saved.get("colour",false))
		fast_turns=maxi(0,int(saved.get("fast",0)))
		success_chain=maxi(0,int(saved.get("chain",0)))
		if saved.get("voices",null) is Dictionary:voices=saved.voices.duplicate()
	has_cover=save_id in ["apron","curtain","terrazza","curtain_call"]
	curtain_open=save_id in ["curtain","terrazza","curtain_call"]
	if has_cover:resume_music=clampf(float(saved.get("stage_at",.0)),.0,187.106)
	_disguise(route)
	hud=Overlay.new()
	hud.show_in(self)
	host.capture(true)
	loaded=true
	_assign_actions()
	_reset_stage(false)
	await _settle_gallery(h)

func _settle_gallery(h:Node):
	# The curtain keeps the campaign paused. Let its own exposure and room
	# probes see the final, restored view before handing the controls back.
	var light=_curtain_light(h)
	if not light:return
	# Let the material variants for the confetti and clockwork see one
	# covered frame. They never become cast members or touch the physics.
	var samples=breakout.fx.palette(cam)
	await preload("res://set/reel_stock.gd").next_frame(.885)
	samples.free()
	light._refresh()
	for frame in 11:
		light._process(.0)
		await preload("res://set/reel_stock.gd").next_frame(.892+.009*frame)

func _reset_stage(restarting:bool):
	sudden.reset()
	prism_cue.reset()
	loge.handoff.reset(save_id in ["terrazza","curtain_call"])
	articulate(.0)
	nearby=[]
	fabric=[]
	hidden=false
	covered=false
	lens=false
	conceal=.0
	photo_timer=.0
	cooldown=.0
	buzz=.0
	flare=.0
	disco_burst=.0
	cautious=false
	flash_ok=false
	alert=.0
	near_lamp=42.
	cart.rotation=Vector3.ZERO
	cake.rotation=Vector3.ZERO
	fade=1. if restarting else .0
	grace=2.461+1.29*lantern_help()
	rolling=false
	actor_mark=_patrol_mark(save_id)
	push.hide()
	soyo.visible=section in [FOYER,NIGHTFALL,APPLAUSE]
	for row in guards:
		row[0].visible=section<=APPLAUSE
		row[0].set_meta("blind",false)
		row[0].set_meta("hunt",.0)
		row[0].set_meta("track",.0)
	_guests(.017)
	cloche.visible=not has_cover
	spotlight_on=false
	trophy=.0
	golden=.0
	mark_once=false
	stage_elapsed=.0
	staged=false
	soyo_arrived=false
	escort_started=false
	gesture_faded=false
	musical_time=9.
	musical_step=3
	pull_elapsed=9.
	cord.position.y=.0
	lever.rotation.x=.693 if colour else -.676
	watch_turn=0
	covered_secs=.0
	servo_phase=1. if curtain_open else .0
	beam_follow=uika.position
	_locate(save_place)
	match section:
		FOYER:
			cart.position=DOLLY
			_enter("foyer")
			_locate(save_place,.127 if costume=="" else -.329,-.125)
		RIDE:
			_ride_start(save_place,true)
		NIGHTFALL:
			cart.position=V(-2.247,.019,TRAVEL-2.049)
			_enter("ballroom")
			recital.partner.stage(false)
			carillon.enter()
		APPLAUSE:
			_enter("stage")
			if save_id not in ["terrazza","curtain_call"]:recital.rewind(resume_music)
			beam_follow=save_place if has_cover else uika.position
			if has_cover:
				soyo_arrived=true
				staged=true
				soyo.position=soyo_post
				soyo.rotation.y=1.617
				host.perform(soyo,"focus",2.147,cam.position)
			if curtain_open:
				trophy=4.
				staged=true
				mark_once=true
				soyo.rotation.y=.738
				gesture_faded=true
			_ballet(.0)
			if save_id in ["terrazza","curtain_call"]:breakout.enter(true,save_id=="curtain_call")
	_near_set=-1
	_areas()
	_presentation(.016)

func _exit_tree():
	recital.end()

func _areas():
	if not winter_drops.is_empty():
		var rear_open=1.-smoothstep(17.,29.,-pos.z)
		var front_open=smoothstep(42.,61.,-pos.z)
		winter_drops[0].visible=rear_open<.998
		winter_drops[1].visible=front_open<.998
		winter_drops[0].position.y=6.2*rear_open
		winter_drops[1].position.y=6.2*front_open
	var gate=(int(breakout.active)*2048+int(curtain_open)*1024+int(pos.z> -117.)*512+int(pos.z> -38.)+int(pos.z> -90.5)*2+int(pos.z< -42.)*4+int(pos.z> -154.)*8+int(pos.z< -80.)*16+section*32)
	if _near_set==gate:return
	_near_set=gate
	reception.visible=pos.z> -38.
	rink.visible=pos.z> -90.5
	salon.visible=pos.z< -42. and pos.z> -154. and not breakout.active
	loge.hall.visible=section==APPLAUSE and curtain_open
	scene.visible=pos.z< -80.
	cart.visible=pos.z> -117.
	soyo.visible=section in [FOYER,NIGHTFALL,APPLAUSE]
	warm_cone.visible=section==APPLAUSE and not breakout.active and not sudden.active
	for n in stage_beams:n.visible=false

func _unhandled_input(e:InputEvent):
	if not loaded or gone or e.is_echo() or phase in ["retry","park","farewell"]:return
	if phase=="balance":sudden.command(e);return
	if breakout.active:
		breakout.command(e)
		return
	if e is InputEventMouseMotion:
		if phase=="stage" and e.relative.length_squared()>2.25:prism_cue.manual=true
		look_input(e)
		if phase=="ride":
			yaw=clampf(yaw,-.472,.472)
			pitch=clampf(pitch,-.277,.217)
		if phase=="concealed":
			yaw=lock_direction+clampf(angle_difference(lock_direction,yaw),-.931,.931)
			pitch=clampf(pitch,-.72,.561)
		return
	if e.is_action_pressed("retry"):_retry("manual");return
	if phase=="ride":return
	if e.is_action_pressed("jump") and not hidden:jump_queue=.184
	if e.is_action_pressed("action"):
		_interact()
		return
	if e.is_action_pressed("photo"):_take_picture()

func _take_picture():
	if phase not in ["foyer","ballroom","stage"] or hidden or breakout.active or sudden.active:return
	if not preload("res://actors/shutter.gd").take(host):return
	if phase=="ballroom" and costume=="fur" and cooldown<=.0:_flash()
	else:
		host.sfx("camera")
		if phase=="stage":photo_timer=.67

func _interact():
	if phase=="concealed":_stand_up();return
	if phase=="emerge":return
	if phase=="ballroom" and carillon.take(focus):return
	if focus in WARDROBE:
		_disguise(focus.trim_suffix("2"))
		host.sfx("cloth")
		focus=""
		_checkpoint(section,save_id,save_place)
		return
	match focus:
		"cart":
			if costume!="":
				_checkpoint(RIDE,"ice",DOLLY)
				_ride_start(DOLLY)
		"table","drape":_enter_hide()
		"cover":_transfer()
		"disco":_disco()
		_:
			if focus.is_empty():_take_picture()

func _cloakroom(dt:float):
	lens=costume!="vest" and Input.is_action_pressed("lens")
	_stride(dt)
	choose_spot(["vest","fur","cart"] if costume!="" else ["vest","fur"])
	if costume!="" and pos.distance_to(cart.position)<2.521:focus="cart"
	if age>.497:_voice("5.foyer",soyo,3.681)
	Hotel.page(usher,fposmod(age,6.74))

func _presentation(dt):
	var ready=phase in ["foyer","ballroom","stage"] and not hidden
	var waiter=ready and (costume=="vest" or has_cover) and not (phase=="stage" and loge.handoff.handed)
	handed.ride(self,ready and costume=="fur" and not has_cover,dt)
	tray.visible=waiter
	if waiter and not balancing:
		tray_previous_yaw=yaw
		tray_roll=.0
	balancing=waiter
	var carrying=waiter and phase=="ballroom" and costume=="vest" and not has_cover
	carrying_for=carrying_for+dt if carrying else .0
	steady_for=steady_for+dt if carrying and cautious else .0
	if carrying and not voices.has("5.tray_tired") and (carrying_for>=10.72 or steady_for>=6.):
		if alert<.483 and host.signs.remaining<=.0 and host.voice("5.tray_tired",7.3):
			voices["5.tray_tired"]=true
			weary_since=clock
	if waiter:
		lifted=move_toward(lifted,1. if cautious or has_cover else 0.,dt*3.68)
		var lower:=smoothstep(131.6,136.4,-pos.z) if phase=="stage" and not has_cover else .0
		lower_tray=lerpf(lower_tray,lower,1.-exp(-dt*4.5))
		var hold_level:bool=Input.is_action_pressed("lens") or has_cover or host.controls.prefs.reduced
		var jolt=angle_difference(tray_previous_yaw,yaw)/maxf(dt,.004)
		tray_previous_yaw=yaw
		var rush=stride_fade if Input.is_action_pressed("sprint") else .0
		var shake=.0 if hold_level else rush
		tray_roll=.0 if hold_level else lerpf(tray_roll,clampf(-jolt*.011,-.043,.043)*smoothstep(1.57,3.9,absf(jolt)),1.-exp(-dt*7.))
		var heave=(.0008+.0017*shake)*sin(stride)*stride_fade
		if not host.controls.prefs.reduced:
			heave+=sin(clock*1.662)*(.0007 if hold_level else .0018)
			var sigh=clock-weary_since
			heave-=.0124*smoothstep(.08,.589,sigh)*(1.-smoothstep(.716,1.695,sigh))
		var pass0=smoothstep(.063,.417,loge.handoff.time) if phase=="stage" else .0
		tray.position=V(-.201-.116*lower_tray-.11*pass0,-.166-.124*lower_tray+.037*lifted+heave-.329*pass0,-.439)
		if pass0>.998:tray.hide()
		# The plate balances on a world horizon, independent of camera walk roll.
		tray.basis=cam.basis.inverse()*Basis(Vector3.UP,yaw+.13)*Basis.from_euler(V(.013*shake,.0,tray_roll+.012*sin(stride*.54)*shake)).scaled_local(Vector3.ONE*.675)
		if has_cover:
			held.set_instance_shader_parameter("caught",golden)
	prism_cue.link(ready and has_cover)

func _farewell():
	var t=smoothstep(.0,1.923,age)
	cam.position=tuck_origin.lerp(V(.0,FLOOR+2.834,-189.411),t)
	var d=V(.0,FLOOR+3.24,-192.741)-cam.position
	cam.rotation=V(lerpf(pitch,atan2(d.y,Vector2(d.x,d.z).length()),t),lerp_angle(yaw,atan2(-d.x,-d.z),t),.024*sin(t*PI))
	cam.fov=lerpf(68.,54.,t)
	fade=.0 if host.prepare_film("A5-02") else smoothstep(1.612,2.056,age)
	if age>=2.13 and not gone:
		gone=true
		host.insert_film("A5-02",_to_towers)

func _to_towers():
	host.mark("ACH_MAIN_05")
	host.advance()

func _physics_process(dt:float):
	if not loaded or gone:return
	clock+=dt
	age+=dt
	grace=maxf(.0,grace-dt)
	buzz=maxf(.0,buzz-dt)
	cooldown=maxf(.0,cooldown-dt)
	photo_timer=maxf(.0,photo_timer-dt)
	flare=maxf(.0,flare-dt)
	assist=host.assist()
	fade=move_toward(fade,.0,dt*2.314)
	match phase:
		"foyer":_cloakroom(dt)
		"ride":_trolley(dt)
		"park":_park(dt)
		"ballroom","concealed","emerge":
			carillon.tick(dt)
			if phase=="concealed" and Input.is_action_just_pressed("crouch"):_stand_up()
			_aisle(dt)
			sudden.launch()
		"balance":sudden.advance(dt)
		"stage":_promenade(dt)
		"terrazza","eclipse","returning","black_card":breakout.tick(dt)
		"retry":
			fade=smoothstep(.129,1.029,age)
			if age>1.173:_reset_stage(true)
		"farewell":_farewell()
	# Route time belongs to the room. Do not gate a visible figure by proximity.
	if rink.visible:_obstacle_motion(dt)
	if section<=RIDE and salon.visible:_patrol(dt)
	elif phase=="stage" and salon.visible:_patrol(dt)
	_areas()
	_presentation(dt)
	hud.tick(dt)

func in_panel()->bool:return phase in ["balance","black_card","eclipse","returning"]

func objective_cue()->String:
	if phase=="balance":return ""
	if breakout.active:return breakout.goal()
	if phase in ["farewell","retry","park"]:return ""
	match section:
		FOYER:
			if costume!="":return "5.board"
			return "5.choose"
		RIDE:return "5.cross"
		NIGHTFALL:
			var which=carillon.goal()
			if which!="" and host.line(which)!="" and (pos.y>2.021 or pos.distance_to(carillon.DRESS)<4.516):return which
			return "5.light"
		APPLAUSE:
			if not has_cover and stage_elapsed<2.931:return ""
			return "5.exit" if curtain_open else "5.cover"
	return ""

func prompt_ids()->Array:
	if breakout.active or phase=="balance":return []
	if phase=="ride":return []
	if phase=="concealed":return ["5.leave|action"] if age>.401 else []
	if phase in ["park","farewell","retry","emerge"]:return []
	if phase=="ballroom" and carillon.prompt()!="":return [carillon.prompt()]
	match focus:
		"vest","vest2":return ["5.waiter|action"]
		"fur","fur2":return ["5.camera|action"]
		"cart":return ["5.ride|action"]
		"table":return ["5.cloth|action"]
		"drape":return ["5.hide|action"]
		"cover":return ["5.cover|action"] if not has_cover else []
		"disco":return ["5.disco|action"] if not colour else []
	if phase=="ballroom":
		if costume=="fur" and flash_ok:return ["5.flash|photo"]
		if costume=="vest" and not cautious:return ["5.serve|lens"]
	return []

