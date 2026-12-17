extends CanvasLayer

# The butterfly path is optional. A puzzle has four brass rails and two
# channels. Notes survive a return to the piano or a normal save/load.
const ROWS:=[
	"###############################",
	"###############################",
	"###############################",
	"####...#################...####",
	"####...##....#######.......####",
	"####...##......#..##.##....####",
	"####.x=Z...##..#q.BB...T.R.####",
	"####.......##..#|.##.......####",
	"####...#...##...Y###...W+y.####",
	"######...........######...#####",
	"#########.........#####...#####",
	"#############A##########..#####",
	"####....#####A#######.....#####",
	"###...........#######.....#####",
	"###......X--o.#######.....#####",
	"###...##...##..######..########",
	"###...##..#....CCCCCC..########",
	"###.....P.#....################",
	"###.....EE....#################",
	"########..#####################",
	"###############################",
	"###############################"]
const NUTS:=[Vector2i(9,14),Vector2i(7,6),Vector2i(16,8),Vector2i(23,8)]
const DIR:=[Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT]
const TONES:=[0,4,7,9]
const BENDS:=[3,2,2,2]
const FORD:=[Vector2i(13,12),Vector2i(13,11),Vector2i(18,6),Vector2i(19,6)]
const BOX:=Vector2i(23,6)
const WILDCAT:=Vector2i(25,6)
const START:=Vector2i(8,17)
const BOOK:=Vector2i(480,270)
const OFFSET:=Vector2(240,148)

var page
var game
var deck:SubViewport
var art:Control
var board:TextureRect
var floor0=preload("dell_floor.gd").new()
var doll=preload("kitten.gd").new()
var ink=preload("dell_silk.gd").new()
var little=preload("embroider.gd").new()
var live:=false
var actor:=START
var last:=START
var direction:=Vector2i.UP
var tucked:=Vector2.ZERO
var advance:=1.
var shove:=-1
var cursor:=-1
var stride:=.0
var steps:=0
var crystals:=[0,0,0,0]
var sugar:=[false,false,false,false]
var pinch:=Vector2.ZERO
var placing:=.0
var dropping:=Vector2.ZERO
var pressing:=false
var bump:=.0
var pulse:=.0
var angry:=.0
var waving:=.0
var opened:=false
var tea:=-1.
var poured:=false
var aroma:=false
var warm:=false
var full:=false
var bright:=false
var cut_mark:=-1
var photo_pending:=false
var chime:=.0
var nudge:=.0
var drift:=.0
var front:=.0
var beat:=.0
var mirror:=false
var atlas:Dictionary={}
var locs:=[]
var motes:=[]
var glades:=[]
var camera:=Vector2.ZERO
var guide:=Vector2.ZERO
var path:=[]
var goal_at:=Vector2i.ZERO
var moon:ColorRect
var film:ShaderMaterial
var moonlit:=.0
var clinks:=[]
var rng:=RandomNumberGenerator.new()
var ready0:=false
var ambience:=.0
var prompt:=""

func install(at):
	page=at
	game=at.host
	layer=5
	page.add_child(self)
	visible=false
	var record:Dictionary=game.flower
	if record:
		opened=record.get("opened",false)
		clinks=record.get("history",[]).duplicate()
		for i in 4:
			crystals[i]=clampi(int(record.get("note"+str(i),0)),0,BENDS[i])
			sugar[i]=bool(record.get("sugar"+str(i),false))
		actor=Vector2i(record.get("x",8),record.get("y",17))
		if not _walkable(actor) or _crystal_at(actor)>=0:actor=START
		last=actor
	if record.get("inside",false):enter(true)

