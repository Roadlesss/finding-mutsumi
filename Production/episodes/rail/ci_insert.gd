extends RefCounted
# The shutter is two moving film gates. UVs follow the original 16:9 art;
# neither cutting the seam nor opening the gates stretches a face.
const BOOK=preload("res://wording.gd")
const WARM=Color("ffcc64")
const COOL=Color("72fff2")
const CHALK=Color("fff5d8")
const INK=Color("100919")
const CRIMSON=Color("c50835")
const DARK=Color("09273b")
var stamp:SystemFont
var heads:SystemFont
var hits:=[]
var row:=0

# A number is a receipt for one impact. Keep it alive across early inputs.
func record(f):
	row=(row+1)%2
	hits.append({"time":.0,"amount":absi(f.g.tag_amount),"guard":f.guard,"role":f.role,
		"at":f.at,"row":row,"reduced":f.g.reduced,"scraped":f.scraped,"breached":f.breached,
		"critical":f.critical,"duet":f.duet,"is_close":f.is_close})

func tick(dt:float):
	for i in range(hits.size()-1,-1,-1):
		hits[i].time+=dt
		if hits[i].time>.434:hits.remove_at(i)

func _letters():
	if stamp:return
	stamp=SystemFont.new()
	stamp.font_names=PackedStringArray(["Arial Black","Segoe UI Black","Impact","Microsoft YaHei UI"])
	stamp.font_weight=900
	stamp.font_italic=true
	heads=SystemFont.new()
	heads.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	heads.font_weight=900

func _word(id:String,otherwise:="")->String:
	return BOOK.text(id) if BOOK._bank.has(id) else otherwise

func _cut(h,x:float,y:float,w:float,copy:String,px:int,face:Font,color:Color,ink:Color):
	if copy=="":return
	var width:float=face.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var size:=mini(px,floori(px*w/maxf(width,1.)))
	for k in [3,2,1]:
		var rise:float=k*size*.036
		h.draw_string_outline(face,Vector2(x+rise,y+rise),copy,HORIZONTAL_ALIGNMENT_CENTER,w,size,maxi(3,roundi(size*.111)),Color(INK,color.a))
	h.draw_string_outline(face,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_CENTER,w,size,maxi(2,roundi(size*.063)),Color(ink,color.a))
	h.draw_string(face,Vector2(x,y),copy,HORIZONTAL_ALIGNMENT_CENTER,w,size,color)

func _picture(h,image:Texture2D,poly:PackedVector2Array,focus:Vector2,eyes:Vector2,zoom:float):
	if not image:return
	var uv:=PackedVector2Array()
	var ratio:float=image.get_width()/float(image.get_height())
	var image_h:=zoom
	for pt in poly:
		var span:=pt-focus
		image_h=maxf(image_h,absf(span.x)/(ratio*(eyes.x if span.x<0. else 1.-eyes.x)))
		image_h=maxf(image_h,absf(span.y)/(eyes.y if span.y<0. else 1.-eyes.y))
	for pt in poly:
		uv.append(eyes+(pt-focus)/Vector2(image_h*ratio,image_h))
	h.draw_colored_polygon(poly,Color.WHITE,uv,image)

func _pips(h,a:Vector2,b:Vector2,offset:Vector2,accent:Color,flash:float,far:bool):
	var axis:=a.direction_to(b)
	var normal:=offset.normalized()
	h.draw_line(a+offset*.53,b+offset*.53,INK,offset.length()+9.,true)
	h.draw_line(a+offset*.13,b+offset*.13,accent,4.7,true)
	h.draw_line(a+offset*.91,b+offset*.91,Color(WARM,.84),1.5,true)
	var span:=a.distance_to(b)
	for j in ceili(span/39.):
		var p:=a+offset*.518+axis*fposmod(j*39.+flash*(298. if far else -311.),span)
		h.draw_line(p,p+axis*21.,Color(CHALK,.82 if j%5==0 else .38),6.,false)
		if j%7==0:h._glint(p+normal*10.,8.+4.*cos(j*2.496+flash*6.761),accent)

