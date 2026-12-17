extends "res://episodes/wheat/arrival.gd"
var postcard:ShaderMaterial
func _impression():
	if DisplayServer.get_name()=="headless":return
	var leaf:=CanvasLayer.new()
	leaf.layer=1
	add_child(leaf)
	var film:=ColorRect.new()
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	leaf.add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	postcard=ShaderMaterial.new()
	postcard.shader=preload("watercolour.gdshader")
	postcard.set_shader_parameter("rag",coast._texture(4,"normal"))
	postcard.set_shader_parameter("deckle",coast._texture(0,"normal"))
	film.material=postcard
	preload("res://actors/matte.gd").bind(cam,[postcard])

func begin(h:Node,part:int):
	init_world(h,82446,true)
	ions.install(self)
	cam.environment.tonemap_mode=Environment.TONE_MAPPER_AGX
	cam.environment.tonemap_exposure=1.41
	cam.environment.adjustment_enabled=true
	cam.environment.adjustment_saturation=1.229
	host.capture(true)
	mem=host.resume_state()
	section=part
	safe=host.assist()
	stumble_count=int(mem.get("stumbles",0 if part==1 else 1))
	await preload("res://set/reel_stock.gd").next_frame(9.0/100.)
	nyamu=actor(self,"nyamu",Vector3.ZERO)
	await preload("res://set/reel_stock.gd").next_frame(16.0/100.)
	mutsu=actor(self,"mutsumi",Vector3.ZERO)
	_impression()
	await preload("res://set/reel_stock.gd").next_frame(22.0/100.)
	_set_hud()
	fine_font=SystemFont.new()
	fine_font.font_names=PackedStringArray(["KaiTi","Microsoft YaHei","SimHei"])
	await preload("res://set/reel_stock.gd").next_frame(32.0/100.)
	if part==4:
		pin=7
		_load_station_data()
		await _sea_init(true)
	else:await init_run()
# Dedicated plates own F only while the shot is available. Free walk
# exposures are accepted from unhandled input after the album and lifts.
func _input(event:InputEvent):
	if gone or get_tree().paused or not event.is_action_pressed("photo"):return
	if not host.get("captured") or host.get("changing"):return
	if assembled:
		if not contact_pad and scene_step not in [3,4,5,10]:return
		get_viewport().set_input_as_handled()
		_ending_input(event)
	elif engaged and port.framing_photo():
		get_viewport().set_input_as_handled()
		if port.filing==0:port.key(event)
func _unhandled_input(event:InputEvent):
	if gone or get_tree().paused:return
	if assembled:
		if scene_step==9 and not contact_pad and step_t>=.31 and echoes.station<0:
			if event.is_action_pressed("photo") or (event.is_action_pressed("action") and echoes.near<0):
				preload("res://actors/shutter.gd").take(host)
				return
		_ending_input(event)
	elif _walk_in() and (event.is_action_pressed("photo") or (event.is_action_pressed("action") and not _side_action())):
		preload("res://actors/shutter.gd").take(host)
	else:_input_run(event)
# Running and strolling share a free lens. The optional outings own theirs.
var _free_zoom:=.0
func _walk_in()->bool:
	return not assembled and not driving and not engaged and not sprinting and frozen<=.0 and not race_done

func _physics_process(dt:float):
	if gone:return
	_decay_hint(dt)
	instruction=""
	hud_line=""
	hud_note=""
	age+=dt
	safe=host.assist()
	steady=host.controls.prefs.get("reduced",false)
	glow_pulse=maxf(0.,glow_pulse-dt*4.8)
	banner.queue_redraw()
	clock+=dt
	ions.tick(dt)
	if _free_zoom>.0:
		cam.fov+=_free_zoom
	if _walk_in():lens=Input.is_action_pressed("lens")
	if coast_intro and not assembled:_sea_init()
	if assembled:_calm(dt)
	else:run_tick(dt)
	var pier:bool=assembled and not contact_pad and ((scene_step==9 and echoes.station<0) or (scene_step==3 and visiting.live))
	if assembled and scene_step==9:lens=pier and Input.is_action_pressed("lens")
	if _walk_in() or pier:
		var focus_key:bool=Input.is_action_pressed("lens")
		_free_zoom=lerpf(_free_zoom,10.41 if focus_key else .0,1.-exp(-dt*12.))
		cam.fov-=_free_zoom
	else:_free_zoom=.0
	if postcard:
		postcard.set_shader_parameter("reunion",1. if assembled else .0)
		postcard.set_shader_parameter("tide",run_d)
	if not contact_pad and (not assembled or scene_step==9):
		if driving:_crossing_hud(dt)
		elif not assembled and not engaged:
			gild.prompt(hud_line,.0 if hud_line.is_empty() else 1.,steady,false,false)
		else:
			if hud_line!=readout and not hud_line.is_empty():
				readout=hud_line
				hint_fade=1. if steady else .77
			var strength:float=navigator.watch(self,dt)
			if assembled and scene_step==3 and visiting.live:strength=visiting.tips(dt)
			gild.prompt(readout,hint_fade*strength,steady,false,navigator.camera.central if assembled else navigator.coach.central)
	if is_instance_valid(wind.parent):
		if assembled or engaged or driving or race_done:wind.parent.hide()
		else:wind.tick(pos,pace,maxf(sprint_boost,guard_t+shift_t*.74),dt,steady)