func _craft():
	if ready0:return
	ready0=true
	deck=SubViewport.new()
	deck.name="Hollow"
	deck.disable_3d=true
	deck.size=BOOK
	deck.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	deck.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(deck)
	art=Control.new()
	art.size=Vector2(BOOK)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	deck.add_child(art)
	art.draw.connect(_paint)
	board=TextureRect.new()
	board.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.texture=deck.get_texture()
	board.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	board.stretch_mode=TextureRect.STRETCH_SCALE
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film=ShaderMaterial.new()
	film.shader=preload("dell_light.gdshader")
	board.material=film
	floor0.build(PackedStringArray(ROWS))
	rng.seed=9974661
	for y in ROWS.size():
		for x in ROWS[y].length():
			var point:=Vector2i(x,y)
			var tile:=_letter(point)
			if tile=="#":
				if _letter(point+Vector2i.DOWN)=="." or rng.randf()<.17 and not floor0._blue(x,y):
					var size0:=rng.randf_range(.289,.921)
					if rng.randf()<.144:size0*=1.5
					var pt:=_foot(point)+Vector2(rng.randf_range(-8.,8.),rng.randf_range(-1.,11.))
					var cap0:=ink.item("cap",rng.randi_range(0,2))
					if y==5 and x==22:
						pt.x-=19.
						pt.y-=26.
						size0*=.543
					if y==5 and x==21:pt.x-=18.
					if y==3 and x>=23 and x<=24:pt.y-=26.
					locs.append([pt,cap0,size0])
			if floor0._blue(x,y) and (tile=="#" or tile in ["A","B","C"]):
				glades.append(_foot(point))
	for p in [Vector2i(5,12),Vector2i(11,11),Vector2i(20,9),Vector2i(24,3),Vector2i(27,5),Vector2i(3,5)]:
		locs.append([_foot(p),ink.item("cap",0),1.19])
	locs.sort_custom(func(a:Array,b:Array):return a[0].y<b[0].y)
	for j in 4:ink.item("note",j)
	for j in 3:ink.item("wing",j)
	for kind in ["box","cup","sugar","hand"]:ink.item(kind)
	doll.seated()
	little.stamp()

func _at(p:Vector2i)->Vector2:return Vector2(p)*32.+Vector2(16,16)
func _foot(p:Vector2i)->Vector2:return _at(p)+Vector2(0,9)
func _letter(p:Vector2i)->String:
	if p.y<0 or p.y>=ROWS.size() or p.x<0 or p.x>=ROWS[0].length():return "#"
	return ROWS[p.y][p.x]

func enter(restored:=false):
	if live:return
	_craft()
	deck.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	live=true
	visible=true
	page.little.visible=false
	page.shadow_pad.visible=false
	direction=Vector2i.DOWN
	last=actor
	advance=1.
	stride=.0
	cursor=-1
	tea=-1.
	shove=-1
	pressing=false
	pulse=.0
	waving=1.5
	chime=.0
	camera=(_at(actor)-OFFSET).clamp(Vector2.ZERO,Vector2(512,434))
	guide=_at(actor)+Vector2(11,-27)
	aim()
	game.host.sfx("paper")
	game.book.now=-1.
	game.book.energy=-1.
	game.book.marker=Vector2.INF
	game.book.target=Vector2.INF
	game.book.vanishing=false
	game.book.pop()
	if not opened and not restored and clinks.is_empty():game.speak("4.raana_quest",4.93)
	elif not restored:game.host.sfx("cat")
	if not restored:_remember()
	_frame(.0,Vector2.ZERO)

func leave():
	if not live:return
	live=false
	visible=false
	cursor=-1
	pressing=false
	deck.render_target_update_mode=SubViewport.UPDATE_DISABLED
	game.host.sfx("paper")
	game.book.used()
	page.little.visible=true
	page.shadow_pad.visible=true
	page._spawn()
	page._camera(.0,true)
	game.book.callout("4.key",["jump","alt_action"],3)
	_remember()

func _remember():
	var data={ "x":actor.x,"y":actor.y,"inside":live,"history":clinks.duplicate(),"opened":opened }
	for i in 4:
		data["sugar"+str(i)]=sugar[i]
		data["note"+str(i)]=crystals[i]
	game.flower=data
	game.save({"anchor":page.ck})

func _walkable(p:Vector2i)->bool:
	var tile:=_letter(p)
	if tile=="#" or tile in ["T","R"]:return false
	if tile=="C":return opened
	if tile in ["A","B"]:
		var i:=FORD.find(p)
		return i>=0 and sugar[i]
	return true

func _crystal(i:int)->Vector2i:
	return NUTS[i]+DIR[i]*int(crystals[i])
