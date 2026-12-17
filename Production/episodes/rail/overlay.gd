extends Control
const FOILS=preload("foils.gd")
const FRAMES=["ui_card_attack","ui_card_guard","ui_card_special"]
const HAND=Rect2(-88.,-156.,176.,312.)
const T=preload("res://episodes/rail/tickets.gd")
# The overlay is a drawing surface only. Its host owns input and pause.
const Dials=preload("res://episodes/rail/dials.gd")
const S=preload("res://episodes/rail/signal.gd")
const INK=Color("170f1c")
const GLASS=Color("211419f4")
const GOLD=Color("ffd984")
const ICE=Color("a7e9d0")
const PALE=Color("fff3d0")
const HOT=Color("ffa083")
const BRASS=Color("c78c50")
const EMERALD=Color("0e5149")
const PLUM=Color("781c31")
const OCHRE=Color("8e5524")
const BLUE=Color("9cccf6")
const MUTED=Color("a6bbca")
var g
var mouse:=Vector2.ZERO
var pointer:=Vector2.INF
var hits=[]
var styles={}
var font:=SystemFont.new()
var unit:=1.0
var origin:=Vector2.ZERO
var hovered:=""
var click:=""
var lift:={}
var fan_selected:=-1
# Capture rendered transforms, not their ideal fan positions. The cursor can
# pick up a card half-way up the hover tween or mid-redeal.
var grip_forms:={}
var slide_from:={}
var fan_settle:=1.
var pin_health:=543.
var preview_self:=false
var frame_dt:=.016

var shader_nodes:={}
var sweep_slots:={}
var spring:={}
var compressed:={}
var old_fan:=""
var ring_age:=5.
var ring_point:=Vector2.ZERO
var sparks:CPUParticles2D
var hp_white:={}
var hp_time:={}
var last_health:={}
var settled:=0.
var cast_trail:=[]
var last_message:=""
var message_pop:=1.
var glow_motion:Tween
var help_anim:Tween
var press_motion:Tween
var fan_motion:Tween
var state_key:=""
var scan_epoch:=0
var click_id:=""
var pack_t:={}
var flip_t:={}
var previous_stage:=""
var note_old:=""
var note_tick:=1.

func _sheen(id:String,shape:Rect2,tf:Transform2D,tone:Color,amount:float):
	if g.reduced or amount<.005 or DisplayServer.get_name()=="headless":return
	var strip:ColorRect
	if not shader_nodes.has(id):
		strip=ColorRect.new()
		add_child(strip)
		strip.mouse_filter=MOUSE_FILTER_IGNORE
		var sm:=ShaderMaterial.new()
		sm.shader=preload("res://episodes/rail/foil.gdshader")
		strip.material=sm
		shader_nodes[id]=strip
		sweep_slots[id]=0.
	strip=shader_nodes[id]
	strip.visible=true
	strip.size=shape.size
	strip.position=origin+(tf*shape.position)*unit
	strip.rotation=tf.get_rotation()
	strip.scale=tf.get_scale()*unit
	strip.material.set_shader_parameter("hue",tone)
	strip.material.set_shader_parameter("sweep",fposmod(sweep_slots[id],1.))
	strip.material.set_shader_parameter("strength",amount)
	strip.material.set_shader_parameter("clock",g.clock)
	sweep_slots[id]+=frame_dt*.986

func _press(point:Vector2,id:String):
	if id=="":return
	click_id=id
	ring_point=local_pt(point)
	ring_age=0.
	compressed[id]=.118
	if press_motion and press_motion.is_running():press_motion.kill()
	press_motion=create_tween()
	press_motion.tween_method(_pressure.bind(id),.118,.0,.301).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if g.reduced:return
	if not is_instance_valid(sparks):
		sparks=CPUParticles2D.new()
		sparks.amount=26
		sparks.lifetime=.401
		sparks.one_shot=true
		sparks.explosiveness=.958
		sparks.spread=180.
		sparks.direction=Vector2.UP
		sparks.gravity=P(0,437.)
		sparks.initial_velocity_min=57.
		sparks.initial_velocity_max=264.
		sparks.scale_amount_min=1.321
		sparks.scale_amount_max=4.321
		var grad:=Gradient.new()
		grad.colors=PackedColorArray([PALE,GOLD,Color(HOT,.0)])
		grad.offsets=PackedFloat32Array([.0,.392,1.])
		sparks.color_ramp=grad
		add_child(sparks)
	sparks.position=point
	sparks.restart()
	sparks.emitting=true

func _pressure(amount:float,id:String):
	compressed[id]=amount

func _reveal(value:float):
	settled=value

func _flip_stock(value:float,index:int):
	flip_t[index]=value

func _deal(value:float,index:int):
	pack_t[index]=value

func _breathe(value:float):
	message_pop=value

func _new_state():
	for stripe in shader_nodes.values():stripe.visible=false
	var name_key:String=g.phase+str(g.d.bot)+"_"+str(g.d.turn)
	if name_key!=state_key:
		state_key=name_key
		grip_forms.clear()
		slide_from.clear()
		fan_settle=1.
		if g.phase in ["fight","list","loadout"] and previous_stage not in ["list","loadout"]:
			lift.clear()
			fan_selected=-1
			if fan_motion and fan_motion.is_running():fan_motion.kill()
			fan_motion=create_tween().set_parallel()
			for i in maxi(1,g.d.hand.size()):
				var delay:=.042*i
				pack_t[i]=0.
				flip_t[i]=0.
				fan_motion.tween_method(_flip_stock.bind(i),0.,1.,.215).set_delay(delay+.084)
				fan_motion.tween_method(_deal.bind(i),0.,1.,.431).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if g.phase=="wind":
			hp_white.clear()
			hp_time.clear()
			last_health.clear()
		previous_stage=g.phase
	var cue:String=g.phase+g.focus+str(g.lesson())
	if cue!=last_message:
		note_old=last_message
		note_tick=.0
		last_message=cue
		message_pop=.0
		if help_anim and help_anim.is_running():help_anim.kill()
		help_anim=create_tween()
		help_anim.tween_method(_breathe,.0,1.,.277).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:note_tick+=frame_dt
	ring_age+=frame_dt

func _rings():
	if ring_age>.342 or g.reduced:return
	var t:=ring_age/.342
	draw_arc(ring_point,9.+57.*(1.-pow(1.-t,2.)),0.,TAU,52,Color(PALE,1.-t),2.4,true)
	draw_arc(ring_point,5.+37.*t,-t*1.1,PI*1.6,36,Color(GOLD,1.-t),1.8,true)

func _lag(id:String,frac:float)->float:
	if not hp_white.has(id) or frac>float(last_health[id]):
		hp_white[id]=frac
		hp_time[id]=.0
	elif frac<last_health[id]-.001:
		hp_time[id]=.298 if id!="player" else .367
	last_health[id]=frac
	hp_time[id]=maxf(.0,hp_time[id]-frame_dt)
	if hp_time[id]<=.0:hp_white[id]=move_toward(hp_white[id],frac,frame_dt*1.186)
	return maxf(frac,hp_white[id])


func use(game):
	g=game
	var layer:=CanvasLayer.new()
	layer.layer=17
	g.add_child(layer)
	layer.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	font.font_weight=600

func local_pt(v:Vector2)->Vector2:
	return (v-origin)/unit

func at(v:Vector2)->String:
	for i in range(hits.size()-1,-1,-1):
		var p:=local_pt(v)
		if hits[i].size()>2:p=hits[i][2].affine_inverse()*p
		if hits[i][0].has_point(p):return hits[i][1]
	return ""

func can_use_number(k:int)->bool:
	if k<0 or k>9:return false
	for key in ["forward","left","back","right","jump","action","lens","sprint","crouch","alt_action","photo","extra","pause","retry","objective"]:
		if not InputMap.has_action(key):continue
		for ev in InputMap.action_get_events(key):
			if ev is InputEventKey and (ev.physical_keycode==KEY_0+k or ev.keycode==KEY_0+k):return false
	return true

