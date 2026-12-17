extends RefCounted
# One physical contact sheet. Each card owns a strong reference until the page closes.
const WORD=preload("res://wording.gd")
const PAGES=["slots","new_slots","slot_menu","slot_confirm"]
const ICONS={"load":"▷","save":"＋","new":"▶","delete":"−"}
const LEAD=Color("172a3e")
const BASE=Color("f8f3e6")
const MUTE=Color("466577")
const AZURE=Color("307975")
const CARMINE=Color("bc324a")
var cards:={}
var images:={}
var picked:=1
var operation:=""
var direct:=false
var result:=""

func release():
	cards.clear()
	images.clear()

static func word(d,key:String,fallback:="")->String:
	var line:String=d.game.line(key)
	return fallback if line.is_empty() else line

func enter(d):
	release()
	var j=d.game.journal
	for i in range(1,5):
		cards[i]=j.films.label(i)
		var cover:Texture2D=j.films.cover(i)
		if cover:images[i]=cover
	if d.page in ["slots","new_slots"]:
		direct=d.page=="new_slots"
		var free:int=j.films.first_empty()
		for i in range(1,5):d.add_row(str(i),"","",not direct or j.films.writable(i))
		d.add_row("return",WORD.text("u572cf45ba4"))
		d.index=maxi(0,(free if direct and free>0 else j.card_number)-1)
		return
	if d.page=="slot_confirm":
		d.add_row("return",WORD.text("u2cd0f3be87"))
		d.add_row("commit",_verb(d,operation))
		return
	var filled:bool=not cards[picked].is_empty()
	var writable:bool=j.films.writable(picked)
	if filled:d.add_row("load",_verb(d,"load"),"",cards[picked].valid)
	if d.pause_mode:d.add_row("save",_verb(d,"save"),"",writable and j.started)
	d.add_row("new",_verb(d,"new"),"",writable)
	if filled:d.add_row("delete",_verb(d,"delete"),"",writable)
	d.add_row("return",WORD.text("u572cf45ba4"))

func _verb(d,op:String)->String:
	var fallback:String=ICONS.get(op,"")
	if op=="new":fallback=WORD.text("u7284e4279d")
	if op=="load":fallback=WORD.text("uf5db2fe450")
	return word(d,"slot."+op,fallback)

func back(d)->bool:
	result=""
	if d.page=="slot_confirm" and not direct:
		d._show_page("slot_menu")
		return true
	if d.page in ["slot_confirm","slot_menu"]:
		d._show_page("new_slots" if direct else "slots")
		d.index=picked-1
		return true
	return false

func choose(d,k:String):
	result=""
	if d.page in ["slots","new_slots"]:
		picked=int(k)
		if not direct:
			d._show_page("slot_menu")
			return
		k="new"
	if k!="commit":
		operation=k
		if not cards[picked].is_empty() and (k in ["new","delete"] or (k=="load" and d.pause_mode) or (k=="save" and d.game.journal.card_number!=picked)):
			d._show_page("slot_confirm")
			return
	if not d.game.film_action(operation,picked):
		result=word(d,"slot.error",WORD.text("u549e10d7c9"))
		d.queue_redraw()
	elif not d.game.changing:
		result=word(d,"slot.saved","✓") if operation=="save" else ""
		d._show_page("slots")
		d.index=picked-1

func area(d,i:int)->Rect2:
	if d.page in ["slots","new_slots"]:
		if i==4:return Rect2(1218,740,190,55)
		return Rect2(161+(i%2)*650,213+floori(i/2.)*249,627,224)
	return Rect2(914,302+i*75,405,60)

static func _fit(d,face,text:String,x:float,y:float,max_size:int,ink:Color,width:float):
	var fs:=max_size
	while fs>14 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width:fs-=1
	d._write(face,text,x,y,fs,ink,width)

static func _mat(d,r:Rect2,c:Color):
	d.draw_rect(r,c)
	for i in range(2):
		var y:float=r.position.y+(6 if i==0 else r.size.y-10.)
		var count:int=int((r.size.x-8.)/20.)
		for j in count:
			d.draw_rect(Rect2(r.position.x+11.+20.*j,y,9.,4.),Color(BASE,.64))