func _crystal_at(p:Vector2i)->int:
	for i in 4:
		if p==_crystal(i):return i
	return -1
func _solved(i:int)->bool:return int(crystals[i])==int(BENDS[i])
func _chord()->bool:
	for i in 4:
		if not _solved(i):return false
	return true
func _ford_at(p:Vector2i)->int:
	var distance:=6.
	var result:=-1
	for i in 4:
		if sugar[i]:continue
		var d:float=p.distance_to(FORD[i])
		if d<distance:
			distance=d
			result=i
	return result
func _near(p:Vector2i,r:=1.56)->bool:return actor.distance_to(p)<r

func aim():
	# Find a walkable hint for the butterfly. It flies first to the handhold,
	# never to an inaccessible room on the other side of an unbuilt bridge.
	var edges:=[actor]
	var origin:={actor:actor}
	var options:=[]
	for i in 4:
		if not _solved(i):options.append(_crystal(i)-DIR[i])
	for i in 4:
		if not sugar[i] and not (i%2 and not sugar[i-1]):
			options.append(FORD[i]+(Vector2i.DOWN if i<2 else Vector2i.LEFT))
	if _chord():options=[BOX+Vector2i.DOWN]
	if opened:options=[START+Vector2i.DOWN]
	var head:=0
	goal_at=actor
	while head<edges.size():
		var p:Vector2i=edges[head]
		head+=1
		if p in options:
			goal_at=p
			break
		for d in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var q:Vector2i=p+d
			if origin.has(q) or not _walkable(q) or _crystal_at(q)>=0:continue
			origin[q]=p
			edges.append(q)
	path.clear()
	var seek:=goal_at
	while seek!=actor and path.size()<96:
		path.push_front(seek)
		seek=origin[seek]
	if path.is_empty():
		for j in 4:
			if not _solved(j) and _crystal(j)-DIR[j]==actor:
				path.append(_crystal(j))
				break
	if path.is_empty() and _near(BOX):path.append(BOX)
	if path.is_empty() and _ford_at(actor)>=0:path.append(FORD[_ford_at(actor)])

func _sparks(at:Vector2,n:=19,clr:=Color("ffdb63")):
	for i in n:
		var r:=rng.randf_range(8.,57.)
		var v:=Vector2.from_angle(rng.randf()*TAU)*r+Vector2.UP*25.
		motes.append([at,v,.0,clr,rng.randf_range(.314,.889)])

func _bump():
	if bump<=.0:
		game.host.sfx("paper")
		game.book.failed=true
		angry=.239
	bump=.251

func _move(d:Vector2i,explicit:=false):
	var to:=actor+d
	direction=d
	if not _walkable(to):
		if _letter(to) in ["A","B"] and cursor<0:_summon()
		elif explicit:_bump()
		return
	var idx:=_crystal_at(to)
	shove=-1
	if idx>=0:
		if _solved(idx) or DIR[idx]!=d:
			_bump()
			return
		shove=idx
		crystals[idx]=int(crystals[idx])+1
		game.book.used()
		game.host.sfx("click")
		_sparks(_at(to),7)
		if _solved(idx):
			game.note(TONES[idx],2.1)
			clinks.append(idx)
			_sparks(_at(_crystal(idx)),33)
			nudge=.682
			if _chord():
				chime=1.997
				cut_mark=-1
		else:game.note(TONES[idx]-1,-7.1)
	last=actor
	actor=to
	steps+=1
	advance=.0
	bump=.0
	aim()
	if idx>=0:_remember()

func _summon():
	cursor=_ford_at(actor)
	if cursor<0:
		_bump()
		return
	pressing=false
	placing=.0
	# Nyamu reaches in from the near bank. Tangential alignment is in player
	# hands. A missed sugar cube splashes away and another is ready to place.
	pinch=_at(FORD[cursor])+Vector2(-38 if cursor<2 else -19,-9 if cursor<2 else 35)
	front=.0
	game.book.used()
	game.host.sfx("paper")

func point(delta:Vector2):
	if cursor>=0 and not pressing:pinch+=delta*39.

