extends RefCounted
# Keep type separate from the scene materials. All cuts share measured baselines,
# but the title, journal line and dialogue use distinct faces and letter spacing.
const ROLL="res://episodes/orbit/fonts/ChakraPetch-Medium.ttf"
const RUN="res://episodes/orbit/fonts/ChakraPetch-BoldItalic.ttf"
const A=["", "ffcd78","ffb9d1","ff3951","fbdfab","f8d395","85f1ff","ff463c","ffe6ad","89dece"]
const BASE=["", "2a1716","371929","170819","301a0a","290f1d","041e36","20070a","162031","041215"]
const SPACE=[0,8,6,1,5,9,4,12,13,4]
const TITLES=[0,45,42,54,41,47,43,45,42,40]
const HEAD=["", "STZhongsong","DengXian","Microsoft YaHei UI","KaiTi","SimSun","Microsoft YaHei UI","SimSun","FangSong","DengXian"]
static var _fonts:={}
static var _feather:GradientTexture2D

static func face(look:int,section:String="body")->Font:
	var index:=section+str(look)
	if _fonts.has(index):return _fonts[index]
	var serif:=look in [1,4,5,7,8]
	var base:=SystemFont.new()
	var spacing:=0
	var first:String=HEAD[look]
	if section=="number":
		if look in [3,6]:
			var file:=FontFile.new()
			file.data=FileAccess.get_file_as_bytes(RUN if look==3 else ROLL)
			if not file.data.is_empty():
				_fonts[index]=file
				return file
		first="Bodoni MT" if look in [1,5,8] else "Consolas" if look in [7,9] else "Georgia"
		spacing=3
	elif section=="name":
		spacing=SPACE[look]
		base.font_weight=800 if look in [3,6] else (600 if look in [1,4,5] else 450)
	elif section=="goal":
		if look in [5,8]:first="STZhongsong"
		spacing=[0,2,1,1,1,3,1,3,3,2][look]
		base.font_weight=650 if look in [3,6,9] else 600
	elif section=="body":
		if look in [1,7]:first="STZhongsong"
		if look in [4,5,8]:first="Noto Serif SC"
		if look in [2,9]:first="DengXian"
		spacing=1 if look in [4,5,7,8] else 0
		base.font_weight=550
	if section=="number":base.font_names=PackedStringArray([first,"Georgia","Times New Roman","Consolas"])
	elif serif:base.font_names=PackedStringArray([first,"Noto Serif SC","Noto Serif CJK SC","STZhongsong","SimSun","Microsoft YaHei UI"])
	else:base.font_names=PackedStringArray([first,"Microsoft YaHei UI","Noto Sans CJK SC","SimHei"])
	var t:=FontVariation.new()
	t.base_font=base
	t.spacing_glyph=spacing
	t.variation_embolden=.32 if section=="name" and look==3 else .08 if serif else .0
	if section=="goal" and look in [5,8]:t.variation_embolden=.24
	if section=="name" and look==3:t.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.168,1.),Vector2.ZERO)
	_fonts[index]=t
	return t

static func mist(c:Control,at:Vector2,span:Vector2,col:Color):
	if _feather==null:
		_feather=GradientTexture2D.new()
		var ramp:=Gradient.new()
		ramp.offsets=PackedFloat32Array([0.,.28,.48,.69,.88,1.])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.88),Color(1,1,1,.62),Color(1,1,1,.32),Color(1,1,1,.061),Color.TRANSPARENT])
		_feather.fill=GradientTexture2D.FILL_RADIAL
		_feather.fill_from=Vector2(.5,.5)
		_feather.fill_to=Vector2(1.,.5)
		_feather.width=256
		_feather.height=88
		_feather.gradient=ramp
	if span.x>0 and span.y>0 and col.a>.001:c.draw_texture_rect(_feather,Rect2(at-span*.5,span),false,col)

static func rule(c:Control,p:Vector2,q:Vector2,ink:Color,pixels:=1.):
	if (q-p).length_squared()<.1:return
	c.draw_line(p+Vector2.DOWN,q+Vector2.DOWN,Color(.05,.022,.071,.46*ink.a),pixels+.55,true)
	c.draw_line(p,q,ink,pixels,true)