func P(x:float,y:float)->Vector2:return Vector2(x,y)
func txt(s:String,x:float,y:float,w:float,fs:int,c:=PALE,h:=HORIZONTAL_ALIGNMENT_CENTER):
	if s=="" or w<1:return
	var px:=fs
	var measured:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if measured>w-4:
		px=maxi(11,floori(fs*(w-6)/measured))
		while px>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w-2:px-=1
		y-=(fs-px)*.33
	draw_string(font,P(x,y),s,h,w,px,c)

func plate(r:Rect2,c:Color,radius:=7):
	var code:=c.to_html()+str(radius)
	if not styles.has(code):
		var st:=StyleBoxFlat.new()
		st.bg_color=c
		st.set_corner_radius_all(radius)
		styles[code]=st
	draw_style_box(styles[code],r)

func twig(x:float,y:float,dir:float,c:Color):
	for j in 3:
		var a:=P(x+dir*(j*6+3),y)
		var b:=a+P(5*dir,-4)
		draw_line(a,b,c,1.5,true)
		draw_line(a,a+P(5*dir,4),c,1.5,true)
	draw_line(P(x-4*dir,y),P(x+28*dir,y),c,1.28,true)

func frame(r:Rect2,ink:=GLASS,edge:=BRASS,glow:=false):
	var blink:float=.11 if g.reduced else (.19+.091*sin(g.clock*5.82))
	if glow:
		for j in 4:plate(r.grow(3.+j*2.),Color(edge,blink*(1.-j*.241)),8+j*2)
	plate(Rect2(r.position+P(1,4),r.size),Color("150d10a7"),9)
	plate(r,edge,8)
	plate(r.grow(-1.7),ink,7)
	for k in [-1.,1.]:
		var y:float=r.get_center().y+k*(r.size.y*.5-5.)
		draw_line(P(r.position.x+13.,y),P(r.end.x-13.,y),Color(edge,.58),.86,true)
		for p in [r.position.x+8.,r.end.x-8.]:
			draw_circle(P(p,y),1.728,edge,true,-1,true)

func ribbon(s:String,y:float,tone:=GOLD,fs:=24,maxlen:=1152.,lit:=false):
	if s=="":return
	var w:=minf(maxlen,font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+98.)
	var r:=Rect2(800.-w*.5,y+21.*(1.-message_pop),w,fs+30.)
	frame(r,GLASS,tone if lit else BRASS,lit)
	twig(r.position.x+11.,r.get_center().y,1.,tone)
	twig(r.end.x-11.,r.get_center().y,-1.,tone)
	txt(s,r.position.x+36,r.get_center().y+fs*.363,w-72.,fs,tone)

func footline(s:String,alpha:float,y:float,x:=800.):
	if alpha<=.01 or s=="":return
	var px:=24
	var w:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var at:=P(x-w*.5,y+(1.-alpha)*7.)
	var left:Color=Color("d91e2a",alpha)
	var right:Color=Color("e8b84b",alpha)
	draw_string_outline(font,at+P(1.,2.),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,10,Color("0a0a0d",alpha*.47))
	draw_string_outline(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,7,Color("101a33",alpha))
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("f5f2eb",alpha))
	for side in [-1.,1.]:
		var mark:=P(x+side*(w*.5+16.),at.y-9.)
		draw_line(mark+P(-3.,6.),mark+P(3.,-6.),left,5.12,true)
		var d:=P(side*6.,0.)
		draw_line(mark+d+P(-3.,6.),mark+d+P(3.,-6.),right,2.64,true)

func cursor():
	var c:=P(800,450)
	var on:bool=g.focus!=""
	draw_circle(c,5 if on else 3,INK,true,-1,true)
	draw_circle(c,3.52 if on else 2.122,GOLD if on else PALE,true,-1,true)
	if on:
		var verb:String=g.spots[g.focus][3]
		if verb!="":
			if g.focus=="chat" and not g.lesson_tip.roam.central:footline(g.key("action")+"   "+verb,g.lesson_tip.move_alpha,821.,227.)
			else:footline(g.key("action")+"   "+verb,g.lesson_tip.move_alpha,625.)

	if g.lens:
		for x in [-1,1]:
			for y in [-1,1]:
				var p:=c+P(635*x,342*y)
				draw_line(p,p-P(x*48,0),PALE,2.4)
				draw_line(p,p-P(0,y*48),PALE,2.4)
	elif g.phase=="roof" and g.age<.28:fade(1.-smoothstep(0.,.28,g.age))

func fade(a:float):
	draw_rect(Rect2(-origin/unit,size/unit),Color(.076,.027,.042,a))

func _draw():
	if not is_instance_valid(g):return
	unit=minf(size.x/1600.0,size.y/900.0)
	if unit<=0:return
	origin=(size-P(1600,900)*unit)*.5
	draw_set_transform(origin,0,P(unit,unit))
	mouse=local_pt(pointer if pointer!=Vector2.INF else get_local_mouse_position())
	hits.clear()
	frame_dt=clampf(get_process_delta_time(),.002,.057)
	_new_state()
	g.draw_overlay(self)
	_rings()
	if g.cue_t>0. and g.phase!="list":
		if not g.in_panel():ribbon(g.cue,163.,GOLD,22)
	if g.shake>.02 and not g.reduced:
		var amp:float=clampf((g.shake-.02)*.62,0,.12)
		draw_rect(Rect2(-origin/unit,size/unit),Color(1,.78,.47,amp))

func poly(seq:Array,col:Color):
	var arr:=PackedVector2Array()
	for pt in seq:arr.append(P(pt[0],pt[1]))
	draw_colored_polygon(arr,col)
func strip(x:float,y:float,x2:float,y2:float,c:Color,w:=3.):
	draw_line(P(x,y),P(x2,y2),c,w,true)

