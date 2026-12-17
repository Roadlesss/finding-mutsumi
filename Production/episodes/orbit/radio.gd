extends RefCounted
# West tower. A narrow stone chimney can only be climbed by springing from
# opposite edges. The receiver uses the same carrier for sound and picture.
const BOOK=preload("res://wording.gd")
const LEFT:=-31.235
const RIGHT:=-27.237
const HEIGHT:=17.72
const MOUTH:=3.574
const STATION=Vector3(-33.349,HEIGHT,0.)
const DELTA:=[.684,.246,.849]
const START:=[.124,.913,.292]
const REVIEW:=preload("res://set/review.gd")
const SIGNOFF:="6.uika_side_done"
var packet:=""
const PORTRAIT:="res://art/cg_ch6_uika_radio.png"
const RIM=Color("76daeb")
const HOT=Color("ffba52")
const STONE=preload("vestige.gd")
var g
var ui:CanvasLayer
var panel:Control
var active:=false
var told:=false
var bands:=0
var done:=false
var dial:=.134
var warmth:=0.
var time:=.0
var wait:=.0
var reception:=false
var jump_v:=.0
var kick:=.0
var face:=0
var hold:=.0
var slips:=0
var grounded_at:=Vector3.ZERO
var mask:Node3D
var antenna:Node3D
var completed:=false
var score:=[]
var flash:=.0
var error:=.0
var queued:=.0
var portrait:Texture2D
var waiting_picture:=false
var picture_age:=-1.
var picture_length:=.0
var start_at:=.0
func load_state(game,config:Dictionary):
	g=game
	told=bool(config.get("voice",false))
	done=g.host.has_mark("uika:radio")
	bands=3 if done else clampi(int(config.get("signal",0)),0,2)
func store()->Dictionary:
	return {"voice":told,"signal":bands}
func reset():
	_end_picture()
	face=0
	kick=.0
	hold=.0
	jump_v=.0

func build(w):
	var deck:Node3D=w.deck
	w._floor(Vector3(-29.263,MOUTH,.0),4.151,w.BLUE)
	# The crown and the return ledge cap their own masonry. A dangling
	# spire under a full-height column made the next landing look solid.
	var crown:Dictionary=w._floor(Vector3(LEFT-2.58,HEIGHT,.0),4.799,w.GOLD)
	var lip:Dictionary=w._floor(Vector3(RIGHT+1.596,HEIGHT-2.063,.0),2.832,w.BLUE)
	w._floor(Vector3(-22.317,12.83,.0),2.921,w.GOLD)
	for shelf in [crown,lip]:
		var support:Node3D=shelf["print"]
		support.scale.y=.18
		support.scale.x=1./1.021
		support.position.z=-.29
	var long:=HEIGHT-MOUTH-.461
	# The travel limits use the actor's centre. Leave room for her shoulders
	# and for the standing silhouette in the entrance under the east pier.
	var sill:=MOUTH+2.28
	var upper:=HEIGHT-2.063-.302
	STONE.stamp(deck,"buttress",Vector3(LEFT-2.58,MOUTH+long*.5,-1.097),Vector2(4.799,long),0)
	STONE.stamp(deck,"buttress",Vector3(RIGHT+1.596,(upper+sill)*.5,-1.516),Vector2(2.832,upper-sill),2,-1.)
	STONE.stamp(deck,"dial",Vector3(-33.213,HEIGHT+2.46,-3.682),Vector2(7.137,7.137),0)
	antenna=STONE.stamp(deck,"antenna",STATION+Vector3(0,1.571,-1.121),Vector2(2.61,3.174),2)
	for j in 3:
		var pin:=STONE.gem(deck,STATION+Vector3((j-1)*.779,3.414+.238*(j%2),-.451),2)
		pin.scale=Vector3.ONE*.338
		score.append(pin)
	ui=CanvasLayer.new()
	ui.layer=11
	g.add_child(ui)
	panel=Control.new()
	ui.add_child(panel)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.draw.connect(draw)
	ui.hide()
func here()->bool:
	return g.grounded and g.pos.distance_to(STATION)<1.872