func _lay(dt:float,axis:Vector2):
	var centre:=_at(FORD[cursor])
	if pressing:
		placing+=dt
		if placing<.416:return
		pressing=false
		var error:=dropping.distance_to(centre)
		if error>(22. if game.host.assist() else 14.5):
			_sparks(dropping,26,Color("6cebd7"))
			game.host.sfx("splash")
			game.book.failed=true
			pinch=centre.lerp(dropping,.68)
			placing=.0
			return
		sugar[cursor]=true
		_sparks(centre,19,Color("fcf2c1"))
		game.host.sfx("drop")
		game.note(5+cursor*2,-3.)
		if cursor%2==0:
			cursor+=1
			placing=.0
			front=.0
		else:
			cursor=-1
			waving=.615
		aim()
		_remember()
		return
	if game.press("alt_action"):
		cursor=-1
		game.host.sfx("paper")
		return
	pinch+=axis*dt*132.
	pinch=pinch.clamp(centre-Vector2(78,61),centre+Vector2(78,61))
	if game.press("action") or game.press("jump"):
		dropping=pinch
		placing=.0
		pressing=true
		game.book.used()

func _printable()->Image:
	if not live or not is_instance_valid(deck):return null
	var frame:=deck.get_texture().get_image()
	if frame==null or frame.is_empty():return null
	frame.resize(1920,1080,Image.INTERPOLATE_NEAREST)
	return frame

func free_photo():
	var book0=game.host
	if DisplayServer.get_name()=="headless" or not "journal" in book0:return
	var time0:=Time.get_ticks_msec()
	if book0.developing or time0-book0.last_take<360:return
	book0.last_take=time0
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not is_instance_valid(book0) or book0.changing:return
	var frame:=_printable()
	if frame and book0.journal.free_print(4,frame):
		book0.photo_saved()
		book0.sfx("camera")

func _snaptea():
	if photo_pending:return
	photo_pending=true
	var book0=game.host
	if DisplayServer.get_name()!="headless" and "journal" in book0:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(deck) or not is_instance_valid(book0):return
		var image:=_printable()
		if image:
			if not book0.has_mark("album:tea:04"):
				if book0.journal.album_obj("tea:04",image):book0.photo_saved()
				else:return
		else:return
	if is_instance_valid(book0):book0.mark("tea:04")
	opened=true
	_remember()
	aim()

func _listen(dt:float):
	tea+=dt
	if tea>=.394 and not poured:
		poured=true
		game.host.sfx("chime")
		_sparks(_at(BOX),49)
	if tea>=1.764 and not aroma:
		aroma=true
		game.speak("4.raana_thanks",3.912)
	if tea>=5.881 and not warm:
		warm=true
		game.speak("4.mutsumi_parfait",3.348)
	if tea>7.471 and not photo_pending:_snaptea()
	if tea>9.474:
		if not full:
			full=true
			game.book.pop()
			game.host.sfx("cat")
		if game.press("action") or game.press("extra") or game.press("alt_action") or game.press("jump"):
			leave()

func _actions(dt:float,axis:Vector2):
	if tea>=.0:
		_listen(dt)
		return
	if game.press("extra") and pulse>.28:
		leave()
		return
	if game.press("retry"):
		if cursor>=0:
			_summon()
			return
		actor=START
		last=actor
		advance=1.
		shove=-1
		waving=.63
		aim()
		game.host.sfx("paper")
		_remember()
		return
	if cursor>=0:
		_lay(dt,axis)
		return
	advance=minf(1.,advance+dt*(4.08 if shove>=0 else 8.1 if Input.is_action_pressed("sprint") else 6.41))
	if advance<1. or pulse<.293:return
	if game.press("alt_action"):
		_summon()
		return
	var d:=Vector2i.ZERO
	if absf(axis.x)>.29 or absf(axis.y)>.29:
		if absf(axis.x)>absf(axis.y):d=Vector2i(int(signf(axis.x)),0)
		else:d=Vector2i(0,int(signf(axis.y)))
	if game.press("action") or game.press("jump"):
		if _near(BOX) and (_chord() or not _near(WILDCAT)):
			if opened:
				leave()
				return
			if not _chord():
				game.host.sfx("click")
				_sparks(_at(BOX),11)
				_bump()
			else:
				game.book.used()
				game.host.sfx("success")
				tea=.0
				poured=false
				aroma=false
				warm=false
				photo_pending=false
				full=false
			return
		if _near(WILDCAT):
			if not opened:game.speak("4.raana_quest",4.91)
			game.host.sfx("cat")
			waving=1.12
			return
		if actor.y>=18 and absi(actor.x-8)<2:
			leave()
			return
		for i in 4:
			if _solved(i):continue
			if _crystal(i)-DIR[i]==actor:
				_move(DIR[i],true)
				return
		if _ford_at(actor)>=0:
			_summon()
			return
		if d==Vector2i.ZERO:d=direction
	if d!=Vector2i.ZERO:_move(d)

