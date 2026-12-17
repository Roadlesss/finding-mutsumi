extends Control

const GILDING:=preload("foil.gdshader")
const MOTES:=preload("res://vfx/motes.gd")
var box:ColorRect
var letters:Label
var ribbon:ShaderMaterial
var sparkles:CPUParticles2D
var shown:=""
var opening:=false
var inside:=false
var refresh:Tween
var shine:Tween
var glow:=0.
var quiet:=false
var letters_font:SystemFont
var cover:ColorRect
var front:TextureRect
var face_amount:=.0
var closed_size:=Vector2.ZERO
const OPEN:=Vector2(1514.,683.)

func assemble(game):
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letters_font=game.font
	cover=ColorRect.new()
	cover.color=Color("100e20",.732)
	cover.mouse_filter=MOUSE_FILTER_IGNORE
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	cover.hide()
	box=ColorRect.new()
	box.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(box)
	ribbon=ShaderMaterial.new()
	ribbon.shader=GILDING
	ribbon.set_shader_parameter("weft",game.coast._texture(4,"base"))
	box.material=ribbon
	letters=Label.new()
	letters.mouse_filter=MOUSE_FILTER_IGNORE
	letters.add_theme_font_override("font",letters_font)
	letters.add_theme_color_override("font_color",Color("fff3ce"))
	letters.add_theme_color_override("font_outline_color",Color("160a11"))
	letters.add_theme_constant_override("outline_size",3)
	letters.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	box.add_child(letters)
	sparkles=CPUParticles2D.new()
	sparkles.one_shot=true
	sparkles.emitting=false
	sparkles.explosiveness=.812
	sparkles.amount=19
	sparkles.texture=MOTES.stamp("spark_03")
	sparkles.direction=Vector2(.6,-1.).normalized()
	sparkles.spread=81.
	sparkles.lifetime=.633
	sparkles.gravity=Vector2(8.,157.)
	sparkles.initial_velocity_min=31.
	sparkles.initial_velocity_max=168.
	sparkles.angular_velocity_min=-171.
	sparkles.angular_velocity_max=172.
	sparkles.scale_amount_min=.026
	sparkles.scale_amount_max=.114
	sparkles.color_ramp=Gradient.new()
	sparkles.color_ramp.offsets=PackedFloat32Array([0.,.16,.68,1.])
	sparkles.color_ramp.colors=PackedColorArray([Color("fff7ca",.031),Color("fff7ca"),Color("fcc046",.87),Color("ffa535",.0)])
	add_child(sparkles)
	box.hide()
func flare(point:Vector2):
	if shine:shine.kill()
	shine=create_tween()
	shine.tween_method(_shine,-.18,1.39,.46 if quiet else .923).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if quiet:return
	sparkles.position=point
	sparkles.restart()
	sparkles.emitting=true
func _shine(t:float):
	ribbon.set_shader_parameter("flash",t)
	ribbon.set_shader_parameter("strength",1.-smoothstep(.38,1.366,t))
func _spring(t:float):
	var x:=1. if quiet else .617+.383*t
	box.scale=Vector2(x,1. if quiet else .771+.229*t)
	box.modulate.a=clampf(.24+t,.0,1.)
func prompt(line:String,alpha:float,reduced:bool,lit:=false,centered:=false):
	if opening:return
	quiet=reduced
	var fit:=clampf(minf(size.x/1540.,size.y/884.),.811,1.39)
	var fs:=maxi(16,roundi(21.*fit))
	var changed:=shown!=line
	var wanted:=alpha>.006 and not line.is_empty()
	if wanted and changed:
		shown=line
		letters.text=shown
	if wanted:
		var width:=letters_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		if width>size.x*.68:fs=maxi(13,int(fs*size.x*.68/width))
		letters.add_theme_font_size_override("font_size",fs)
		letters.position=Vector2(53.,.0)*fit
		letters.size=Vector2(letters_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+4.,58.*fit)
		letters.add_theme_color_override("font_color",Color("bdfff2" if lit else "fff3ce"))
		box.size=Vector2(81.*fit+letters.size.x,58.*fit)
		box.position=Vector2(maxf(16.,size.x*.037),size.y-box.size.y-maxf(15.,size.y*.063))
		if centered:
			box.position=Vector2((size.x-box.size.x)*.5,size.y*.775-box.size.y*.5).round()
		box.pivot_offset=Vector2(28.,29.)*fit
		ribbon.set_shader_parameter("extent",box.size/fit)
		if changed or not inside:
			if refresh:refresh.kill()
			refresh=create_tween()
			refresh.tween_method(_spring,.0,1.,.116 if quiet else .291).set_trans(Tween.TRANS_SINE if quiet else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			flare(box.position+box.pivot_offset)
	inside=wanted
	box.visible=wanted
	modulate.a=alpha
func open_book(reduced:bool,painting:Texture2D=null):
	quiet=reduced
	opening=true
	if refresh:refresh.kill()
	modulate.a=1.
	box.modulate.a=1.
	box.scale=Vector2.ONE
	letters.hide()
	box.show()
	cover.show()
	ribbon.set_shader_parameter("album",true)
	if painting:
		front=TextureRect.new()
		front.mouse_filter=MOUSE_FILTER_IGNORE
		front.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		front.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		front.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		front.texture=painting
		box.add_child(front)
		var dims:=painting.get_size()
		closed_size=dims*minf(1320./dims.x,706./dims.y)+Vector2(62.,62.)
		face_amount=1.
	book_size()
	resized.connect(book_size)
	flare(size*Vector2(.726,.732))
func uncover(t:float):
	if not front or face_amount==t:return
	face_amount=t
	book_size()

func book_size():
	if not opening:return
	var fit:=minf(size.x/1600.,size.y/900.)
	var dims:=OPEN.lerp(closed_size,face_amount)
	box.size=dims*fit
	box.position=(size-box.size)*.5-Vector2(0.,27.)*fit
	box.pivot_offset=box.size*.5
	ribbon.set_shader_parameter("extent",dims)
	if front:
		# Never crop or stretch the painting while the binding unfolds.
		front.visible=face_amount>.0
		front.size=(closed_size-Vector2(62.,62.))*fit
		front.position=(box.size-front.size)*.5
		front.modulate.a=smoothstep(.42,.99,face_amount)

