extends RefCounted
# The projectionist's contact sheet. The same geometry serves mouse picking
# and drawing; keyboard/chapter choice never writes the main save slot.
const COPY=preload("res://wording.gd")
const RED=Color("b82643")
const PRINT_RECT=Rect2(1192,842,318,50)
const LIGHT=Color("fce9dc")
const CREAM=Color("fff6dc")
var labels:Array[Dictionary]=[]
var part:=1
var output:=""
var message:=""
var timer:=.0
var lit:=false

func open_book(book):
	labels.clear()
	part=1
	for ch in range(1,9):labels.append(book.chapter_collection(ch))

static func row(n:int)->Rect2:
	if n==8:return Rect2(1216,744,182,53)
	return Rect2(172,201+65*n,1254,61)

static func cell(box:Rect2,section:int)->Rect2:
	return Rect2(box.position.x+881+83*(section-1),box.position.y+5.,70,51)

func choose(box:Rect2,pos:Vector2):
	part=1
	for i in range(1,5):
		if cell(box,i).has_point(pos):
			part=i
			return

func move(delta:int,d):
	part=posmod(part-1+delta,4)+1
	d.game.sfx("hover")
	d.queue_redraw()

func header(d):
	d.draw_line(Vector2(170,178),Vector2(1424,178),Color(d.INK,.37))
	d._write(d.textface,COPY.text("deck.section"),1062,146,23,d.INK)
	d._write(d.mono,"A   /   D",1190,145,18,d.COOL)
	d._write(d.mono,"01   —   04",1306,145,18,d.COOL)
	d.draw_line(Vector2(170,728),Vector2(1424,728),Color(d.INK,.37))

static func cat(d,p:Vector2,ink:Color):
	var edge:=PackedVector2Array([Vector2(-13,-12),Vector2(-5,-7),Vector2(5,-7),Vector2(13,-12),Vector2(14,1),Vector2(11,8),Vector2(5,12),Vector2(-5,12),Vector2(-11,8),Vector2(-14,1),Vector2(-13,-12)])
	for i in edge.size():edge[i]+=p
	d.draw_polyline(edge,ink,2.2,true)
	for side in [-1.,1.]:d.draw_line(p+Vector2(5*side,-1),p+Vector2(5*side,4),ink,2.4,true)

static func star(d,p:Vector2,ink:Color):
	var ring:=PackedVector2Array()
	for k in 10:ring.append(p+Vector2.UP.rotated(k*PI/5.)*(15. if k%2==0 else 7.5))
	d.draw_colored_polygon(ring,ink)

static func aperture(d,p:Vector2,ink:Color):
	d.draw_rect(Rect2(p-Vector2(15,9),Vector2(30,20)),ink,false,2.)
	d.draw_arc(p+Vector2(0,1),6.,0.,TAU,28,ink,2.,true)
	d.draw_line(p+Vector2(-7,-12),p+Vector2(7,-12),ink,3.)

func reel(d,i:int,s:Array,r:Rect2,hot:bool):
	var x:=r.position.x
	var y:=r.get_center().y
	var a:Dictionary=labels[i]
	if hot:
		d.draw_rect(r,LIGHT)
		d.draw_rect(Rect2(x,y-22,4.5,44),RED)
	else:d.draw_line(Vector2(x+16,y+32),Vector2(r.end.x-6,y+32),Color(d.INK,.12))
	d._write(d.mono,"%02d"%(i+1),x+25,y+8,24,RED if hot else d.COOL)
	d._write(d.letter,s[1],x+102,y+10,29,d.INK)
	var no:=Color("6c777c")
	cat(d,Vector2(x+452,y),RED if a.guitar else no)
	d._write(d.mono,"1/1" if a.guitar else "0/1",x+483,y+8,22,d.INK if a.guitar else no)
	star(d,Vector2(x+585,y),Color("ac7119") if a.found>0 else no)
	d._write(d.mono,"%d/%d"%[a.found,a.total],x+616,y+8,22,d.INK if a.found>0 else no)
	aperture(d,Vector2(x+731,y),d.COOL if a.photos else no)
	d._write(d.mono,"%02d"%a.photos,x+761,y+8,22,d.INK if a.photos else no)
	for n in range(1,5):
		var tile:=cell(r,n)
		var selected:=hot and n==part
		var mid:=tile.get_center()
		if selected:
			d.draw_circle(mid,21,RED,true,-1.,true)
		else:
			d.draw_line(mid+Vector2(-16,17),mid+Vector2(16,17),Color(d.COOL,.45),1.)
		d._write(d.mono,"%02d"%n,tile.position.x,mid.y+7,21,CREAM if selected else d.COOL,tile.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func show_photo():
	output=""
	message=""
	lit=false
	timer=.0

func update(d,dt:float):
	if timer<=.0:return
	timer=maxf(0.,timer-dt)
	if timer<=.0:d.queue_redraw()

func full_input(d,e,code:int)->bool:
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		lit=PRINT_RECT.has_point((e.position-d._base())/d._unit())
		d.queue_redraw()
	if code!=KEY_S and not (code==-1 and lit):return false
	output=preload("res://profile/printout.gd").save(d.full_photo)
	message=COPY.text("album.export_failed") if output.is_empty() else COPY.text("album.exported")
	timer=3.2
	d.game.sfx("click")
	d.queue_redraw()
	return true

func full_caption(d):
	var p:=PRINT_RECT
	d._write(d.textface,d.rows[d.index][1] if d.index<d.rows.size() else "",92,874,20,CREAM,570)
	if timer>0.:
		d._write(d.textface,message,649,874,20,CREAM if output!="" else Color("ffbaba"),516,HORIZONTAL_ALIGNMENT_RIGHT)
	d.draw_line(p.position+Vector2(28,7),p.position+Vector2(28,43),d.PINK,3.)
	d._write(d.mono,"S",p.position.x+49,876,24,CREAM)
	d._write(d.textface,COPY.text("key.album.export"),p.position.x+86,875,22,Color("ffbf99") if lit else CREAM)
	var arrow:=p.position+Vector2(256,24)
	d.draw_line(arrow+Vector2(0,-12),arrow+Vector2(0,6),CREAM,2.,true)
	d.draw_polyline([arrow+Vector2(-7,-1),arrow+Vector2(0,6),arrow+Vector2(7,-1)],CREAM,2.,true)
	d.draw_line(arrow+Vector2(-11,11),arrow+Vector2(11,11),CREAM,2.,true)
