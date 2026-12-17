extends Control
const ART=preload("stars.gd")
const BOOK=preload("res://wording.gd")
const PALE=Color("fff6cc")
const CYAN=Color("74fff7")
const RED=Color("ff4664")
const AMBER=Color("ffc955")
const INK=Color("12132b")
var game:WeakRef
var hulls:=[]
var sky:Texture2D
var typeface:SystemFont
var space:=[]
func install(board):
	game=weakref(board)
	hulls=ART.fleet()
	typeface=SystemFont.new()
	typeface.font_names=PackedStringArray(["Microsoft YaHei UI","SimHei","Noto Sans CJK SC"])
	typeface.font_weight=700
	var rng:=RandomNumberGenerator.new()
	rng.seed=46731
	for j in 119:
		space.append(Vector3(rng.randf_range(.0,320.),rng.randf_range(21.,218.),rng.randf_range(.0,1.)))
	sky=_planet()
func _planet()->Texture2D:
	var img:=Image.create(320,240,false,Image.FORMAT_RGBA8)
	var coast:=Color("21317e")
	var dark:=Color("101735")
	var haze:=Color("203064")
	for y in 240:
		for x in 320:
			var i:=float(x)
			var j:=float(y)
			var z:=41.+i*.236+9.*sin(i*.042)+5.*sin(i*.184)
			var amount:=1.-smoothstep(7.,52.,absf(z-j))
			var tone:=dark.lerp(haze,smoothstep(.16,.86,j/240.))
			tone=tone.lerp(Color("473482"),floorf(amount*4.)*.164)
			var r:=Vector2(i-236.,j-124.).length()
			if r<71.:tone=tone.lerp(Color("3489b2"),1.-smoothstep(52.,71.,r))
			if r<53.:
				var value:=j+8.*sin(i*.024+.2)-sin(i*.127+j*.038)*3.
				var shade:=.52+.29*sin(value*.171)+.184*sin(value*.427)
				var lit:=clampf(.63+(236.-i)*.009+(124.-j)*.009,.17,1.)
				tone=coast.lerp(Color("4567b1"),floorf(shade*5.)*.181)*lit
				if r>50.:tone=Color("61cce8").lerp(tone,.19+.61*(1.-lit))
			var ring:=Vector2(i-236.,(j-124.+.273*(i-236.))*3.891).length()
			if (r>53. or j-124.>-.273*(i-236.)) and ring>68. and ring<91.:
				tone=Color("64a3be") if ring<70. or ring>87. else Color("36869e") if ring<79. else tone
			img.set_pixel(x,y,tone)
	return ImageTexture.create_from_image(img)
func _draw():
	if not game:return
	var q=game.get_ref()
	if not q:return
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*2.)
	draw_texture(sky,Vector2.ZERO)

	_stars(q.life)
	if q.mode==0:_attract(q)
	elif q.mode==2:_result(q)
	else:
		_swarm(q)
		_score(q)
		_tutorial(q)
func _stars(t:float):
	for p in space:
		var x:=fposmod(p.x-t*(9.+p.z*p.z*42.),320.)
		var pos:=Vector2(x,p.y).floor()
		var a:float=.39+p.z*.55
		var tone:=Color(PALE if p.z>.89 else CYAN,a)
		if p.z>.971:
			draw_rect(Rect2(pos-Vector2(1.,0.),Vector2(3.,1.)),tone)
			draw_rect(Rect2(pos-Vector2(.0,1.),Vector2(1.,3.)),tone)
		else:draw_rect(Rect2(pos,Vector2(2. if p.z>.751 else 1.,1.)),tone)
	for i in 53:
		var y:=213.-floorf(4.+2.*sin(float(i))+7.*sin(float(i)*2.413))
		var x:=floorf(fposmod(i*7.-t*29.,365.))
		draw_rect(Rect2(x,y,8.,222.-y),Color("182242"))
		draw_rect(Rect2(x,y,7.,1.),Color("473e80"))