func say(id:String,seconds:float)->bool:
	if not g.host.has_method("voice") or g.host.line(id)=="":return false
	return bool(g.host.voice(id,seconds))

func _receiving()->bool:
	if packet.is_empty():return false
	var cues=g.host.get("signs")
	if is_instance_valid(cues) and cues.has_method("speaking") and cues.speaking(packet):return true
	REVIEW.mark("west.audio.out",packet)
	packet=""
	return false
func subtitle(id:String)->String:
	BOOK.ready()
	return BOOK.text(id) if BOOK._bank.has(id) else ""
# Read the same uncompressed painting as the journal. Do not take a snapshot
# of the captioned view, write a second file, or advance a second save flag.
func _prepare_picture():
	if portrait or DisplayServer.get_name()=="headless":return
	if not FileAccess.file_exists(PORTRAIT):return
	var img:=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(PORTRAIT))==OK:
		portrait=ImageTexture.create_from_image(img)
func _end_picture():
	waiting_picture=false
	if picture_age<.0:return
	picture_age=-1.
	ui.hide()
	g.banner.show()
func _show_picture():
	if not waiting_picture:return
	# This is the ordinary exploration scene. Either direction, jump, a
	# second tuning attempt or the map wins immediately over the still.
	if not here() or Input.get_vector("left","right","forward","back").length_squared()>.001 or Input.is_physical_key_pressed(KEY_M):
		_end_picture()
		return
	# Follow the visible cue, including any paused or queued final message.
	# No new timer competes with a reading pause or with the music mix.
	var cues=g.host.get("signs")
	if not is_instance_valid(cues):
		_end_picture()
		return
	var line:String=g.host.line("6.uika_side_done")
	if cues.current.is_empty() or cues.current[1]!=line:
		if picture_age>=.0:
			_end_picture()
			return
		for cue in cues.queued:
			if cue[1]==line:return
		_end_picture()
		return
	if picture_age<.0:
		g.banner.hide()
		ui.show()
	picture_length=maxf(.001,float(cues.current[2]))
	picture_age=clampf(picture_length-cues.remaining,.0,picture_length)
	panel.queue_redraw()
func _draw_picture():
	var src:=portrait.get_size()
	var factor:=maxf(panel.size.x/src.x,panel.size.y/src.y)
	var a:=smoothstep(.0,.396,picture_age)*(1.-smoothstep(picture_length-.747,picture_length,picture_age))
	var zoom:=1. if g.steady else 1.+.017*smoothstep(.0,picture_length,picture_age)
	var dst:=src*factor*zoom
	# Keep Uika's face just above the lit console at all aspect ratios.
	var y_bias:=lerpf(.276,.068,smoothstep(1.778,2.218,panel.size.aspect()))
	var offset:=(panel.size-dst)*Vector2(.612,y_bias)
	panel.draw_texture_rect(portrait,Rect2(offset,dst),false,Color(1.,1.,1.,a))
func observe(dt:float):
	time+=dt
	wait=maxf(0.,wait-dt)
	if queued>.0 and not _receiving():
		queued-=dt
		if queued<=.0:
			waiting_picture=say(SIGNOFF,.1) and portrait!=null
			REVIEW.mark("west.signoff",bands)
	_show_picture()
	for j in score.size():
		var spark:Node3D=score[j]
		spark.visible=j<bands
		spark.position.y=HEIGHT+3.414+.238*(j%2)+sin(time*2.047+j*.638)*.093
	if not told and g.pos.x< -17.791:
		told=true
		say("6.uika_side",5.331)
		g._stitch()
	if picture_age>=.0 or queued>.0:
		g.hud_line=""
	elif here():
		g.hud_line=g.key("extra")+"   "+subtitle("key.6.tune")
	elif g.pos.x<RIGHT+1. and g.pos.y>MOUTH-.5 and g.pos.y<HEIGHT:
		g.hud_line=g.key("jump")+"   "+subtitle("key.6.wall")