func _context():
	var key:="walk"
	var actions:=["forward","left","back","right","extra"]
	var near:=false
	if tea>=.0:
		key="4.back"
		actions=["action"] if full else []
		near=full
	elif cursor>=0:
		# Both placements require both axes. The second cube crosses the
		# stream along the axis perpendicular to the first approach.
		key="4.sugar";actions=["forward","left","back","right","action","alt_action"]
		near=true
	elif _near(BOX) and _chord():
		key="4.back" if opened else "4.lid";actions=["action"]
		near=true
	elif _near(WILDCAT):
		key="walk";actions=["action","extra"]
		near=true
	elif actor.y>=18 and absi(actor.x-8)<2:
		key="4.back";actions=["action"]
		near=true
	else:
		var i:=_ford_at(actor)
		if i>=0 and _near(FORD[i],3.27):
			key="4.sugar";actions=["alt_action"]
			near=true
		for k in 4:
			if not _solved(k) and _crystal(k)-DIR[k]==actor:
				key="4.push";actions=["action"]
				near=true
	game.book.nearby=near
	game.book.callout(key,actions,9)
	game.book.vanishing=tea>=.0 and not full

func _frame(dt:float,axis:Vector2):
	pulse+=dt
	waving=maxf(.0,waving-dt)
	angry=maxf(.0,angry-dt)
	bump=maxf(.0,bump-dt)
	nudge=maxf(.0,nudge-dt)
	front+=dt
	if chime>.0:
		chime=maxf(.0,chime-dt)
		var j:=floori((1.684-chime)*3.71)
		if j>=0 and j<=3 and cut_mark!=j:
			cut_mark=j
			game.note(TONES[j],2.1)
			_sparks(_at(_crystal(j)),21)
	for i in range(motes.size()-1,-1,-1):
		var m:Array=motes[i]
		m[2]+=dt
		m[0]+=m[1]*dt
		m[1].y+=dt*77.
		if m[2]>=m[4]:motes.remove_at(i)
	_actions(dt,axis)
	if not live:return
	var p:=_at(last).lerp(_at(actor),smoothstep(.0,1.,advance))
	if not path.is_empty():
		var t:=_at(path[mini(path.size()-1,1)])
		guide=guide.lerp(t+Vector2(6.*sin(pulse*3.07),-13.+6.*sin(pulse*4.1)),1.-exp(-dt*6.31))
	var centre:=p
	if cursor>=0:centre=centre.lerp(_at(FORD[cursor]),.643)
	if _near(BOX,3.027):centre=centre.lerp(_at(BOX),.318)
	if tea>=.0:centre=centre.lerp(_at(BOX)+Vector2(0,1),smoothstep(.117,2.019,tea))
	centre.x=clampf(centre.x,240,752)
	centre.y=clampf(centre.y,148,563)
	camera=camera.lerp(centre-OFFSET,1.-exp(-dt*12.1))
	_context()
	film.set_shader_parameter("time0",pulse)
	film.set_shader_parameter("lit",clampf((tea-.47)*1.24,.0,1.))
	film.set_shader_parameter("eye",(p-camera)/Vector2(BOOK))
	film.set_shader_parameter("bell",nudge)
	art.queue_redraw()