func _print(d,i:int,r:Rect2,hot:bool):
	var card:Dictionary=cards[i]
	var x:=r.position.x
	var y:=r.position.y
	var ink:=BASE if hot else LEAD
	var muted:=Color("cbdce3") if hot else MUTE
	var rail:=Color("ff8885") if hot else CARMINE
	var border:=Color("92d9c9") if hot else AZURE
	d.draw_rect(Rect2(x+2,y+5,r.size.x,r.size.y),Color(LEAD,.08))
	d.draw_rect(r,LEAD if hot else Color("fffdf5"))
	var selected:bool=card.get("active",false)
	if hot or selected:d.draw_rect(Rect2(x,y,5.,r.size.y),rail if hot else border)
	var window:=Rect2(x+21.,y+30.,288.,162.)
	_mat(d,window.grow_individual(5,15,5,15),Color("091b29") if hot else LEAD)
	if images.has(i):
		d.draw_texture_rect(images[i],window,false)
	else:
		d.draw_rect(window,Color("254255"))
		var center:=window.get_center()
		d.draw_arc(center,35.,.0,TAU,64,Color(BASE,.42),1.5,true)
		d.draw_line(center-Vector2(51,0),center+Vector2(51,0),Color(BASE,.36),1.)
		d.draw_line(center-Vector2(0,51),center+Vector2(0,51),Color(BASE,.36),1.)
		d.draw_circle(center,23.,Color("254255"))
		d._write(d.mono,"%02d"%i,center.x-40,center.y+9,26,BASE,80,HORIZONTAL_ALIGNMENT_CENTER)
	x+=338.
	d._write(d.mono,"ROLL   %02d"%i,x,y+44.,20,rail)
	if selected:d._write(d.textface,word(d,"slot.current","●"),x+128,y+44.,17,border,130,HORIZONTAL_ALIGNMENT_RIGHT)
	d.draw_line(Vector2(x,y+60.),Vector2(x+260.,y+60.),Color(ink,.27))
	if card.is_empty() or not card.valid:
		_fit(d,d.letter,word(d,"slot.empty","—") if card.is_empty() else word(d,"slot.error","!"),x,y+126.,31,ink,260.)
		return
	_fit(d,d.letter,d.game.NAMES[card.chapter],x,y+110.,36,ink,263.)
	var title:=word(d,"slot.scene.%d.%d"%[card.chapter,card.section])
	_fit(d,d.textface,("%02d.%02d   "%[card.chapter,card.section])+title,x,y+150.,20,muted,262.)
	d._write(d.mono,card.time.left(19),x,y+193.,18,muted)

func draw(d,large:Rect2):
	var browse:bool=d.page in ["slots","new_slots"]
	d.draw_rect(large,Color(LEAD,.59))
	d.draw_rect(Rect2(112.,66.,1376.,772.),BASE)
	d._heading(_verb(d,"new") if direct else word(d,"menu.slots",WORD.text("uf5db2fe450")),"FILM LIBRARY",163,156)
	d.draw_line(Vector2(163,178),Vector2(1430,178),Color(LEAD,.36))
	d._write(d.mono,"%02d    /    04"%[mini(d.index+1,4) if browse else picked],1190,145,22,MUTE,228,HORIZONTAL_ALIGNMENT_RIGHT)
	if browse:
		for i in 4:_print(d,i+1,d.rows[i][4],i==d.index and d.rows[i][3])
	else:
		_print(d,picked,Rect2(190,311,627,224),true)
		var cap:=word(d,"slot.confirm_"+operation) if d.page=="slot_confirm" else ""
		if d.page=="slot_confirm" and cap=="":cap=_verb(d,operation)+"   ·   %02d  ?"%picked
		if cap!="":_fit(d,d.textface,cap,196.,606.,25,CARMINE,1130.)
		else:d._write(d.mono,"ROLL     %02d"%picked,915,267,20,MUTE)
	for i in d.rows.size():
		if browse and i<4:continue
		var row:Array=d.rows[i]
		var r:Rect2=row[4]
		var danger:bool=row[0]=="delete" or (row[0]=="commit" and operation in ["delete","new"])
		var tint:=CARMINE if danger else LEAD
		if i==d.index:d.draw_rect(r,tint)
		d._write(d.textface,row[1],r.position.x,r.position.y+.5*r.size.y+9.,24,BASE if i==d.index else (tint if row[3] else d.FAINT),r.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	var note:=result if result!="" else word(d,"slot.policy")
	_fit(d,d.textface,note,164.,776.,20,CARMINE if result!="" else MUTE,1025.)