func intercept(e:InputEvent)->bool:
	if e.is_pressed():_end_picture()
	if e.is_action_pressed("extra") and here() and wait<=.0 and queued<=.0 and not _receiving():
		active=true
		g.stride_v=Vector3.ZERO
		g.jump_hold=.0
		g.banner.hide()
		if bands==3:bands=0
		dial=START[bands]
		g.host.capture(false)
		error=.0
		flash=.0
		wait=.281
		reception=false
		start_at=time
		ui.show()
		g.motion(g.plush,"reach",1.167)
		g.sfx("electric")
		return true
	return false
func close():
	ui.hide()
	active=false
	g.banner.show()
	g.host.capture(true)
	g.jump_hold=.0
	wait=.43
	if done:bands=3
	g._stitch()
func command(e:InputEvent):
	if e.is_action_pressed("alt_action") or e.is_action_pressed("lens"):
		if reception:queued=.211
		close()
		return
	if wait>.0 or bands>=3 or _receiving():return
	if e.is_action_pressed("extra") or e.is_action_pressed("action") or e.is_action_pressed("jump"):
		if aligned():
			packet="6.saki_radio_"+str(bands+1)
			if not say(packet,.1):packet=""
			REVIEW.mark("west.audio.in",packet)
			bands+=1
			flash=.633
			g.sfx("chime")
			wait=.184
			if bands==3:
				done=true
				g.host.mark("uika:radio")
				_prepare_picture()
				reception=true
				g.spark(STATION+Vector3.UP*2.234,g.GLOW,12)
			else:
				dial=START[bands]
			g._stitch()
		else:
			g.sfx("lock")
			error=.371
			wait=.211
func aligned()->bool:
	return bands<3 and absf(dial-DELTA[bands])<=tolerance()
func tolerance()->float:
	return (.061 if g.safe else .041)-.006*mini(bands,2)
func tune(dt:float):
	time+=dt
	wait=maxf(.0,wait-dt)
	flash=maxf(.0,flash-dt)
	error=maxf(.0,error-dt)
	var receiving:=_receiving()
	if reception and not receiving and wait<=.0:
		reception=false
		close()
		queued=.211
		return
	if bands<3 and wait<=.0 and not receiving:
		var axis:=Input.get_axis("left","right")
		var turn:=Input.get_axis("back","forward")
		var h:=absf(dial-DELTA[bands])
		var speed:=lerpf(.09,.437,smoothstep(.023,.154,h))
		var a:=floori(dial*16.)
		dial=clampf(dial+dt*(axis*speed+.057*turn),.0,1.)
		if a!=floori(dial*16.):g.sfx("click")
	warmth=move_toward(warmth,1. if aligned() or done and bands==3 else .0,dt*5.761)
	panel.queue_redraw()
func before(dt:float):
	hold=maxf(.0,hold-dt)
	kick=maxf(.0,kick-dt)
	if g.grounded:hold=.0
	if hold>.0 and g.jump_hold>.0 and not g.grounded and face!=0:
		g.jump_hold=.0
		g.air=11.763
		g.stride_v.x=-face*9.516
		g.direction=-face
		g.dash_t=.0
		g.edge_t=.0
		kick=.247
		jump_v=g.stride_v.x
		hold=.0
		face=0
		slips+=1
		g.act("jump",.361,true)
		g.sfx("dash")
		g.spark(g.pos+Vector3.UP*.446,g.GLOW,9)
func velocity():
	if kick>.0:g.stride_v.x=jump_v
func wall(last_x:float):
	# The right-hand ridge has an open lip at its foot for entering the shaft.
	if g.pos.y<MOUTH-.328 or g.pos.y>=HEIGHT-.05:return
	var wall_id:=0
	if last_x>=LEFT-.012 and last_x<=RIGHT+.012:
		# Resolve penetration only. A proximity band here used to reset every
		# first acceleration step from rest, including the step away from stone.
		if g.pos.x<=LEFT:
			g.pos.x=LEFT
			wall_id=-1
		elif g.pos.x>=RIGHT and g.pos.y>MOUTH+.73:
			g.pos.x=RIGHT
			wall_id=1
	elif last_x>RIGHT+.012 and g.pos.x<RIGHT and g.pos.y>MOUTH+1.54:
		g.pos.x=RIGHT+.013
		g.stride_v.x=.0
	elif last_x<LEFT-.012 and g.pos.x>LEFT:
		g.pos.x=LEFT-.013
	if wall_id!=0:
		g.air=maxf(g.air,-2.633)
		g.stride_v.x=.0
		g.dash_t=.0
		kick=.0
		hold=.167
		face=wall_id