func wrap_lines(s:String,x:float,y:float,w:float,fs:int,tone:Color):
	if font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<w-4.:
		txt(s,x,y,w,fs,tone)
		return
	var cut:=ceili(s.length()*.5)
	var best:=10000.
	for j in range(1,s.length()):
		if s.substr(j,1) in ["\uFF09","\u3011","\u300D","\uFF0C","\u3002","\u00B7","\u0029","\uFF1B","/"]:continue
		if s.substr(j-1,1) in ["\uFF08","\u3010","\u300C","\u00B7","/","\u0028"]:continue
		if s.left(j).count("\u3010")!=s.left(j).count("\u3011"):continue
		if s.left(j).count("\uFF08")!=s.left(j).count("\uFF09"):continue
		var a:=font.get_string_size(s.left(j),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		var b:=font.get_string_size(s.substr(j),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		var score:=maxf(a,b)+absf(a-b)*.213-(4. if s.substr(j-1,1) in [",","\uff0c","\uff1b"] else 0.)
		if score<best:
			best=score
			cut=j
	txt(s.left(cut),x,y-fs*.595,w,fs,tone)
	txt(s.substr(cut),x,y+fs*.598,w,fs,tone)

func _world(tf:=Transform2D.IDENTITY):
	draw_set_transform_matrix(Transform2D(.0,P(unit,unit),0.,origin)*tf)

func _poly(points:PackedVector2Array,c:Color,w:=.0):
	if w==.0:draw_colored_polygon(points,c)
	else:
		var path:=points.duplicate()
		path.append(path[0])
		draw_polyline(path,c,w,true)

func _chamfer(r:Rect2,cut:=10.,lean:=0.)->PackedVector2Array:
	# The reward shrinks below two full-size foil corners as it lands in the book.
	cut=minf(cut,.472*minf(r.size.x-absf(lean),r.size.y))
	var x:=r.position.x
	var y:=r.position.y
	var e:=r.end
	return PackedVector2Array([P(x+cut+lean,y),P(e.x-cut,y),P(e.x,y+cut),P(e.x-lean,e.y-cut),P(e.x-cut-lean,e.y),P(x+cut,e.y),P(x,e.y-cut),P(x+lean,y+cut)])

func _glint(p:Vector2,length:float,c:Color):
	if not p.is_finite() or absf(p.x)>3250. or absf(p.y)>2000. or length<.496:return
	var x:=p.x
	var y:=p.y
	var n:=maxf(.97,length)
	poly([[x,y-n],[x+n*.17,y-n*.176],[x+n*.751,y],[x+n*.17,y+n*.176],[x,y+n],[x-n*.17,y+n*.176],[x-n*.751,y],[x-n*.17,y-n*.176]],c)

func _stripe(r:Rect2,base:Color,trim:Color,lean:=17.,active:=false):
	var path:=_chamfer(r,9.,lean)
	var shadow:=r
	shadow.position+=P(2.,5.)
	_poly(_chamfer(shadow,9.,lean),Color("0f0817bd"))
	_poly(path,base)
	_poly(path,trim,1.63 if not active else 2.88)
	_poly(_chamfer(r.grow(-4.1),7.,lean),Color(trim,.44),.94)
	if active:
		var shine:=fposmod(g.clock*1.2,1.)
		var sx:=lerpf(r.position.x+lean+9.,r.end.x-12.,shine)
		draw_line(P(maxf(r.position.x+lean+9.,sx-43.),r.position.y),P(sx,r.position.y),PALE,2.38,true)
		_glint(P(sx,r.position.y),5.+sin(PI*shine)*6.,GOLD)

func action(id:String,s:String,r:Rect2,c:=GOLD,sz:=20,enabled:=true,glow:=false):
	var over:=enabled and r.has_point(mouse)
	var t:=move_toward(float(spring.get(id,0.)),1. if over else 0.,frame_dt*7.891)
	spring[id]=t
	var centre:=r.get_center()
	var press:float=compressed.get(id,0.)
	var swell:=1.+t*.043-press
	var pivot:=Transform2D(clampf((mouse.x-centre.x)*.00029,-.035,.035)*t,Vector2.ONE*swell,.0,centre)
	pivot.origin-=pivot.basis_xform(centre)
	_world(pivot)
	var tone:=c if enabled else Color("ad987f")
	if glow and not g.reduced:
		for j in 3:_poly(_chamfer(r.grow(2.+j*2.),11.,18.),Color(tone,.112-.028*j))
	FOILS.banner(self,"button_plaque",r,Color.WHITE if enabled else Color("958a8ede"))
	if enabled:hits.append([r,id])
	_printed(s,r.position.x+25.,r.get_center().y+sz*.36,r.size.x-50.,sz,PALE if over else tone)
	_world()
	if t>.019 or glow:_sheen(id,r,pivot,GOLD,.81 if over else .457)

func hand_center(i:int,n:int)->Vector2:
	var t:=i-(n-1)*.5
	var slide:=minf(214.,864./maxi(1,n))
	var arc:=t/maxf(1.,(n-1)*.5)
	return P(800.+slide*t,717.+9.*arc*arc)

func pin_fan():
	pin_health=_health_base()
	grip_forms.clear()
	for mark in hits:
		if mark.size()!=3:continue
		var code:String=mark[1]
		if code.begins_with("p") and code.substr(1).is_valid_int():
			grip_forms[int(code.substr(1))]=mark[2]

func source_slot(i:int,n:int)->Vector2:
	if grip_forms.has(i):return grip_forms[i].origin
	for mark in hits:
		if mark.size()==3 and mark[1]=="p"+str(i):return mark[2].origin
	return hand_center(i,n)

func release_fan(discarded:=-1):
	slide_from.clear()
	if grip_forms.is_empty():pin_fan()
	for slot in grip_forms:
		if slot==discarded:continue
		var index:int=slot-1 if discarded>=0 and slot>discarded else slot
		var transform:Transform2D=grip_forms[slot]
		if slot==g.held_slot and g.drag:
			transform=_under_pointer(slot)
		slide_from[index]=transform
	fan_settle=1. if g.reduced else .0
	grip_forms.clear()
	if discarded>=0:
		lift.clear()
		fan_selected=-1
		if fan_motion and fan_motion.is_running():fan_motion.kill()
		pack_t.clear()
		flip_t.clear()

func _under_pointer(i:int)->Transform2D:
	var base:Transform2D=grip_forms[i]
	var cursor:Vector2=local_pt(pointer)
	var grasp:Vector2=base.affine_inverse()*g.pointer0
	# Shrink around the actual picked pixel so a card over an enemy
	# never covers its head and never slips out from under the cursor.
	var ratio:=1.-.401*smoothstep(22.,216.,g.pointer0.y-cursor.y)
	base.x*=ratio
	base.y*=ratio
	base.origin=cursor-base.basis_xform(grasp)
	return base

func hand_form(i:int,n:int,raised:float)->Transform2D:
	if g.held_slot>=0 and grip_forms.has(i):
		if i==g.held_slot:return _under_pointer(i)
		return grip_forms[i]
	var mid:=hand_center(i,n)
	var t:=float(i-(n-1)*.5)/maxf(1.,(n-1)*.5)
	var angle:=lerpf(t*.114,.038*sin(g.clock*2.73+.711*i),raised)
	var settle:float=.0 if g.reduced else 1.-pack_t.get(i,1.)
	mid.y-=raised*(39.+t*t*10.)
	mid.y+=settle*92.
	mid.x-=settle*(153.+i*81.)
	var follow:=clampf((mouse.x-mid.x)/136.,-1.,1.)
	if not g.reduced:
		angle+=follow*raised*.089
		mid.x+=follow*17.*raised
		mid.y+=clampf((mouse.y-mid.y)*.077,-8.,8.)*raised
	mid.x-=raised*t*13.
	var scale_x:=lerpf(minf(1.,5.38/maxi(1,n)),1.09,raised)
	var foil:Vector2=P(scale_x,1.+raised*.08)*(1.-compressed.get("p"+str(i),.0))*(1.-settle*.211)
	var goal:=Transform2D(angle-.063*settle,foil,0.,mid)
	if fan_settle<1. and slide_from.has(i):
		var old:Transform2D=slide_from[i]
		return old.interpolate_with(goal,1.-pow(1.-fan_settle,3.))
	return goal

# Project at stock aspect for every hand, inventory and draft slot.
# The same rectangle feeds pointer hits, drag lift and the throw animation.
func _effect_lines(copy:String,w:float,height:float,fs:int)->Array:
	var width:=w-3.
	var lines:=[]
	var font_size:=fs
	while font_size>10:
		lines.clear()
		var v:=""
		for i in copy.length():
			var c:=copy.substr(i,1)
			var next:=copy.substr(i+1,1)
			var reserve:=""
			if c in [" ","\uff0c","\uff1b"] and i+1<copy.length() and next.is_valid_int():reserve=copy.substr(i+1,2)
			var trial:=v+c
			if next in ["\uff0c","\u3002","\uff1b","\uff09",")"]:trial+=next
			elif reserve!="" and not v.is_empty():trial+=reserve
			if font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1.,font_size).x>width and not v.is_empty():
				if v.right(1) in ["+","-","(","\uff08"]:
					c=v.right(1)+c
					v=v.left(v.length()-1)
				lines.append(v.strip_edges())
				v=""
			v+=c
		if not v.is_empty():lines.append(v.strip_edges())
		if (font_size+1)*lines.size()<=height:break
		font_size-=1
	return [lines,font_size]

func _deck_back():
	if g.d.stack.is_empty():return
	var back:=FOILS.ink("ui_card_back")
	for j in 3:
		var pose:=Transform2D((j-1)*.233,P(1.,1.),.0,P(113.+j*39.,821.+absf(j-1.)*6.))
		_world(pose)
		draw_texture_rect(back,Rect2(-28.5,-50.5,57.,101.),false)
	_world()

func _illustration(obj:String,center:Vector2,width:float,tone:Color,back:Color,lit:float):
	for j in 28:
		var a:=TAU*j/28.+.12
		var av:=Vector2.from_angle(a)
		var bv:=Vector2.from_angle(a+.133)
		var p:=P(width*.302,width*(.317 if j%2==0 else .267))
		var end:=center+av*p
		_poly(PackedVector2Array([center,end,center+bv*p]),Color(tone,.065+.063*(j%3)))
		if j%2==0:draw_circle(end,1.55,Color(tone,.631),true,-1,true)
	draw_arc(center,width*.257,0.,TAU,60,Color(tone,.721),1.84,true)
	draw_arc(center,width*.234,0.,TAU,60,Color(tone,.392),1.18,true)
	for side in [-1.,1.]:
		for j in 2:
			var x:float=center.x+side*(width*.223+j*3.)
			draw_line(P(x,center.y+13.),P(x+side*12.,center.y-12.),Color(GOLD,.434),1.33,true)
	var fx=g.fx
	if is_instance_valid(fx.atlas) and fx.sheet.has(obj):
		var art:Texture2D=fx.atlas.get_texture()
		var cell:Rect2=fx.sheet[obj]
		var extent:=P(width*.965,width*.496)
		var r:=Rect2(center-extent*.5,extent)
		var sh:=r
		sh.position+=P(5.,6.)
		draw_texture_rect_region(art,sh,cell,Color(.034,.019,.037,.67))
		draw_texture_rect_region(art,r,cell,Color(1.01+lit*.104,.984+lit*.144,.968+lit*.12))
	for side in [-1.,1.]:
		_glint(center+P(width*.224*side,-32.*side),6.+lit*4.,PALE)

func card(id:String,obj:String,r:Rect2,num:int,dim:=false,floating:=false,spotlight:=false):
	var i:=num-1
	var hand:bool=g.phase=="fight" and not floating and num>0
	var lifted:float=lift.get(i,.0) if hand else 0.
	var focus:bool=hand and i==fan_selected
	var tone:Color=suit(g.d.category(obj))
	var title:=String(g.d.DATA[obj][0])
	var reveal:=1.
	if hand:
		var tf:=hand_form(i,g.d.hand.size(),lifted)
		r=HAND
		_world(tf)
		hits.append([r,id,tf])
		if not g.reduced and not focus and g.held_slot<0:
			reveal=flip_t.get(i,1.)
			if reveal<1.:
				_world(tf*Transform2D(0.,P(.033+.967*absf(cos(reveal*PI)),1.),0.,Vector2.ZERO))
	elif not floating:hits.append([r,id])
	var x:=r.position.x
	var y:=r.position.y
	var h:=r.size.y
	var w:=r.size.x
	var mx:=r.get_center().x
	var combo:bool=hand and not dim and g.d.carries(obj)
	var breakable:bool=hand and not dim and g.d.breaks_lamp(obj,focus_foe if focus_foe>=0 else g.d.target)
	var light:=1. if spotlight or focus or combo else .317 if floating else 0.
	if light>0.:
		var trim:=ICE if combo else GOLD
		for j in 5:_poly(_chamfer(r.grow(2.+j*2.41),14.),Color(trim,.29-.055*j))
		var shape:=_chamfer(r.grow(1.74),12.)
		shape.append(shape[0])
		draw_polyline(shape,trim,3.1,true)
	var shadow:=r
	shadow.position+=P(5.,7.)
	_poly(_chamfer(shadow,14.),Color("10091490"))
	if reveal<.5:
		draw_texture_rect(FOILS.ink("ui_card_back"),r,false)
		_world()
		return
	var category:int=g.d.category(obj)
	var face:=FOILS.ink(FRAMES[category])
	draw_texture_rect(face,r,false,Color.WHITE if not dim else Color("b6acb3"))
	_illustration(g.d.visual(obj),P(mx,y+h*.394),w,tone,INK,light)
	var cost:=P(x+w*.191,y+h*.171)
	var radius:=w*.093
	draw_circle(cost,radius+1.87,GOLD,true,-1.,true)
	draw_circle(cost,radius,INK,true,-1.,true)
	txt(str(g.d.cost(obj)),cost.x-radius,cost.y+radius*.457,radius*2.,roundi(radius*1.31),GOLD)
	var mark:=P(r.end.x-w*.194,y+h*.17)
	draw_circle(mark,radius+1.92,tone,true,-1.,true)
	draw_circle(mark,radius,INK,true,-1.,true)
	txt(kind(category),mark.x-radius,mark.y+radius*.42,radius*2.,roundi(radius*1.19),tone)
	if combo or breakable or (hand and i==g.d.sealed):
		var sign:=T.option("3.can_combo",T.t("key.3.combo")) if combo else T.option("3.can_break",T.t("key.3.break")) if breakable else T.option("3.intent.seal",T.t("3.hold"))
		FOILS.banner(self,"button_plaque",Rect2(mx-w*.46,y+h*.458,w*.92,h*.116))
		_printed(sign,mx-w*.33,y+h*.535,w*.66,18,ICE if combo else GOLD if breakable else HOT)
	if num>=1 and can_use_number(num%10):
		var p:=P(mx,y+h*.075)
		var fs:=roundi(w*.1)
		draw_string_outline(font,p-P(16.,-fs*.36),str(num%10),HORIZONTAL_ALIGNMENT_CENTER,32.,fs,6,INK)
		txt(str(num%10),p.x-16.,p.y+fs*.36,32.,fs,PALE)
	if g.d.sticker(obj)>=0:Dials.stamp(self,P(r.end.x-w*.151,y+h*.507),g.d.sticker(obj),w/302.,focus)
	txt(title,x+w*.136,y+h*.639,w*.728,roundi(w*.115),GOLD if not dim else PALE)
	var notes:=_effect_lines(g.d.DATA[obj][2],w*.715,h*.183,roundi(w*.101))
	var fs:int=notes[1]
	var count:int=notes[0].size()
	var center:=P(mx,y+h*.817+fs*.326)
	for j in count:
		txt(notes[0][j],x+w*.137,center.y+(j-(count-1)*.5)*(fs+1.),w*.726,fs,PALE)
	if dim:draw_texture_rect(face,r,false,Color("17112628"))

	if light>0.:
		var phi:float=.41 if g.reduced else fposmod(g.clock*.791+i*.137,1.)
		var p:=P(x+19.+phi*(w-38.),y+3.)
		_glint(p,12.,PALE)
		var sy:=y+14.+phi*(h-28.)
		for s in [-1.,1.]:
			var xx:float=mx+(.5*w-3.)*s
			draw_line(P(xx,maxf(y+14.,sy-48.)),P(xx,sy),Color(GOLD,.923),3.13,true)
			_glint(P(xx,sy),7.27,PALE)
	if hand:
		_world()
		if reveal>=.995 and (lifted>.018 or spotlight):
			var shine:=hand_form(i,g.d.hand.size(),lifted)
			_sheen("p"+str(i),r,shine,tone,.937 if focus else .444)
	elif not floating and r.has_point(mouse):_sheen(id,r,Transform2D.IDENTITY,GOLD,.664)

func find_focus():
	var d=g.d
	var n:int=d.hand.size()
	var old:=fan_selected
	fan_selected=-1
	var local_rect:=HAND
	if old>=0 and old<n and lift.get(old,.0)>.1:
		var lifted:=hand_form(old,n,lift[old])
		var base:=hand_form(old,n,0.)
		if local_rect.has_point(lifted.affine_inverse()*mouse) or local_rect.has_point(base.affine_inverse()*mouse):
			fan_selected=old
	if fan_selected<0:
		for i in range(n-1,-1,-1):
			if local_rect.has_point(hand_form(i,n,0.).affine_inverse()*mouse):
				fan_selected=i
				break
	if g.held_slot>=0:fan_selected=g.held_slot
	if g.fx.age<g.fx.cut_time or d.result!=0:fan_selected=-1
	if not g.staged.is_empty():fan_selected=-1

func hand_fan():
	if g.held_slot<0 and fan_settle<1.:
		fan_settle=minf(1.,fan_settle+frame_dt/.156)
		if fan_settle>=1.:slide_from.clear()
	var d=g.d
	var n:int=d.hand.size()
	var order:=[]
	for i in n:
		var u:float=lift.get(i,.0)
		var highlight:=i==fan_selected
		if g.held_slot<0:lift[i]=move_toward(u,1. if highlight else .0,frame_dt*(6.19 if highlight else 8.3))
		if i!=fan_selected:order.append(i)
	if fan_selected>=0 and fan_selected<n:order.append(fan_selected)
	for i in order:
		var obj:String=d.hand[i]
		card("p"+str(i),obj,Rect2(),i+1,d.cost(obj)>d.ap or i==d.sealed,false,g.lesson() in [0,1] and d.chain==0)
	if g.drag and g.held_slot>=0 and g.held_slot<n:
		if d.aims(d.hand[g.held_slot]):_aim_curve()
		elif mouse.y<554. and mouse.y>=0.:
			var tf:=hand_form(g.held_slot,n,1.)
			var tone:Color=ICE if d.category(d.hand[g.held_slot])==1 else Color("f3caff")
			var corners:=_chamfer(HAND.grow(4.),16.)
			corners.append(corners[0])
			draw_polyline(tf*corners,Color(tone,.48),5.7,true)
			draw_polyline(tf*corners,tone,2.1,true)
			_glint(tf*P(HAND.end.x,HAND.get_center().y),10.,tone)

func _record(cx:float,y:float,len:float,n:float,light:Color,id:String,pain:=0.):
	var hi:=clampf(n,0.,1.)
	var trail:=_lag(id,hi)
	var slant:=13.
	var height:=22. if id=="player" else 16.
	var t:=.52 if g.reduced else .5+.5*sin(g.clock*9.4)
	var ally:=id=="player"
	var covered:bool=ally and pain<=.0 and g.d.armor>0
	var shade:=Color("0c1523") if covered else Color("2a1522")
	var ink:=ICE if covered else light
	for source in [[-3.,height+6.,BRASS],[-1.,height+2.,shade]]:
		var ly:float=y+source[0]
		var m:float=ly+source[1]
		_poly(PackedVector2Array([P(cx+slant-2.,ly),P(cx+len+slant+2.,ly),P(cx+len+2.,m),P(cx-2.,m)]),source[2])
	if trail>.0001:
		var ex:=cx+len*trail
		_poly(PackedVector2Array([P(cx+slant,y),P(ex+slant,y),P(ex,y+height),P(cx,y+height)]),Color("fff2cf"))
	if hi>.0001:
		var ex:=cx+len*hi
		for i in 9:
			var k:=i/9.
			var p:=P(cx+slant*(1.-k),y+height*k)
			var q:=p+P(-slant/9.,height/9.+.216)
			var name:=ink.lightened(.36*(1.-k)).darkened(.396*k)
			_poly(PackedVector2Array([p,p+P(ex-cx,0),q+P(ex-cx,0),q]),name)
		draw_line(P(cx+slant-1.,y+1.5),P(ex+slant-1.,y+1.5),Color(PALE,.83),1.783,true)
		if pain>0:
			var warn:=maxf(0.,hi-pain)
			var px:=cx+warn*len
			_poly(PackedVector2Array([P(px+slant,y),P(ex+slant,y),P(ex,y+height),P(px,y+height)]),Color("ac1729").lerp(Color("ff4b44"),t))
			var span:=ex-px
			for k in ceili(span/12.):
				var from_x:=px+12.*k
				var to_x:=minf(ex,from_x+5.553)
				_poly(PackedVector2Array([P(from_x+slant,y),P(to_x+slant,y),P(to_x,y+height),P(from_x,y+height)]),Color(Color("ffd3bb"),.29+.361*t))
		elif covered:
			var shimmer:=fposmod(g.clock*.591,1.)
			var px:=lerpf(cx,ex,shimmer)
			draw_line(P(px+slant,y),P(px,y+height),Color(GOLD,.78),5.,true)
			_glint(P(px+slant,y),8.+t*5.,PALE)
		for j in range(1,10):
			var x:=cx+len*j*.1
			draw_line(P(x+slant,y),P(x,y+height),Color("160f1abe"),1.491,true)
	if covered:
		draw_line(P(cx+slant,y-4),P(cx+len+slant,y-4),Color(GOLD,.55+.42*t),2.243,true)

func _shield(c:Vector2,value:int,rad:float,hot:bool):
	var t:=.5+.5*sin(g.clock*7.7)
	if hot and not g.reduced:
		for i in 4:
			draw_circle(c,rad+2.+i*5.,Color(ICE,.136-.027*i),true,-1,true)
		var phi:=fposmod(g.clock*.941,1.)
		draw_arc(c,rad*(1.+phi*.518),0,TAU,44,Color(ICE,.73*(1.-phi)),2.331,true)
	for layer in [[1.118,"593422"],[1.054,"ffe7a8"],[.953,"bd7939"],[.861,"1e2731"],[.744,"104c52" if hot else "242833"]]:
		var r:float=layer[0]*rad
		_poly(PackedVector2Array([c+P(-.826*r,-.539*r),c-P(.0,.976*r),c+P(.826*r,-.539*r),c+P(.701*r,.329*r),c+P(0,r),c+P(-.701*r,.329*r)]),Color(layer[1]))
	_poly(PackedVector2Array([c-P(.0,rad*.712),c+P(.611*rad,-.393*rad),c+P(.504*rad,.198*rad),c+P(.0,.708*rad)]),Color(ICE,.221 if hot else .081))
	_glint(c+P(rad*.362,-rad*.776),5.+t*6.,PALE)
	txt(str(value),c.x-rad*.86,c.y+rad*.283,rad*1.72,int(rad*.852),PALE if hot else MUTED)

func _printed(s:String,x:float,y:float,w:float,fs:int,col:Color,h:=HORIZONTAL_ALIGNMENT_CENTER):
	var k:=fs
	while font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,k).x>w-6. and k>12:k-=1
	draw_string_outline(font,P(x+1.8,y+2.5),s,h,w,k,8,Color(INK,.87))
	draw_string_outline(font,P(x,y),s,h,w,k,5,INK)
	txt(s,x,y,w,k,col,h)

