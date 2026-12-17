extends CanvasLayer

var stock:ShaderMaterial
var rect:ColorRect
var chips:Texture2D
var count:=0
var slow:=false
var start:=0.
var duration:=0.

func begin(reduced:bool):
	slow=reduced
	layer=1
	rect=ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	stock=ShaderMaterial.new()
	stock.shader=preload("res://prologue/shutter_sparks.gdshader")
	rect.material=stock
	rect.modulate.a=0.
	var image:=Image.new()
	var fragment:='<svg xmlns="http://www.w3.org/2000/svg" width="40" height="68"><path d="M9 0H31L40 63H0Z" fill="#f3b35f"/><path d="M10 10H31V33H10ZM8 38H33V58H8Z" fill="#fffbce"/><path d="M5 11H9V18H5ZM3 31H7V39H3ZM33 31H38V39H33ZM32 9H37V18H32Z" fill="#724833"/></svg>'
	if image.load_svg_from_string(fragment)==OK:chips=ImageTexture.create_from_image(image)

func vignette():
	var t:=create_tween()
	t.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(rect,"modulate:a",1.,.248)
	t.parallel().tween_method(_gate,0.,1.,.435)
	t.set_trans(Tween.TRANS_BACK)
	t.tween_method(_gate,1.,.923,.222)

func _gate(v:float):
	stock.set_shader_parameter("exposed",v)

func turn(t:float):
	stock.set_shader_parameter("wind",smoothstep(.171,1.17,t))
	stock.set_shader_parameter("aperture",smoothstep(.524,1.073,t))
	stock.set_shader_parameter("wet",.924*smoothstep(.933,1.235,t))
	stock.set_shader_parameter("roll",t*(.185 if slow else 1.643))

func confetti(where:Vector2,big:=false):
	if slow and not big:return
	var p:=CPUParticles2D.new()
	add_child(p)
	p.texture=chips
	p.emitting=false
	p.one_shot=true
	p.amount=42 if big else 16
	p.position=where
	p.lifetime=.771 if not big else 1.03
	p.explosiveness=.994
	p.direction=Vector2.UP
	p.spread=174. if big else 71.
	p.gravity=Vector2(26.,449.) if not big else Vector2(98.,212.)
	var height:=get_viewport().get_visible_rect().size.y
	p.initial_velocity_min=height*(.61 if big else .232)
	p.initial_velocity_max=height*(1.23 if big else .524)
	p.angular_velocity_min=-840.
	p.angular_velocity_max=861.
	p.scale_amount_min=height*.000066
	p.scale_amount_max=height*(.000471 if big else .000237)
	p.color=Color("fff2c9")
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(1.,.887,.658,.91),Color(.982,.862,.721,.837),Color(.42,.713,.917,0.)])
	fade.offsets=PackedFloat32Array([.0,.36,1.])
	p.color_ramp=fade
	p.finished.connect(p.queue_free)
	p.emitting=true

