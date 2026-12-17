extends RefCounted
# The permanent deck differs from the changing draw/hand/discard trays.
# Open it without stopping an in-flight hit or losing the previous input mode.
const T=preload("tickets.gd")
const REVIEW=preload("res://set/review.gd")
const LANDING=Vector2(135.,818.)
var opened:=false
var page:=0
var picked:=-1
var prize:=""
var center:=Vector2.ZERO
var reward_clock:=-1.
var anchor:=Vector2.ZERO
var active_key:int=0
var binding:=""
var capture_before:=false
var collecting:=false
var new_count:=-1
var loose:=[]
var loose_index:=-1
var sleeve:Array=[]
var serial:=0

func restore(d,saved):
	sleeve.clear()
	if saved is Array:
		for id in saved:
			if id is String and d.DATA.has(id) and not id in d.Route.DIRTY:sleeve.append(id)
			if sleeve.size()>=16:break
	serial=0

func detach(d,i:int):
	if i<0 or i>=d.deck.size():return
	sleeve.append(d.deck.pop_at(i))
	serial=sleeve.size()-1

func adjust(g,id:String):
	# The live hand, draw and discard piles are an immutable deal. During
	# a round the book only inspects them. Changes happen on the train.
	if g.phase=="fight":return
	if id in ["reserve_left","reserve_right"]:
		if sleeve.size()>1:
			serial=posmod(serial+(-1 if id=="reserve_left" else 1),sleeve.size())
			g.fx.sample("card_hover",-3.1,1.,"card-stock")
		return
	if id=="put_away" and picked>=0 and g.d.deck.size()>8:
		detach(g.d,picked)
		picked=-1
		page=mini(page,floori((g.d.deck.size()-1)/8.))
	elif id=="add_back" and not sleeve.is_empty() and g.d.deck.size()<15:
		g.d.deck.append(sleeve.pop_at(serial))
		serial=maxi(0,mini(serial,sleeve.size()-1))
		picked=g.d.deck.size()-1
		page=floori(float(picked)/8.)
	else:return
	g.fx.sample("card_draw",-2.3,1.,"card-stock")
	g.save(g.phase)
	g.hud.hits.clear()
	g.hud.queue_redraw()

func prepare():
	# Preserve custom bindings. Show the first genuinely vacant shortcut.
	var used:={}
	for k in InputMap.get_actions():
		if str(k).begins_with("ui_"):continue
		for e in InputMap.action_get_events(k):
			if e is InputEventKey:
				used[e.keycode]=1
				used[e.physical_keycode]=1
	active_key=0
	for k in [KEY_B,KEY_I,KEY_J,KEY_V,KEY_L]:
		if used.has(k):continue
		active_key=k
		break
	binding=OS.get_keycode_string(active_key) if active_key!=0 else ""

func title()->String:
	return T.option("key.3.pack",T.t("stack"))

func wants(e:InputEvent)->bool:
	return e is InputEventKey and e.pressed and not e.echo and active_key!=0 and not e.is_command_or_control_pressed() and (e.physical_keycode==active_key or (e.physical_keycode==0 and e.keycode==active_key))

func allow(g)->bool:
	if g.hearing.active or collecting:return false
	if g.phase in ["intro","walk","roof","safe"]:return g.grab_age<.0 and not g.lens
	return g.phase=="fight" and g.d.result==0 and g.held_slot<0 and g.staged.is_empty() and g.cooldown<=.0 and not g.fx.downbeat

func enter(g):
	if not allow(g) or opened:return
	opened=true
	picked=-1
	page=0
	capture_before=g.phase!="fight"
	g.host.capture(false)
	g.conductor.aim(-1)
	g.hud.hits.clear()
	g.fx.sample("card_fan",-4.,1.,"card-stock")
	g.hud.queue_redraw()
	REVIEW.mark("rail.pack.open",[g.phase,g.d.deck.size()])

func close(g):
	opened=false
	g.hud.hits.clear()
	g.hud.pointer=Vector2.INF
	g.fx.sample("card_hover",-5.,1.,"card-stock")
	g.host.capture(capture_before)
	g.hud.queue_redraw()
	REVIEW.mark("rail.pack.close",g.phase)

