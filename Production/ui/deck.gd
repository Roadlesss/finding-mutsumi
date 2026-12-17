extends Control
const COPYBOOK=preload("res://wording.gd")
# One sheet of controls shared by the dressing room, paused chapters and the sea.
const INK=Color("132940")
const PAPER=Color("f8f3e4")
const PINK=Color("e2455c")
const COOL=Color("2a6576")
const FAINT=Color("9caaab")
var NOTES={"01-1":COPYBOOK.text("u495b73d7ff"),"01-3":COPYBOOK.text("u4f207d71d9"),"03-4":COPYBOOK.text("ud80a4aad36"),"04-1":COPYBOOK.text("u264178dd9c"),"04-3":COPYBOOK.text("u43ba02c1cb"),"05-4":COPYBOOK.text("ua30c20b5b6"),"08:selfie":COPYBOOK.text("u951686aded")}
const ROSETTE=preload("res://ui/rosette.gd")
const GRAPHIC=preload("res://ui/objective.gd")
var badges:Array=[]
var game
var letter:=SystemFont.new()
var textface:=SystemFont.new()
var mono:=SystemFont.new()
var pause_mode:=false
var page:="home"
var waiting:=""
var rows:=[]
var index:=0
var sheet:=0
var pages:=1
var time:=0.
var cursor:=Vector2.ZERO
var prints:=[]
# Print-room inserts are not snapshots. Resolve old and new saves from the
# original story markers, without ever taking a camera slot or a save record.
const ART_LEAVES:={
	"plate:05":[5,"ACH_MAIN_05","res://art/cg_ch5_sakiko_cathedral.png","8.saki_side"],
	"plate:06":[6,"uika:radio","res://art/cg_ch6_uika_radio.png","6.uika_side_done"],
	"plate:08":[8,"ACH_MAIN_08","res://art/cg_ch8_mutsumi_dawn.png","7.sun_mutsumi"],
}
# Draw commands outlive _draw. Keep strong refs to exactly one six-print
# contact sheet (camera JPGs as well as story illustrations).
var art_pages:={}
var library=preload("res://ui/film_library.gd").new()

func _release_prints():
	library.release()
	art_pages.clear()
	full_photo=null

func _visibility_changed():
	if not is_visible_in_tree():_release_prints()
func _album_leaves(book)->Array:
	var list:Array=book.album_keys(true).duplicate()
	for key in ART_LEAVES:
		var spec:Array=ART_LEAVES[key]
		var earned:bool=book.story_print(spec[1]) or (key=="plate:08" and book.has_mark("album:08:selfie"))
		if earned and FileAccess.file_exists(spec[2]):list.append(key)
	return list

func _album_image(key:String)->Texture2D:
	if art_pages.has(key):return art_pages[key]
	if key not in prints:return null
	if not ART_LEAVES.has(key):
		var image:Texture2D=game.journal.album_texture(key)
		if image:art_pages[key]=image
		return image
	var art:=Image.new()
	var source:String=ART_LEAVES[key][2]
	if art.load_png_from_buffer(FileAccess.get_file_as_bytes(source))!=OK:return null
	art.generate_mipmaps()
	art_pages[key]=ImageTexture.create_from_image(art)
	return art_pages[key]

var full_photo:Texture2D
var reels=preload("res://ui/negatives.gd").new()
var memo:={}
var tint:=GradientTexture2D.new()
var last_key:=""
var icon_font:Font

func setup(h):
	game=h
	visibility_changed.connect(_visibility_changed)
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	letter.font_names=PackedStringArray(["STZhongsong","SimSun","Noto Serif CJK SC"])
	letter.font_weight=750
	textface.font_names=PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","SimHei"])
	mono.font_names=PackedStringArray(["Consolas","DejaVu Sans Mono"])
	icon_font=ThemeDB.fallback_font
	tint.gradient=Gradient.new()
	tint.gradient.set_color(0,Color(PAPER,.96))
	tint.gradient.set_color(1,Color(PAPER,.0))
	tint.width=384
	tint.height=8
	for j in 6:badges.append(ROSETTE.surface(self,ROSETTE.MEDAL))
	hide()
