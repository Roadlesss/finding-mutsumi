extends Control

# All lengths are authored at 1440x850. The two numerals roll separately.
# A slim fan of ice is timed to the physical release of the cart.
const MILK=Color("fff7e6")
const WINE=Color("630b2e")
const PLUM=Color("350a23")
const ROSE=Color("c11748")
const BEET=Color("911337")
const GLASS=Color("77eeff")
const GOLD=Color("f9d895")
const SUN=Color("ffd677")
const SCAR=Color("ff425b")
const TILT=.0
const ADVANCE=46.
var numerals:=SystemFont.new()
var unit:=SystemFont.new()
var episode
var enter:=0.
var ink:=0.
var layer_t:=0.
var bar_t:=0.
var type_t:=0.
var extent:=0.
var haste:=0.
var wound:=0.
var nudge:=0.
var fuel:=0.
var trace:=0.
var tail_delay:=0.
var carry:=0.
var glass:=0.
var time:=0.
var blink:=0.
var kick:=0.
var digit:=0.
var route:=0.
var damage:=0
var cap:=3
var passed:=0
var target:=0
var old_damage:=-1
var old_speed:=0.
var old_release:=0.
var old_bend:=0
var old_drift:=0.
var event:=""
var event_age:=9.
var calm:=false
var active:=false
var wing_pressure:=.0
var memory:=.0
var skim:=false
var pixel:=1.
var still:=Vector2.ZERO
var pin:=Vector2.ZERO
var speed_txt:=Vector2.ZERO
var old_digits=[0,0]
var whorl=[.0,.0]
var slices:=[]
var numbers:=[]
var recoil:=Vector2.ZERO

func install(g):
	episode=g
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(400.,247.)
	numerals.font_names=PackedStringArray(["Bahnschrift","Segoe UI Semibold","Arial"])
	numerals.font_weight=693
	unit.font_names=PackedStringArray(["Segoe UI Semibold","Arial"])
	unit.font_weight=585
	for k in 2:
		var clipping=Control.new()
		clipping.name="Speed"+str(k)
		clipping.size=Vector2(63.,104.)
		clipping.mouse_filter=Control.MOUSE_FILTER_IGNORE
		clipping.clip_contents=true
		add_child(clipping)
		slices.append(clipping)
		var n=Node2D.new()
		clipping.add_child(n)
		n.draw.connect(_number.bind(n,k))
		numbers.append(n)
	hide()

func _type(font:Font,s:String,sz:int)->Vector2:
	return font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)

func _digit(n:Node2D,value:int,at:float,alpha:float):
	var txt=str(value%10)
	var px=81
	var bounds=_type(numerals,txt,px)
	var base=Vector2(31.-bounds.x*.5,82.+at)
	var sy=1.-absf(at)*.011
	n.draw_set_transform(Vector2(.0,48.*(1.-sy)),.0,Vector2(1.,sy))
	n.draw_string_outline(numerals,base,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(PLUM,alpha*.79))
	n.draw_string(numerals,base+Vector2(.0,2.82),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(BEET,alpha*.629))
	n.draw_string(numerals,base,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(MILK.lerp(GLASS,.71*haste),alpha))

func _number(n:Node2D,index:int):
	var q=roundi(digit)
	var f=q%10 if index==1 else q/10
	var alpha=ink*smoothstep(.071,.669,type_t)
	_digit(n,f,whorl[index],alpha)
	n.draw_set_transform_matrix(Transform2D.IDENTITY)

func _trigger(kind:String):
	event=kind
	event_age=.0
	if calm:return
	nudge=1.
	blink=1.
	if event=="hit":wound=1.
	if event=="boost":haste=1.

func _ramp(delay:float,gain:=.086)->float:
	return clampf((enter-delay)/gain,.0,1.)

func _pop(delay:float)->float:
	var t=_ramp(delay,.08)
	var fly=1.-pow(1.-t,3.)
	var settle=smoothstep(delay+.08,delay+.168,enter)
	return 1.081*fly-.081*settle

