extends RefCounted

const TILE:=32
const BASE:=["291f3d","2b3049","333b4e","4b5260","655663","906769","aa7961","d19569","dfb07a"]
const RIM:=["162d36","1e4240","29574c","377342","509840","7ebb39","b9df58","e1ec82","fff5bd"]
const PIT:=["151428","19192e","1e2137","222841","2c334c","33405a","41485c"]
const BLOOM:=[["a63346","e84949","ffa678"],["9b507c","d86e8d","ffb0ad"],["6d4a95","a276d1","e4c1fa"],["bc7739","f3b937","fff694"],["81a89c","f3f4d5","ffffff"]]
const WALK:=["4e5d44","767044","938950","afa951","d2bd65","f4d686","ffe0a0","fff2a4"]
const LAKE:=["1b344f","1e495e","225975","247688","379899","45c4bd","77eac5","c0f1bc","fbffc1"]
var map:PackedStringArray
var canvas:Image
var rng:=RandomNumberGenerator.new()
var leaf:=[]
var path:=[]
var rock:=[]
var depth:=[]
var bank:=[]
var flowers:=[]
var moss:=[]
var brow:=[]
var blocks:=[]
var stream:=[]
var texture:ImageTexture
var paint:={}
func _palette(shades:Array)->Array:
	var colors:=[]
	for sw in shades:colors.append(Color(sw))
	return colors
func _init():
	leaf=_palette(RIM)
	path=_palette(WALK)
	rock=_palette(BASE)
	depth=_palette(PIT)
	bank=_palette(LAKE)
	for shades in BLOOM:flowers.append(_palette(shades))

func _num(a:int,b:int)->int:return rng.randi_range(a,b)
func _stamp(x:int,y:int,c:Color):
	if x>=0 and y>=0 and x<canvas.get_width() and y<canvas.get_height():canvas.set_pixel(x,y,c)
func _dash(x:int,y:int,w:int,c:Color):
	var start:=maxi(0,x)
	var end:=mini(x+w,canvas.get_width())
	if y>=0 and y<canvas.get_height() and end>start:canvas.fill_rect(Rect2i(start,y,end-start,1),c)

func _petal(x:int,y:int,idx:int):
	var f:Array=flowers[idx]
	_dash(x-2,y,5,f[0])
	_dash(x-1,y+1,3,f[0])
	_dash(x-2,y-1,4,f[1])
	_dash(x-1,y-2,2,f[1])
	_stamp(x-1,y-1,f[2])
	_stamp(x,y-1,leaf[8])
	_stamp(x+1,y,f[1])
	_stamp(x,y-2,f[2])

func _sprout(x:int,y:int,k:int):
	var n:=_num(2,5)
	_dash(x-2,y,5,leaf[k-1])
	_dash(x-1,y-1,3,leaf[k])
	_stamp(x+2,y-2,leaf[k+1])
	for j in range(1,n+1):
		_stamp(x-j/2,y-j,leaf[k if j<3 else k+1])
		if j>2:continue
		_stamp(x-j-1,y-j,leaf[k+1])
	_stamp(x,y-3,leaf[k+2])

func _mound(x:int,y:int,w:int,base:int):
	var slope:=float(_num(6,9))*.1
	for i in range(-w,w+1):
		var d:=roundi(sqrt(w*w-i*i)*slope)
		var light:=clampi(base+roundi(float(-i)*1.34/w),1,5)
		for j in range(-d,d+1):
			var k:=light+clampi(roundi(float(-j)*4.13/w),-2,2)
			if j==d:k-=1
			if _num(0,10)>8:k-=1
			_stamp(x+i,y+j,leaf[clampi(k,0,7)])

func _grass(k:int)->Image:
	canvas=Image.create(32,32,false,Image.FORMAT_RGB8)
	canvas.fill(leaf[4])
	for i in 18:
		_mound(_num(0,31),_num(0,31),_num(4,11),_num(2,4))
	for i in 14:
		var x:=_num(0,31)
		var y:=_num(0,31)
		_sprout(x,y,_num(3,5))
		if i%(5+k%4)==0:_petal(x,y-4,k%flowers.size())
	for i in 18:_stamp(_num(0,31),_num(0,31),leaf[_num(3,6)])
	return canvas

func _stepping(k:int)->Image:
	canvas=Image.create(32,32,false,Image.FORMAT_RGB8)
	canvas.fill(path[3])
	for i in 55:
		var x:=_num(0,31)
		var y:=_num(0,31)
		var size0:=_num(1,7)
		var ink:Color=path[_num(2,4)]
		_dash(x,y,size0,ink)
		_dash(x+2,y+1,size0-2,ink)
	if k%5==1:
		var a:=_num(8,19)
		for j in 5:
			var x:=_num(1,19)
			var y:=a+_num(-5,6)
			_dash(x,y+2,7,path[2])
			_dash(x,y,7,path[4])
			_dash(x+1,y-1,5,path[5])
			_dash(x-1,y+1,9,path[4])
	if k%3==1:_sprout(_num(3,28),_num(7,29),5)
	for j in 12:_stamp(_num(1,30),_num(1,30),path[_num(2,5)])
	return canvas