var focus_foe:=-1
var plan:={}

func kind(i:int)->String:
	return T.option(["3.kind_attack","3.kind_guard","3.kind_skill"][i],[T.t("attack").left(1),T.t("defense").left(1),T.t("power")][i])

func suit(i:int)->Color:
	return [Color("ff956f"),Color("84ffd3"),Color("f1aeff")][i]

func crest(i:int)->Rect2:
	var top:Vector2=g.conductor.foe_top(i)
	var x:=clampf(top.x,198.,1402.)
	if g.d.enemies.size()==3:
		match i:
			0:x=clampf(x,725.,875.)
			1:x=minf(x,337.)
			2:x=maxf(x,1263.)
	elif g.d.enemies.size()==2:
		x=minf(x,605.) if i==0 else maxf(x,995.)
	return Rect2(x-183.,clampf(top.y-109.,34.,327.),366.,104.)

# Resolve the live camera projection; never turn empty space into a hit.
func target_at(p:Vector2)->int:
	if p.y>554.:return -1
	var best:=-1
	var dist:=INF
	for i in g.d.enemies.size():
		if g.d.enemies[i].hp<=0:continue
		var rc:Rect2=g.conductor.foe_box(i)
		if not rc.has_area():continue
		if crest(i).has_point(p):return i
		if not rc.grow(15.).has_point(p):continue
		var length:=p.distance_squared_to(rc.get_center())
		if length<dist:
			dist=length
			best=i
	return best