func _text(label:String,x:float,y:float,w:float,size:int,tone:Color=PALE):
	var px:=size*2
	var span:=w*2.
	var width:=typeface.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1.,px).x
	if width>span:px=maxi(12,floori(px*span/width))
	var p:=Vector2(x,y).round()*2.
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	draw_string_outline(typeface,p+Vector2(1.,2.),label,HORIZONTAL_ALIGNMENT_CENTER,span,px,5,Color("0e122e"))
	draw_string(typeface,p,label,HORIZONTAL_ALIGNMENT_CENTER,span,px,tone)
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE*2.)
func _stripe(y:float,width:float):
	for i in range(3):
		var x:=160.-width*.5
		draw_rect(Rect2(x+i*5.,y+i*2.,width-10.*i,1.),[RED,AMBER,CYAN][i])
func _sprite(id:int,at:Vector2,k:=1.,shine:=0.):
	var tex:Texture2D=hulls[id]
	var size:=tex.get_size()*k
	draw_texture_rect(tex,Rect2((at-size*.5).round(),size),false,Color(1.+1.557*shine,1.+1.067*shine,1.+1.46*shine))
func _flame(x:float,y:float,len0:float,dir:=1):
	var size:=floorf(len0)
	dir=int(signf(dir))
	for j in 3:
		var length:=floorf(size*(1.-j*.29))
		var start:=x if dir==1 else x-length
		draw_rect(Rect2(floorf(start),floorf(y)-3+j,length,6-j*2),[Color("ce4f62"),AMBER,PALE][j])
func _pilot(p:Vector2,scale0:float,q):
	_flame(p.x-scale0*9.,p.y,(6.+3.*q.muzzle)*scale0,-1)
	_sprite(0,p,scale0,q.muzzle*.34)
	if q.mode!=0:
		draw_rect(Rect2((p-Vector2.ONE*1.5).floor(),Vector2(3.,3.)),INK)
		draw_rect(Rect2(p.floor(),Vector2.ONE),PALE)
# Immutable house scores. Slice a fresh podium around the personal best.
const HONOURS=[["UMIRIN","99990"],["RANA","88880"],["ANON","01200"]]
# Six 5x7 initials at 3x plus five score digits. Both columns keep their
# anchors when NYAMU displaces a name. The 10-pixel gap is before CRT scaling.
const NAME_X:=76
const SCORE_X:=191
const RANK_SCALE:=3
const MATRIX={
 "U":[17,17,17,17,17,17,14],"M":[17,27,21,21,17,17,17],"I":[31,4,4,4,4,4,31],
 "R":[30,17,17,30,20,18,17],"A":[14,17,17,31,17,17,17],"N":[17,25,25,21,19,19,17],
 "O":[14,17,17,17,17,17,14],"0":[14,17,19,21,25,17,14],"1":[4,12,4,4,4,4,14],
 "2":[14,17,1,2,4,8,31],"3":[30,1,1,14,1,1,30],"8":[14,17,17,14,17,17,14],
 "9":[14,17,17,15,1,1,14],"Y":[17,17,10,4,4,4,4],"4":[2,6,10,18,31,2,2],
 "5":[31,16,16,30,1,1,30],"6":[6,8,16,30,17,17,14],"7":[31,1,2,4,8,8,8]
}
func _pixels(label:String,x:int,y:int,d:int,tone:Color):
	for ch in label:
		var glyph:Array=MATRIX[ch]
		for j in 7:
			for k in 5:
				if glyph[j]&(16>>k):
					draw_rect(Rect2(x+k*d,y+j*d,d,d),tone)
		x+=d*6

static func podium(q)->Array:
	var rows:=HONOURS.duplicate()
	var rank:int=q.standing()
	if rank<3:
		rows.insert(rank,["NYAMU","%05d"%maxi(q.best,q.points)])
		rows.pop_back()
	return rows

