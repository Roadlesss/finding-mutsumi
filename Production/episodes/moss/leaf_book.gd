extends Control

const SHEEN:=preload("res://episodes/moss/velin.gdshader")
const GOLD:=Color("e5b568")
const INK:=Color("432b28")
const VERDANT:=Color("235340")
const PARCHMENT:=Color("ffebbd")
var host
var leaf:Control
var varnish:ShaderMaterial
var tween:Tween
var shine:Tween
var key:=""
var keys:=[]
var length:=338.
var pulse:=.0
var phase:=.0
var time:=.0
var target:=Vector2.INF
var marker:=Vector2.INF
var icon:=0
var aim:=false
var aim_size:=1.
var energy:=-1.
var now:=-1.
var vanishing:=false
var petals:=[]
var display:=1.
var tutor=preload("res://ui/action_memory.gd").new()
var attention:=.0
var nearby:=false
var failed:=false
var opening_sparks:=false

# In cues.gd the last 151 units of the canvas are reserved in Ch.4.
# The subtitle panel ends 9 units into that space, independent of type size.
# Keep the ribbon under it. The doll's face, hands and feet stay uncovered.
const LOWER_MARGIN:=151.-9.
const CAPTION_GAP_PX:=26.
var binding_scale:=1.
var foot_inset:=28.
func _shelf(central:bool)->Vector2:
	var px:=maxf(.01,get_viewport_transform().y.length())
	var gap:=ceilf(CAPTION_GAP_PX/px)
	var inset:=LOWER_MARGIN-gap-3.
	foot_inset=clampf(44.-gap*.69,18.,28.)
	binding_scale=clampf((inset-foot_inset-15.)/82.,.79,1.)
	var pivot_correction:=leaf.pivot_offset.y*(1.-binding_scale)
	return Vector2((size.x-length)*.5 if central else 21.,size.y-inset-pivot_correction)

func used():
	tutor.confirm()

func learn(dt:float):
	# Summoning a guiding hand is not yet a successful placement.
	# The two instructions use the same caption but teach distinct actions.
	var lesson:=key+".align" if key=="4.sugar" and keys.has("action") else key
	attention=tutor.tick(dt,lesson,keys,false,failed,nearby or key in ["4.bow","4.branch"],not keys.is_empty())
	failed=false
	nearby=false
var type_size:=18
var letters:Control

func setup(owner_game):
	host=owner_game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	leaf=Control.new()
	leaf.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(leaf)
	varnish=ShaderMaterial.new()
	varnish.shader=SHEEN
	leaf.material=varnish
	leaf.draw.connect(_paint)
	letters=Control.new()
	letters.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(letters)
	letters.draw.connect(_words)
	resized.connect(_resize)
	_resize()

func callout(id:String,buttons:Array,emblem:=0):
	if key==id and icon==emblem and keys==buttons:return
	key=id
	keys=buttons.duplicate()
	icon=emblem
	_resize()
	pop()

func _short_action()->String:
	if key in ["4.into","4.push","4.lid","4.sugar","4.back","4.bow","4.press","4.view","4.setdown","key.4.clasp","key.4.echo"]:
		return host.line(key)
	return ""

func _width(label:String)->float:
	return ceilf(host.signs.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,type_size).x)

func _resize():
	var caption:=_short_action()
	type_size=maxi(14,roundi(clampf(size.y/844.,.82,1.22)*18.))
	var room:=size.x-45.
	var written:=.0
	while type_size>=13:
		written=.0 if caption.is_empty() else _width(caption)+12.
		for name_key in keys:written+=maxf(34.,_width(host.prompt_label(name_key))+19.)+5.
		if 129.+written<room or type_size==13:break
		type_size-=1
	length=129.+written
	leaf.size=Vector2(length,79.)
	letters.size=leaf.size
	leaf.pivot_offset=Vector2(57.,39.)
	varnish.set_shader_parameter("span",leaf.size)
	leaf.queue_redraw()
	letters.queue_redraw()