func _preview():
	var d=g.d
	var have:bool=g.phase=="fight" and fan_selected>=0 and fan_selected<d.hand.size()
	preview_self=have and not d.aims(d.hand[fan_selected])
	focus_foe=target_at(mouse) if g.phase=="fight" and not preview_self else -1
	var ready:bool=have and fan_selected!=d.sealed and d.cost(d.hand[fan_selected])<=d.ap
	var who:int=-1 if preview_self else (focus_foe if g.drag else d.target)
	plan=d.forecast(d.hand[fan_selected] if ready else "",who)
	g.conductor.aim(focus_foe if focus_foe>=0 else (who if ready and not g.drag else -1))

func _sword(p:Vector2,ink:Color):
	var blade:=PackedVector2Array([P(-2.,0.),P(3.,-9.),P(10.,-14.),P(9.,-6.),P(1.,3.)])
	var tf:=Transform2D(.09,p)
	_poly(tf*blade,ink)
	draw_line(p+P(-4.,-2.),p+P(3.,6.),GOLD,2.5,true)
	draw_line(p,p+P(-6.,8.),GOLD,2.3,true)
	draw_circle(p+P(-6.,8.),2.3,PALE,true,-1,true)

func intent_text(e:Dictionary,inc:int,steps:Array)->String:
	if e.stopped:return T.option("3.intent.interrupt",T.t("key.3.break"))
	var act:String=e.intent[0]
	var s:=T.option("3.intent."+act,T.t("threat") if inc>0 else T.option("3.no_threat",T.t("threat")))
	if act=="light" and e.role=="guard":s=T.option("3.intent.guard",s)
	if act=="prepare":
		var hit:int=5 if e.role=="patrol" else 6
		if g.d.easy:hit-=2
		var line:=T.option("3.ready_heavy","")
		if line.contains("%d"):return line%hit
		return T.option("3.intent.prepare",s)+"  ·  "+T.option("3.intent.heavy",T.t("threat"))+"  "+str(hit)
	if act=="boost" or act=="echo":return s+"  +2" if act=="boost" else s+"  2"
	if act=="repair":return s+"  +4"
	if act=="shield":return s+"  +6"
	if act=="countdown":return s+"  "+str(e.timer)
	if inc<=0 and e.intent[1]==0:return s
	var amount:=str(inc)
	if steps.size()>1:
		if steps.min()==steps.max():amount="%d × %d"%[steps[0],steps.size()]
		else:amount="+".join(steps.map(func(n):return str(n)))
	return s+"  "+amount