func tick(dt:float,scale0:float,dim:Vector2,reduced:bool):
	var g=episode
	var moving=g.phase=="ride"
	calm=reduced
	if moving and not active:
		enter=.0
		digit=.0
		fuel=.0
		trace=.0
		old_damage=g.damage
		old_release=g.release
		old_bend=g.next_bend
		old_drift=g.drift
		event="enter"
		event_age=.0
		active=true
		visible=true
	if not active:return
	time+=dt
	event_age+=dt
	enter+=dt if moving else .0
	ink=move_toward(ink,1. if moving else .0,dt*(26. if moving else 8.31))
	if not moving and ink<=.0:
		active=false
		hide()
		return
	skim=g.drift>.021
	var hand=clampf(g.skid,-1.,1.)
	if absf(hand)>.11:memory=hand
	wing_pressure=lerpf(wing_pressure,hand if skim else memory*haste,1.-exp(-dt*7.1))
	pixel=scale0
	extent=_ramp(.0,.08)
	layer_t=1. if reduced else _pop(.0)
	bar_t=1. if reduced else _pop(.04)
	type_t=1. if reduced else _pop(.069)
	cap=5 if g.assist else 3
	target=clampi(roundi(g.pace*3.6),0,99)
	damage=clampi(int(g.damage),0,cap)
	passed=clampi(g.next_bend,0,7)
	wound=move_toward(wound,.0,dt*2.861)
	haste=move_toward(haste,.0,dt*2.481)
	blink=move_toward(blink,.0,dt*4.768)
	nudge=move_toward(nudge,.0,dt*4.31)
	if moving:
		if old_damage>=0 and old_damage<damage:_trigger("hit")
		elif g.release>old_release+.136:_trigger("boost")
		elif old_drift<.398 and g.drift>=.398:_trigger("charged")
		elif g.next_bend>old_bend and not (event=="boost" and event_age<.221):_trigger("bend")
	old_bend=g.next_bend
	old_release=g.release
	old_damage=damage
	old_drift=g.drift
	var v=float(target)
	var ease=1.-exp(-dt*(33. if v<digit else 26.))
	digit=v if calm else lerpf(digit,v,ease)
	if absf(digit-v)<.026:digit=v
	fuel=clampf(g.drift,.0,1.)
	if trace<fuel:
		trace=fuel
		tail_delay=.179
	elif tail_delay>.0:tail_delay-=dt
	else:trace=move_toward(trace,fuel,dt*2.148)
	if calm:trace=fuel
	var hp=float(cap-damage)/float(cap)
	if hp>carry or event=="enter":carry=hp
	elif event!="hit" or event_age>.151:carry=move_toward(carry,hp,dt*1.47)
	if calm:carry=hp
	route=lerpf(route,float(passed),1.-exp(-dt*13.2))
	var kick0=sin(event_age*41.)*nudge
	recoil=Vector2(3.957*kick0,1.724*nudge*cos(event_age*51.))
	kick=(.148*haste+.075*wound+.036*nudge)*sin(minf(PI,event_age*16.42))
	glass=lerpf(glass,1. if fuel>.398 else .0,1.-exp(-dt*13.18))
	still=Vector2(dim.x-178.*pixel,dim.y-112.*pixel)
	still.y-=maxf(.0,174.*pixel-dim.y*.291)
	pin=still+(recoil+Vector2((1.-layer_t)*251.,(1.-layer_t)*-26.))*pixel
	position=pin
	rotation=TILT+(.039*kick0 if not calm else .0)
	scale=Vector2.ONE*pixel*(1.+kick)
	modulate.a=ink*(1.-g.fade)
	var off=24.*(1.-type_t)
	for j in 2:
		var d=roundi(digit)
		var numeral=d%10 if j==1 else d/10
		if numeral!=old_digits[j]:
			whorl[j]=(5.73 if v>old_speed else -5.73) if not calm else .0
			old_digits[j]=numeral
		whorl[j]=move_toward(whorl[j],.0,dt*91.4)
		slices[j].position=Vector2(-67.+ADVANCE*j+off,-73.-off*1.19)
		numbers[j].queue_redraw()
	old_speed=digit
	speed_txt=pin+scale*Vector2(-13.,-23.)
	queue_redraw()

func _shape(c:Color,pts:Array,offset:=Vector2.ZERO):
	var p=PackedVector2Array()
	for a in pts:p.append(a+offset)
	draw_colored_polygon(p,c)
func _line(a:Vector2,b:Vector2,tint:Color,width:=1.):
	draw_line(a,b,tint,width,true)
func _star(center:Vector2,r:float,tint:Color,angle:=0.):
	var points=PackedVector2Array()
	for j in 8:
		var rad=1. if j%2==0 else .186
		var q=Vector2.from_angle(PI*.25*j)*rad
		points.append(center+Vector2(q.x*.684,q.y*1.295).rotated(angle)*r)
	draw_colored_polygon(points,tint)