func _portraits(f,h):
	var u:=clampf(f.age/f.cut_time,.0,1.)
	var reduce:bool=f.g.reduced
	var open:=smoothstep(.0,.174,u)*(1.-smoothstep(.809,1.,u))
	if open<.008:return
	var view:=Rect2(-h.origin/h.unit,h.size/h.unit)
	var size:Vector2=view.size
	var p:Vector2=view.get_center()
	h._world()
	h.draw_rect(view,Color(.034,.009,.058,.785*open))
	var team:bool=f.duet and f.portraits.has("umiri") and f.portraits.has("nyamu")
	var camber:=.0 if reduce else lerpf(-.049,.04,u)
	var slide:=.0 if reduce else (1.-open)*size.x*.19
	var sweep:=.421 if reduce else u
	var height:float=minf(size.x*.388,642.)*(.895 if team else .816)*open
	var width:float=size.x+288.
	var x0:=p.x-.5*width
	var x1:=p.x+.5*width
	var top:float=p.y-height*.5-23.
	var bottom:float=p.y+height*.5-23.
	var slope:float=(-.063 if team else -.088 if not f.role else .066)+camber
	var lip:float=width*.5*slope
	var a:=Vector2(x0,top-lip)
	var b:=Vector2(x1,top+lip)
	var c:=Vector2(x1,bottom+lip)
	var d:=Vector2(x0,bottom-lip)
	var edge:Color=COOL if f.role else WARM
	# Ragged racing strokes emerge from the edges of the shutter, never
	# across the eyes. Ticks travel at different speeds on the two strips.
	for j in 61:
		var up:=j%2==0
		var dir:=1. if up else -1.
		var x:=x0+fposmod(j*57.23+dir*sweep*747.,width)
		var y:float=(top if up else bottom)+(x-p.x)*slope-dir*(31.+fmod(j*51.93,175.))
		var movement:=Vector2(dir*(119.+fmod(j*111.43,540.)),.0)
		movement.y=slope*movement.x-dir*17.
		var point:=Vector2(x,y)
		var accent:Color=CHALK if j%9==0 else edge if j%3==0 else Color("e53a42")
		h.draw_colored_polygon(PackedVector2Array([point,point+movement,point+Vector2(.0,dir*(.9+fmod(3.133*j,12.)))]),Color(accent,.63*open))
	if team:
		var mx:=p.x+(sweep-.5)*82.
		var m:=Vector2(mx+height*.252,top+(mx+height*.252-p.x)*slope)
		var n:=Vector2(mx-height*.252,bottom+(mx-height*.252-p.x)*slope)
		var mid:float=(top+bottom)*.5
		var scale:=minf(931.,size.x*.454)*(1.-sweep*.108)
		var left:=PackedVector2Array([a,m,n,d])
		var right:=PackedVector2Array([m,b,c,n])
		_picture(h,f.portraits.nyamu,left,Vector2(p.x-size.x*.217-slide,mid+12.),Vector2(.389,.469),scale)
		_picture(h,f.portraits.umiri,right,Vector2(p.x+size.x*.211+slide,mid-11.),Vector2(.662,.476),scale)
		h.draw_line(m,n,INK,30.,true)
		h.draw_line(m-Vector2(7,0),n-Vector2(7,0),CRIMSON,7.,true)
		h.draw_line(m+Vector2(7,0),n+Vector2(7,0),COOL,4.,true)
		h.draw_line(m,n,CHALK,3.4,true)
		var z:=m.lerp(n,fposmod(sweep*1.283,.99))
		h._glint(z,46.*open,CHALK)
		_pips(h,a,b,Vector2(0,-27.),WARM,sweep,true)
		_pips(h,d,c,Vector2(0,27.),COOL,sweep,false)
	else:
		var eyes:=Vector2(.662,.476) if f.role else Vector2(.389,.469)
		var x:float=p.x+(.12 if f.role else -.129)*size.x+(1. if f.role else -1.)*slide
		_picture(h,f.tex,PackedVector2Array([a,b,c,d]),Vector2(x,p.y-26.),eyes,.737*size.x*(1.-.132*sweep))
		_pips(h,a,b,Vector2(0,-24.),edge,sweep,true)
		_pips(h,d,c,Vector2(0,24.),edge,sweep,false)
	var scale:=minf(1.,size.x/1480.)*(.73+.271*open)
	var origin:=Vector2(800.,bottom+25.) if team else Vector2(459. if f.role else 1160.,bottom-7.)
	h._world(Transform2D(-.102,Vector2.ONE*scale,.0,origin))
	var title:=_word("3.encore","ENCORE") if team else _word("3.critical")
	var tint:=Color(WARM if team else edge,open)
	if title!="":
		var width2:=679. if team else 425.
		_cut(h,-width2*.5,42.,width2,title,108 if team else 88,heads if title!="ENCORE" else stamp,tint,CRIMSON if team else INK)
	if team:
		h.draw_line(Vector2(-305.,70.),Vector2(318.,59.),Color(CHALK,open),3.1,true)
		h.draw_line(Vector2(-305.,78.),Vector2(225.,71.),Color(CRIMSON,open),5.,true)
	h._world()

