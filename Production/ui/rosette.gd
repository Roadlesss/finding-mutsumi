extends RefCounted
const FX=preload("res://vfx/motes.gd")
const DESIGN=preload("res://ui/objective.gd")
const RIBBON=preload("res://ui/ticket_stock.gdshader")
const MEDAL=preload("res://ui/medallion.gdshader")
const HOME=[0,1,2,3,4,5,6,7,8,1,2,3,4,6,8,8,2,5,5,6,1,3,2,1,6,6]
static var texture_cache:={}
static func image(id:String)->Texture2D:
	if not id.is_valid_identifier() or not id.begins_with("ACH_"):return null
	if texture_cache.has(id):return texture_cache[id]
	var source="res://assets/icons/achievements/"+id+".png"
	if not FileAccess.file_exists(source):return null
	var im=Image.new()
	var err=im.load_png_from_buffer(FileAccess.get_file_as_bytes(source))
	if err!=OK or im.is_empty():return null
	im.generate_mipmaps()
	texture_cache[id]=ImageTexture.create_from_image(im)
	return texture_cache[id]

static func surface(parent:Control,layer:Shader)->Control:
	var p:Control
	if layer==MEDAL:
		p=TextureRect.new()
		p.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		p.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:p=ColorRect.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.material=ShaderMaterial.new()
	p.material.shader=layer
	parent.add_child(p)
	return p

static func color_for(mode:int)->Color:
	var t=Color(DESIGN.THEME[mode][1])
	if mode in [2,4,6,7,9]:return t
	return Color("f6c566").lerp(t,.35)
static func place(icon:TextureRect,id:String,mode:int,locked:bool,clock:float,light:float):
	var img=image(id)
	icon.texture=img
	if not img:
		icon.modulate.a=0.
		return
	var shader=icon.material
	shader.set_shader_parameter("sealed",locked)
	shader.set_shader_parameter("reel",mode)
	shader.set_shader_parameter("darkness",1. if mode==9 else 0.)
	shader.set_shader_parameter("phase",0. if locked or mode==9 else clock)
	shader.set_shader_parameter("metal",color_for(mode))
	shader.set_shader_parameter("shimmer",0. if locked or mode==9 else light)
	icon.modulate.a=1.

static func plate(frame:Control,mode:int,w:Vector2,opening:float,glint:float):
	var look=DESIGN.THEME[mode]
	var shader=frame.material
	shader.set_shader_parameter("extent",w)
	shader.set_shader_parameter("reveal",opening)
	shader.set_shader_parameter("accent",Color(look[1]))
	shader.set_shader_parameter("stock",Color(look[0]))
	shader.set_shader_parameter("reel",2 if mode==9 else mode)
	shader.set_shader_parameter("dusk",1. if mode==9 else .0)
	shader.set_shader_parameter("gloss",glint)

static func flourish(c:Control,mode:int,pos:Vector2,r:float,clock:float,ease:float):
	var color=color_for(mode)
	if mode==9 or clock<=.0:return
	var opacity=clampf(ease,0.,1.)
	# Two brief, uneven glints on the raised edge with no rim behind the pin.
	for j in 2:
		var intensity=1.-smoothstep(.0,.26,absf(clock-.52-.31*j))
		if intensity<.01:continue
		var point=pos+(Vector2(-.58,-.69) if j==0 else Vector2(.66,.54))*r
		var diameter=Vector2.ONE*(13.+16.*intensity)
		c.draw_texture_rect(FX.stamp("light_01"),Rect2(point-diameter,diameter*2.),false,Color(color,.6*opacity*intensity))
		c.draw_texture_rect(FX.stamp("star_04"),Rect2(point-diameter*.5,diameter),false,Color(Color.WHITE,.91*opacity*intensity))
	for j in 11:
		var life=clampf((clock-.145-j*.026)/.64,0.,1.)
		if life<=0. or life>=1.:continue
		var v=Vector2.from_angle(j*2.401+1.3)
		var distance=r+(10.+17.*sin(j*1.52))*(1.-pow(1.-life,3.))
		var loc=pos+v*distance+Vector2(0.,15.*life*life)
		var size=Vector2.ONE*(9.+(j%4)*3.)*(.74+.26*sin(life*PI))
		c.draw_texture_rect(FX.stamp("star_01"),Rect2(loc-size*.5,size),false,Color(color,sin(life*PI)*opacity))