static func signet(c:Control,look:int,p:Vector2,r:float,k:float,t:float,a:float):
	if k<=.001 or a<=.001 or r*k<.63:return
	var col:=Color(A[look],a)
	match look:
		1:
			# Registration marks.
			for i in 5:
				var dot:=p+Vector2(-r*.18,(i-2)*r*.59)
				rule(c,dot,dot+Vector2(r*(.63 if i==2 else .35)*k,0.),col,2.65)
		2:
			for i in 5:
				c.draw_set_transform(p+Vector2(0.,-6.*(1.-k)),1.257*i+.65*k-.12*sin(t*2.),Vector2(.59,1.))
				c.draw_circle(Vector2(0.,.405*r),r*k*.457,col,true,-1.,true)
			c.draw_set_transform(Vector2.ZERO)
			c.draw_circle(p,r*.19,Color(1.,.97,.76,a),true,-1.,true)
		3:
			var v:=r*k
			c.draw_colored_polygon([p-Vector2(v*.76,-v),p+Vector2(.38*v,-1.3*v),p+Vector2(.55*v,-.67*v),p+Vector2(v,-v*.92),p-Vector2(.24*v,-1.1*v)],col)
		4:
			for i in 3:
				c.draw_set_transform(p+Vector2(-.27*r+i*.34*r,(1-i)*r*.515),-.63+i*1.23+.19*sin(t*2.),Vector2(.43,1.))
				c.draw_circle(Vector2.ZERO,r*k*.72,Color("c3f2a7",a),true,-1.,true)
			c.draw_set_transform(Vector2.ZERO)
		5:
			for i in [-1.,1.]:
				var top:=p-Vector2(0.,r*k*1.14)
				var wing:=p+Vector2(r*.49*i,0.)
				rule(c,top,wing,col,1.31)
				rule(c,wing,p+Vector2(0.,r*1.14*k),col,1.31)
			rule(c,p-Vector2(0.,r*.51*k),p+Vector2(0.,r*.51*k),Color("cff5ff",a),1.75)
		6:
			for j in 3:
				var st:=2.*PI*j/3.-t*.73
				c.draw_arc(p,r*.83,st,st+1.65*k,16,col,1.47,true)
				rule(c,p+Vector2.from_angle(st)*r*.67,p+Vector2.from_angle(st)*r*1.12,col,1.65)
			c.draw_circle(p,r*.21,Color(Color.WHITE,a),true,-1.,true)
		7:
			c.draw_arc(p,r*.85,.0,TAU*k,35,Color("fff5e9",.72*a),1.,true)
			for i in [-1.,1.]:
				rule(c,p+Vector2(i*r*.55,0.),p+Vector2(r*1.32*i,0.),col,1.5)
				rule(c,p+Vector2(0.,i*r*.55),p+Vector2(0.,i*r*1.32),col,1.5)
			c.draw_circle(p,r*.29,col,true,-1.,true)
		8:
			for j in [1.,-1.]:
				var length:=r*(1.1+.17*sin(t*2.3))
				rule(c,p+Vector2(r*.16*j,0.),p+Vector2(length*j*k,0.),col,1.25)
				rule(c,p+Vector2(0.,r*.19*j),p+Vector2(0.,length*.74*j*k),col,1.)
			mist(c,p,Vector2(r*2.72,r*1.26),Color("fff8c0",a*.7))
		9:
			var pts:PackedVector2Array=[]
			for v in [Vector2(-1.5,0),Vector2(-.51,0),Vector2(-.26,.25),Vector2(.0,-1.),Vector2(.2,.69),Vector2(.41,.0),Vector2(1.15,0)]:pts.append(p+v*r*k)
			c.draw_polyline(pts,Color("eb6170",a),1.28,true)

# A title starts on the optical centre and settles into the corner. The lower
# dialogue and the action teach-in never occupy its path. Controls remain live.
static func entrance(c:Control,look:int,caption:String,sec:float,reduced:bool,compact:bool):
	var t:=3.5-sec
	var op:=smoothstep(.0,.21,t)*smoothstep(.0,.46,sec)
	if op<=.001:return
	var rise:=1. if reduced else smoothstep(.05,.48,t)
	var spun:=0. if reduced else t
	var lift:=0. if reduced or compact else 1.-smoothstep(.96,1.5,t)
	var alpha:=Color(Color.WHITE,op)
	var num:=face(look,"number")
	var chinese:=face(look,"name")
	var number:="ROLL   %02d"%look
	var fs:int=TITLES[look]
	var room:=c.size.x*.411
	while fs>21 and chinese.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>room:fs-=1
	var w:=chinese.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	var size_small:=17
	var cw:=num.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,size_small).x
	var z:=1.+lift*(.65+.31*rise)
	var accent:=Color(A[look],op)
	var p:=Vector2(maxf(48.,c.size.x*.042),maxf(71.,c.size.y*.084))
	var centre:=Vector2((c.size.x-w*z)*.5,c.size.y*(.224 if look in [1,2,4,5] else .261))
	if look==3:
		centre.x+=c.size.x*.073
		centre.y=c.size.y*.138
	if look==8:centre.y-=c.size.y*.019
	p=p.lerp(centre,lift)
	p+=Vector2((rise-1.)*19.,(1.-rise)*16.)
	var aura:=Vector2(w*.5,18.)*z
	mist(c,p+aura,Vector2(maxf(w,150.)*2.08,196.)*z,Color(BASE[look],op*(.27+.16*lift)))
	c.draw_set_transform(p.round(),0.,Vector2.ONE*z)
	var line_w:=maxf(cw,w-SPACE[look])
	var show:=1. if reduced else smoothstep(.0,.36,t)
	var rest:=Vector2(.0,fs+12.)
	var start:=Vector2((line_w-cw)*.5*lift,0.)
	if look==6:start.x+=10.*(1.-lift)
	if look==3:
		rule(c,rest+Vector2(-8.,-2.),rest+Vector2(line_w*show,-11.),Color("ba133b",op),9.)
	elif look==7:
		for n in 14:
			var x:=n*line_w/13.
			if x<show*line_w:rule(c,Vector2(x,9.),Vector2(x,9.-(5. if n%4==0 else 2.)),accent)
	else:
		var offset:=.5*(1.-show) if look==5 else .0
		rule(c,Vector2(offset*line_w,10),Vector2((show+offset)*line_w,10),accent,1.38 if look in [1,6] else .9)
	c.letters(num,number,start,size_small,Color(A[look],op))
	var feed:=.0
	for i in caption.length():
		var k:=1. if reduced else smoothstep(.064,.354,t-.045*i)
		var x:=(1.-k)*(-28. if look==3 else 0.)
		var y:=(1.-k)*(11. if look in [2,4,8] else -5.)
		var ch:=caption[i]
		c.letters(chinese,ch,rest+Vector2(feed+x,y),fs,Color(alpha,k*op))
		feed=chinese.get_string_size(caption.left(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	c.draw_set_transform(Vector2.ZERO)
	signet(c,look,p+Vector2(-15.,11. if look!=3 else 26.)*z,8.5*z,show,spun,op)
