extends Control
const TINT=Color("ff5646")
const MATTE=Color("fff5e5")
const WHITE=Color("fffbf7")
var g
var layer=CanvasLayer.new()
var veil=ColorRect.new()
var film=ShaderMaterial.new()
var bar=ColorRect.new()
var emulsion=ShaderMaterial.new()
var grain=CPUParticles2D.new()
var face=SystemFont.new()
var id=""
var out=""
var key=""
var showing:=.0
var u:=1.
var scale_px:=19
var length_px:=.0
var cap:=Vector2.ZERO
var fly:Tween
var optical_gate=ShaderMaterial.new()
var gate_mesh=MeshInstance3D.new()

func _glass():
	var rect=QuadMesh.new()
	rect.size=Vector2(2.,2.)
	gate_mesh.mesh=rect
	gate_mesh.layers=1<<19
	gate_mesh.extra_cull_margin=256.
	gate_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	optical_gate.shader=preload("res://episodes/develop/argent/aperture_matte.gdshader")
	optical_gate.render_priority=-106
	gate_mesh.material_override=optical_gate
	g.cam.add_child(gate_mesh)
	gate_mesh.position.z=-.123

func _aperture():
	optical_gate.set_shader_parameter("keepsake",smoothstep(.0,.32,g.contact.duration))
	var distance=32.
	var nearest:String=""
	for key in g.paths:
		if int(key)>0:continue
		var hint=absf(g.pos.z-(float(g.paths[key].start)-3.))
		if hint<distance:
			distance=hint
			nearest=key
	if nearest.is_empty() or not g.exposures.has(nearest):
		optical_gate.set_shader_parameter("gate",Vector4.ZERO)
		return
	var mount=g.exposures[nearest]
	var d=g.paths[nearest]
	var reveal=1.
	var height=.0
	for ink in g.incarnating:
		if mount.is_ancestor_of(ink[1]):
			reveal=smoothstep(.293,.838,ink[0])
			height=ink[1].position.y
	optical_gate.set_shader_parameter("dark_slide",mount.global_transform.affine_inverse())
	optical_gate.set_shader_parameter("gate",Vector4(1.257*d.width,2.153*d.width if d.gear>0 else .0,3.817*d.length,height))
	optical_gate.set_shader_parameter("emerge",reveal)
func show_in(game):
	g=game
	_glass()
	layer.layer=6
	g.add_child(layer)
	layer.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	face.font_weight=585
	add_child(veil)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.show_behind_parent=true
	film.shader=preload("res://episodes/develop/argent/contact.gdshader")
	veil.material=film
	preload("res://actors/matte.gd").bind(g.cam,[film,optical_gate])
	bar.show_behind_parent=true
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	emulsion.shader=preload("res://episodes/develop/argent/frame.gdshader")
	bar.material=emulsion
	grain.emitting=false
	add_child(grain)
	grain.amount=21
	grain.one_shot=true
	grain.lifetime=.474
	grain.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	grain.emission_rect_extents=Vector2(74.,5.)
	grain.initial_velocity_min=18.
	grain.initial_velocity_max=78.
	grain.gravity=Vector2(.0,69.)
	grain.direction=Vector2(.27,-.93)
	grain.spread=61.
	grain.scale_amount_min=.92
	grain.scale_amount_max=2.76
	var fade=Gradient.new()
	fade.colors=PackedColorArray([Color("ffd5aedc"),Color("fa5035ad"),Color("ff3c2100")])
	fade.offsets=PackedFloat32Array([.0,.62,1.])
	grain.color_ramp=fade

func _show(token:String,reduced:bool):
	id=token
	if fly and fly.is_valid():fly.kill()
	fly=create_tween()
	if id=="":
		fly.tween_property(self,"showing",.0,.147)
		return
	key=g.key(id.get_slice("|",1))
	var event=id.get_slice("|",0)
	out=g.host.line("key."+event)
	if out.is_empty():out=g.host.line(event).strip_edges()
	if event=="7.transpose":out="旋转照片 90°，再对着封死大墙按左键切开通路"
	elif event=="7.hold":out="将小睦放进暗房「照片放大机」光圈下重新显影救回"
	elif event=="7.pin_negative":out="将拍下的黑影照片钉封在地面，定住追兵"
	elif event=="7.ink" and g.stage==2 and g.contact.approach()>=0:out="【立希支线】贴上照片显影，拉起前方负片帘"
	elif event=="7.shutter" and g.stage==2 and g.contact.approach()>=0:out="【立希支线】拍下前方负片帘，准备显影升起放行"
	showing=.0
	fly.tween_property(self,"showing",1.,.09 if reduced else .309).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not reduced:grain.restart()
var teach=preload("res://ui/action_memory.gd").new()
var prints_seen:=0
var shots_seen:=0
var retry_lesson:=false