func open(playing:bool):
	pause_mode=playing
	show()
	_show_page("home")
func add_row(key:String,label:String,hint:="",active:=true):
	rows.append([key,label,str(hint),active])
func _stop_stamp(ch:int,part:int)->String:
	var place:=library.word(self,"slot.scene.%d.%d"%[ch,part])
	return ("%02d·%02d  %s"%[ch,part,place]).strip_edges()

func _show_page(name0:String,n:=0):
	var prev:=page
	if name0!=prev:memo[prev]=[index,sheet]
	page=name0
	_release_prints()
	for icon in badges:icon.modulate.a=.0
	sheet=n
	rows.clear()
	pages=1
	full_photo=null
	index=0
	waiting=""
	time=0.
	var pref=game.controls.prefs
	var book=game.journal
	match page:
		"home":
			if pause_mode:
				add_row("back",COPYBOOK.text("u7c9691192f"))
				var resume:String=game.line("menu.checkpoint")
				if resume.is_empty():resume=COPYBOOK.text("key.6.retry")
				add_row("checkpoint",resume,_stop_stamp(book.chapter,book.section),book.started)
				var prior:Vector2i=book.previous_stop()
				if prior!=Vector2i.ZERO:
					var rewind:String=game.line("menu.previous")
					if rewind.is_empty():rewind=COPYBOOK.text("u2cd0f3be87")
					add_row("previous",rewind,_stop_stamp(prior.x,prior.y))
			elif book.started:
				add_row("load",COPYBOOK.text("uf5db2fe450"),"%02d   %s"%[book.chapter,game.NAMES[book.chapter]])
				if book.replay:add_row("main",COPYBOOK.text("u84e708db4c"))
			if not pause_mode:add_row("start",COPYBOOK.text("u7284e4279d") if book.started else COPYBOOK.text("u43320c663e"))
			var shelf:=library.word(self,"menu.slots","▤")
			var unit:=shelf.right(2) if shelf.length()==4 else shelf
			add_row("slots",shelf,"%s  %d / %d"%[unit,book.card_number,book.Films.COUNT] if book.card_number else "")
			if book.cleared and not pause_mode:add_row("chapters",COPYBOOK.text("ubf54a38cba"))
			add_row("album",COPYBOOK.text("u769c86a1e6"))
			add_row("awards",COPYBOOK.text("u52b0e1703d"))
			add_row("options",COPYBOOK.text("udf3d58c7d8"))
			add_row("title" if pause_mode else "quit",COPYBOOK.text("u5d3f0e1ae6") if pause_mode else COPYBOOK.text("u498e1d59b4"))
		"slots","new_slots","slot_menu","slot_confirm":library.enter(self)
		"options":
			add_row("keys",COPYBOOK.text("ue3c1d6c91e"),"›")
			add_row("assist",COPYBOOK.text("uf43bdd4a3e"),COPYBOOK.text("u051a34d53a") if pref.assist else COPYBOOK.text("u6bea77acef"))
			add_row("speed",COPYBOOK.text("u40a80baa2b"),"%d%%"%roundi(pref.speed*100))
			add_row("bob",COPYBOOK.text("u3ec46bcc49"),"%d%%"%roundi(pref.bob*100))
			add_row("reduced",COPYBOOK.text("ub57117168e"),COPYBOOK.text("u8da97ddda9") if pref.reduced else COPYBOOK.text("u3fd47edce4"))
			add_row("fx",COPYBOOK.text("u5e9d80d0e3"),"%d%%"%roundi(pref.fx*100))
			add_row("music",COPYBOOK.text("u4cb05f138f"),"%d%%"%roundi(pref.music*100))
			add_row("subtitle",COPYBOOK.text("uf6d1f17a19"),"%d%%"%roundi(pref.subtitle*100))
			add_row("quality",COPYBOOK.text("u77ccdb7ba8"),[COPYBOOK.text("u2b81dc69db"),COPYBOOK.text("u6bea77acef"),COPYBOOK.text("uc4191d4913")][clampi(pref.quality,0,2)])
			add_row("fullscreen",COPYBOOK.text("u22ea3f47fe"),COPYBOOK.text("u8da97ddda9") if pref.fullscreen else COPYBOOK.text("u3fd47edce4"))
			add_row("return",COPYBOOK.text("u572cf45ba4"))
		"keys":
			for a in game.controls.LABELS:
				var text=game.controls.LABELS[a]
				if a=="objective":
					text=game.line(text)
				add_row(a,text,game.controls.label(a),a!="pause")
			add_row("reset",COPYBOOK.text("u80899646e2"))
			add_row("return",COPYBOOK.text("u572cf45ba4"))
		"chapters":
			reels.open_book(book)
			for i in range(1,9):add_row(str(i),game.NAMES[i])
			add_row("return",COPYBOOK.text("u572cf45ba4"))
		"awards","album":
			if page=="album":prints=_album_leaves(book)
			pages=maxi(1,ceili(book.items.size()/6. if page=="awards" else prints.size()/6.))
			sheet=clampi(sheet,0,pages-1)
			if page=="album":
				for i in range(sheet*6,mini(sheet*6+6,prints.size())):
					add_row(prints[i],_album_caption(prints[i]))
					_album_image(prints[i])
			if pages>1:
				add_row("prev",COPYBOOK.text("uc9b9ae7a61"),"",sheet>0)
				add_row("next",COPYBOOK.text("u8a8542f696"),"",sheet<pages-1)
			add_row("return",COPYBOOK.text("u572cf45ba4"))
	if page=="awards":index=1 if pages>1 and sheet<pages-1 else 0
	while index<rows.size()-1 and not rows[index][3]:index+=1
	_layout()
	queue_redraw()
