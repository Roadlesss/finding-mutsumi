extends CanvasLayer
const COPYBOOK=preload("res://wording.gd")
var game
var guidance=preload("res://ui/first_cue.gd").new()
var opening
var shade:Control
var page:ColorRect
var plate:ColorRect
var achievement_page:=false
var book:ScrollContainer
var body:VBoxContainer
var f:Font
var selected := 0
var fade:=0.0
var cue_type:=""
var tick:=0.0
var mix_lens:=0.0
var shade_mat:ShaderMaterial
var items:Array[Button]=[]
var TEXT:=COPYBOOK.text("u47ecc9becd")
const GOLD:=Color("ffe0a5")
const WHITE:=Color("fffdf0")
const SALMON:=Color("fc7767")

func setup(g):
	game=g
	guidance.setup(g)
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=10
	f=SystemFont.new()
	f.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei","Noto Sans CJK SC"])
	plate=ColorRect.new()
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade_mat=ShaderMaterial.new()
	shade_mat.shader=load("res://lens.gdshader")
	plate.material=shade_mat
	add_child(plate)
	shade=Control.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(draw_frame)
	add_child(shade)
	page=ColorRect.new()
	page.color=Color(.016,.052,.091,.72)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	page.hide()
	var panel:=CenterContainer.new()
	page.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",12)
	body.custom_minimum_size.x=360
	panel.add_child(body)
	opening=load("res://prologue/opening.gd").new()
	add_child(opening)
	opening.setup(game,self)

func cue(k:String):
	cue_type=k
	fade=1.5

func set_menu(on:bool):
	if game.get("host")!=null:return
	page.visible=on
	plate.visible=not on
	achievement_page=false
	if is_instance_valid(book):
		book.hide()
		book.queue_free()
	body.show()
	shade.visible=not on
	if not on:return
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	items.clear()
	var words:=TEXT.split("/")
	var title:=Label.new()
	title.text=words[3 if game.ended else 0]
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y=96
	title.add_theme_font_override("font",f)
	title.add_theme_font_size_override("font_size",42)
	title.add_theme_color_override("font_color",GOLD)
	body.add_child(title)
	var order:Array=[4,8,5] if game.ended else [1,2,7 if game.easy else 6,8,4,5]
	for j in order:
		var btn:=Button.new()
		btn.text=words[j]
		btn.flat=false
		for state in ["normal","hover","focus","pressed"]:
			var sb:=StyleBoxFlat.new()
			var lit:bool=state!="normal"
			sb.bg_color=Color("162739ed") if not lit else Color("29475a")
			sb.border_width_left=4 if lit else 1
			sb.border_color=GOLD if lit else Color("586878")
			sb.set_corner_radius_all(3)
			btn.add_theme_stylebox_override(state,sb)
		btn.custom_minimum_size=Vector2(360,58)
		btn.add_theme_font_override("font",f)
		btn.add_theme_font_size_override("font_size",22)
		btn.add_theme_color_override("font_color",WHITE)
		btn.add_theme_color_override("font_hover_color",GOLD)
		btn.pressed.connect(menu.bind(j))
		body.add_child(btn)
		items.append(btn)
	items[0].grab_focus()

func menu(k:int):
	match k:
		1:game.set_pause(false)
		2:
			game.set_pause(false)
			game.fail("menu")
		4:game.play_again()
		5:get_tree().quit()
		8:display_book()
		6,7:
			game.easy=not game.easy
			game.record("difficulty")
			set_menu(true)
			items[2].grab_focus()

func _input(event):
	if game.get("host")!=null:return
	if achievement_page and event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_ESCAPE,KEY_BACKSPACE:
				set_menu(true)
				items[1 if game.ended else 3].grab_focus()
			KEY_DOWN,KEY_PAGEDOWN:book.scroll_vertical+=104 if event.physical_keycode==KEY_DOWN else 624
			KEY_UP,KEY_PAGEUP:book.scroll_vertical-=104 if event.physical_keycode==KEY_UP else 624
			KEY_HOME:book.scroll_vertical=0
			KEY_END:book.scroll_vertical=99999
			_:return
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE and not game.ended:
		game.set_pause(not game.paused)
		get_viewport().set_input_as_handled()