func _name(text:String,p:Vector2,px:int,c:Color):
	draw_string(unit,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _crystal(origin:Vector2,length0:float,w:float,angle:float,tint:Color,fill:=.81):
	var y=Vector2.from_angle(angle)
	var x=y.orthogonal()
	var top=origin+y*length0
	var left=origin+y*length0*.27+x*w
	var right=origin+y*length0*.34-x*w
	var fold=origin+y*length0*.315-x*(.144*w)
	var rib=origin+y*length0*.673+x*(.172*w)
	_shape(Color(tint.darkened(.561),fill*.802),[origin,left,fold])
	_shape(Color(tint,fill*.776),[origin,right,fold])
	_shape(Color(tint.lightened(.697),fill),[left,fold,rib])
	_shape(Color(tint.lightened(.124),fill*.792),[left,rib,top])
	_shape(Color(tint.darkened(.311),fill*.94),[right,rib,top])
	_shape(Color(tint,fill*.933),[right,rib,fold])
	_line(left,top,Color(MILK,fill*.844),.73)
	_line(right,top,Color(tint,fill*.868),.62)
	_line(rib,top,Color(MILK,fill*.71),.627)
	_line(origin,right,Color(GOLD,fill*.692),.689)

func _clockface():
	var b=clampf(bar_t,.0,1.)
	var left=-139.
	var right=123.
	var color=PLUM.lerp(BEET,.51*wound)
	var glass0=GLASS.lerp(MILK,.59*haste)
	var fill=.736+.162*glass
	var boost=1.-smoothstep(.0,.621,event_age) if event=="boost" else .0
	var crest=GOLD.lerp(GLASS,clampf(glass*.761+haste*.239,.0,1.))
	# Fan-shaped ruby shadow. It fades to the world at the two faceted ends.
	var points=PackedVector2Array([Vector2(left,-44),Vector2(-49,-61),Vector2(55,-61),Vector2(right,-38),Vector2(72,7),Vector2(-16,21),Vector2(-94,4)])
	draw_polygon(points,PackedColorArray([Color(BEET,.02),Color(color,.714),Color(PLUM,.691),Color(BEET,.0),Color(color,.59),Color(color,.738),Color(color,.624)]))
	var filigree=Color(GOLD,.906*b)
	var base=-64.
	for j in [-1,1]:
		var side=float(j)
		var anchor=Vector2(-7.9+side*87.,-.67)
		var far=anchor+Vector2(49.*side,-39.)
		var rise=Vector2(-12.+side*43.,base)
		_line(anchor,anchor.lerp(far,b),filigree,.871)
		_line(rise,rise.lerp(Vector2(-12.+side*79.,base),b),filigree,.816)
		_line(Vector2(-12.+side*79.,base),Vector2(-12.+side*89.,base+9.),filigree,.816)
		_line(Vector2(-12.+side*95.,base+4.),Vector2(-12.+side*85.,base-4.),Color(crest,b),.813)
		var carried=clampf(wing_pressure*side,.0,1.)
		var wing=(.847 if j<0 else .713)+.591*carried+.083*haste
		var transparency=.626+.311*carried+.067*haste
		for k in 4:
			var u=k/3.
			var flash=maxf(.0,1.-absf(event_age-.057*k)*8.04) if not calm else .0
			var span=(1.71+(.82-u)*17.+flash*8.+wound*4.+(13.1 if k==1 else .0))*b*wing
			var length0=span+(36.-17.*u)*b*wing
			var tangent=-PI*.5+side*(.136+(.781+.167*carried)*u+boost*.117)
			var p=anchor+Vector2(side*(2.682+u*7.917),-3.77+u*5.116)
			if b>.081:
				_crystal(p,length0,(6.714-1.284*u)*b,tangent,glass0.lerp(MILK,.22*flash),fill*transparency+.177*flash)
				if not calm and (fuel>.037 or haste>.02):
					var sweep=fposmod((1.-haste)*1.382-u*.184 if haste>.02 else fuel*1.136-u*.144,1.)
					var ray=Vector2.from_angle(tangent)
					var tip=p+ray*length0*sweep
					var across=ray.orthogonal()*(1.-absf(sweep-.4))*3.247
					_line(tip+across,tip-across,Color(MILK,.781),1.33)
					_star(tip,1.467+3.03*haste,Color(MILK,.914),-.31)
			var hi=p+Vector2.from_angle(tangent)*(length0+6.78)
			_line(hi,hi+Vector2.from_angle(tangent)*(2.67+3.*(1.-u)),filigree,.716)
			if k==0 and b>.651:_star(hi,2.729+4.33*flash,Color(MILK,b),.047)
	var over=Vector2(-12.,base-1.8)
	for j in [-1,1]:
		_line(over+Vector2(8.*j,.0),over+Vector2(37.*b*j,.0),filigree,.83)
	_star(over,5.43+2.051*glass,Color(crest,b))
	_star(over+Vector2(.0,-10.),1.83,Color(crest,b))
	# Unit and seven physical bends occupy the right side of the numerals.
	var advance=Vector2(23.*(1.-type_t),.0)
	_name("km/h",Vector2(36.,-4.1)+advance,15,Color(MILK,type_t))
	for i in 7:
		var pos=Vector2(36.+i*5.22,-25.9)+advance
		var passed0=clampf(route-i,.0,1.)
		var col=Color(GOLD.lerp(GLASS,passed0),(.61+.386*passed0)*type_t)
		_line(pos,pos+Vector2(.0,-4.1-4.01*passed0),col,1.16+passed0*.532)
	# Stored drift is the blue rail. The last charge sinks along a white trail.
	var rail=Vector2(-9.,39.)
	for side in [-1.,1.]:
		var end=rail+Vector2(side*113.,-21.)*b
		_line(rail+Vector2(.0,3.),end+Vector2(.0,3.),Color(PLUM,.631),4.71)
		_line(rail,end,Color(GOLD,b),.924)
		_line(rail+Vector2(.0,5.),end+Vector2(.0,5.),Color(GOLD,.76*b),.689)
		for datum in [[trace,MILK],[fuel,glass0]]:
			var q=float(datum[0])
			if q>.012:_line(rail+Vector2(.0,2.479),rail.lerp(end,q)+Vector2(.0,2.479),datum[1],2.922)
		var tip=rail.lerp(end,.398)+Vector2(.0,2.192)
		_line(tip-Vector2(.0,5.),tip+Vector2(.0,4.),Color(crest,.931),1.)
		if glass>.0:_star(tip,3.224+glass*2.52,Color(crest,glass))
		_star(end,3.7+3.14*haste,Color(MILK,b))
	if b<.02:return
	for j in cap:
		var x=-9.+(j-(cap-1)*.5)*17.11
		var p=Vector2(x,62.-absf(x+9.)*.182)
		var tint=glass0 if j<cap-damage else Color(ROSE,.33)
		var level=clampf(carry*cap-j,.0,1.)
		var m=1. if j<cap-damage else .267+.63*level
		_crystal(p,18.71*b,6.311*b,-PI*.5,tint,m)
		if level>.0 and j>=cap-damage:_line(p,p-Vector2(.0,level*17.),Color(MILK,level),4.)
		if j<cap-damage and j==cap-damage-1 and haste>.05:_star(p-Vector2(.0,12.),5.36*haste,MILK)
	for side in [-1.,1.]:
		var v=Vector2(-9.+side*(cap*8.61+.7),51.-cap*1.14)
		_line(v,v+Vector2(side*43.,-7.93),Color(GOLD,.798),.788)
	if not calm and (blink>.0 or skim):
		var turn=(1.-blink) if blink>.0 else fuel
		var x=-126.+248.*turn
		var pos=Vector2(x,.0)
		var flash=.18*glass+.55*blink
		_shape(Color(GLASS,flash*.394),[pos+Vector2(-16.,25.),pos+Vector2(19.,-67.),pos+Vector2(29.,-65.)])
		_star(pos+Vector2(21.,-53.),6.93+9.*flash,Color(MILK,.51+flash*.47),.01)
	if blink>.0 and not calm:
		for j in 9:
			var p=Vector2(-12.,-14.)
			var dir=Vector2.from_angle(-PI+PI*j/8.)
			p+=dir*(64.+28.*(1.-blink))
			_line(p,p+dir*(14.31*blink),Color(crest,.814*blink),.896)
			if j%2:_star(p,4.718*blink,Color(MILK,.906*blink))

func _draw():
	if not active or extent<.02:return
	_clockface()