func _cliff(k:int)->Image:
	canvas=Image.create(32,32,false,Image.FORMAT_RGB8)
	canvas.fill(depth[1])
	for j in range(-1,4):
		var a:=j*11
		var offset:=7 if k%2==1 else 3
		for h in range(-1,3):
			var x:=a+_num(-2,2)
			var y:=h*16+offset+_num(-5,5)
			var l:=_num(2,3)
			var len0:=_num(13,21)
			for t in len0:
				var shade:=l if t<len0-3 else l-1
				_dash(x,y+t,8,depth[shade])
				_dash(x,y+t,_num(1,3),depth[shade+1])
				if t==1:_dash(x+1,y+t,5,depth[shade+2])
				if t<2:_stamp(x+7,y+t,depth[1])
	for i in 29:
		var x:=_num(0,31)
		var y:=_num(0,31)
		_dash(x,y,_num(1,4),depth[_num(1,4)])
	return canvas

func _pool(k:int)->Image:
	canvas=Image.create(32,32,false,Image.FORMAT_RGB8)
	canvas.fill(bank[2])
	for i in 62:
		var x:=_num(0,31)
		var y:=_num(0,31)
		_dash(x,y,_num(4,14),bank[_num(1,3)])
		if i%5==0:
			_dash(x-2,y-1,_num(2,5),bank[4])
			_stamp(x,y,bank[5])
	return canvas

func _area(x:int,y:int)->String:
	if x<0 or y<0 or y>=map.size() or x>=map[y].length():return "#"
	return map[y][x]
func _dry(x:int,y:int)->bool:return not _area(x,y) in ["#","A","B","C"]
func _blue(x:int,y:int)->bool:
	return (x>=11 and x<=15 and y>=10 and y<=12) or (x>=18 and x<=19 and y>=3 and y<=11) or (x>=15 and x<=20 and y>=14 and y<=18)

func _strand(x:int,y:int,length:int,tint:int):
	var ox:=x
	for i in length:
		x=ox+roundi(1.72*sin(float(i)*.237+x*.18))
		_stamp(x,y+i,leaf[tint])
		if i%4==0:
			var s:=1 if i%8==0 else -1
			_stamp(x+s,y+i,leaf[tint+1])
			_stamp(x+s*2,y+i-1,leaf[tint+2])
			_stamp(x+s,y+i+1,leaf[tint+1])
			if _num(0,11)==1:_petal(x+s*2,y+i+1,_num(0,4))

func _tuft(x:int,y:int,flower:int,brier:bool):
	_mound(x,y,_num(4,8),_num(3,5))
	_sprout(x,y,_num(3,5))
	if _num(0,4)==0:_petal(x,y-_num(2,6),flower)
	if brier and _num(0,3)==0:_strand(x,y,_num(9,27),_num(1,3))

func _edge(x:int,y:int):
	var u:=x*32
	var v:=y*32
	var f:=posmod(x*7+y*19,5)
	if not _dry(x,y+1):
		for c in 32:
			var h:=_num(14,21)
			for j in range(2,h):
				_stamp(u+c,v+31+j,rock[clampi(4-j/6+(c%11)/4,0,6)])
		for i in 9:_tuft(u+4*i,v+33+_num(-2,3),f,true)
	if not _dry(x,y-1):
		for i in 9:_tuft(u+4*i,v+_num(-2,4),f,false)
	if not _dry(x-1,y):
		for i in 8:_tuft(u+_num(-2,2),v+i*4+2,f,false)
	if not _dry(x+1,y):
		for i in 8:_tuft(u+31+_num(-2,2),v+i*4+2,f,false)

func build(rows:PackedStringArray):
	map=rows
	rng.seed=965822
	for j in 10:
		moss.append(_grass(j))
		brow.append(_stepping(j))
		blocks.append(_cliff(j))
		stream.append(_pool(j))
	canvas=Image.create(32*map[0].length(),32*map.size(),false,Image.FORMAT_RGB8)
	canvas.fill(depth[0])
	for y in map.size():
		for x in map[y].length():
			var a:=Vector2i(x,y)*32
			var dry:=_dry(x,y)
			var wet:=_blue(x,y)
			var use_tiles:=brow if dry else (stream if wet else blocks)
			canvas.blit_rect(use_tiles[_num(0,9)],Rect2i(0,0,32,32),a)
			if dry and _area(x,y)==".":
				for i in _num(1,3):
					var size0:=_num(5,12)
					var side:=_num(0,3)
					var edge:=Vector2i(_num(0,32-size0),_num(0,32-size0))
					if side==0:edge.x=0
					if side==1:edge.x=32-size0
					if side==2:edge.y=0
					if side==3:edge.y=32-size0
					for j in range(2,size0):
						var f:=roundi(sin(float(j)*PI/size0)*size0*.5)
						var d:=edge+Vector2i(size0/2-f,j)
						canvas.blit_rect(moss[(x+y+i)%10],Rect2i(d,Vector2i(2*f,1)),a+d)
			if not dry and not wet:
				for j in 3:
					var pt:=a+Vector2i(_num(0,31),_num(0,31))
					_mound(pt.x,pt.y,_num(4,13),1)
					if j==0:_strand(pt.x,pt.y,_num(19,43),1)
					if j==2 and _num(0,4)==0:_petal(pt.x,pt.y-2,_num(0,4))
	for y in map.size():
		for x in map[y].length():
			if _dry(x,y):_edge(x,y)
	texture=ImageTexture.create_from_image(canvas)
	blocks.clear();moss.clear();brow.clear();stream.clear()
	canvas=null