func opponents():
	var d=g.d
	for j in d.enemies.size():
		var e:Dictionary=d.enemies[j]
		var hp:int=g.fx.projected.get(j,e.hp)
		if hp<=0:continue
		var r:=crest(j)
		var x:=r.position.x
		var y:=r.position.y
		var selected:bool=not preview_self and (focus_foe==j or (not g.drag and focus_foe<0 and j==d.target))
		var damage:int=mini(hp,plan.impact) if plan.target==j else 0
		var focus:bool=selected and (g.drag or fan_selected>=0)
		var active:bool=e.hp>0 and g.phase=="fight"
		if active:
			hits.append([g.conductor.foe_box(j),"enemy"+str(j)])
			hits.append([r,"enemy"+str(j)])
		var cap:=Rect2(x-12.,y,390.,73.)
		FOILS.banner(self,"testimony_idle",cap,Color.WHITE if selected else Color("c0c5d9e7"))
		var lit:=GOLD if selected else PALE
		_printed(e.name,x+54.,y+38.,162.,22,lit,HORIZONTAL_ALIGNMENT_LEFT)
		_printed(str(hp),x+216.,y+39.,56.,31,HOT,HORIZONTAL_ALIGNMENT_RIGHT)
		_printed("/ "+str(e.max),x+274.,y+37.,54.,18,PALE,HORIZONTAL_ALIGNMENT_LEFT)
		_record(x+34.,y+50.,286.,float(hp)/e.max,Color("da4334"),"foe"+str(j),float(damage)/e.max)
		var inc:int=plan.hits[j]
		var threat:=intent_text(e,inc,plan.parts[j])
		var lamp:=T.t("key.3.break") if e.shorted else T.option("3.weak_label","")+"  "+kind(e.lamp) if e.lamp>=0 else ""
		var lamp_ink:=GOLD if e.shorted or e.lamp<0 else suit(e.lamp)
		FOILS.banner(self,"button_plaque",Rect2(x+2.,y+58.,362.,53.),Color("e5cbd3fa"))
		if e.intent[1]>0:_sword(P(x+39.,y+88.),HOT)
		if e.intent[0]=="prepare":
			var split:=threat.find(String.chr(0xff08))
			if split>0:
				_printed(threat.left(split),x+32.,y+82.,299.,17,HOT)
				_printed(threat.substr(split),x+32.,y+101.,299.,16,ICE)
			else:_printed(threat,x+38.,y+92.,283.,19,HOT)
		else:
			_printed(threat,x+53.,y+92.,173.,20,HOT if inc>0 else ICE,HORIZONTAL_ALIGNMENT_LEFT)
			_printed(lamp,x+219.,y+92.,100.,19,lamp_ink,HORIZONTAL_ALIGNMENT_RIGHT)
		var p:=P(x+23.,y+33.)
		var rr:=23.8
		if selected:
			for k in 4:draw_circle(p,rr+10.-2.3*k,Color(GOLD,.109),true,-1,true)
			draw_arc(p,rr+4.,.0,TAU,46,GOLD,2.3,true)
		draw_circle(p,rr+2.,INK,true,-1,true)
		draw_circle(p,rr,lamp_ink,true,-1,true)
		draw_circle(p,rr-3.,INK,true,-1,true)
		var badge:=kind(e.lamp) if not e.shorted and e.lamp>=0 else "×"
		txt(badge,p.x-19.,p.y+9.,38.,24,lamp_ink)
		if selected and focus:_glint(p-P(17.,18.),9.,GOLD)
		if damage>0:
			_printed("−"+str(damage),x+322.,y+55.,98.,35,Color("ff775b"))
		var plate:int=e.plate+(d.dome if j==0 else 0)
		if plate>0:_shield(P(x+345.,y+48.),plate,21.,true)
		if e.role=="sovereign" and not d.cracked:
			_printed(T.option("3.intent.exposed",T.t("key.3.break")) if e.open else T.option("3.break_wings",T.t("3.intent.shield")),x+13.,y+132.,340.,20,GOLD)
		if e.jam:_printed(T.t("stun"),x+27.,y+117.,300.,19,GOLD)
		if r.has_point(mouse) and not g.drag:
			var msg:=T.t("3.break")
			if e.role=="sovereign":msg=T.t("3.projector_rule")
			elif e.role=="tower":msg=T.option("3.puppet_rule",T.option("3.force_film",msg))
			elif e.role=="orb":msg=T.option("3.puppet_rule" if e.joker else "3.clock_rule",msg)
			elif e.intent[0]=="final":msg=T.option("3.break_final",msg)
			_rule(msg,clampf(x-36.,16.,1134.),minf(376.,y+114.),450.)

func _health_base()->float:
	if g.held_slot>=0 and not grip_forms.is_empty():return pin_health
	var d=g.d
	var base:=543.
	# Keep the health strip visible immediately above the fan, including drags.
	if g.phase=="fight" and not d.hand.is_empty():
		base=clampf(hand_form(fan_selected if fan_selected>=0 else int(d.hand.size()/2.),d.hand.size(),1. if fan_selected>=0 else 0.).origin.y-(207. if fan_selected>=0 else 184.),491.,550.)
	return base

func dialogue_bottom()->float:
	# Move down with the close shot. During commands the HP panel is the stop.
	if g.phase=="wind" or g.fx.act.closeup:return size.y*.914
	return origin.y+(_health_base()-66.)*unit