# Conductor's cadence. Two halves of the reel converge on an illuminated
# downbeat. The playing card and the target remain in the same 3D shot.
func beat(f,h):
	_letters()
	var now:float=f.pulse_at
	var start:=smoothstep(.0,.161,now)
	var tempo:=clampf(now/f.PICKUP,.0,1.)
	var head:=1.-smoothstep(.015,.287,absf(now-f.ACCENT))
	var view:=Rect2(-h.origin/h.unit,h.size/h.unit)
	var k:=view.get_center()+Vector2(.0,31.)
	h._world()
	h.draw_rect(view,Color(.035,.012,.054,.46*start))
	var intensity:float=.07 if f.g.reduced else head
	for j in 2:
		var dir:=1. if j else -1.
		var p:=k+Vector2(dir*(141.+(1.-tempo)*487.),-dir*(1.-tempo)*59.)
		var edge:=k+Vector2(dir*(view.size.x*.57),-dir*106.)
		h.draw_line(edge,p,INK,24.,true)
		h.draw_line(edge,p,CRIMSON if j else DARK,14.,true)
		h.draw_line(edge-Vector2(.0,9.),p-Vector2(.0,9.),WARM,1.6,true)
		var tangent:=edge.direction_to(p)
		for n in 15:
			var step:=fposmod(float(n)/15.+now*.83,1.)
			var notch:=edge.lerp(p,step)
			h.draw_line(notch,notch+tangent*6.,Color(CHALK,.61),3.,false)
		h._glint(p,15.+intensity*27.,WARM)
	var ready:bool=now+.000001>=f.PICKUP
	var scale:=.912+.088*start
	h._world(Transform2D(.0,Vector2.ONE*scale,.0,k))
	var z:=Vector2.ZERO
	var ring:float=lerpf(254.,154.,tempo) if not ready else lerpf(154.,84.,clampf((now-f.PICKUP)/(f.END_BEAT-f.PICKUP),.0,1.))
	h.draw_circle(z,163.,Color(INK,.91*start),true,-1.,true)
	h.draw_circle(z,75.,Color(CRIMSON if ready else DARK,.91*start),true,-1.,true)
	h.draw_arc(z,119.,.0,TAU,108,Color(WARM,(.43 if ready else .151)*start),70.,true)
	for r in [84.,154.]:
		h.draw_arc(z,r,.0,TAU,112,Color(WARM,.26*start),10.,true)
		h.draw_arc(z,r,.0,TAU,112,Color(WARM,start),3.,true)
	for n in 48:
		var dir:=Vector2.from_angle(n*TAU/48.)
		h.draw_line(dir*151.,dir*(132. if n%4==0 else 146.),Color(CHALK,.9 if n%4==0 else .46),1.7,true)
	h.draw_arc(z,119.,.0,TAU,112,Color(WARM,.74+.26*intensity),5.,true)
	var tint:Color=CHALK if ready else COOL
	for width in [22.,14.,7.,3.]:
		h.draw_arc(z,ring,.0,TAU,144,Color(tint,start*(.12 if width>12. else .48 if width>6. else 1.)),width,true)
	for n in 4:
		var dir:=Vector2.from_angle(n*PI*.5+(.0 if f.g.reduced else now*.61))
		h._glint(dir*ring,9.+13.*intensity,tint)
	_cut(h,-66.,18.,132.,f.g.key("jump"),50,heads,Color(CHALK,start),INK)
	_cut(h,-244.,-211.,488.,_word("3.encore","ENCORE"),68,heads,Color(WARM,start),CRIMSON)
	h._world()