func pop():
	var gentle:bool=host.controls.prefs.reduced
	if tween:tween.kill()
	tween=create_tween()
	phase=.0
	tween.tween_property(self,"phase",1.,.16 if gentle else .48).set_trans(Tween.TRANS_SINE if gentle else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if shine:shine.kill()
	shine=create_tween()
	varnish.set_shader_parameter("travel",-.23)
	shine.tween_method(_coat,-.23,1.33,.55 if gentle else .91).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulse=1.
	opening_sparks=true

func _coat(v:float):
	varnish.set_shader_parameter("travel",v)

func burst(at:Vector2,count:=18,shower:=false,binding:=false):
	if not at.is_finite() or host.controls.prefs.reduced:return
	for j in count:
		var t:=float(j)*2.399961
		var speed:=sin(t*.63)*49.+118.
		var v:=Vector2(cos(t),sin(t)-.43)*speed
		if binding:v.y=clampf(v.y,-32.,8.)
		petals.append([at,v,.0,t,shower])

func _process(dt:float):
	time+=dt
	if not leaf:return
	pulse=move_toward(pulse,.0,dt*1.67)
	var gentle:bool=host.controls.prefs.reduced
	var p:=phase if not gentle else 1.
	display=move_toward(display,.0 if vanishing else 1.,dt*5.)
	var old_binding:=binding_scale
	var shelf:=_shelf(tutor.central)
	if not is_equal_approx(old_binding,binding_scale):leaf.queue_redraw()
	leaf.position=shelf+Vector2(-(1.-p)*78.,0. if gentle else sin(time*1.18)*2.)
	if opening_sparks:
		opening_sparks=false
		if not keys.is_empty():burst(shelf+Vector2(48.,33.),9,false,true)
	leaf.scale=Vector2(.65+.35*p,binding_scale*(.94+.06*p))
	# Keep the long outer corner below the captions during the in-swing.
	leaf.rotation=maxf(.0,p-1.)*.067
	leaf.modulate.a=clampf(phase*2.5,.0,1.)*display*attention
	leaf.visible=leaf.modulate.a>.01 and not keys.is_empty()
	# Expose the ink after the stock has turned. Keep it out of the
	# varnish shader, set on whole pixels regardless of leaf angle.
	letters.position=leaf.position.round()
	letters.modulate.a=leaf.modulate.a*smoothstep(.46,.983,p)
	letters.visible=leaf.visible
	if host.controls.prefs.reduced:aim_size=1.
	else:aim_size=1.+sin(time*4.)*.057+pulse*.33
	if target.is_finite():
		marker=marker.lerp(target,1.-exp(-dt*19.)) if marker.is_finite() else target
	else:marker=Vector2.INF
	for j in range(petals.size()-1,-1,-1):
		var spark=petals[j]
		spark[2]+=dt
		spark[1]=spark[1].lerp(Vector2.DOWN*132.,1.-exp(-dt*1.54))
		spark[0]+=spark[1]*dt
		if spark[2]>.82:petals.remove_at(j)
	queue_redraw()

func polygon(n:Control,pts:Array,c:Color):
	n.draw_colored_polygon(PackedVector2Array(pts),c)

func pip(n:Control,x:Vector2,w:float,shade:Color,twist:=.0):
	var pts:=[]
	for i in 8:
		var dir:=Vector2.from_angle(twist+PI*i/4.)
		pts.append(x+dir*w*(.31 if i%2 else 1.))
	polygon(n,pts,shade)

func sprig(n:Control,at:Vector2,dir:Vector2,w:float,c:Color,vein:Color):
	if w<.61 or dir.length()<.8:return
	var basis:=dir.orthogonal().normalized()*w
	var contour:=[]
	for s in [-1.,1.]:
		for i in 9:
			var t:float=float(i)/9. if s<0. else 1.-float(i)/9.
			contour.append(at+dir*t+basis*(s*sin(t*PI)*(.78+.25*t)+.18*sin(t*PI*1.2)))
	polygon(n,contour,c)
	n.draw_line(at,at+dir*.94,vein,maxf(.71,w*.089),true)
	for f in [.19,.36,.53,.7]:
		for s in [-1.,1.]:
			n.draw_line(at+dir*f,at+dir*(f+.16)+basis*s*.63*sin(PI*(f+.07)),vein,maxf(.41,w*.052),true)

func _paint():
	var p:=leaf
	var w:=length
	var fold:=[Vector2(55,8),Vector2(w-12,8),Vector2(w,26),Vector2(w-8,43),Vector2(w,66),Vector2(w-28,69),Vector2(83,69),Vector2(44,66),Vector2(12,48)]
	var shade:=[]
	for v in fold:shade.append(v+Vector2(3,6))
	polygon(p,shade,Color(.19,.095,.077,.41))
	polygon(p,fold,Color("99603b"))
	var sheet:=[Vector2(49,11),Vector2(w-16,11),Vector2(w-5,24),Vector2(w-13,42),Vector2(w-5,63),Vector2(w-28,66),Vector2(53,66),Vector2(18,44)]
	polygon(p,sheet,PARCHMENT)
	for y in [15.,61.]:
		p.draw_line(Vector2(61,y),Vector2(w-22,y),Color("c68a53"),1.6,true)
		p.draw_dashed_line(Vector2(63,y+3.6 if y<35 else y-3.6),Vector2(w-28,y+3.6 if y<35 else y-3.6),Color("dcb481"),.8,4.,true,true)
	pip(p,Vector2(w-22,38.),6.,Color("ab683e"))
	p.draw_set_transform(Vector2(42.*(1.-binding_scale),0.),.0,Vector2(binding_scale,1.))
	polygon(p,[Vector2(18,29),Vector2(69,39),Vector2(61,81),Vector2(42,74),Vector2(18,82)],Color("7f2c35"))
	for x in [22,58]:p.draw_line(Vector2(x,39),Vector2(x,77),GOLD,1.3,true)
	var seal:=Vector2(42,38)
	p.draw_circle(seal,38.,INK,true,-1.,true)
	p.draw_circle(seal,36.,GOLD,true,-1.,true)
	p.draw_circle(seal,33.,VERDANT,true,-1.,true)
	p.draw_circle(seal,28.,Color("a3ad67"),false,1.2,true)
	sprig(p,Vector2(26,57),Vector2(34,-41),14.,Color("bfca78"),Color("435e3f"))
	sprig(p,Vector2(28,59),Vector2(32,-8),7.,Color("698d57"),PARCHMENT)
	pip(p,Vector2(57,21),7.,PARCHMENT)
	pip(p,Vector2(23,28),4.,GOLD)

func _words():
	var p:=letters
	var start:=92.
	var baseline:=roundf(38.5+(host.signs.font.get_ascent(type_size)-host.signs.font.get_descent(type_size))*.5)
	for name_key in keys:
		var text:String=host.prompt_label(name_key)
		var width:=maxf(34.,_width(text)+19.)
		var rect:=Rect2(start,23,width,31)
		var style:=StyleBoxFlat.new()
		style.bg_color=VERDANT if name_key!="photo" else Color("954936")
		style.set_border_width_all(1)
		style.border_color=Color("bf914f")
		style.set_corner_radius_all(7)
		style.shadow_color=Color("84502c72")
		style.shadow_size=2
		style.shadow_offset=Vector2(0,2)
		p.draw_style_box(style,rect)
		p.draw_string(host.signs.font,Vector2(start,baseline),text,HORIZONTAL_ALIGNMENT_CENTER,width,type_size,PARCHMENT)
		start+=width+5.
	var caption:=_short_action()
	if not caption.is_empty():p.draw_string(host.signs.font,Vector2(start+4,baseline),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,type_size,INK)

func _draw():
	var half:=size*.5
	if marker.is_finite() and display>.26:
		var pt:=marker.clamp(Vector2(39,113),size-Vector2(39,121))
		var d:=marker-pt
		if d.length()>22.:
			var v:=d.normalized()
			var ortho:=v.orthogonal()
			polygon(self,[pt+v*17.,pt-v*11.+ortho*13.,pt-v*6.,pt-v*11.-ortho*13.],INK)
			polygon(self,[pt+v*12.,pt-v*8.+ortho*9.,pt-v*3.,pt-v*8.-ortho*9.],PARCHMENT)
		else:
			pip(self,pt,11.*aim_size,Color("3a382b92"))
			pip(self,pt,8.*aim_size,Color("ffefa9"))
			pip(self,pt+Vector2(9,-9)*aim_size,4.,Color.WHITE)
	if aim:
		draw_circle(half,3.4,Color("332e2b8c"),true,-1.,true)
		draw_circle(half,1.9,Color("fff6d8"),true,-1.,true)
	if energy>=.0:
		var origin:=half+Vector2(0.,72.)
		draw_arc(origin,42.,.2,PI-.2,32,Color("50312796"),8.,true)
		draw_arc(origin,42.,.2,.2+(PI-.4)*energy,32,Color("fff2ad"),5.,true)
	if now>=.0:
		var foot:=Vector2(size.x*.26,size.y-foot_inset)
		var end:=Vector2(size.x*.74,foot.y)
		draw_line(foot,end,Color("36201b99"),6.,true)
		draw_line(foot,end,Color("fff1b5c2"),1.6,true)
		draw_line(foot,foot.lerp(end,now),Color("cddd84"),3.,true)
		for j in 5:pip(self,foot.lerp(end,j*.25),4.,GOLD)
		sprig(self,foot.lerp(end,now)-Vector2(10,-3),Vector2(24,-11),8.,PARCHMENT,VERDANT)
	for spark in petals:
		var t:float=spark[2]/.82
		var tone:=Color("faf1a0") if not spark[4] else Color("cae69e")
		tone.a=1.-t*t
		if int(spark[3])%2==0:
			var delta:=Vector2.from_angle(spark[3]+t*7.1)*(.2+1.-t)*14.
			sprig(self,spark[0],delta,4.*(1.-t),tone,Color(VERDANT,.39*(1.-t)))
		else:pip(self,spark[0],(.7+.41*cos(8.*t))*6.,tone,spark[3]+t*.59)

