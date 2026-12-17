extends RefCounted
# Use the same master for the scene and for the witness bench. Crop transparent
# standee gutters exactly once, before the paper mesh is measured in metres.
static var library:Dictionary={}
static func ink(id:String)->Texture2D:
	if library.has(id):return library[id]
	var path:="res://art/"+id+".png"
	var tx:Texture2D
	if FileAccess.file_exists(path):
		tx=preload("res://set/reel_stock.gd").texture(path,false,true,false,true)
	elif ResourceLoader.exists(path,"Texture2D"):tx=load(path)
	else:push_error(path)
	library[id]=tx
	return tx

# Only stretch plain spans. The ribbon, rosette and both ends keep their
# original proportions even on an unusually long translated label.
static func banner(u:CanvasItem,id:String,r:Rect2,tone:=Color.WHITE):
	var tx:=ink("ui_ch3_"+id)
	if not tx:return
	var size:=tx.get_size()
	var crown:=.148 if id=="testimony_idle" else .103
	var cap:=.182 if id=="button_plaque" else .157
	var pixels:=minf(r.size.y/size.y,r.size.x/size.x/(2.*(crown+cap)+.013))
	var tip:=cap*size.x*pixels
	var knot:=crown*size.x*pixels
	var w:=r.size.x
	var keys:=[.0,cap,.5-crown,.5+crown,1.-cap,1.]
	var pos:=[.0,tip,.5*w-knot,.5*w+knot,w-tip,w]
	for i in 5:
		var src:=Rect2(keys[i]*size.x,0.,(keys[i+1]-keys[i])*size.x,size.y)
		var dst:=Rect2(r.position+Vector2(pos[i],.0),Vector2(pos[i+1]-pos[i],r.size.y))
		u.draw_texture_rect_region(tx,dst,src,tone)