func salute(f,h):
	# Thin foil folds catch the house lights in the wings. Keep the central
	# faces and title free of confetti.
	var t:float=f.age
	var life:=smoothstep(.025,.174,t)*(1.-smoothstep(1.041,1.399,t))
	if life<.01:return
	h._world()
	var view:=Rect2(-h.origin/h.unit,h.size/h.unit)
	for i in (16 if f.g.reduced else 67):
		var side:=1. if i%2 else -1.
		var edge:=view.get_center().x+side*view.size.x*(.292+.208*fposmod(float(i)*.75487,1.))
		var seed:=fposmod(float(i)*.61803,1.)
		var ray:=Vector2.from_angle(i*1.91+t*(1.492+seed*5.83))
		var at:=Vector2(edge-61.*side*sin(t*3.713+i*.488),view.end.y-(t*1.68-t*t*.815)*view.size.y*(.7+seed*.93))
		var half_length:=ray*(5.+8.*seed)
		var width:=ray.orthogonal()*(1.7+1.529*sin(i*1.546+t*11.72))
		h._poly(PackedVector2Array([at-half_length,at+width,at+half_length,at-width]),Color(CHALK if i%4==0 else WARM,.871*life))
		if i%9==0:h._glint(at,7.+7.*seed,Color(CHALK,life))

func impact(f,h,t:float):
	var amount:int=f.amount
	var guard:bool=amount==0 and f.guard>0
	if guard:amount=f.guard
	var hot:bool=f.is_close or f.duet or f.breached or f.critical
	var tint:Color=COOL if guard or f.role or f.scraped else WARM
	var anchor:Vector2=f.at
	var life:=1.-smoothstep(.246,.434,t)
	var p:=clampf(t/.434,.0,1.)
	var e:=1.-smoothstep(.0,.153,t)
	var reduce:bool=f.reduced
	if not reduce and t<=.171:
		for j in 27:
			var a:=2.39996*float(j)
			var ray:=Vector2.from_angle(a)
			var perp:=Vector2(-ray.y,ray.x)
			var offset:=fmod(j*131.82,252.)
			var pos:=anchor+ray*(138.+offset+(1.-e)*367.)
			var edge:=pos+ray*(153.+123.*sin(j*.719))
			h.draw_colored_polygon(PackedVector2Array([pos,edge+perp*(2.23 if j%3 else 4.45),edge]),Color(tint if j%2 else CHALK,.73*e))
	if amount<1:return
	var side:=1. if anchor.x<800. else -1.
	if absf(anchor.x-800.)<101.:side=-1. if f.row==1 else 1.
	var point:=Vector2(clampf(anchor.x+side*(173.+p*185.),203.,1397.),clampf(anchor.y+21.-128.*sin(PI*p*.65),192.,517.))
	if guard:point=Vector2(1005.+p*113.,383.-89.*p)
	if reduce:point=Vector2(clampf(anchor.x+side*237.,184.,1416.),285.)
	var kick:=.0 if reduce else .213*sin(minf(1.,t*9.72)*PI)
	var scale:=.76+kick+.041*e+(.132 if hot else .0)
	h._world(Transform2D(-.222+.047*p,Vector2.ONE*scale,.0,point))
	var width:=172. if amount>9 else 135.
	if hot:
		for j in 11:
			var dir:=Vector2.from_angle(j*TAU/11.+.38)
			var normal:=Vector2(-dir.y,dir.x)
			var tip:=dir*Vector2(117.,82.)*(1.+.381*sin(j*3.771))
			var ink:=Color(CRIMSON if j%3 else INK,life*.949)
			h.draw_colored_polygon(PackedVector2Array([normal*49.,tip,-normal*57.]),ink)
	var text:=("+" if guard else "−")+str(amount)
	_cut(h,-width,48.,2.*width,text,132 if not hot else 139,stamp,Color(CHALK,life),DARK if guard or f.scraped else CRIMSON)
	if hot:
		var note:=_word("3.breakthrough") if f.breached else _word("3.critical") if f.critical else ""
		_cut(h,-160.,-61.,320.,note,46,heads,Color(tint,life),INK)
	h._glint(Vector2(width*.731,-38.),14.+26.*e,Color(tint,life))
	h._world()

func paint(f,h):
	_letters()
	if f.age<f.cut_time and f.tex!=null:
		_portraits(f,h)
		if f.bravo:salute(f,h)
		return
	if f.bravo:salute(f,h)
	for snapshot in hits:impact(snapshot,h,snapshot.time)
	if f.act.exposure>.03 and not f.g.reduced:
		h._world()
		h.draw_rect(Rect2(-h.origin/h.unit,h.size/h.unit),Color(.816,.968,1.,f.act.exposure*.221))