func command(g,e:InputEvent)->bool:
	if e is InputEventKey:
		if e.pressed and not e.echo:prepare()
		if wants(e):
			if opened:close(g)
			elif allow(g):enter(g)
			return true
	if not opened:return false
	if e is InputEventMouse:
		g.hud.pointer=e.position
		g.hud.queue_redraw()
	if e.is_action_pressed("lens"):
		close(g)
		return true
	var id:=""
	if e.is_action_pressed("action"):
		id=g.hud.at(e.position if e is InputEventMouse else g.hud.pointer)
	elif e.is_action_pressed("right"):
		id="more"
	elif e.is_action_pressed("left"):
		id="previous"
	if id=="back":close(g)
	elif id in ["previous","more"]:
		var next:=clampi(page+(-1 if id=="previous" else 1),0,floori((g.d.deck.size()-1)/8.))
		if page!=next:
			page=next
			picked=-1
			g.fx.sample("card_draw",-3.,1.,"card-stock")
	elif id in ["put_away","reserve_left","reserve_right","add_back"]:adjust(g,id)
	elif id.begins_with("owned"):
		picked=int(id.trim_prefix("owned"))
		g.fx.sample("card_hover",-5.,1.,"card-stock")
	return true

func draw(g,h):
	h.fade(.86)
	var d=g.d
	var count:int=d.deck.size()
	var copy:=title()+"   "+str(count)+" / 15"
	h.ribbon(copy,24.,h.GOLD,28,1075.)
	var selected:=picked
	for j in mini(8,count-page*8):
		var idx:=page*8+j
		var card:String=d.deck[idx]
		var rect:=Rect2(73.+j%4*235.,113.+floorf(j/4.)*318.,164.,290.)
		var hover:bool=rect.has_point(h.mouse)
		if hover:selected=idx
		if hover or idx==picked:rect.position.y-=9.
		h.card("owned"+str(idx),card,rect,0,false,false,hover or picked==idx)
		var sticker:int=d.inserts.get(card,-1)
		if sticker>=0:h._printed("×"+str(int(sticker/10.)),rect.end.x-40.,rect.position.y+54.,85.,19,h.GOLD)
	var text:=T.t("kw.deck_edit")
	if selected>=0 and selected<count:
		var id:String=d.deck[selected]
		text=d.DATA[id][0]+"  ·  "+str(d.cost(id))+"  "+T.t("power")
		h._printed(text,1037.,149.,460.,26,h.suit(d.category(id)))
		h._rule(d.DATA[id][2]+"   "+d.DATA[id][3],1037.,184.,460.)
	else:h._rule(text,1037.,122.,460.)
	h._rule(T.t("kw.stagger"),1037.,323.,460.)
	h._rule(T.t("kw.umiri_link"),1037.,479.,460.)
	h._rule(T.t("kw.low_cost"),1037.,650.,460.)
	if count>8:
		h.action("previous","‹",Rect2(295.,771.,73.,63.),h.GOLD,36,page>0)
		h.txt("%d / 2"%(page+1),386.,813.,88.,23,h.PALE)
		h.action("more","›",Rect2(493.,771.,73.,63.),h.GOLD,36,page<1)
	h.action("back",binding+"  "+T.t("3.back"),Rect2(675.,771.,278.,64.),h.GOLD,24)
	if g.phase!="fight":
		h.action("put_away","×  "+T.t("3.drop"),Rect2(52.,771.,226.,64.),h.ICE,19,count>8 and picked>=0)
		if not sleeve.is_empty():
			var name:String=d.DATA[sleeve[serial]][0]
			if sleeve.size()>1:
				h.action("reserve_left","‹",Rect2(1012.,770.,55.,62.),h.PALE,27)
				h.action("reserve_right","›",Rect2(1473.,770.,55.,62.),h.PALE,27)
			h.action("add_back","＋ "+T.t("3.add")+"  "+name,Rect2(1070.,770.,400.,62.),h.GOLD,19,count<15)
		if count<=8 and picked>=0:h._printed(T.t("3.deck_floor"),62.,866.,895.,18,h.GOLD)
		elif count>=15:h._printed(T.t("3.deck_full"),62.,866.,895.,18,h.GOLD)
		else:h._printed(T.t("3.deck_tip"),73.,867.,1441.,19,h.PALE)

