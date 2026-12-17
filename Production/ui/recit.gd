extends RefCounted

# Decoration follows the speaking character, never the reticle or the control labels.
var mist:GradientTexture2D
var trail:GradientTexture2D

func _init():
	mist=_falloff(Color("071122"))
	trail=_falloff(Color.WHITE)
func _falloff(key:Color)->GradientTexture2D:
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.42,.69,.83,1.])
	g.colors=PackedColorArray([key,Color(key,.88),Color(key,.55),Color(key,.178),Color(key,0.)])
	var tex:=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1.,.5)
	tex.width=240
	tex.height=82
	tex.gradient=g
	return tex
func _haze(c:Control,p:Vector2,span:Vector2,col:Color,a:float,soft:=true):
	c.draw_texture_rect(mist if soft else trail,Rect2(p-span*.5,span),false,Color(col,a))
func _line(c:Control,p:Vector2,q:Vector2,col:Color,w:=1.,a:=1.):
	if (p-q).length_squared()<.03:return
	c.draw_line(p,q,Color(col,a),w,true)
func _diamond(c:Control,p:Vector2,d:Vector2,col:Color,a:float):
	var path:=PackedVector2Array([p-Vector2(0,d.y),p+Vector2(d.x,0),p+Vector2(0,d.y),p-Vector2(d.x,0),p-Vector2(0,d.y)])
	c.draw_polyline(path,Color(.063,.015,.084,a*.643),3.37,true)
	c.draw_polyline(path,Color(col,a),1.36,true)