func status():
	var d=g.d
	opponents()
	if not g.phase in ["fight","strike"]:return
	var base:=_health_base()
	var f:=Color("60dbab") if d.hp>3 else Color("f5ac41")
	FOILS.banner(self,"testimony_idle",Rect2(536.,base-63.,528.,85.))
	_printed(T.t("health"),605.,base-21.,61.,18,PALE)
	_printed(str(d.hp),662.,base-18.,53.,32,f)
	_printed("/ 10",715.,base-20.,53.,17,PALE)
	_printed(T.t("shield"),835.,base-21.,62.,18,PALE)
	_shield(P(924.,base-28.),d.armor,22.,d.armor>0)
	if plan.armor>d.armor:_printed("+"+str(plan.armor-d.armor),946.,base-20.,63.,24,ICE)
	if g.phase=="fight" and plan.loss>0:_printed("−"+str(plan.loss),761.,base-20.,65.,24,HOT)
	_record(611.,base-6.,366.,d.hp*.1,f,"player",plan.loss*.1 if g.phase=="fight" else 0.)
	if g.cue_t>.0 and g.cue!="":_printed(g.cue,30.,184.,386.,20,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	if d.bot==3 and d.cracked and d.enemies[0].intent[0]=="final":
		_rule(T.option("3.break_final",T.t("3.combo")),1247.,639.,326.)
	elif d.bot==4 and d.dome>0:
		_rule(T.option("3.force_film",T.t("3.combo")),1247.,639.,326.)

func _aim_curve():
	var end_point:=mouse
	if focus_foe>=0:end_point=g.conductor.foe_center(focus_foe)
	var slot:Vector2=source_slot(g.held_slot,g.d.hand.size())
	var start:=P(slot.x,slot.y-83.)
	if end_point.distance_to(start)<21.:return
	var at:=start
	var tip:=end_point
	var side:=1. if end_point.x>800. else -1.
	var c1:=start+P(side*64.,-119.)
	var c2:=tip+P(-side*116.,71.)
	var axis:=(tip-c2).normalized()
	var normal:=axis.orthogonal()
	tip-=axis*14.
	var curve:=PackedVector2Array([at])
	for k in range(1,33):
		curve.append(at.bezier_interpolate(c1,c2,tip,k/32.))
	var color:=Color("ff6135") if focus_foe>=0 else ICE
	for v in [[Color(INK,.72),13.],[Color(color,.49),9.],[color,4.4],[PALE,1.65]]:
		draw_polyline(curve,v[0],v[1],true)
	for j in 4:
		var fraction:=fposmod(g.clock*1.17+j*.25,1.) if not g.reduced else j*.25
		_glint(at.bezier_interpolate(c1,c2,tip,fraction),6.3,PALE)
	for index in 2:
		var sz:=1.54 if index==0 else 1.
		_poly(PackedVector2Array([tip+axis*17.*sz,tip-axis*11.*sz+normal*16.*sz,tip-axis*5.*sz,tip-axis*11.*sz-normal*16.*sz]),INK if index==0 else GOLD)
	_glint(tip+axis*8.,10.,color)

func side_caption(s:String,x:float,y:float,w:float,tone:Color):
	var r:=Rect2(x,y,w,54.)
	_stripe(r,Color("23141eed"),tone,11.)
	wrap_lines(s,x+16.,y+33.,w-32.,18,tone)

func power_meter():
	var d=g.d
	var power:float=minf(1.,d.chain/4.)
	var c:=P(115.,645.)
	var glow:float=.414 if g.reduced else (.463+.209*sin(g.clock*5.014))
	var fill:=Color("744524").lerp(Color("bc2729"),power)
	for j in 11:
		var t:float=j/10.
		draw_circle(c,76.-2.*j,Color(fill,.071+.032*t),true,-1,true)
	draw_circle(c,62.,INK,true,-1,true)
	draw_arc(c,62.,0.,TAU,64,BRASS,3.436,true)
	draw_arc(c,56.,.0,TAU,64,GOLD,1.5,true)
	for j in 24:
		var s:=Vector2.from_angle(TAU*j/24.)
		draw_line(c+s*46.,c+s*(51 if j%3 else 56.),GOLD,1.399,true)
	for j in maxi(3,d.ap):
		var phi:=1.94+2.37*j/(maxi(3,d.ap)-1)
		var p:=c+Vector2.from_angle(phi)*67.
		draw_circle(p,16.2,BRASS,true,-1,true)
		draw_circle(p,13.5,INK,true,-1,true)
		if j<d.ap:
			draw_circle(p,11.9,GOLD,true,-1,true)
			draw_circle(p-P(-1.,-2.),7.56,Color("f79737"),true,-1,true)
			draw_circle(p-P(3.47,4.09),4.31,PALE,true,-1,true)
	txt(str(d.ap),76.,657.,80.,46,GOLD)
	txt(T.t("power"),78.,683.,78.,18,PALE)
	var x:=154.
	var base_y:=637.
	_poly(PackedVector2Array([P(x,base_y-32),P(x+137,base_y-32),P(x+115,base_y+32),P(x,base_y+32)]),Color("401323ee"))
	for j in 5:
		var w:=P(x+18.+j*19.,base_y+23.)
		var l:float=6.+minf(d.chain,5)*.8
		var tone:=Color("ffc85d") if j<d.chain else Color("776053")
		_poly(PackedVector2Array([w,w+P(11,0),w+P(16,-l),w+P(5.,-l)]),tone)
		if j<d.chain and not g.reduced:
			var rise:=fposmod(j*.41+g.clock*(1.4+power),1.)
			_glint(w+P(4.+rise*18.,-rise*56.),3.66+2.48*power,Color(GOLD,(1.-rise)*.97))
	var tally:=T.option("3.chain_count","%d")
	txt(tally%d.chain if tally.contains("%d") else str(d.chain),161.,641.,121.,18,GOLD)
	if d.chain>=3:_glint(P(274.,612.),13.+glow*18.,HOT)
	txt(T.t("pile")%[d.stack.size(),d.discard.size()],38.,761.,246.,19,PALE)

func side_actions():
	var d=g.d
	var learn:int=g.lesson()
	if learn<0:
		if d.bot==3 and d.hp<10 and not d.healed:action("heal",g.key("alt_action")+"  "+T.t("heal"),Rect2(42.,681.,245.,49.),ICE,17,d.ap>=2)
	action("pass",g.key("jump")+"  "+T.t("pass"),Rect2(1302,774,258,83),GOLD,23,learn not in [0,1],learn==2 or (learn<0 and (d.ap==0 or d.hand.is_empty())))
	if learn==2:
		var x:=1284.+(0. if g.reduced else sin(g.clock*5.)*6.)
		poly([[x,816],[x-20,801],[x-14,816],[x-20,831]],GOLD)
		for k in range(5):draw_circle(P(x-26.-12.*k,816),3.82,GOLD,true,-1,true)

func _rule(copy:String,x:float,y:float,width:float):
	var lines:=_effect_lines(copy,width-56.,109.,20)
	var line:int=lines[1]+5
	var h:float=line*lines[0].size()+29.
	# An ivory edge and a slight velvet falloff, with the fold behind the text.
	for j in 3:
		plate(Rect2(x-j*3.,y-j*2.,width+6.*j,h+4.*j),Color("21121d59"),11.)
	draw_line(P(x+9.,y+8.),P(x+width-9.,y+8.),BRASS,1.5,true)
	draw_line(P(x+9.,y+h-7.),P(x+width-9.,y+h-7.),BRASS,1.5,true)
	_glint(P(x+9.,y+8.),6.,GOLD)
	for i in lines[0].size():
		_printed(lines[0][i],x+20.,y+lines[1]+10.+i*line,width-40.,lines[1],PALE,HORIZONTAL_ALIGNMENT_LEFT)

func help_now():
	var d=g.d
	var learn:int=g.lesson()
	if g.drag:return
	if learn>=0:
		var msg:=T.step(learn)
		_rule(msg,32.+(1.-message_pop)*(-65.),293.,412.)
		_rule(T.t("3.break"),32.,403.,412.)
		if learn==2:_glint(P(1315.,812.),11.,GOLD)
	elif fan_selected>=0 and fan_selected<d.hand.size():
		var card_id:String=d.hand[fan_selected]
		var words:String=d.outlook(card_id,d.target)
		var note:String=d.DATA[card_id][3]
		if note!="":words+="   "+note
		if d.sealed==fan_selected:words=T.option("3.seal_help",T.t("3.hold"))
		elif d.ap<d.cost(card_id):words=T.t("empty")
		elif d.carries(card_id):words=T.option("3.can_combo",T.t("key.3.combo"))+"   "+words
		var note_id:="kw.umiri_link" if d.carries(card_id) else "kw.low_cost" if card_id in ["wedge","rivet"] or (d.enemies[d.target].jam and d.cost(card_id)<2) else "kw.stagger" if card_id in ["glass","hook"] else ""
		_rule(words,19.,377.,305.)
		if note_id!="":_rule(T.t(note_id),19.,187.,302.)
		elif d.breaks_lamp(card_id,d.target):_rule(T.t("3.break"),19.,187.,302.)
		if d.kept=="":_printed(T.t("key.3.drag"),18.,557.,310.,18,GOLD)
	elif d.kept!="":side_caption(T.t("u69cbc311e0")%d.DATA[d.kept][0],27.,414.,269.,PALE)

func cinematic():
	g.fx.draw_insert(self)

func battle():
	if g.phase=="wind":return
	if g.fx.downbeat:
		g.fx.plate.beat(g.fx,self)
		return
	if g.fx.act.closeup:
		cinematic()
		return
	if g.phase=="fight":find_focus()
	else:fan_selected=-1
	_preview()
	status()
	_world()
	if g.phase=="fight" and g.d.result==0:
		for j in ceili((size.y/unit-origin.y/unit-576.)/8.):
			var y:=576.+j*8.
			draw_rect(Rect2(-origin.x/unit,y,size.x/unit,8.22),Color(.064,.019,.051,.72*smoothstep(0.,24.,float(j))))
		_deck_back()
		g.handbook.tab(g,self,true)
		power_meter()
		side_actions()
		hand_fan()
		help_now()
	if g.phase in ["loss","victory"]:
		side_caption(T.t("3.retry") if g.phase=="loss" else T.t("3.next"),39.,188.,389.,GOLD)
	cinematic()


func cards():
	var d=g.d
	fade(.77)
	var bag:Array=d.inventory()
	var command:String=T.t("key.3.switch") if g.requested=="" else d.DATA[g.requested][0]+T.t("key.ubc18a4301f")
	if d.found_spare:command=T.t("key.uc0885abcd5")
	elif d.stack.is_empty():command=T.t("key.uc090492503")
	ribbon(command,24.,GOLD,27,1075.)
	var sel:int=g.bag_page*10
	var labels={"hand":"u475253b04c","stack":"u705edd7d07","discard":"u6cc9ab694d","kept":"3.hold","rig":"shield"}
	for i in mini(10,bag.size()-sel):
		var item:Array=bag[sel+i]
		var x:=109.+(i%5)*280.
		var y:=134.+int(i/5.)*313.
		var selectable:bool=not d.found_spare and item[0] not in d.Route.DIRTY and not (item[1]=="hand" and d.sealed==item[2]) and (item[1]=="stack" or (g.requested!="" and item[1]=="hand" and g.requested!=item[0]))
		var chosen:bool=item[1]=="stack" and g.requested==item[0]
		var kind:String=T.t(labels[item[1]])
		txt(kind,x,y-8,258,19,GOLD if selectable else MUTED)
		card("p"+str(i),item[0],Rect2(x+53.,y,152.,269.),i+1,not selectable,false,chosen)
	if bag.size()>10:
		action("previous","‹",Rect2(395,761,72,62),GOLD,31,g.bag_page>0)
		txt("%d / %d"%[g.bag_page+1,ceili(bag.size()*.1)],474,801,85,21,GOLD)
		action("more","›",Rect2(567,761,72,62),GOLD,31,sel+10<bag.size())
	action("back",g.key("lens")+"  "+T.t("3.back"),Rect2(672,761,256,62),GOLD,24)



func cargo():
	var d=g.d
	fade(.792)
	var draft:Array=d.GIFTS[g.step]
	ribbon(T.t("kw.deck_edit"),14.,GOLD,23,1418.)
	for i in draft.size():
		var id:String=draft[i]
		var x:=82.+294.*i
		var y:=109.+17.*(1.-smoothstep(.043*i,.223+.043*i,g.age))
		var active:bool=g.choice==i
		var r:=Rect2(x+44.,y,171.,303.)
		if r.has_point(mouse) or active:r.position.y-=14.
		card("gift"+str(i),id,r,i+1,false,false,active)
		if active:_glint(P(x+205.,r.position.y),14.+sin(g.clock*6.)*5.,PALE)
	var selected:String=draft[g.choice]
	_printed(d.DATA[selected][0]+"   "+d.DATA[selected][3],241.,446.,1118.,24,GOLD)
	draw_line(P(111.,478.),P(1489.,478.),BRASS,1.214,true)
	for sign_x in [-1.,1.]:_glint(P(800.+sign_x*689.,478.),8.,GOLD)
	var cut:String=T.t("3.drop")
	if g.trim>=0:cut+="  "+d.DATA[d.deck[g.trim]][0]
	_printed(cut,115.,525.,1366.,23,ICE)
	var n:int=d.deck.size()
	var cols:=mini(n,8)
	var span:=1416./cols
	for i in n:
		var id:String=d.deck[i]
		var x:=800.+span*(i%cols-(cols-1.)*.5)
		var r:=Rect2(x-span*.5+4.,548.+floorf(i/float(cols))*103.,span-8.,93.)
		var focus:bool=g.trim==i
		var over:=r.has_point(mouse)
		if focus or over:r.position.y-=4.
		var tint:=suit(d.category(id))
		hits.append([r,"trim"+str(i)])
		plate(r,Color("662030") if focus else Color("291e2ded"),7.)
		var line:=_chamfer(r,6.)
		line.append(line[0])
		draw_polyline(line,GOLD if over or focus else Color(tint,.64),2.5 if over or focus else 1.35,true)
		var name:String=d.DATA[id][0]
		txt(kind(d.category(id))+"  "+str(d.cost(id))+"   "+name,r.position.x+5.,r.position.y+24.,r.size.x-10.,18,GOLD if focus else tint)
		var note:=_effect_lines(d.DATA[id][2],r.size.x-16.,57.,16)
		for j in note[0].size():
			txt(note[0][j],r.position.x+5.,r.position.y+45.+j*(note[1]+1),r.size.x-10.,note[1],PALE)
		if focus:draw_line(r.position+P(6.,30.),r.position+P(r.size.x-6.,30.),HOT,1.9,true)
	var okay:bool=(n<15 or g.trim>=0) and (g.trim<0 or d.deck[g.trim]!=selected)
	action("leave",g.key("lens")+"  "+T.t("3.ready"),Rect2(119,766,337,72),PALE,23)
	action("remove","×  "+T.t("3.drop"),Rect2(646,766,311,72),ICE,23,g.trim>=0 and n>8)
	action("add",g.key("jump")+"  ＋  "+T.t("3.add"),Rect2(1080,766,367,72),GOLD,23,okay,okay)
	if g.trim>=0 and n<=8:_printed(T.option("3.deck_floor","8 / 15"),518.,866.,567.,20,GOLD)
	elif n>=15:_printed(T.option("3.deck_full","15 / 15"),518.,866.,567.,20,GOLD)
	else:_printed(T.t("3.deck_tip"),117.,869.,1361.,19,PALE)
