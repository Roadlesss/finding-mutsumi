extends Control
# Anchored to the negative's top-right safe area. Text always comes from the signed cue book.
const GUIDE=preload("res://ui/first_cue.gd")
const FX=preload("res://vfx/motes.gd")
const THEME=[
["000000","000000","000000"],
["28212b","f8c879","fff3d6"],["ffefe9","be5174","4b3449"],
["211822","e7b96c","fff1ca"],["fff1cf","527855","45342a"],
["291e3a","f6d187","fff5e2"],["071e32","6df7fe","d8fcff"],
["19070b","fd5542","fff1df"],["332625","f7d184","ffefca"],
["061717","8fd9c1","e3fff2"]]
var host
const BORDER=preload("res://ui/engraving.gd")
const PRINT=preload("res://ui/cinema_type.gd")
const DURATION:=4.5
var indicator:=Control.new()
var plate:=Control.new()
var pen:=Control.new()
var stock:=ShaderMaterial.new()
var fly:=0.
var finish:=2.
var time:=0.
var age:=0.
var folded:=false
var user_folded:=false
var recall_taught:=false
var recall_left:=0.
var pinned:=false
var attached:=false
var text:=""
var last:=""
var last_seen:Dictionary={}
var phase:=0
var pending:=""
var delay:=0.
var ink:Color
var gold:Color
var scale_u:=1.
var font:Font
var typeset:PackedStringArray=[]
var font_size:=20
var target_box:=Vector2(400,63)
var attention:=0.
var motion:=.0
var screen:=Vector2.ZERO

func bind(app,face:Font,_number:Font):
	host=app
	font=face
	for c in [self,plate,pen]:c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# An independent sibling is visible only when the objective is fully stowed.
	indicator.mouse_filter=Control.MOUSE_FILTER_IGNORE
	get_parent().add_child(indicator)
	indicator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	indicator.draw.connect(_tab)
	add_child(plate)
	add_child(pen)
	stock.shader=preload("res://ui/lightpass.gdshader")
	plate.draw.connect(_stock)
	plate.material=stock
	pen.draw.connect(_content)
	reset()

func reset():
	recall_taught=false
	recall_left=.0
	indicator.hide()
	indicator.modulate.a=.0
	motion=0.
	fly=0.
	age=0.
	attention=0.
	finish=2.
	folded=false
	user_folded=false
	pinned=true
	attached=false
	text=""
	last=""
	pending=""
	phase=0
	time=0.
	delay=0.
	modulate.a=0.
	last_seen.clear()

func _animate(open:bool,done:=false):
	folded=not open
	finish=0. if done and not host.controls.prefs.reduced and phase!=9 else 2.
	if open:age=0.

func toggle():
	# The same binding recalls or dismisses a *temporary* glimpse. No key
	# legend remains floating at the end of an instruction (including in combat).
	if not is_instance_valid(host.live) or host.ended or host.changing:return
	var id:=_read()
	if id.is_empty() or _cutscene():return
	var look:=BORDER.theme(host)
	if not attached or last!=id or phase!=look:
		_assign(id,look,true)
		return
	if text.is_empty():return
	pinned=folded
	user_folded=not pinned
	_animate(pinned)

func _read()->String:
	var live=host.live
	if not is_instance_valid(live) or host.ended or host.changing:return ""
	if host.chapter<3:
		if not live.overlay:return ""
		return live.overlay.guidance.goal_id()
	if live.has_method("objective_cue"):
		var request:=str(live.objective_cue()).get_slice("|",0)
		match request:
			"6.deflect":return "6.cover_goal" if live.section==3 else "6.platform_goal"
			"6.finish":return "6.core_goal"
			"5.drift","5.ride","5.brake":return "5.cross"
			"8.baton","8.bloom":return "8.relay"
		return request
	if host.chapter==3:
		match str(live.phase):
			"intro","walk":
				if live.cleared_here():return "3.next"
				return ["3.train_first","3.train_second","3.train_third"][clampi(live.ambient_car,0,2)]
			"roof":return "3.roof_goal"
			"run":return "3.chase_hint"
			"safe":return "3.depart_goal"
		return ""
	return ""

func _cutscene()->bool:
	if host.chapter==1:
		var q=host.live.port
		if not q:return true
		if q.sea:return q.sea.pending or q.sea.wake<1.
		return q.alley.pulling or (q.frame_time>=0. and q.parting<0. and q.frame_time<2.4)
	if host.chapter==3 and host.live.phase=="fight":return true
	return false