func tick(dt:float):
	_aperture()
	if size.y<4:return
	var reduced=bool(g.host.controls.prefs.reduced)
	var tag=g.prompt_cue()
	if g.phase=="defocus" and not g.manual_rewind:retry_lesson=true
	var token=tag.get_slice("|",0)
	var shot=g.camera_shot_count>shots_seen
	var print_made=g.frame_count>prints_seen
	shots_seen=g.camera_shot_count
	prints_seen=g.frame_count
	var accepted=shot or print_made or g.turn_over>.0 or g.phase in ["lift","leave","return"] or (g.lens and teach.subject=="7.erase")
	if token!=teach.subject and accepted:teach.confirm()
	var near_item=token in ["7.shutter","7.transpose","7.give","7.pin_negative","7.expose","7.band","7.ink","7.erase","7.hold","7.together","uaa8a2892ce"]
	var strength=teach.tick(dt,token,[tag.get_slice("|",1)],shot or print_made,retry_lesson and token!="",near_item,true)
	if token!="":retry_lesson=false
	if strength<.01:tag=""
	if tag!=id or (tag!="" and key!=g.key(tag.get_slice("|",1))):_show(tag,reduced)
	u=clampf(minf(size.x/1512.,size.y/873.),.65,2.31)
	scale_px=maxi(14,roundi(21.*u))
	var n=face.get_string_size(key+"  "+out,HORIZONTAL_ALIGNMENT_LEFT,-1,scale_px)
	length_px=n.x
	cap=Vector2(size.x*.5,size.y*(.735 if g.host.signs.remaining>.0 else (.789 if teach.central else .842)))+Vector2(.0,(1.-showing)*13.*u)
	bar.size=Vector2(n.x+94.*u,62.*u)
	bar.position=cap-bar.size*.5
	bar.modulate.a=showing
	bar.visible=showing>.013 and not out.is_empty()
	grain.position=cap-Vector2(.0,18.*u)
	emulsion.set_shader_parameter("reveal",showing)
	emulsion.set_shader_parameter("ratio",bar.size.x/bar.size.y)
	emulsion.set_shader_parameter("wet",g.danger)
	film.set_shader_parameter("damage",g.danger)
	film.set_shader_parameter("sorrow",clampf(g.afterimage+g.panic,.0,1.))
	film.set_shader_parameter("press",g.dark_pulse*(.3 if reduced else 1.))
	film.set_shader_parameter("lamp",g.blink)
	film.set_shader_parameter("hush",g.vanishing)
	film.set_shader_parameter("speed",.0 if reduced else g.walking*.617)
	film.set_shader_parameter("grain",.0 if reduced else .21)
	film.set_shader_parameter("lens",1. if g.lens else .0)
	film.set_shader_parameter("keepsake",1. if g.contact.developed and g.pos.x>10.98 else .0)
	var sun=smoothstep(.357,1.383,g.turn_over) if g.stage==4 and g.rescued else .0
	film.set_shader_parameter("rescue",sun)
	optical_gate.set_shader_parameter("rescue",sun)
	queue_redraw()

func _dial(center:Vector2):
	var stock=g.contact
	if g.stage!=2 or g.phase!="walk" or g.lens or stock.developed:return
	if not stock.hand_down and stock.error<=.0 and not stock._tray():return
	var reach=stock._deadline()
	var wide=1.124
	var start=-PI*.5-wide
	var span=wide*2.
	var spot=start+span*clampf(stock.bath/reach,.0,1.)
	var gate=start+span*1.118/reach
	var active=stock.hand_down
	var idle=.46 if not active else 1.
	var radius=(53. if active else 45.)*u
	var shadow=Color("1a080be0")
	var clear=Color(MATTE,idle)
	var red=Color(TINT,idle)
	var zone=clear if active and stock._accurate() else red
	for i in 21:
		var angle=start+span*float(i)/20.
		var length=9.4 if i%5==0 else 4.56
		var spoke=Vector2.from_angle(angle)
		var a=center+spoke*radius
		var b=a+spoke*u*length
		draw_line(a,b,shadow,3.57*u,true)
		draw_line(a,b,zone if angle>=gate else clear,1.51*u,true)
	draw_arc(center,radius-5.*u,gate,start+span,44,shadow,5.7*u,true)
	draw_arc(center,radius-5.*u,gate,start+span,44,zone,3.*u,true)
	if active:
		var arm=Vector2.from_angle(spot)
		var p=center+arm*(radius-19.*u)
		var q=center+arm*(radius+12.*u)
		draw_line(p,q,shadow,5.032*u,true)
		draw_line(p,q,WHITE,2.225*u,true)
		draw_circle(p,3.7*u,zone,true,-1,true)
	if stock.error>.0:
		for d in [-1.,1.]:
			var offset=Vector2(9.46*u,9.46*u*d)
			draw_line(center-offset,center+offset,shadow,5.092*u,true)
			draw_line(center-offset,center+offset,Color(TINT,smoothstep(.0,.174,stock.error)),2.348*u,true)