func _layout():
	var simple:=page=="home"
	var spread:=page=="keys"
	for i in rows.size():
		var r:Rect2
		if page in library.PAGES:r=library.area(self,i)
		elif simple:
			var unit:=minf(52.,425./rows.size())
			r=Rect2(132,377+i*unit,545 if pause_mode else 375,unit-3.)
		elif page in ["awards","album"]:
			if rows[i][0]=="return":r=Rect2(1216,731,168,53)
			elif rows[i][0]=="prev":r=Rect2(160,731,162,53)
			elif rows[i][0]=="next":r=Rect2(332,731,162,53)
			else:r=Rect2(184+(i%3)*423,202+floorf(i/3.)*250.,390,233)
		elif page=="chapters":r=reels.row(i)
		elif spread:
			r=Rect2(179+floorf(i/9.)*644,186+(i%9)*61,591,54)
		else:r=Rect2(395,161+i*57,810,52)
		if rows[i].size()==4:rows[i].append(r)
		else:rows[i][4]=r
func _unit()->float:return minf(size.x/1600.,size.y/900.)
func _base()->Vector2:return .5*(size-Vector2(1600,900)*_unit())
func _process(dt):
	if not visible:return
	time+=dt
	if full_photo:reels.update(self,dt)
	if page in ["home","awards"] or waiting!="" or time<.4:queue_redraw()
func _go(delta:int):
	if rows.is_empty():return
	if page=="chapters":reels.part=1
	for j in rows.size():
		index=posmod(index+delta,rows.size())
		if rows[index][3]:break
	game.sfx("hover")
	queue_redraw()
func _back():
	if page in library.PAGES and library.back(self):return
	if waiting!="":waiting="";queue_redraw();return
	if full_photo:full_photo=null;queue_redraw();return
	if page=="home":
		if pause_mode:game.command("back")
		return
	var parent_page:="options" if page=="keys" else "home"
	var prev=memo.get(parent_page,[0,0])
	_show_page(parent_page,prev[1])
	index=clampi(prev[0],0,rows.size()-1)
func _adjust(key:String,delta:int):
	var pref=game.controls.prefs
	match key:
		"assist","reduced","fullscreen":pref[key]=not pref[key]
		"quality":pref.quality=posmod(pref.quality+delta,3)
		"speed":pref.speed=clampf(snappedf(pref.speed+delta*.1,.1),.2,3.)
		"subtitle":pref.subtitle=clampf(snappedf(pref.subtitle+delta*.1,.1),.7,1.5)
		"music","fx","bob":pref[key]=clampf(snappedf(pref[key]+delta*.05,.05),0.,1.)
		_:return
	game.settings_changed()
	var old=index
	_show_page(page)
	index=old