func _sprite(texture:Texture2D,at:Vector2,k:float,shade:=Color.WHITE,flip:=false):
	var v:Vector2=(Vector2(texture.get_size())*k).round()
	var off:=at-Vector2(v.x*.5,v.y*.916)
	if flip:
		off.x+=v.x
		v.x=-v.x
	art.draw_texture_rect(texture,Rect2(off.round(),v),false,shade)

func _rect(at:Vector2,x:float,y:float,w:float,h:float,c:Color):
	art.draw_rect(Rect2((at+Vector2(x,y)).round(),Vector2(w,h)),c)

func _shadow(at:Vector2,l:int,h:int,c:=Color("1d1a3042")):
	for j in range(-h,h+1):
		var span:=roundi(l*sqrt(1.-float(j*j)/float(h*h)))
		if span>0:_rect(at,-span,j,2*span,1,c)

func _spark(at:Vector2,size0:int,col:Color):
	_rect(at,-size0,0,1+size0*2,1,col)
	_rect(at,0,-size0,1,1+size0*2,col)
	if size0>1:_rect(at,-1,-1,3,3,Color(col,.61))

func _water():
	for foot0:Vector2 in glades:
		var pt:=foot0-camera
		if pt.x< -32. or pt.x>512. or pt.y< -31. or pt.y>301.:continue
		for j in 4:
			var u:=fposmod(11.*j+7.16*pulse+foot0.x*.381,23.)
			var v:=fposmod(j*15.71+foot0.y*.747,27.)-23.
			_rect(pt,u-15,v,5-j,1,Color("77f6de91") if j==0 else Color("4bbfce85"))
	for j in FORD.size():
		var p:=_at(FORD[j])-camera
		if sugar[j]:
			_shadow(p+Vector2(1,3),17,14)
			_sprite(ink.item("sugar"),p+Vector2(0,13),.557)
		else:
			var t:=.27+.14*sin(pulse*3.34+j)
			_sprite(ink.item("sugar"),p+Vector2(0,13),.531,Color(.87,1.,1.,t))
			_spark(p+Vector2(6.*cos(pulse+j),-9+sin(pulse*2.)*2.),2,Color("fffba8"))
	if opened:
		for i in 6:
			var p:=_at(Vector2i(i+15,16))-camera
			_sprite(ink.item("sugar"),p+Vector2(0,13),.557)
			_spark(p+Vector2(0,-7),2,Color("ffdc77"))

func _rails():
	for i in 4:
		var shade:=Color("694537")
		var rim:=Color("ffdc68")
		var end:Vector2i=NUTS[i]+DIR[i]*BENDS[i]
		var x0:=_at(NUTS[i])-camera
		var final0:=_at(end)-camera
		var vec0:=Vector2(DIR[i])
		var side:=vec0.orthogonal()
		for s in [-1.,1.]:
			var a:Vector2=x0+side*8.*s
			var b:Vector2=final0+side*8.*s
			art.draw_line(a.round(),b.round(),shade,3.)
			art.draw_line((a-Vector2.UP).round(),(b-Vector2.UP).round(),rim,1.)
			for k in int(BENDS[i])*2+1:
				_rect(a+vec0*(16*k),-1,-1,3,3,Color("9a6133"))
		var lit:=_solved(i)
		_shadow(final0,16,13,Color("382940"))
		_shadow(final0,14,11,rim)
		_shadow(final0,12,9,Color("955337"))
		_sprite(ink.item("cut",i),final0+Vector2(0,9),.303)
		if not lit:
			var ghost:=_at(_crystal(i))-vec0*32.-camera
			for j in 2:
				var scale0:=cos(pulse*5.-j)*2.
				var p:=ghost+vec0*(5.*j+scale0)
				var q:=p+vec0*5.
				for s in [-1.,1.]:
					var t:Vector2=p+side*5.*s
					art.draw_line(t.round(),q.round(),shade,3.)
					art.draw_line(t.round(),q.round(),Color("fff198"),1.)

