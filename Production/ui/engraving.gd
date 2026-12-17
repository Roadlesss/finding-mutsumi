extends RefCounted
# Each print has two rigid ornaments. The engraved centre is also cut out
# on the invitation, parchment and ticket. Only blank stretches may grow.
const LEAVES:=[
	"", "ui_hud_ch1_cinema","ui_hud_ch2_day","ui_ch3_testimony_idle",
	"ui_hud_ch4_storybook","ui_hud_ch5_gothic","ui_hud_ch6_scifi",
	"ui_hud_ch7_darkroom","ui_hud_ch8_dawn","ui_hud_ch2_night"
]
const CUT:=[
	Vector3.ZERO, Vector3(.48,.48,0.), Vector3(.62,.90,.0), Vector3(1.16,.71,.96),
	Vector3(1.07,1.07,.52),Vector3(1.33,1.33,.0),Vector3(.51,.55,.0),
	Vector3(.60,.34,.0),Vector3(.93,.83,.0),Vector3(.74,.56,.0)
]
const CLEARANCE:=[.0,.394,.58,.715,.843,1.156,.486,.513,.781,.413]
static var archive:={}
static func theme(host)->int:
	if host.chapter==2 and is_instance_valid(host.live) and host.live.school_lights and host.live.school_lights.blackout:return 9
	return clampi(host.chapter,1,8)
static func texture(id:int)->Texture2D:
	if archive.has(id):return archive[id]
	var buf:=FileAccess.get_file_as_bytes("res://art/"+LEAVES[id]+".png")
	var img:=Image.new()
	if img.load_png_from_buffer(buf)!=OK:
		push_error("Missing margin "+LEAVES[id])
		return null
	img.fix_alpha_edges()
	img.generate_mipmaps(false)
	var tex:=ImageTexture.create_from_image(img)
	archive[id]=tex
	return tex
static func border(c:Control,id:int,box:Rect2,alpha:float=1.):
	if id<=0 or box.size.y<=0. or box.size.x<=1. or alpha<=0.:return
	var tex:=texture(id)
	if not tex:return
	var t:=tex.get_size()
	var cuts:Vector3=CUT[id]
	var pattern:=(cuts.x+cuts.y+cuts.z)
	var h:=maxf(1.,minf(box.size.y,(box.size.x-2.)/pattern))
	var y:=roundf(box.get_center().y-h*.5)
	var left:=roundf(box.position.x)
	var right:=roundf(box.end.x)
	var middle:=roundf(box.get_center().x)
	var v:=PackedFloat32Array([left,roundf(left+h*cuts.x),right-roundf(h*cuts.y),right])
	var u:=PackedFloat32Array([0.,roundf(cuts.x*t.y),t.x-roundf(cuts.y*t.y),t.x])
	if cuts.z>0.:
		u.insert(2,roundf((t.x+t.y*cuts.z)*.5))
		u.insert(2,roundf((t.x-t.y*cuts.z)*.5))
		v.insert(2,roundf(middle+h*cuts.z*.5))
		v.insert(2,roundf(middle-h*cuts.z*.5))
	for i in range(u.size()-1):
		var width:=v[i+1]-v[i]
		if width<=0.:continue
		var target:=Rect2(v[i],y,width,roundf(h))
		var source:=Rect2(u[i],0,u[i+1]-u[i],t.y)
		c.draw_texture_rect_region(tex,target,source,Color(Color.WHITE,alpha),false,false)
static func pale(id:int)->bool:return id==2 or id==4