func _names(q,top:int):
	var rows:=podium(q)
	for rank in rows.size():
		var ours:bool=rows[rank][0]=="NYAMU"
		var ink:Color=Color("8dff82") if ours else [AMBER,CYAN,Color("ff88a6")][rank]
		var y:=top+rank*30
		draw_rect(Rect2(34,y,252,26),Color("12395e") if ours else Color("0d1236eb"))
		draw_rect(Rect2(29,y+2,34,22),ink)
		draw_rect(Rect2(65,y+1,2,24),Color(ink,.7))
		_pixels(str(rank+1),41,y+6,2,INK)
		_pixels(rows[rank][0],NAME_X,y+3,RANK_SCALE,ink)
		_pixels(rows[rank][1],SCORE_X,y+3,RANK_SCALE,ink if ours else PALE)
		var glint:=fposmod(float(q.life)*.58-rank*.236,1.)
		draw_rect(Rect2(287,y+3,3,20),Color(ink,1.-smoothstep(.0,.56,glint)))
		if ours:
			for edge in [y,y+25]:
				draw_rect(Rect2(68,edge,218,1),ink)
				draw_rect(Rect2(68+floori(195.*glint),edge,23,1),PALE)
			for side in [0,1]:
				for k in 5:
					var p:=5-k
					var x:=19. if side==0 else 298.
					x+=(1.-2*side)*(k+floorf(1.49*cos(float(q.life)*5.)))
					draw_rect(Rect2(x,y+13-p,2,2*p),ink)

# Read labels anew on each redraw. Pause-menu rebinding can exchange two
# physical keys without a fresh boot or credit.
static func bindings(q,focused:bool)->PackedStringArray:
	var mode_keys:String=q.g.prompt_label("left")+"/"+q.g.prompt_label("right")
	var retry_keys:String=q.g.prompt_label("retry")+"/"+q.g.prompt_label("jump")
	return PackedStringArray([
		mode_keys+" "+BOOK.text("key.1.mode"),
		q.g.prompt_label("extra")+" "+BOOK.text("1.arcade_confirm"),
		retry_keys+" "+BOOK.text("1.cabinet_retry") if focused else "",
		q.g.prompt_label("alt_action")+" "+BOOK.text("key.1.leave") if focused else ""
	])

func _selector(q,top:int,done:bool):
	var focused:bool=done or q.selecting
	var line:=bindings(q,focused)
	draw_rect(Rect2(22,top,276,22),Color("08163a"))
	_text(line[0],23,top+16,89,12,AMBER)
	for i in 2:
		var selected:bool=q.endless==(i==1)
		var x:=114+i*92
		var ink:Color=CYAN if i==0 else AMBER
		if selected:
			draw_rect(Rect2(x,top+1,89,20),Color(ink,.27))
			draw_rect(Rect2(x,top+20,89,2),ink)
			for offset in [0,1,2]:
				draw_rect(Rect2(x+4+offset,top+7+offset,2,8-offset*2),ink)
		_text(BOOK.text("1.arcade_mode_timed" if i==0 else "1.arcade_mode_endless"),x+7,top+16,80,12,ink if selected else Color("a5b4d8"))
	var light:=CYAN.lerp(PALE,.5+.5*sin(float(q.life)*4.))
	if focused:
		draw_rect(Rect2(22,top+26,276,26),Color("08163a"))
		draw_rect(Rect2(22,top+26,88,26),Color(CYAN,.19))
		draw_rect(Rect2(22,top+49,88,3),light)
		draw_rect(Rect2(232,top+31,1,17),Color("365785"))
		_text(line[1],24,top+44,83,14,light)
		_text(line[2],113,top+44,116,13,AMBER)
		_text(line[3],236,top+44,59,13,PALE)
	else:
		draw_rect(Rect2(79,top+26,162,26),Color("08163a"))
		draw_rect(Rect2(79,top+49,162,2),light)
		_text(line[1],82,top+45,156,15,light)

func _honours(q):
	_stripe(13.,252.)
	_text(BOOK.text("1.cabinet"),.0,39.,320.,22,AMBER)
	_stripe(44.,266.)
	_names(q,51)
	_stripe(141.,252.)
	draw_rect(Rect2(54.,146.,212.,21.),Color("151334e1"))
	_text(BOOK.text("1.best")+"   %05d"%q.best,51.,162.,218.,14,PALE)
	for s in [-1.,1.]:_sprite(0,Vector2(160.+120.*s,157.),.84,.25)
	_selector(q,173,false)