func _lights():
	for i in 4:
		var at:=_at(_crystal(i))-camera
		if shove==i and advance<1.:
			at-=Vector2(DIR[i])*32.*(1.-smoothstep(.0,1.,advance))
		_shadow(at+Vector2(1,7),17,8)
		_sprite(ink.item("note",i),at+Vector2(0,8),.553)
		if _solved(i):
			var sun:=at+Vector2(0,-25+2.*sin(pulse*2.61+i))
			_shadow(sun,11,8,Color("ffe47e50"))
			_spark(sun,3,Color("fffdd4"))

func _butterfly(at:Vector2,s:=.3,k:=0):
	var flap:=int(pulse*14.+k)%4
	var wing:=ink.item("wing",2-absi(flap-2))
	_shadow(at-Vector2.UP*5,8,3,Color("1f1c3641"))
	_sprite(wing,at+Vector2(0,36*s),s)
	for j in 4:
		var a:=pulse*3.62+j*TAU*.25
		var c:=at+Vector2(cos(a)*8,sin(a*.4)*7)
		_rect(c,0,0,2,1,Color("fffda0"))

func _teaset():
	var alight:=_chord()
	var pos0:=_at(BOX)-camera
	_shadow(pos0,22,8)
	var lid:=smoothstep(.363,1.071,tea) if tea>=.0 else (1. if opened else .0)
	var rise:=smoothstep(.883,1.845,tea) if tea>=.0 else (1. if opened else .0)
	var pos1:=pos0-Vector2(0,11.+rise*3.)
	for j in 4:
		var open_at:=Vector2([-44,-28,28,44][j],[-46.,-55.,-55.,-46.][j])
		var closed_at:=Vector2(-22.5+15.*j,-37.-sin(j*PI/3.)*6.)
		var gap:=pos0+closed_at.lerp(open_at,lid)+Vector2(0,-sin(pulse*1.941+j*1.54)*1.51)
		var a:=Color.WHITE if _solved(j) else Color(.17,.22,.31,.88)
		_shadow(gap,7,7,Color("432938"))
		_shadow(gap,6,6,Color("ffbd47"))
		_sprite(ink.item("cut",j),gap+Vector2(0,8),.275,a)
		if _solved(j):_spark(gap+Vector2(2,-4),1,Color("ffffc9"))
	_sprite(ink.item("box",roundi(lid*10)),pos0+Vector2(0,9),.572)
	if rise>.025:_sprite(ink.item("cup"),pos1,.44*rise+.059*sin(PI*rise))
	if alight:
		for i in 17:
			var r:=Vector2.from_angle(pulse*1.241+TAU*i/17.)
			_spark(pos0+Vector2(r.x*18.,r.y*10.-3),1+(i%3),Color("ffef8caf"))
	if rise>.986:
		# Small glints catch on the curved rim and glass stem.
		for k in 3:
			var t:=fposmod(pulse*.481+k*.367,1.)
			if t<.312:
				var at0:Vector2=pos1+[Vector2(-11,-24),Vector2(8,-17),Vector2(-3,-7)][k]
				_spark(at0,1+roundi(2.*sin(t*10.1)),Color(1.,1.,.85,.84*sin(t*10.1)))
		for k in 2:
			var drift0:=Vector2(6.*cos(pulse*.719+k),4.*sin(pulse*1.321+k*3.))
			_butterfly(pos0+Vector2(-85.+151.*k,-66.-17.*k)+drift0,.279,k)
	var p:=_foot(WILDCAT)-camera+Vector2(-7.,4.)
	_shadow(p,21,5)
	var talking:=tea>1.8 and tea<4.66 and int(tea*4.5)%3==2
	var frame:=2 if talking else 1 if fposmod(pulse,4.57)<1.55 else 0
	_sprite(doll.seated(frame),p-Vector2(0,1),.625 if tea>=.0 else .533)
	if not opened and tea<.0:_butterfly(p+Vector2(-8.,-66.+3.*sin(pulse*2.4)),.33,3)