func _process(dt):
	if game.paused or get_tree().paused:return
	opening.tick(dt)
	guidance.tick(dt)
	tick+=dt
	fade=maxf(fade-dt,0)
	mix_lens=lerpf(mix_lens,1. if game.lens else 0.,1.-exp(-dt*19))
	shade_mat.set_shader_parameter("amount",mix_lens)
	shade_mat.set_shader_parameter("flash",game.flash)
	shade.visible=not game.ended
	shade.queue_redraw()

func draw_frame():
	if game.host and game.host.changing:return
	var dim:=shade.size
	var mid:=dim*.5
	if game.rewinding:
		var amt:=sin(PI*clampf(game.freeze,0,1))
		for i in range(6):
			var h:=dim.y/6.
			shade.draw_rect(Rect2(0,h*i,dim.x*amt,h+.3) if i%2==0 else Rect2(dim.x*(1-amt),h*i,dim.x*amt,h+.3),Color("0b1a29"))
		if opening.thought_time>0:caption(opening.thought,mid+Vector2(0,dim.y*.32),26,WHITE)
		return
	if game.chapter==1 and game.port and not game.port.sea and game.port.alley.pulling:return
	if mix_lens>.02:
		var m:=mix_lens
		var bounds:=dim*(.072-.018*m)
		for sx in [-1,1]:
			for sy in [-1,1]:
				var point:=mid+(mid-bounds)*Vector2(sx,sy)
				shade.draw_line(point,point-Vector2(42*sx,0),Color(WHITE,.94*m),3)
				shade.draw_line(point,point-Vector2(0,27*sy),Color(WHITE,.94*m),3)
				for k in [0,1,2]:
					shade.draw_rect(Rect2(point-Vector2(sx*9,sy*(53+17*k)),Vector2(5,8)),Color(WHITE,.44*m))
				var c:=mid+Vector2(36*sx,23*sy)
				shade.draw_line(c,c-Vector2(10*sx,0),Color(WHITE,.54*m),1.7)
				shade.draw_line(c,c-Vector2(0,7*sy),Color(WHITE,.54*m),1.7)
		shade.draw_circle(bounds+Vector2(71,0),5,Color(SALMON,.92*m))
		var wp:=Vector2(mid.x,dim.y-bounds.y)
		for i in range(-12,13):
			var p:=wp+Vector2(i*9,0)
			shade.draw_line(p,p+Vector2.DOWN*(9. if i%4==0 else 4.),Color(WHITE,.69*m),1.5)
		shade.draw_line(wp,wp-Vector2.DOWN*10,Color(GOLD,m),2)
	draw_hints(mid,dim)
	if fade>0:
		var a:=clampf(fade*2,0,1)
		if cue_type=="difficulty":
			var label=TEXT.split("/")[7 if game.easy else 6]
			shade.draw_string(f,Vector2(0,dim.y*.16),label,HORIZONTAL_ALIGNMENT_CENTER,int(dim.x),24,Color(GOLD,a))

