extends "res://episodes/wheat/bay.gd"

var proofs:Array[Texture2D]=[]
var legacy:Array[Texture2D]=[]
var stock:Array[Texture2D]=[]
var letters:Array[String]=[]
var cursor:=0
var page_sec:=0.
var page_turn:=0.
var album_time:=0.
var album_hold:=false
var held_at_end:=false
var contact_pad:=false
var self_print:Texture2D
var did_snap:=false
var credit_body:=[]
var fine_font:SystemFont
var waiting_finish:=false
var front_view:=false
var print_age:=.0

# Index the current roll once. Keep only the facing page, its neighbour and
# the confirmed sea-wall exposure resident. Never manufacture "old" inserts.
const Album=preload("res://profile/album.gd")
var proof_keys:Array[String]=[]
var subjects:Dictionary={}
var read_frame:=-1
var page_ready:=false


func _gather_proofs():
	proof_keys.clear()
	subjects.clear()
	var archive=host.journal
	var taken:Dictionary={}
	for id in archive.album_keys(true):
		var meta:Dictionary=archive.album_info(id)
		if id=="08:selfie" or meta.is_empty() or meta.get("old",false):continue
		var credit:=str(meta.get("subject",""))
		subjects[id]=credit
		taken[id]=str(meta.get("utc",""))
		proof_keys.append(id)
	proof_keys.sort_custom(func(a,b):
		return taken[a]<taken[b] if taken[a]!=taken[b] else a<b)
	# Let the reverse-camera shots interrupt the photographer's contact
	# sheet like replies. Never require a particular chapter or a selfie.
	var mine:Array[String]=[]
	var theirs:Array[String]=[]
	for id in proof_keys:
		if "nyamu" in subjects[id].split("+"):theirs.append(id)
		else:mine.append(id)
	proof_keys.clear()
	var a:=0
	var b:=0
	var stride:=maxi(1,ceili(float(mine.size())/maxi(1,theirs.size())))
	while a<mine.size() or b<theirs.size():
		for i in stride:
			if a>=mine.size():break
			proof_keys.append(mine[a])
			a+=1
		if b<theirs.size():
			proof_keys.append(theirs[b])
			b+=1

func _read_sheet():
	if stock.is_empty():return
	var frame:=Engine.get_process_frames()
	if read_frame==frame:return
	var index:=cursor
	if stock[index]:
		page_ready=true
		index+=1
	if index>=proof_keys.size() or stock[index]:return
	read_frame=frame
	var id:=proof_keys[index]
	var texture:Texture2D=host.journal.album_texture(id)
	if texture:
		stock[index]=texture
		if index==cursor:page_ready=true
		return
	# Missing bytes or invalid digest in a legacy album. Discard only
	# the live page reference. Journal and other campaign slots stay intact.
	proof_keys.remove_at(index)
	letters.remove_at(index)
	stock.remove_at(index)
	if cursor>=stock.size():cursor=maxi(0,stock.size()-1)
	page_ready=not stock.is_empty() and stock[cursor]!=null

func _prepare_album():
	if contact_pad:return
	_gather_proofs()
	stock.clear()
	letters.clear()
	for id in proof_keys:
		stock.append(null)
		var theirs:bool="nyamu" in subjects[id].split("+")
		var title:String=host.line("8.album_title_theirs" if theirs else "8.album_title_mine")
		if title.is_empty():title=chart.text("8.album")%Album.chapter_of(id)
		letters.append(title)
	if self_print:
		stock.append(self_print)
		letters.append(chart.text("8.album_title_mine")+" / "+chart.text("8.album_title_theirs"))
	credit_body=[chart.text("u4a3cd7b613"),chart.text("u67724927fb"),chart.text("uc782b254b3"),chart.text("u9a3b97d2b3"),chart.text("u50692a6b0d"),chart.text("8.close"),chart.text("u72f2b67e0b"),chart.text("ud5029482ac")]
	album_time=0.
	cursor=0
	page_sec=0.
	page_turn=.7
	album_hold=false
	contact_pad=true
	front_view=false
	print_age=.0
	page_ready=not stock.is_empty() and stock[0]!=null
	_read_sheet()
	gild.show()
	gild.open_book(steady)