func _attract(q):
	if q.selecting or fposmod(q.time,11.)<7.7 or q.select_age>.0:
		_honours(q)
		return
	for i in q.preview.size():_sprite(1+i%3,q.preview[i],1.)
	for j in 6:
		var p:Vector2=q.pilot+Vector2(21.+fposmod(j*27.+q.time*118.,179.),0.)
		draw_rect(Rect2(p.floor(),Vector2(7.,2.)),CYAN if j%2 else PALE)
	_pilot(q.pilot,1.612,q)
	_stripe(19.,235.)
	_text(BOOK.text("1.best")+"   %05d"%q.best,53.,41.,214.,12,PALE)
	_stripe(110.,276.)
	draw_rect(Rect2(0.,117.,320.,45.),Color("131a3dde"))
	_text(BOOK.text("1.cabinet"),13.,149.,294.,27,AMBER)
	_stripe(163.,276.)
	_selector(q,173,false)
func _swarm(q):
	if q.sweep_ready:
		var c:Color=RED if q.sweep_now else AMBER
		var y:=roundf(float(q.sweep_line))
		if q.sweep_now:
			draw_rect(Rect2(0.,y-5.,320.,10.),Color(RED,.822))
			draw_rect(Rect2(0.,y-2.,320.,4.),PALE)
		else:
			for j in range(22):
				draw_rect(Rect2(floorf(j*15.+fposmod(-q.life*61.,15.)),y,9.,1.),c)
			for side in [-1.,1.]:
				var dy:float=side*(3.+float(q.sweep_delay)*16.)
				draw_line(Vector2(2.,y+dy),Vector2(9.,y),c,2.)
	for q0 in q.craft:
		var p:Vector2=q0.p
		if q0.k==4:
			for i in [-1.,1.]:
				_flame(p.x+29.,p.y+12.*i,15.+4.*sin(q.life*17.+i))
			_sprite(4,p,2.,q0.heat)
			for obj in q.parts:
				if obj.hp>0:
					draw_line(p+Vector2(4.,obj.side*13.),obj.p,INK,4.)
					draw_line(p+Vector2(4.,obj.side*13.),obj.p,RED,2.)
					_sprite(3,obj.p,1.,obj.heat)
			draw_rect(Rect2((p-Vector2(26.,46.)).floor(),Vector2(52.,3.)),INK)
			draw_rect(Rect2((p-Vector2(25.,45.)).floor(),Vector2(roundf(50.*q0.hp/q.HULL),1.)),RED)
		else:_sprite(q0.k,p,1.,q0.heat)
	for b in q.bolts:
		var p:Vector2=b[0].floor()
		draw_rect(Rect2(p-Vector2(8.,1.),Vector2(9.,3.)),Color("f88352") if b[2] else Color("31d2f0"))
		draw_rect(Rect2(p-Vector2(7.,0.),Vector2(8.,1.)),PALE)
	for b in q.pulses:
		var p:Vector2=b[0].floor()
		var tone:=RED if b[2] else Color("ff783e")
		draw_rect(Rect2(p-Vector2(3.,2.),Vector2(7.,5.)),tone)
		draw_rect(Rect2(p-Vector2(2.,3.),Vector2(5.,7.)),tone)
		draw_rect(Rect2(p-Vector2(1.,1.),Vector2(3.,3.)),PALE if b[2] else AMBER)
	for item in q.trinkets:
		var p:Vector2=item[0].round()
		var tone:=AMBER if item[2] else CYAN
		for j in range(-5,6):
			var dx:=1 if abs(j)>1 else 3 if j else 6
			draw_rect(Rect2(p.x-dx,p.y+j,2*dx+1,1),tone)
		draw_rect(Rect2(p.x-1,p.y-1,3,3),PALE)
	for v in q.sparks:
		var p:Vector2=v[0]
		var scale1:=minf(1.,v[3]*3.)
		var tone:Color=v[2]
		draw_rect(Rect2(p.floor(),Vector2.ONE*ceilf(2.*scale1)),Color(tone,scale1))
	if q.lives>0:
		if q.grace>0.:
			var rad:=15.+1.7*cos(q.life*11.)
			draw_arc(q.pilot,rad,0.,TAU,16,CYAN if fposmod(q.life,.153)<.09 else Color("299cde"),1.)
		_pilot(q.pilot,1.,q)
	if q.damaged>.0:draw_rect(Rect2(0.,.0,320.,240.),Color(RED,.25*q.damaged))