func display_book():
	if achievement_page:return
	achievement_page=true
	body.hide()
	book=ScrollContainer.new()
	page.add_child(book)
	var dim:=get_viewport().get_visible_rect().size
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset:=maxf(24,(dim.x-1050)*.5)
	book.offset_left=inset
	book.offset_right=-inset
	book.offset_top=44
	book.offset_bottom=-44
	book.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var rows:=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",6)
	book.add_child(rows)
	var back:=Button.new()
	back.flat=true
	back.text="‹   "+TEXT.split("/")[8]
	back.alignment=HORIZONTAL_ALIGNMENT_LEFT
	back.add_theme_font_override("font",f)
	back.add_theme_font_size_override("font_size",32)
	back.add_theme_color_override("font_color",GOLD)
	back.custom_minimum_size.y=76
	back.pressed.connect(set_menu.bind(true))
	rows.add_child(back)
	for i in game.journal.items.size():
		var state:Array=game.journal.state(i)
		var earned:bool=state[0]!="？？？"
		var line:=PanelContainer.new()
		rows.add_child(line)
		line.custom_minimum_size.y=98
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("183336f7") if earned else Color("0c1e2af2")
		box.border_color=GOLD if earned else Color("3b5b6c")
		box.border_width_left=4
		box.content_margin_left=26
		box.content_margin_right=19
		box.content_margin_top=10
		box.content_margin_bottom=10
		line.add_theme_stylebox_override("panel",box)
		var stack:=VBoxContainer.new()
		stack.alignment=BoxContainer.ALIGNMENT_CENTER
		stack.add_theme_constant_override("separation",6)
		line.add_child(stack)
		for j in 2:
			var label:=Label.new()
			label.text=state[j]
			var size:=25 if j==0 else 20
			var available:=dim.x-2*inset-80
			while f.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>available and size>14:size-=1
			var font:=FontVariation.new()
			font.base_font=f
			if j==0 or state[2]:font.variation_embolden=.48
			label.add_theme_font_override("font",font)
			label.add_theme_font_size_override("font_size",size)
			label.add_theme_color_override("font_color",(GOLD if earned else Color("99b7bd")) if j==0 else WHITE)
			label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			stack.add_child(label)

func caption(line:String,p:Vector2,size:int,tint:Color):
	if line.is_empty():return
	var rest:=f.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	var at:=Vector2(round(p.x-rest.x*.5),round(p.y+f.get_ascent(size)*.42))
	shade.draw_string_outline(f,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color(.026,.051,.084,.82*tint.a))
	shade.draw_string(f,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func draw_hints(mid:Vector2,dim:Vector2):
	var active:bool=game.target>=0 or game.board>=0
	if game.chapter==1 and game.port:
		var covered:bool=game.port.draw(shade,mid,dim,tick)
		guidance.draw_lesson(shade,f,dim,covered)
		if covered:return
		guidance.print_controls(shade,f,dim)
		active=active or game.port.nearby()
	if game.chapter==2 and game.school_lights:
		var held:bool=game.school_lights.draw(shade,mid,dim,tick)
		if not game.school_lights.duck_cut.live and game.school_lights.caught<.0:
			guidance.draw_lesson(shade,f,dim,game.school_lights.locker_active)
		if held:return
	var r:=9.2+sin(tick*5.)*.66 if active else 6.1
	var tint:=Color("ffe29b") if active else Color(1.,.994,.935,.82)
	shade.draw_circle(mid,r+1.,Color(.018,.027,.05,.44),false,2.3,true)
	shade.draw_circle(mid,r,tint,false,1.6 if active else 1.14,true)
	shade.draw_circle(mid,2.28 if active else 1.82,tint,true,-1,true)
	if active:
		for a in [0.,PI*.5,PI,PI*1.5]:
			var n=Vector2(cos(a),sin(a))
			shade.draw_line(mid+n*(r+4.),mid+n*(r+7.3),tint,1.65,true)
	if game.painting>=0:
		shade.draw_arc(mid,15.,-PI*.5,-PI*.5+TAU*clampf(game.chalk_distance/.80,0,1),48,GOLD,2,true)
	if opening.hit_time>0.:
		caption(opening.near_miss,mid-Vector2(0.,dim.y*.104),21,Color("ffe2ab",clampf(opening.hit_time*5.,0.,1.)))
	if game.chapter==2 and game.school.chase>0 and not game.school.attentive and not game.school.trapped:
		var s=game.school
		var enemy:Vector3=s.shadow.global_position+Vector3.UP*1.9
		var v:Vector3=game.cam.to_local(enemy)
		if v.z<0. and absf(v.x)<-v.z:return
		var a=atan2(v.z,v.x)
		var weight:=1.-smoothstep(1.15,14.,v.length())
		var tint2:=Color("ffe389") if s.is_dazed() else Color("fa624e")
		for j in 5:
			shade.draw_arc(mid,dim.y*.449+j*4.,a-.34,a+.34,30,Color(tint2,weight*(5-j)*.09),5,true)