func _turn(n:int):
	if front_view:front_view=false
	elif stock.is_empty():return
	var old:=cursor
	cursor=0 if stock.is_empty() else posmod(n,stock.size())
	for i in [old,old+1]:
		if i<proof_keys.size() and i!=cursor and i!=cursor+1:stock[i]=null
	page_ready=not stock.is_empty() and stock[cursor]!=null
	_read_sheet()
	held_at_end=false
	sfx("paper")
	page_turn=.59
	gild.flare(banner.size*Vector2(.779,.686))
	page_sec=0.
func _credits(dt:float):
	_read_sheet()
	album_time+=dt
	page_turn=maxf(0.,page_turn-dt)
	if not front_view:
		var amount:=.0 if steady else maxf(.0,gild.face_amount-dt/.438)
		gild.uncover(amount)
		if amount<=.0:print_age+=dt
	if not album_hold and page_ready:
		page_sec+=dt
		if front_view:
			if page_sec>3.923:_turn(0)
		elif page_sec>4.619:
			if cursor<stock.size()-1:_turn(cursor+1)
			else:held_at_end=true
	if waiting_finish and not gone:
		gone=true
		if stumble_count==0:host.mark("ACH_SKILL_06")
		host.mark("ACH_MAIN_08")
		host.advance()
func _credit_input(e:InputEvent):
	if e.is_action_pressed("left") or e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_LEFT:_turn(cursor-1)
	if e.is_action_pressed("right") or e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_RIGHT:_turn(0 if front_view else cursor+1)
	if e.is_action_pressed("action") or e.is_action_pressed("photo"):album_hold=not album_hold
	if e.is_action_pressed("extra") and album_time>.572:waiting_finish=true
func _sheet_draw(r:Vector2):
	var base:=minf(r.x/1600.,r.y/900.)
	_album_legend(r,base)
	if gild.face_amount>.0:return
	var mid:=r*.5-Vector2(.0,27.)*base
	var origin_x:=mid.x-352.*base
	var y:=-239.
	for i in credit_body.size():
		var fs:=maxi(12,roundi((43. if i==0 else 24.)*base))
		var title:String=credit_body[i]
		var lines:=PackedStringArray([title])
		if i==5:
			var split:=title.find("——")
			if split>0:lines=PackedStringArray([title.left(split+2),title.substr(split+2)])
		var font0:Font=fine_font if i==5 or i==0 else font
		var tint:=Color("764421") if i==0 or i==5 else Color("473021")
		var phase:=1. if steady else smoothstep(.061*i,.328+.061*i,print_age)
		tint.a=phase
		for ln in lines:
			var line_size:=font0.get_string_size(ln,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
			var at:=Vector2(origin_x-line_size.x*.5,mid.y+base*(y+18.*(1.-phase))+fs*.375)
			banner.draw_string(font0,at,ln,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,tint)
			y+=39. if i==5 else 46.
		if i==0:y+=33.
		if i==4 or i==5:y+=36.
	if stock.is_empty() or not page_ready:return
	if stock[cursor]:
		var t:=stock[cursor]
		var size:=Vector2(594,448)*base
		var origin:=mid+Vector2(353,2)*base
		var lag:=smoothstep(.0,.581,page_turn)
		var tilt:=-.045+.021*(cursor%4)
		banner.draw_set_transform(origin+Vector2(lag*19.*base,-lag*26.*base),tilt-.047*lag,Vector2(1.-lag*.207,1.))
		var page_box:=Rect2(-size*.5,size)
		for depth in range(8,0,-1):
			banner.draw_rect(Rect2(page_box.position+Vector2(3.,11.)*base,size).grow(depth*base*1.239),Color("4a1e09",.049))
		banner.draw_rect(page_box,Color("fff6dd"))
		var fit:Vector2=t.get_size()
		fit*=minf((size.x-38.*base)/fit.x,(size.y-105.*base)/fit.y)
		banner.draw_texture_rect(t,Rect2(-fit*.5-Vector2(0,28.*base),fit),false)
		banner.draw_string(fine_font,Vector2(-size.x*.41,size.y*.422),letters[cursor],HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(23*base),Color("614039"))
		banner.draw_string(fine_font,Vector2(size.x*.236,size.y*.421),"%02d / %02d"%[cursor+1,stock.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(18*base),Color("7d7062"))
		banner.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _album_legend(r:Vector2,base:float):
	var label:=key("left")+"    "+key("right")+chart.text("uef5b2d47c3")+key("action")+(chart.text("ua9a5c9acc3") if album_hold else chart.text("u00f2bcc6c6"))+"       "+key("extra")+chart.text("u1ad2010822")
	_text(label,r*Vector2(.5,.921),maxi(13,roundi(22*base)),Color(MILK))