func _wanderer():
	var t:=smoothstep(.0,1.,advance)
	var pt:=_foot(last).lerp(_foot(actor),t)-camera
	var hop:=sin(t*PI)*3.
	var walk:=1+steps%2 if advance<1. else 0
	var waving0:=2 if waving>.0 else 0
	var emotion:="gasp" if angry>.0 else "soft"
	var facing:=clampi(direction.x,-1,1)
	if tea>=.0:
		var arrival:=smoothstep(.317,1.758,tea)
		var over:=_at(BOX)-camera+Vector2(-52.,12.)
		var start:=pt
		var route:=_at(BOX)-camera+Vector2(.0,38.)
		var lead:=smoothstep(.0,.452,arrival)
		route.x=lerpf(start.x,over.x,arrival)
		pt=start.lerp(route,lead).lerp(over,smoothstep(.584,1.,arrival))
		if arrival>.0 and arrival<1.:
			walk=1+floori(tea*8.7)%2
			hop=absf(sin(tea*11.713))*2.
		emotion="soft" if not (tea>5.7 and tea<6.03) else "blink"
		facing=1
	elif direction==Vector2i.UP and cursor<0 and waving<=.0:emotion="back"
	elif fposmod(pulse+1.93,3.871)<.107:emotion="blink"
	var view:=0
	if tea<.0 and cursor<0 and waving<=.0:
		if direction==Vector2i.LEFT:view=6
		elif direction==Vector2i.RIGHT:view=2
		elif direction==Vector2i.UP:view=4
	var stamp:=little.stamp(emotion,walk,waving0,facing,view)
	_shadow(pt+Vector2(1,2),17,5)
	_sprite(stamp,pt-Vector2(.0,hop+1.),.625 if tea>=.0 else .533)
	if cursor<0:return
	var down:=clampf(placing/.414,.0,1.)
	var landing:=sin(down*PI)
	var place:=(pinch-camera).round()
	var target:=_at(FORD[cursor])-camera
	var valid:=target.distance_to(place)<(22. if game.host.assist() else 14.5)
	var depth:=0. if pressing else -11.*(1.-smoothstep(.0,.26,front))
	_shadow(place,16,7,Color("1e1648a9"))
	_sprite(ink.item("sugar"),place+Vector2(0,14.-(1.-down)*48.-16.*landing+depth),.556)
	for j in 2:
		var edge:=target+Vector2(-18+36*j,0)
		if valid:_spark(edge,5,Color("fff7bf"))
		else:_spark(edge,2,Color("fff3b2"))
	# At .916 foot anchoring the 57×71 glove starts 65 cells above its origin.
	# The palm ends at −70 and the first sugar pixel sits at −69. Align
	# the odd-width hand halfway across the even-width wrist and cube.
	var hand0:=place+Vector2(.5,-42.-92.*down+depth)
	_rect(hand0,-13,-210,18,146,Color("2a203a"))
	_rect(hand0,-12,-210,16,146,Color("ffdfc4"))
	_rect(hand0,1,-210,3,146,Color("f6b29a"))
	_rect(hand0,-10,-210,3,146,Color("fff1d6"))
	_sprite(ink.item("hand"),hand0,.89)


func _paint():
	# Both lines finish while the two friends sit in the same frame.
	# The actual print is taken on the hold, before easing back to play.
	var close:=.5-.5*cos(PI*clampf((tea-.361)/2.247,.0,1.))
	var zoom:=1.+.722*close-.157*smoothstep(8.323,9.474,tea)
	art.draw_set_transform(Vector2(240,135)*(1.-zoom),.0,Vector2.ONE*zoom)
	art.draw_texture(floor0.texture,-camera.round())
	_water()
	_rails()
	for item:Array in locs:
		var p:Vector2=item[0]-camera
		if p.x< -50 or p.x>530. or p.y< -5 or p.y>353:continue
		_shadow(p,roundi(19.*item[2]),4)
		_sprite(item[1],p,item[2])
	_lights()
	_teaset()
	_wanderer()
	if cursor<0 and tea<.0:_butterfly(guide-camera,.361)
	if actor.distance_to(START)<5.:
		_sprite(ink.item("wing",int(pulse*9.)%3),_at(Vector2i(8,19))-camera+Vector2(15,6),.533)
	for mote:Array in motes:
		var ratio:=float(mote[2])/float(mote[4])
		var p:Vector2=mote[0]-camera
		_spark(p,roundi(2.*(1.-ratio)),Color(mote[3],1.-ratio))