func _choose(dir:=1):
	if rows.is_empty():return
	var k:String=rows[index][0]
	if not rows[index][3]:return
	game.sfx("click")
	if k=="return":_back();return
	if page in library.PAGES:library.choose(self,k);return
	if k in ["start","slots"]:
		library.result=""
		_show_page("new_slots" if k=="start" else "slots")
		return
	if k in ["prev","next"]:_show_page(page,sheet+(-1 if k=="prev" else 1));return
	if page=="chapters":game.command("jump",int(k),reels.part);return
	if page=="album":
		reels.show_photo()
		full_photo=_album_image(k)
		queue_redraw()
		return
	if page=="keys":
		if k=="reset":
			game.controls.reset()
			game.settings_changed()
			_show_page("keys")
		else:waiting=k
		return
	if k in ["keys","options","album","awards","chapters"]:_show_page(k);return
	if page=="options":_adjust(k,dir);return
	game.command(k)
func _input(e):
	if not visible or game.changing:return
	get_viewport().set_input_as_handled()
	var code:=0
	if e is InputEventKey and e.pressed and not e.echo:code=e.physical_keycode if e.physical_keycode else e.keycode
	if e is InputEventMouseButton and e.pressed:code=-e.button_index
	if code==KEY_ESCAPE:_back();return
	if waiting!="":
		if code!=0 and not code in [-4,-5,-6,-7,KEY_F11]:
			game.controls.reassign(waiting,code)
			game.settings_changed()
			var old=index
			_show_page("keys")
			index=old
		return
	if code==KEY_F11:
		game.controls.prefs.fullscreen=not game.controls.prefs.fullscreen
		game.settings_changed()
		if page=="options":_show_page("options")
		return
	if full_photo:
		if reels.full_input(self,e,code):return
		if code!=0:full_photo=null;queue_redraw()
		return
	if e is InputEventMouseMotion or code==-1:
		cursor=(e.position-_base())/_unit()
		for i in rows.size():
			if rows[i][4].has_point(cursor) and rows[i][3]:
				if index!=i:game.sfx("hover")
				index=i
				if page=="chapters":reels.choose(rows[i][4],cursor)
				if code==-1:_choose(-1 if page=="options" and cursor.x>900 and cursor.x<1075 else 1)
				queue_redraw()
				break
	if page in ["slots","new_slots"] and code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
		if code in [KEY_UP,KEY_W]:index=3 if index==4 else (index-2 if index>=2 else 4)
		else:index=0 if index==4 else (index+2 if index<2 else 4)
		game.sfx("hover")
		queue_redraw()
		return
	match code:
		KEY_UP,KEY_W:_go(-1)
		KEY_DOWN,KEY_S:_go(1)
		KEY_RIGHT,KEY_LEFT,KEY_A,KEY_D,-4,-5:
			var d:=1 if code in [KEY_RIGHT,KEY_D,-5] else -1
			if page in ["album","awards"]:_show_page(page,clampi(sheet+d,0,pages-1))
			elif page=="chapters" and index<8 and code not in [-4,-5]:reels.move(d,self)
			elif page=="options":_adjust(rows[index][0],d)
			elif page=="keys":index=posmod(index+9,rows.size());queue_redraw()
			else:_go(d)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_choose()
		-2,KEY_BACKSPACE:_back()