func tab(g,h,compact:=false):
	var label:=binding+"  "+title()
	if compact:
		h.action("pack",label,Rect2(23.,804.,227.,56.),h.GOLD,19,g.cooldown<=.0)
	else:
		var point:=LANDING
		var bump:=0. if g.reduced else _bounce()
		var r:=Rect2(point-Vector2(99.,27.),Vector2(198.,54.)).grow(bump*5.)
		var ink:Color=h.GOLD
		h.FOILS.banner(h,"button_plaque",r)
		h._printed(label,r.position.x+12.,r.get_center().y+7.,r.size.x-24.,19,ink)
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:h.hits.append([r,"pack"])

func _bounce()->float:
	var s:=clampf((reward_clock-.639)*3.4,.0,1.)
	return sin(PI*s)

func receive(g,id:String,at:Vector2):
	if not g.d.DATA.has(id):return
	prize=id
	center=at
	anchor=LANDING
	reward_clock=.0
	collecting=true
	new_count=-1
	loose=g.d.GIFTS[g.step].duplicate() if g.phase=="loadout" else []
	loose_index=g.choice if not loose.is_empty() else -1
	g.fx.sample("card_play",-1.1,1.,"card-stock")
	REVIEW.mark("rail.prize.start",[prize,center])

func advance(g,dt:float):
	if reward_clock<.0:return
	reward_clock+=dt
	if collecting and reward_clock>=.642:
		collecting=false
		new_count=g.d.deck.size()
		g.fx.sample("card_shuffle",-3.4,1.,"card-stock")
		REVIEW.mark("rail.prize.arrive",[prize,new_count])
	if reward_clock>=1.314:
		reward_clock=-1.
		prize=""

func fly(g,h):
	if reward_clock<0. or prize=="":return
	if collecting:
		if not loose.is_empty() and reward_clock<.337:
			var retreat:=smoothstep(.0,.337,reward_clock)
			h.fade(.789*(1.-retreat))
			for i in loose.size():
				if i==loose_index:continue
				var at:=Vector2(211.5+294.*i,260.5)
				at.y+=37.*retreat
				var size:=Vector2(171.,303.)*(1.-.198*retreat)
				var face:Texture2D=h.FOILS.ink(h.FRAMES[g.d.category(loose[i])])
				var box:=Rect2(at-size*.5,size)
				# The paper and artwork have separate opacity controls. Close
				# the books on their long edges while dimming the real foil.
				if retreat<.354:h.card("",loose[i],box,0,true,true)
				var scale_x:=maxf(.017,1.-retreat)
				box.size.x*=scale_x
				box.position.x=at.x-box.size.x*.5
				h.draw_texture_rect(face,box,false,Color(1.,.847,.643,(1.-retreat)*smoothstep(.0,.391,retreat)))
		var q:=smoothstep(.123,.65,reward_clock)
		var pos:=center.lerp(anchor,q)
		if not g.reduced:pos.y-=159.*sin(PI*q)
		var size:=Vector2(169.,300.)*lerpf(1.,.157,q*q)
		var r:=Rect2(pos-size*.5,size)
		h.card("",prize,r,0,false,true,true)
		var flash:=sin(PI*smoothstep(.0,.244,reward_clock))
		if flash>.001 and not g.reduced:
			h.draw_rect(r,Color(1.,.783,.321,.314*flash))
			h._glint(pos+Vector2(size.x*(.5-reward_clock*4.1),-.353*size.y),16.+23.*flash,h.PALE)
		for i in 6:
			var path:=Vector2.from_angle(PI*i/3.+q*1.42)
			var dot:=pos+size*path*.51
			h._glint(dot,5.+10.*sin(PI*(1.-q)),h.PALE if i%2 else h.GOLD)
	else:
		var z:=1.-smoothstep(1.,1.314,reward_clock)
		h._printed("+  "+g.d.DATA[prize][0],28.,757.,329.,21,Color(h.GOLD,z),HORIZONTAL_ALIGNMENT_LEFT)