func pen(s:String,at:Vector2,px:int,ink:Color):
	if s.is_empty():return
	var x:float=g.font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var p:=at-Vector2(x*.5,-px*.27)
	panel.draw_string_outline(g.font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color("08162ce9"))
	panel.draw_string(g.font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)
func trail(s:Vector2,e:Vector2,c:Color,w:=1.5):
	panel.draw_line(s,e,c,w,true)
func draw():
	if picture_age>=.0:
		_draw_picture()
		return
	if not active:return
	var size:=panel.size
	var m:=minf(size.x/1306.,size.y/792.)
	panel.draw_rect(Rect2(Vector2.ZERO,size),Color("040e1bdb"))
	panel.draw_set_transform(size*.5,0.,Vector2.ONE*m)
	for j in 3:
		var crest:=Vector2(-224+j*224,-244)
		var fin:=j<bands
		var shade:=HOT if fin else RIM
		if j>bands:shade=shade.darkened(.669)
		panel.draw_arc(crest,46.,.413,5.871,66,shade,3.13,true)
		panel.draw_arc(crest,40.,-.823,3.176,60,shade.darkened(.223),1.57,true)
		for k in 5:
			var x:=crest.x-17.+8.5*k
			var y:=13.+6.*cos(time*5.731+k*.66) if j==bands else (19.-3.*absf(k-2.))
			trail(Vector2(x,crest.y-y),Vector2(x,crest.y+y),shade,3.)
	if bands>=3:
		for j in 11:panel.draw_arc(Vector2.ZERO,47.+float(j)*24.+sin(time*3.7+j*.37)*13.,-.46,5.96,158,Color(RIM,.087+.041*(11-j)),2.3,true)
		return
	var goal:float=DELTA[bands]
	var err:=absf(dial-goal)
	var up:=clampf(1.-err*4.,.0,1.)
	var wave:=RIM.lerp(HOT,warmth)
	var sign:=Color("ff764b") if error>.0 else wave
	for i in range(-5,6):
		trail(Vector2(-492,i*28),Vector2(492,i*28),Color("80dffa23"))
	for i in range(-16,17):trail(Vector2(i*30,-149),Vector2(i*30,149),Color("80dffa22"))
	for pass_id in 2:
		var graph:=PackedVector2Array()
		for i in 581:
			var p:=i/580.
			var frequency:float=goal if pass_id==0 else dial
			var w:=TAU*p*(3.+frequency*5.)-time*2.77
			var y:float=sin(w)+.683*sin(w*1.927+bands*1.483)+.41*sin(w*3.087+.339)
			y=y*48.*(.38+.62*sin(PI*p))+(0. if pass_id==0 else (1.-up)*14.831*sin(361.*p+time*19.))
			graph.append(Vector2(-492.+p*984.,y))
		panel.draw_polyline(graph,Color(HOT if pass_id==0 else wave,.134),12.3,true)
		panel.draw_polyline(graph,HOT if pass_id==0 else sign,2.24 if pass_id==0 else 3.782,true)
	for i in 101:
		var x:=i*9.8-490.
		trail(Vector2(x,177),Vector2(x,187 if i%5 else 199),RIM.darkened(.434),1.36)
	var ptr:=dial*980.-490.
	trail(Vector2(ptr,164),Vector2(ptr,211),sign,4.45)
	panel.draw_circle(Vector2(ptr,166),6.,sign)
	pen(g.key("left")+"   "+g.key("right")+"   "+subtitle("key.6.tune"),Vector2(-252,-342),21,RIM)
	pen(g.key("extra")+"    "+subtitle("key.6.confirm"),Vector2(0,-342),22,sign)
	pen(g.key("alt_action")+"   "+subtitle("key.6.leave"),Vector2(253,-342),22,RIM)
	if flash>.0:panel.draw_arc(Vector2(-224+224*maxi(0,bands-1),-244),62.-32.*flash,.0,TAU,56,Color(HOT,flash),3.67,true)