func objective_cue()->String:
	if gone or contact_pad:return ""
	if winter.active:return "8.snow" if host.has_method("line") and not host.line("8.snow").is_empty() else "8.relay"
	if port.active:return "8.harbour" if host.has_method("line") and not host.line("8.harbour").is_empty() else "8.relay"
	if assembled:return ""
	if driving:return "8.flight" if host.has_method("line") and not host.line("8.flight").is_empty() else "8.relay"
	if engaged:return "8.relay"
	if pin>=6:return "8.gather"
	return "8.rush" if run_d<20. else "8.relay"

func subtitle_side()->int:
	if driving or winter.active or port.active or sprinting and not assembled and not engaged or scene_step==9:return 1
	return 0

func defer_awards()->bool:
	return driving or winter.active or port.active or (sprinting and not assembled and not engaged) or (assembled and not contact_pad)

func _anchor_choice(where:Vector3,label:String,side:float,opacity:float):
	var r:=banner.size
	var p:=cam.unproject_position(where)
	var sc:=clampf(minf(r.x/1590.,r.y/870.),.814,1.456)
	var fs:=roundi(21.*sc)
	var measure:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	var object_r:=(23. if side>0 else 46.)*sc
	var origin:=p+Vector2(side*.62,.81)*object_r
	var end:=origin+Vector2(36.*side,27.)*sc
	var center:=end+Vector2((measure.x*.5+13.*sc)*side,.0)
	center.x=clampf(center.x,measure.x*.5+22.,r.x-17.-measure.x*.5)
	center.y=minf(center.y,r.y*.894)
	end.x=center.x-side*(measure.x*.5+13.*sc)
	end.y=center.y
	var tab:=Rect2(center-measure*.5,measure).grow(10.*sc)
	banner.draw_line(origin,end,Color(INK,.68*opacity),maxf(1.7,sc*2.1),true)
	banner.draw_circle(origin,4.26*sc,Color(INK,.871*opacity),true,-1.,true)
	banner.draw_circle(origin,2.34*sc,Color(TINT,opacity),true,-1.,true)
	banner.draw_rect(tab,Color("101827",.783*opacity))
	banner.draw_rect(Rect2(tab.position,Vector2(2.14*sc,tab.size.y)),Color(HONEY,opacity))
	_text(label,center,fs,Color("fff5e1",opacity))
	if side>0. and press_t>.0:
		banner.draw_rect(Rect2(tab.position+Vector2(0,tab.size.y-3.*sc),Vector2(tab.size.x*press_t,3.*sc)),Color(GLOW))
func _draw_hud():
	var r:=banner.size
	if contact_pad:
		_sheet_draw(r)
		return
	if driving:
		pass
	elif assembled and scene_step in [5,10] and self_print:
		banner.draw_texture_rect(self_print,Rect2(Vector2.ZERO,r),false)
		if step_t>.18 and not shutter.opening:
			_text(shutter.labels(self),r*Vector2(.5,.937),roundi(25.*r.y/1080.),Color(MILK,smoothstep(.18,.446,step_t)))
	elif assembled and scene_step==3:
		if visiting.live:
			if visiting.closest>=0 and visiting.visit<0 and visiting.settled>.37 and visiting.settled<3.62:
				_text(key("extra")+" "+chart.text("key.8.greet"),r*Vector2(.5,.917),roundi(22.*r.y/1080.),Color(TINT))
		elif step_t>1.16 and step_t<5.21:
			var alpha:=smoothstep(1.16,1.49,step_t)*(1.-smoothstep(4.39,5.21,step_t))
			_text(key("photo")+" "+chart.text("key.1.shutter")+"      "+key("forward")+" "+chart.text("key.8.greet")+"      "+key("alt_action")+" "+chart.text("8.echo"),r*Vector2(.5,.926),roundi(21.*r.y/1080.),Color(TINT,alpha))
	elif assembled and scene_step==4:
		pass
	else:
		if not assembled and lens and raise_t>.01:
			for i in 2:
				for j in 2:
					var offset:=Vector2(.073+i*.854,.101+j*.777)
					var fin:=Color(TINT,raise_t)
					banner.draw_line(r*offset,r*offset+Vector2(61.*(1.-i*2.),0.),fin,3.)
					banner.draw_line(r*offset,r*offset+Vector2(0.,61.*(1.-j*2.)),fin,3.)
		if not assembled and (penalty>0. or frozen>0.):
			var t:=maxf(penalty,frozen*.622)
			for i in 2:
				var width:=r.x*.058*t
				var x:=r.x*i
				banner.draw_colored_polygon([Vector2(x,0),Vector2(x+width*(1.-2.*i),0),Vector2(x+width*(1.-2.*i)*2.3,r.y),Vector2(x,r.y)],Color(1.,.91,.707,.87*t))
			for i in 17:banner.draw_rect(Rect2(Vector2(r.x*.138,r.y*(i+.23)/17.),Vector2(r.x*.724,1)),Color(1.,.9,.72,.212*t))
		super._draw_hud()
	if whiteout>0.:banner.draw_rect(Rect2(Vector2.ZERO,r),Color(1.,.951,.823,whiteout))