func _fit(body:String,width:float,fs:int,lines:PackedStringArray)->void:
	var row:=""
	var run:=""
	for ch in body:
		run=row+ch
		var next:=font.get_string_size(run,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		if ch=="\n" or (next>width and not row.is_empty() and not "。！…？」、，".contains(ch)):
			lines.append(row)
			row=""
		if ch!="\n":row+=ch
	if not row.is_empty():lines.append(row)
	if lines.size()==2 and lines[1].length()<=3 and not body.contains("\n"):
		var cut:=ceili(body.length()*.5)
		for j in range(maxi(1,cut-4),mini(body.length()-2,cut+5)):
			if "！。？，、".contains(body[j]):cut=j+1;break
		if "。！？…，、".contains(body[cut]):cut+=1
		lines[0]=body.left(cut)
		lines[1]=body.substr(cut)

func _measure():
	font_size=maxi(16,roundi((18. if phase==9 else 19. if phase==6 else 22. if phase in [5,8] else 20.)*scale_u))
	var total:=minf(size.x*.422 if phase!=6 else size.x*.359,582.*scale_u)
	var base:=roundf(font_size*(2.61 if phase in [1,4] else 2.52))
	if phase==5:base+=roundf(7.*scale_u)
	if phase==6:base+=roundf(4.*scale_u)
	if phase==8:base-=roundf(3.*scale_u)
	typeset=PackedStringArray()
	var margin:=ceilf(base*BORDER.CLEARANCE[phase])+roundf(6.*scale_u)
	var room:=maxf(total-2.*margin,8.*font_size)
	_fit(text,room,font_size,typeset)
	var maxw:=.0
	for row in typeset:maxw=maxf(maxw,font.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)
	var h:=base+maxi(0,typeset.size()-1)*(font_size+roundf(5.*scale_u))
	# Keep a clear line of type between both unscaled end ornaments.
	margin=ceilf(h*BORDER.CLEARANCE[phase])+roundf(6.*scale_u)
	var cuts:Vector3=BORDER.CUT[phase]
	var min_size:=(cuts.x+cuts.y+cuts.z+.39)*h
	target_box=Vector2(ceilf(maxf(maxw+margin*2.,min_size)),h)
	plate.size=target_box
	pen.size=target_box
	stock.set_shader_parameter("extent",target_box)
	plate.queue_redraw()

func _stock():
	if attached and not text.is_empty():BORDER.border(plate,phase,Rect2(Vector2.ZERO,target_box),.967 if phase in [2,4,5] else .907)

func _assign(id:String,look:int,manual:=false):
	phase=look
	last=id
	attached=true
	text=GUIDE.goal(id,host)
	font=PRINT.face(phase,"goal")
	gold=Color(PRINT.A[phase])
	ink=Color("fff7ee") if phase!=6 else Color("e4ffff")
	stock.set_shader_parameter("leaf",phase)
	_measure()
	pinned=not user_folded or manual
	if manual:user_folded=false
	var eligible:=(not user_folded or manual) and not text.is_empty()
	if eligible:last_seen[id]=time
	_animate(eligible)

func _process(dt:float):
	indicator.hide()
	if not is_instance_valid(host) or host.menu.visible or not is_instance_valid(host.live) or host.changing:
		modulate.a=0.
		return
	var look:=BORDER.theme(host)
	var next:=_read()
	var dim:=next.is_empty() or _cutscene()
	if host.chapter<=2 and host.live.rewinding:dim=true
	if host.live.has_method("in_cg") and bool(host.live.in_cg()):dim=true
	if host.signs.trophy.active and host.signs.trophy.modulate.a>.1 and (folded or age<.2):dim=true
	if host.signs._ticket():dim=true
	var old:=scale_u
	scale_u=clampf(minf(size.x/1472.,size.y/866.),.8,2.6)
	var refresh:=screen!=size or absf(old-scale_u)>.001
	screen=size
	if attached and refresh:_measure()
	if next!=pending:
		delay=.0
		pending=next
	if not dim:
		delay+=dt
		if next!=last and (delay>.14 or last.is_empty()):
			if fly>.02 and not folded and phase!=9:
				_animate(false,true)
			elif fly<=.02 or phase==9:
				_assign(next,look)
		elif next==last and attached and look!=phase:
			last_seen.erase(next)
			_assign(next,look)
	if dim and not next.is_empty() and next==last and not folded:
		# A cut-in may interrupt a four-second objective. Finish the same
		# reading window when control is returned instead of expiring it unseen.
		modulate.a=0.
		return
	time+=dt
	age+=dt
	var reduced:bool=host.controls.prefs.reduced
	var duration:=.14 if reduced else .26
	# Keep current objective persistently visible unless player explicitly toggles Tab to fold it.
	if finish<1.:
		finish=minf(1.,finish+dt/.173)
	else:
		if finish==1.:finish=2.
		var n:=dt/(duration if folded else (.15 if reduced else .376))
		motion=move_toward(motion,0. if folded else 1.,n)
	fly=smoothstep(.0,1.,motion)
	if not reduced and phase in [3,6] and not folded:fly+=.147*sin(PI*motion)*sin(PI*motion*.5)
	attention=move_toward(attention,1. if not dim and attached and not text.is_empty() and motion>.001 else 0.,dt*(11. if dim else 6.))
	modulate.a=attention
	if not dim and attached and not text.is_empty() and folded and fly<=.001 and last==next:
		if not recall_taught and phase==1 and last=="#1":
			recall_taught=true
			recall_left=4.5
		recall_left=maxf(.0,recall_left-dt)
		indicator.modulate.a=minf(1.,indicator.modulate.a+dt*4.7)
		indicator.show()
		indicator.queue_redraw()
	else:indicator.modulate.a=.0
	if dim or fly<=.001 or attention<.001:
		modulate.a=0.
		return
	var pulse:=0.
	if phase==9 and not reduced:pulse=host.live.school_lights.pulse*host.live.school_lights.danger
	var k:=clampf(fly,0.,1.)
	var corner=Vector2(size.x-maxf(18.,size.x*.034),maxf(22.,size.y*.043))
	if host.chapter==1 and host.live.lens:corner.y+=17.*scale_u
	var drift:=Vector2.RIGHT*(1.-fly)*minf(136.,target_box.x*.43)
	if phase==1:drift=Vector2(0.,-roundf(26.*(1.-fly)))
	if phase==8:drift*=.21
	if phase==9:drift=Vector2(8.*(1.-fly),-2.13*pulse)
	if phase==6:drift.x*=.34
	if phase==5:drift=Vector2(0.,-34.*(1.-fly)*scale_u)
	if reduced:drift=Vector2.ZERO
	var at:Vector2=(corner-Vector2(target_box.x,0.)+drift).round()
	pen.position=at
	plate.position=at
	plate.modulate.a=k
	pen.modulate.a=(1. if k>.19 and attention>.53 else 0.) if phase==7 else smoothstep(.08,.932,k)
	stock.set_shader_parameter("progress",k)
	stock.set_shader_parameter("stress",pulse)
	stock.set_shader_parameter("gloss",2. if reduced else (age*1.924-.28 if finish>1. else finish))
	pen.queue_redraw()

func _tab():
	if not font or not host or not indicator.visible:return
	var key_name:String=host.controls.label("objective")
	var label:String=key_name+" 查看目标 · H 本章玩法"
	if phase==1 and last=="#1" and recall_left>.0:
		var msg:String=host.line("1.teach_tab")
		if msg.is_empty():msg=host.line("1.teach_camera").get_slice("·",2).strip_edges()
		if not msg.is_empty():label=GUIDE.bind_names(msg,host.controls)
	var px:=maxi(13,roundi(15.*scale_u))
	var box:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	var dim:=Vector2(box.x+15.*scale_u,box.y+3.*scale_u)
	var edge:=Vector2(maxf(22.,size.x*.034),maxf(21.,size.y*.046))
	if host.chapter==1 and host.live and host.live.lens:edge.y+=17.*scale_u
	var at:=(Vector2(size.x-dim.x,.0)+Vector2(-edge.x,edge.y)).round()
	var style:=StyleBoxFlat.new()
	style.set_corner_radius_all(maxi(3,roundi(4.*scale_u)))
	style.set_border_width_all(1)
	style.bg_color=Color(.047,.042,.059,.41)
	style.border_color=Color(1.,.971,.906,.4)
	indicator.draw_style_box(style,Rect2(at,dim))
	var p:=(at+Vector2(0.,(dim.y+font.get_ascent(px)-font.get_descent(px))*.5)).round()
	indicator.draw_string_outline(font,p,label,HORIZONTAL_ALIGNMENT_CENTER,dim.x,px,2,Color(.025,.014,.02,.56))
	indicator.draw_string(font,p,label,HORIZONTAL_ALIGNMENT_CENTER,dim.x,px,Color(1.,.98,.93,.94))

func _content():
	if text.is_empty():return
	var quiet:bool=host.controls.prefs.reduced
	var step:=font_size+roundf(5.*scale_u)
	var y:=roundf((target_box.y-step*(typeset.size()-1))*.5+(font.get_ascent(font_size)-font.get_descent(font_size))*.5)
	var paper:=phase==4
	var tint:=ink if not paper else Color("422815")
	var air:=minf(1.,age*2.5)
	var gap:=roundf(34.*scale_u)
	if not paper and phase!=3:
		var mid:=target_box*.5
		var span:=Vector2(target_box.x*1.532,target_box.y*2.27)
		PRINT.mist(pen,mid,span,Color(PRINT.BASE[phase],.53 if phase==7 else (.46 if phase in [2,5,8] else .28)))
		if phase!=5:PRINT.signet(pen,phase,Vector2(target_box.x-gap*.6,mid.y),9.*scale_u,air if not quiet else 1.,age if not quiet else .0,.98)
	for i in typeset.size():
		var off:=(1.-smoothstep(.052,.226,age-.024*i)) if not quiet else .0
		if phase==7:off=0.
		var row:=typeset[i]
		var w:=font.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		var dx:=float([0,0,0,13,0,0,6,0,-8,0][phase])*off
		var dy:=float([0,-4,-5,0,-4,-5,0,0,-3,0][phase])*off
		var origin:=(target_box.x-w)*.5 if paper or phase==3 else target_box.x-gap-10.*scale_u-w
		var at:=Vector2(origin+dx,y+dy).round()
		if phase==7:
			# Hold fine lettering against the chalk-white emulsion without a boxed HUD.
			pen.draw_string_outline(font,at+Vector2.DOWN*maxf(1.,scale_u*1.9),row,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,maxi(5,roundi(6.*scale_u)),Color(.009,.006,.011,.52*(1.-off)))
			pen.draw_string_outline(font,at,row,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,maxi(3,roundi(3.2*scale_u)),Color(.012,.007,.012,.955*(1.-off)))
		elif not paper:
			pen.draw_string_outline(font,at+Vector2.DOWN*2,row,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,5,Color(.028,.01,.042,.353*(1.-off)))
			pen.draw_string_outline(font,at,row,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,3,Color(.019,.019,.046,.79*(1.-off)))
		pen.draw_string(font,at,row,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(tint,1.-off))
		y+=step
	if host.chapter>=1 and host.chapter<=8:
		var hpx:=maxi(12,roundi(13.*scale_u))
		var htxt:String="H 本章玩法  ·  "+str(host.controls.label("objective"))+" 收放目标"
		var hw:=font.get_string_size(htxt,HORIZONTAL_ALIGNMENT_LEFT,-1,hpx).x
		var hat:=Vector2(target_box.x-hw-8.*scale_u,target_box.y+15.*scale_u).round()
		pen.draw_string_outline(font,hat,htxt,HORIZONTAL_ALIGNMENT_LEFT,-1,hpx,3,Color(.02,.02,.04,.74))
		pen.draw_string(font,hat,htxt,HORIZONTAL_ALIGNMENT_LEFT,-1,hpx,Color(1.,.97,.9,.72))
	if phase==9 or quiet:return
	if finish<=1.:
		var start:=Vector2(target_box.x*.13,target_box.y*.684)
		var point:=start+Vector2(target_box.x*.74*finish,0.)
		pen.draw_line(start,point,Color(gold,.94),1.8,true)
		if phase in [2,4,5,8]:
			for i in 7:
				var t:=fmod(finish+i*.128,1.)
				var r:=14.*sin(t*PI)+4.
				var offset:=Vector2(-t*33.,sin(i*7.)*t*18.)
				pen.draw_texture_rect(FX.stamp("star_04"),Rect2(point+offset-Vector2.ONE*r*.5,Vector2.ONE*r),false,Color(gold,1.-t))