func _draw():
	if not is_instance_valid(g) or not is_instance_valid(g.contact):return
	if g.contact.detail>.0 and g.stage==2 and g.phase=="walk":
		var t=minf(smoothstep(.0,.35,4.738-g.contact.detail),smoothstep(.0,.47,g.contact.detail))
		var extent=Vector2(1.77778,1.)*minf(size.x*.419,size.y*.693)
		var center=size*.5+Vector2(.0,.164*size.y*(1.-t))
		draw_set_transform(center,-.062*t,Vector2.ONE*(.793+.207*t))
		draw_rect(Rect2(-extent*.5-Vector2.ONE*12.7*u,extent+Vector2.ONE*25.4*u),Color(MATTE,t))
		draw_texture_rect(g.contact.image,Rect2(-extent*.5,extent),false,Color(1.,1.,1.,t))
		draw_set_transform(Vector2.ZERO)
		return
	var center=size*.5
	g.exchange.paint(self)
	_dial(center)
	if g.phase=="walk":
		draw_circle(center,3.4*u,Color("180e12bd"),true,-1,true)
		draw_circle(center,1.8*u,WHITE,true,-1,true)
		if g.lens:
			var frame=size*Vector2(.324,.298)
			for s in [-1.,1.]:
				for t in [-1.,1.]:
					var p=center+frame*Vector2(s,t)
					draw_polyline(PackedVector2Array([p-Vector2(23.*u*s,.0),p,p-Vector2(.0,23.*u*t)]),Color(MATTE,.86),1.72*u,true)
			for j in range(-14,15):
				var h=9. if j%4==0 else 4.
				var pos=center+Vector2(j*13.*u,frame.y)
				draw_line(pos,pos+Vector2(.0,h*u),Color(TINT,.91) if j==0 else Color(MATTE,.683),1.27*u,true)
			draw_arc(center,16.7*u,.06,PI*2.-.06,47,Color(WHITE,.641),1.26*u,true)
		if g.optics.aim_alpha>.01 and g.optics.aim_point.is_finite():
			var aim:Vector2=g.optics.aim_point
			var lit:float=g.optics.aim_alpha
			var ready:bool=center.distance_to(aim)<minf(size.x,size.y)*.127
			var chase:=.0 if g.host.controls.prefs.reduced else .5+.5*sin(g.clock*3.627)
			var opening:float=(31. if ready else 42.+chase*4.)*u
			for i in [-1.,1.]:
				for j in [-1.,1.]:
					var corner:=aim+Vector2(i,j)*opening
					var shape:=PackedVector2Array([corner-Vector2(i*11.*u,.0),corner,corner-Vector2(.0,j*11.*u)])
					draw_polyline(shape,Color(.107,.069,.063,.45*lit),3.61*u,true)
					draw_polyline(shape,Color(MATTE if ready else TINT,.888*lit),1.765*u,true)
		if g.held_photo and not g.lens:
			var f=clampf(g.exposure_t*3.694,.0,1.)
			var rebound=sin(f*PI)*.154
			var p=size*Vector2(.862,.793)+Vector2(16.*u,.0 if g.host.controls.prefs.reduced else (1.-f-rebound)*163.*u)
			var window:Rect2=g.optics.proof_window
			var actual:Vector2=g.held_photo.get_size()
			var area:=Rect2(window.position*actual,window.size*actual)
			var dim:=area.size*minf(213./area.size.x,173./area.size.y)*u
			draw_set_transform(p,.053+rebound*.32+g.optics.frame_roll,Vector2.ONE)
			draw_rect(Rect2(-dim*.5-Vector2(7.,7.)*u,dim+Vector2(14.,22.)*u),Color("ffefd9ed"))
			draw_texture_rect_region(g.held_photo,Rect2(-dim*.5,dim),area,Color(1.,.95,.94,smoothstep(.11,.51,g.exposure_t)))
			draw_set_transform(Vector2.ZERO)
		if g.optics.held_t>.0:
			var pivot=size*Vector2(.862,.793)
			var ratio=clampf(g.optics.held_t/(21. if g.assist else 15.769),.0,1.)
			draw_line(pivot+Vector2(-111.,77.)*u,pivot+Vector2(-111.+222.*ratio,77.)*u,Color(TINT),3.55*u,true)
		if g.danger>.02:
			var angle=wrapf(g.yaw-atan2(g.pos.x-g.hunter.position.x,g.pos.z-g.hunter.position.z),-PI,PI)
			var a=angle-PI*.5
			draw_arc(center,41.*u,a-.42,a+.42,29,Color(TINT,g.danger*.846),2.7*u,true)
	if bar.visible:
		var base=cap+Vector2(-length_px*.5,scale_px*.331)
		draw_string(face,base,key,HORIZONTAL_ALIGNMENT_LEFT,-1,scale_px,Color(TINT,showing))
		var offset=face.get_string_size(key+"  ",HORIZONTAL_ALIGNMENT_LEFT,-1,scale_px).x
		draw_string(face,base+Vector2(offset,.0),out,HORIZONTAL_ALIGNMENT_LEFT,-1,scale_px,Color(MATTE,showing))