func enter(c:Control,r:Rect2,a:float,speaker:Color,prefix:float):
	var game=c.game
	var id:int=game.chapter
	var night:bool=id==2 and game.live.school_lights and game.live.school_lights.blackout
	var steady:bool=game.controls.prefs.reduced
	var time:float=0. if steady else float(c.current[2])-c.remaining
	var k:=1. if steady else smoothstep(.0,.193,time)
	var u:=1. if steady else smoothstep(.065,.28,time)
	var p:=r.position+Vector2(5.,r.size.y*.5)
	var len:=clampf(r.size.x*.54,68.,232.)
	var leading:=p+Vector2(-3.,0)
	var base:=r.position+Vector2(17.,r.size.y-5.)
	var edge:=Vector2(r.size.x-35.,0.)
	# Shape the contrast only behind ink. The field falls completely to
	# zero before its edges, leaving the ground and horizon visible.
	_haze(c,r.get_center()+Vector2(0.,3.),r.size*Vector2(1.58,2.6),Color.WHITE,a*(.31 if id in [2,4,8] else .24))
	match id:
		1:
			# A single optical soundtrack tick slides into the film gate.
			var slim:=r.size.y*.33*k
			for i in [-1.,1.]:
				var dot:=p+Vector2(0.,i*slim)
				_line(c,dot,dot+Vector2(7.,0.),Color("ffe38c"),1.56,a)
				_line(c,dot,dot+Vector2(0.,-i*6.),Color("ffe38c"),1.73,a)
			for i in 3:
				_line(c,p+Vector2(-4.,(i-1)*6.-1.5),p+Vector2(-4.,(i-1)*6.+1.5),speaker,2.58,a*k)
		2:
			if night:
				var hr:float=game.live.school_lights.pulse*game.live.school_lights.danger
				var path:=PackedVector2Array()
				for v in [Vector2(-18,0),Vector2(-10,0),Vector2(-6,3),Vector2(-2,-6.-hr*7.),Vector2(1,5.+hr*2.),Vector2(4,0),Vector2(9,0)]:path.append(leading+v)
				c.draw_polyline(path,Color("d86871",a*.68),1.21,true)
			else:
				var flower:=leading+Vector2(1.,(1.-k)*-7.)
				for i in 5:
					c.draw_set_transform(flower,1.257*i-.28*(1.-k),Vector2(.54,1.))
					c.draw_circle(Vector2(0.,4.),4.02,Color("c45d7c",a*u),true,-1.,true)
				c.draw_set_transform(Vector2.ZERO)
				_line(c,base,base+Vector2(minf(len,prefix)*u,0),Color("ca6b86"),1.,a*.46)
		3:
			var off:=base-Vector2((1.-k)*9.,0.)
			var rise:=r.size.y-7.
			var point:=Vector2(minf(190.,prefix)*k,0)
			c.draw_colored_polygon([off-Vector2(11.,0.),off+Vector2(3.,-rise),off+Vector2(8.,-rise),off-Vector2(5.,0.)],Color("df1535",a))
			_line(c,off-Vector2(3.,0.),off+point,Color("f6cb79"),2.37,a*k)
			_line(c,off+point,off+point+Vector2(12.*k,-4.*k),Color.WHITE,2.28,a)
		4:
			var path:=PackedVector2Array()
			for i in 21:
				var f:=i*.05*k
				path.append(base+Vector2(f*len*.65,-10.*(1.-f)**4.0+sin(f*PI*1.6)*1.45))
			if k>.002:c.draw_polyline(path,Color("f8deb1",a*.73),1.23,true)
			for j in 3:
				c.draw_set_transform(base+Vector2(-2.+6.*j,-2.1*j),.6-.864*j+.05*sin(time*3.),Vector2(.38,.92))
				c.draw_circle(Vector2.ZERO,u*5.63,Color("bff3c0",a*.86),true,-1.,true)
			c.draw_set_transform(Vector2.ZERO)
		5:
			var hue:=Color("ffe1ae")
			var loc:=p+Vector2(.0,-7.*(1.-k))
			_diamond(c,loc,Vector2(5.7,11.),hue,a)
			_line(c,loc,loc+Vector2(0,9.),Color("90fff6"),1.3,a)
			var w:=maxf(44.,minf(len,prefix+14.))
			_line(c,base+Vector2(w*(1.-k),0.),base+Vector2(k*w,0.),hue,.96,a*.886)
			if u<1.:_haze(c,base+Vector2(u*w,0.),Vector2(36.,24.),hue,a*.83,false)
		6:
			var ice:=Color("98f6ff")
			var where:=leading-Vector2(6.,0.)
			var r0:=minf(23.,r.size.y*.35)
			_haze(c,where,Vector2(87.,81.),Color("1e91bd"),.421*a,false)
			for j in [-1.,1.]:
				var angle:=.415+(PI if j<0 else 0.)+.5*(1.-k)
				if k>.002:c.draw_arc(where,r0,angle,angle+2.22*k,17,Color(ice,a*.91),1.35,true)
			for i in 9:
				var s:=1.1+9.3*pow(sin(float(i)*1.21+time*11.4),2.)*cos((i-4.)*.3)*k
				var stem:=where+Vector2((i-4)*3.,0.)
				_line(c,stem-Vector2(0,s),stem+Vector2(0,s),ice if i%3 else Color.WHITE,1.8,a)
			var br:=base-Vector2(0,1.)
			var bar:=br+Vector2(clampf(prefix+12.,51.,115.)*k,0.)
			_line(c,br,bar,speaker,1.2,a*.86)
			for i in 5:
				var at:=bar+Vector2(5.+4.*i,0.)
				_line(c,at-Vector2(0,1.6),at+Vector2(0,.55),ice,1.4,a*(1.-i*.16)*u)
		7:
			var tint:=Color("ff6551")
			_line(c,base-Vector2(0,2.),base+Vector2(len*.64*k,-2.),tint,.93,a)
			for i in 7:
				var p1:=base-Vector2(11.,r.size.y*(.19+i*.111))
				_line(c,p1,p1+Vector2(6. if i==3 else 2.3,0.),tint,1.17,a*k)
		8:
			var v:=r.get_center()+Vector2(.0,r.size.y*.37)
			var ray:=minf(98.,edge.x*.223)*u
			for sign in [-1.,1.]:
				_line(c,v+Vector2(sign*5.,0.),v+Vector2(sign*(ray+5.),0.),Color("ffedc4"),.84,a*.66)
			_haze(c,v,Vector2(17.,7.),Color("fff1a4"),a*.696,false)
