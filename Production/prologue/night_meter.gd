extends RefCounted

static func _edge(c,start:Vector2,axis:Vector2,tint:Color,w:float):
	c.draw_line(start,start+axis,tint,w,true)

static func _bar(c,start:Vector2,length:float,fill:float,unit:float,tint:Color,bands:int):
	var step=length/float(bands)
	for i in bands:
		var n=clampf(fill*bands-i,.0,1.)
		var p=start+Vector2(step*i,.0)
		var span=Vector2(step-1.66*unit,.0)
		_edge(c,p,span,Color(.004,.009,.018,.51),4.61*unit)
		_edge(c,p,span,Color(tint,.18+.677*n),2.11*unit)

static func death(q,c,dim:Vector2):
	var tape=q.tape
	var t:float=q.caught
	if t>=tape.RESTORE or (t>=tape.CLICK and t<tape.RUN):return
	var unit:=dim.y/1080.
	var font:Font=q.g.overlay.f
	var red:=Color("fa342a")
	var ice:=Color("b5f1fc")
	if t<tape.CLICK:
		var base:=Vector2(49.,1016.)*unit
		var points:=PackedVector2Array()
		for i in 184:
			var age:=t-.527-.471*(1.-i/183.)
			var amp:=.0
			if age<.0:
				var phase:=fposmod(age+.274,.483)
				amp=-7.*exp(-pow((phase-.142)/.018,2.))+29.*exp(-pow((phase-.174)/.013,2.))-14.*exp(-pow((phase-.198)/.016,2.))+6.*exp(-pow((phase-.237)/.037,2.))
			points.append(base+Vector2(i,-amp)*unit)
		c.draw_polyline(points,Color(red,.21),unit*6.,true)
		c.draw_polyline(points,red,unit*1.94,true)
		c.draw_circle(points[-1],2.78*unit,red)
		return
	var at:=Vector2(44.,65.)*unit
	for i in 2:
		var point:=at+Vector2.RIGHT*i*20.7*unit
		c.draw_colored_polygon(PackedVector2Array([point,point+Vector2(16.,-9.)*unit,point+Vector2(16.,9.)*unit]),ice)
	var tag:=str(preload("res://wording.gd")._bank.get("2.rew",""))
	var stamp:float=tape.counter
	var current:=int(stamp)
	var tc:="%02d:%02d:%02d:%02d"%[current/3600,(current/60)%60,current%60,int(fposmod(stamp,1.)*25.)]
	c.draw_string(font,at+Vector2(43.,7.)*unit,tag+("  " if tag!="" else "")+tc,HORIZONTAL_ALIGNMENT_LEFT,-1,int(unit*20.),ice)
	var scan:float=dim.y*fposmod(1.-(t-tape.RUN)*1.916,1.)
	_edge(c,Vector2(0.,scan),Vector2(dim.x,0.),Color(ice,.191),1.291*unit)

static func draw(q,c,dim:Vector2):
	if q.s.trapped or q.caught>=.0:return
	var game=q.g
	var font:Font=game.overlay.f
	var scale0=dim.y/1080.
	var tens=1.-q.s.pursuit.freeze/q.s.pursuit.charge_length()
	var cool=Color("c8ede7",.77)
	var warn=Color("ff745a",.94)
	var amber=Color("f3c987",.83)
	var base=Vector2(45.,64.)*scale0
	var shift:float=q.pulse*q.danger
	var stroke=maxf(.95,scale0*1.222)
	var red=Color(warn,.722+.196*cos(q.since*4.182))
	for side in [-1.,1.]:
		for sy in [-1.,1.]:
			var p=dim*.5+Vector2((dim.x*.5-29.*scale0)*side,(dim.y*.5-31.*scale0)*sy)
			var len0=18.+shift*3.
			_edge(c,p,Vector2(-len0*scale0*side,0),Color(cool,.453),stroke)
			_edge(c,p,Vector2(0,-len0*scale0*sy),Color(cool,.453),stroke)
	c.draw_circle(base,4.62*scale0,red,true,-1.,true)
	var rec:String=game.host.line("2.rec")
	var at=base+Vector2(14.,6.)*scale0
	if not rec.is_empty():
		c.draw_string(font,at,rec,HORIZONTAL_ALIGNMENT_LEFT,-1,int(18.*scale0),Color(cool,.814))
	var time=int(q.since)
	var tc="%02d:%02d:%02d"%[time/3600,(time/60)%60,time%60]
	c.draw_string(font,at+Vector2(48.,0)*scale0,tc,HORIZONTAL_ALIGNMENT_LEFT,-1,int(16.*scale0),Color(cool,.736))
	var panel=Vector2(47.,dim.y/scale0-68.)*scale0
	if q.locker_active:
		var breath=dim*Vector2(.5,.779)
		var show:bool=not q.auto_closet
		if show:
			var color0:Color=(warn if q.breath<.24 or q.need_charge>.12 else cool)
			var a=breath-Vector2(92.*scale0,0)
			_bar(c,a,184.*scale0,q.breath,scale0,color0,20)
			for i in 2:
				var x=(i*2-1)
				var r=6.*scale0
				var tip=breath+Vector2(102.*x*scale0,.0)
				_edge(c,tip,Vector2(.0,r),color0,stroke)
				_edge(c,tip,Vector2(.0,-r),color0,stroke)
			if q.need_charge>.0:
				c.draw_arc(breath-Vector2(0,14.*scale0),18.*scale0,-PI*.5,-PI*.5+TAU*clampf(q.need_charge/.714,.0,1.),24,warn,stroke,true)
		return
	var cap=panel+Vector2(25.,.0)*scale0
	var outline=Rect2(panel-Vector2(0.,4.51)*scale0,Vector2(14.,9.)*scale0)
	c.draw_rect(outline,cool,false,stroke,true)
	_edge(c,outline.position+Vector2(15.,2.)*scale0,Vector2(0,4.5)*scale0,cool,stroke)
	_bar(c,cap,118.*scale0,q.battery,scale0,cool if q.battery>.25 else warn,9)
	var bolt=panel+Vector2(6.,15.)*scale0
	var glow=warn if q.charging_wait>.0 else (amber if tens<.99 else cool)
	c.draw_polyline(PackedVector2Array([bolt+Vector2(3.,-6.)*scale0,bolt+Vector2(-3.,.0)*scale0,bolt+Vector2(3.,0.)*scale0,bolt+Vector2(-2.,6.)*scale0]),glow,stroke,true)
	_bar(c,cap+Vector2(0.,15.)*scale0,118.*scale0,tens,scale0,glow,18)
	if q.lungs<.997:
		var source=cap+Vector2(0.,-14.)*scale0
		var gas=(amber if q.lungs<.37 else cool)
		_bar(c,source,118.*scale0,q.lungs,scale0,gas,15)
		var at0=source-Vector2(18.,0.)*scale0
		c.draw_polyline(PackedVector2Array([at0+Vector2(-8.,0)*scale0,at0+Vector2(-2.,0)*scale0,at0+Vector2(1.,-5.)*scale0,at0+Vector2(3.,4.)*scale0,at0+Vector2(4.,0)*scale0,at0+Vector2(9.,0)*scale0]),gas,stroke,true)