func _score(q):
	draw_rect(Rect2(0.,0.,320.,24.),Color("0d1835"))
	draw_rect(Rect2(0.,24.,320.,1.),Color("614172"))
	_text(BOOK.text("1.score")+"  %05d"%q.points,11.,18.,107.,13,PALE)
	if q.round_endless:
		_text("∞  %02d"%q.wave,122.,19.,76.,15,AMBER.lerp(PALE,float(q.wing)))
		if q.wing>.0:
			for j in 24:
				var a:=float(j)*TAU/24.
				var d:=Vector2(cos(a),sin(a))*Vector2(1.,.62)
				var r:=20.+float(1.-q.wing)*235.
				draw_line(Vector2(160.,120.)+d*r,Vector2(160.,120.)+d*(r+47.),Color(CYAN,q.wing),2.)
	else:_text("%02d"%ceili(q.LIMIT-q.time),139.,19.,41.,15,AMBER if q.time<24. else RED)
	for i in 4:_sprite(0,Vector2(216.+23.*i,13.),1.,.0 if i<q.lives else -.568)
	draw_rect(Rect2(0.,25.,floorf(320.*(1.-q.time/q.LIMIT)),1.),AMBER)
	if q.chain>1:_text("× %02d"%q.chain,10.,42.,51.,11,AMBER)
	if q.power>.0:draw_rect(Rect2(0.,214.,roundf(320.*q.power/6.171),2.),CYAN)
func _tutorial(q):
	draw_rect(Rect2(0.,216.,320.,24.),Color("0e1435"))
	var move:=""
	for k in ["forward","left","back","right"]:move+=q.g.prompt_label(k)
	if (q.wave==1 and q.time<4.4) or (q.motion.is_zero_approx() and not q.shooting):
		_text(move+" "+BOOK.text("key.1.steer"),100.,232.,83.,11,CYAN)
		_text(q.g.prompt_label("jump")+" "+BOOK.text("key.1.fire"),185.,232.,62.,11,PALE)
	else:
		var rank:int=q.standing()
		if rank<3:
			var ink:=Color("8dff82").lerp(PALE,clampf(float(q.flare),.0,1.))
			draw_rect(Rect2(100.,219.,17.,17.),ink)
			_pixels(str(rank+1),104,220,2,INK)
			_pixels("NYAMU",120,220,2,ink)
		_text(BOOK.text("1.best")+"  %05d"%maxi(q.best,q.points),178.,232.,72.,10,CYAN)
	_text(q.g.prompt_label("alt_action")+" "+BOOK.text("key.1.leave"),249.,232.,61.,11,AMBER)

func _result(q):
	draw_rect(Rect2(0.,.0,320.,240.),Color("07082483"))
	_stripe(12.,265.)
	var title:String=BOOK.text("1.arcade_mode_endless")+"   ∞ %02d"%q.wave if q.round_endless else BOOK.text("1.cabinet_win" if q.won else "1.cabinet")
	_text(title,13.,36.,294.,19,AMBER if q.won or q.points>q.best_at_start else CYAN)
	var ink:=Color("8dff82") if q.points>q.best_at_start else PALE
	_text(BOOK.text("1.score")+"   %05d"%q.points,16.,57.,145.,14,ink)
	_text(BOOK.text("1.best")+"   %05d"%q.best,162.,57.,142.,14,AMBER)
	_stripe(63.,271.)
	_names(q,70)
	_stripe(162.,262.)
	_selector(q,172,true)