func _write(face:Font,txt:String,x:float,y:float,fs:int,ink:Color=INK,w:float=-1.,alignment:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(face,Vector2(x,y),txt,alignment,w,fs,ink)
func _wrap_deck(face:Font,txt:String,max_w:float,fs:int)->PackedStringArray:
	var out:=PackedStringArray()
	if txt.is_empty():return out
	var row:=""
	for ch in txt:
		if ch=="\n":
			out.append(row)
			row=""
			continue
		var run:=row+ch
		if face.get_string_size(run,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>max_w and not row.is_empty() and not "。！…？」、，】）｜".contains(ch):
			out.append(row)
			row=ch
		else:
			row=run
	if not row.is_empty():out.append(row)
	return out
func _draw_chapter_guide():
	var ch:=clampi(game.chapter,1,8)
	var pfx:="guide.%d."%ch
	var kind:String=game.line(pfx+"kind")
	if kind.is_empty():return
	var why:String=game.line(pfx+"why")
	var keys:String=game.line(pfx+"keys")
	var side:String=game.line(pfx+"side")
	var live_goal:String=""
	if game.signs and game.signs.objective and not game.signs.objective.text.is_empty():
		live_goal=game.signs.objective.text
	var card:=Rect2(744,148,744,664)
	var box:=StyleBoxFlat.new()
	box.bg_color=Color(PAPER,.955)
	box.border_color=Color(INK,.26)
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.shadow_color=Color(.04,.07,.12,.22)
	box.shadow_size=14
	box.shadow_offset=Vector2(0,6)
	draw_style_box(box,card)
	draw_rect(Rect2(card.position,Vector2(7,card.size.y)),PINK)
	var x:=card.position.x+36.
	var w:=card.size.x-68.
	var y:=card.position.y+44.
	_write(mono,"ROLL  %02d   /   CHAPTER GUIDE"%ch,x,y,16,COOL)
	y+=42.
	_write(letter,kind,x,y,31,INK)
	y+=16.
	draw_line(Vector2(x,y),Vector2(x+w,y),Color(INK,.24),1.2)
	y+=32.
	_write(textface,"为什么这么玩",x,y,16,PINK)
	y+=26.
	for row in _wrap_deck(textface,why,w,19):
		_write(textface,row,x,y,19,INK)
		y+=29.
	if not live_goal.is_empty():
		y+=12.
		var g_lines:=_wrap_deck(textface,live_goal,w-28.,18)
		var g_h:=34.+g_lines.size()*27.+10.
		draw_rect(Rect2(x,y-18.,w,g_h),Color(PINK,.085))
		draw_rect(Rect2(x,y-18.,4.,g_h),PINK)
		_write(textface,"当前步骤目标",x+14.,y+4.,15,PINK)
		var gy:=y+31.
		for row in g_lines:
			_write(textface,row,x+14.,gy,18,INK)
			gy+=27.
		y+=g_h+4.
	y+=12.
	var k_lines:=_wrap_deck(textface,keys,w-28.,17)
	var k_h:=32.+k_lines.size()*25.+10.
	draw_rect(Rect2(x,y-16.,w,k_h),Color(COOL,.09))
	draw_rect(Rect2(x,y-16.,4.,k_h),COOL)
	_write(textface,"核心操作",x+14.,y+5.,15,COOL)
	var ky:=y+30.
	for row in k_lines:
		_write(textface,row,x+14.,ky,17,INK)
		ky+=25.
	y+=k_h+16.
	_write(textface,"主线与可选彩蛋",x,y,15,COOL)
	y+=25.
	for row in _wrap_deck(textface,side,w,17):
		_write(textface,row,x,y,17,Color(INK,.86))
		y+=25.
	var foot_y:=card.end.y-22.
	draw_line(Vector2(x,foot_y-24.),Vector2(x+w,foot_y-24.),Color(INK,.16),1.)
	_write(textface,"游戏中按 H 随时弹出/隐藏本卡  ·  Tab 收放右上角目标  ·  Esc 返回游戏",x,foot_y,15,COOL)
func _heading(s:String,suptitle:String,x:float,y:float):
	draw_rect(Rect2(x,y-56,6,53),PINK)
	_write(letter,s,x+22,y-7,48)
	_write(mono,suptitle,x+28+letter.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x,y-10,17,COOL)
func _draw():
	if not visible:return
	var z:=_unit()
	var b:=_base()
	var large:=Rect2(-b/z,size/z)
	draw_set_transform(b,0,Vector2(z,z))
	if page in library.PAGES:
		library.draw(self,large)
		return
	if full_photo:
		draw_rect(large,Color(INK,.97))
		var r:=full_photo.get_size()
		r*=minf(1420./r.x,785./r.y)
		draw_texture_rect(full_photo,Rect2(Vector2(800,446)-r*.5,r),false)
		reels.full_caption(self)
		return
	if page=="home":
		if pause_mode:draw_rect(large,Color(INK,.52))
		draw_texture_rect(tint,Rect2(large.position,Vector2(890.-large.position.x,large.size.y)),false)
		_write(mono,"A     /     03     +     %02d"%game.chapter,136,120,18,COOL)
		draw_line(Vector2(134,145),Vector2(509,145),Color(INK,.5),1.2)
		draw_circle(Vector2(500,119),6.2,PINK)
		_write(letter,COPYBOOK.text("u4a3cd7b613"),124,261,88)
		_write(mono,"F I N D I N G    M U T S U M I",136,311,19,COOL)
		if pause_mode:_write(textface,COPYBOOK.text("u24b8ac9709")%( [game.chapter,game.NAMES[game.chapter]] ),138,356,21)
		if pause_mode and game.chapter>=1 and game.chapter<=8:_draw_chapter_guide()
		_write(mono,"35 mm    /    "+("II" if pause_mode else "24 fps"),136,827,17,COOL)

	else:
		draw_rect(large,Color(INK,.51))
		draw_rect(Rect2(113,66,1374,770),PAPER)
		var h={"options":[COPYBOOK.text("udf3d58c7d8"),"PREFERENCES"],"keys":[COPYBOOK.text("u7c7577d4d4"),"CONTROLS"],"album":[COPYBOOK.text("u769c86a1e6"),"CONTACT SHEET"],"awards":[COPYBOOK.text("u52b0e1703d"),"ARCHIVE"],"chapters":[COPYBOOK.text("ubf54a38cba"),"REELS"]}[page]
		_heading(h[0],h[1],165,154)
		if page=="chapters":reels.header(self)
		if page=="keys":_write(textface,COPYBOOK.text("udca7f6fd13"),179,787,19,COOL)
		if page in ["album","awards"]:
			_write(mono,"%02d   /   %02d"%[sheet+1,pages],1252,141,22)
			draw_line(Vector2(166,179),Vector2(1434,179),Color(INK,.36))
			if page=="album" and prints.is_empty():
				_write(letter,COPYBOOK.text("u83f7ea1f8b"),0,470,35,COOL,1600,HORIZONTAL_ALIGNMENT_CENTER)
			if page=="awards":_pins(b,z)
	for i in rows.size():
		var s=rows[i]
		var r:Rect2=s[4]
		var hot:bool=i==index and s[3]
		var ink=INK if s[3] else FAINT
		var x:=r.position.x
		var y:=r.position.y
		if page=="chapters" and i<8:
			reels.reel(self,i,s,r,hot)
			continue
		if page=="album" and prints.has(s[0]):
			var shot:Texture2D=art_pages.get(s[0])
			if shot:
				var scale_fit=minf(378./shot.get_width(),194./shot.get_height())
				var ts:Vector2=shot.get_size()*scale_fit
				draw_texture_rect(shot,Rect2(r.get_center()-ts*.5-Vector2(0,16),ts),false)
			_write(textface,s[1],x,y+223,19,PINK if hot else INK,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)
			if hot:draw_rect(r,PINK,false,2.)
			continue
		if hot:
			if page=="home":
				var px:=x-29.+sin(time*3.)*3.
				draw_colored_polygon([Vector2(px,y+13),Vector2(px+13,y+24),Vector2(px,y+35)],PINK)
				ink=PINK
			else:
				draw_rect(r,INK)
				ink=PAPER
		_write(textface,s[1],x+(0 if page=="home" else 18),y+r.size.y*.5+9,27 if page=="home" else 24,ink)
		var stamp:String=s[2]
		if page=="keys" and waiting==s[0]:stamp=COPYBOOK.text("u70a267fe19")
		if page=="options" and not s[0] in ["return","keys"]:stamp="‹      "+stamp+"      ›"
		if stamp!="":_write(textface,stamp,x,y+r.size.y*.5+8,20,ink,r.size.x-21,HORIZONTAL_ALIGNMENT_RIGHT)
func _pins(b:Vector2,z:float):
	for j in badges.size():
		var icon:TextureRect=badges[j]
		var i=sheet*6+j
		if i>=game.journal.items.size():
			icon.modulate.a=0.
			continue
		var id=game.journal.items[i].id
		var open=game.journal.logbook.has(id)
		var mode:int=ROSETTE.HOME[i+1]
		var c=ROSETTE.color_for(mode)
		var palette=GRAPHIC.THEME[mode]
		var p:=Vector2(164+(j%2)*650,203+floorf(j/2.)*164.)
		var reunion:bool=id=="ACH_GAG_05"
		if reunion and game.journal.items.size()==i+1 and j==0:p=Vector2(489,367)
		var t=clampf((time-.047*j)/.40,0.,1.)
		var k=1. if game.controls.prefs.reduced else 1.+(t-1.)*(t-1.)*(2.70158*(t-1.)+1.70158)
		p.x-=29.*(1.-k)
		var a=game.journal.state(i)
		var point=p+Vector2(64,69)
		var rad=59. if open else 54.
		var card=Rect2(p,Vector2(622.,139.))
		var bg=Color(PAPER).lerp(Color(palette[0]),.115 if open else .044)
		var edge=Color(palette[1]).lerp(Color(palette[0]),.42)
		var book=StyleBoxFlat.new()
		book.set_border_width_all(1)
		book.bg_color=Color(bg,t)
		book.anti_aliasing=true
		book.shadow_color=Color(.12,.068,.09,.076*t)
		book.shadow_size=6
		book.shadow_offset=Vector2(0.,3.)
		book.set_corner_radius_all(9 if mode in [2,4,8] else 2)
		book.border_color=Color(edge,.56*t if open else .16*t)
		draw_style_box(book,card)
		var tag=Color(edge if open else Color("987d61"),t)
		if open:
			draw_line(p+Vector2(14,2),p+Vector2(111,2),Color(c,t),3.,true)
			draw_line(p+Vector2(129,57),p+Vector2(526,57),Color(edge,.38*t),1.,true)
		for m in 2:
			draw_circle(p+Vector2(604,13.+112.*m),2.3,tag,true,-1,true)
		var radius=rad*(.61+.39*k)
		icon.position=(b+(point-Vector2.ONE*radius)*z).round()
		icon.size=(Vector2.ONE*radius*2.*z).round()
		var gleam=.0 if game.controls.prefs.reduced else clampf(.38-absf(fmod(time+j*.53,6.)-.79),.0,.38)
		ROSETTE.place(icon,id,mode,not open,0. if game.controls.prefs.reduced else time,gleam)
		icon.modulate.a*=t
		var col=Color(INK if open else Color("847564"),t)
		_write(mono,"%02d"%(i+1),p.x+556,p.y+39,19,tag)
		_write(letter,a[0],p.x+130,p.y+43,30,col)
		if reunion:
			var count:int=5 if open else game.journal.reunion_count()
			_write(mono,"%d / 5"%count,p.x+447,p.y+40,18,tag)
		var line:String=a[1]
		var split:=0
		var fs=20
		while split<line.length() and textface.get_string_size(line.left(split+1),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<459:split+=1
		if line.length()>split and line[split] in "，。！？）》、":split-=1
		var pen=Color(COOL if open else Color("776d63"),t)
		_write(textface,line.left(split),p.x+130,p.y+89,fs,pen)
		if split<line.length():_write(textface,line.substr(split),p.x+130,p.y+116,fs,pen)

func _album_caption(key:String)->String:
	if ART_LEAVES.has(key):
		var entry:Array=ART_LEAVES[key]
		var who:String=game.directions.get(entry[3],{}).get("speaker","")
		return game.NAMES[entry[0]]+("   /   "+who if not who.is_empty() else "")
	if key in preload("res://profile/album.gd").MEMENTOS:
		var chapter_num:int=preload("res://profile/album.gd").MEMENTOS[key]
		var label:String=game.line("album."+key.replace(":","_"))
		return game.NAMES[chapter_num]+("   /   "+label if not label.is_empty() else "")
	if key.begins_with("snap-"):
		return game.NAMES[int(key.substr(5,2))]+"   /   "+game.line("album.free")+" %03d"%int(key.substr(8))
	if key in ["02-1","08-1","08-2","01-3"]:
		var custom:String=game.line("album."+key)
		if not custom.is_empty():return custom
		return key
	return NOTES.get(key,COPYBOOK.text("ub0f46a97b9"))
