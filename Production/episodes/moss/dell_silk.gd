extends "res://episodes/moss/embroider.gd"

# Hand-stitched scenery and musical pieces on the 64-by-80 canvas.
var album:Dictionary={}
func _init():
	super()
	for p in [
		["pearl","fffade"],["flax","eddcb4"],["sand","bda47f"],["beige","9e796c"],["ashes","765868"],
		["felt","216668"],["pool","248477"],["reef","46baa5"],["gale","96e4a0"],["leaf","c5fe76"],
		["ivory","ffefd3"],["almond","d6b88c"],["bark","6e4238"],["black","14182b"],["peacock","183750"],
		["teal","216075"],["steel","385572"],["arctic","2692ac"],["neon","68ebdf"],
		["whitegold","fff5ad"],["brass","b86428"],["toffee","803935"],["cinnabar","b42540"],["apple","ef4443"],
		["coral","ff8170"],["iris","8958ad"],["royal","553980"],["pansy","c182e3"],
		["laurel","325f50"],["fern","367749"],["grass","69b23b"],["chartreuse","b1dc47"],
		["ice","4eb9e7"],["aqua","91eeee"],["river","3168b3"],["cocoa","593446"],["weather","614857"]]:
		ink[p[0]]=Color(p[1])

func _start():
	paint=Image.create(W,H,false,Image.FORMAT_RGBA8)
	paint.fill(Color(0,0,0,0))

func _store(id:String)->ImageTexture:
	var t=ImageTexture.create_from_image(paint)
	album[id]=t
	return t


func _oval(c:String,x:int,y:int,u:int,v:int):
	for j in range(-v,v+1):
		var dx:=roundi(sqrt(maxf(.0,1.-pow(float(j)/v,2.)))*u)
		band(c,y+j,x-dx,x+dx)

func _gem(x:int,y:int,r:int,k:int):
	var c:=[["river","ice","aqua"],["royal","pansy","pin"],["cinnabar","apple","coral"],["fern","chartreuse","leaf"]][k] as Array
	fill("deep",[x,y-r-2,x+r+2,y,x,y+r+2,x-r-2,y])
	fill(c[0],[x,y-r,x+r,y,x,y+r,x-r,y])
	fill(c[1],[x,y-r,x+r,y,x,y+1,x-r,y])
	fill(c[2],[x,y-r,x-1,y+2,x-r,y])
	_path("white",[x-r+2,y,x-1,y-r+3,x+1,y-r+3])
	dot("pin",x+r-2,y+1)

func _sugar():
	fill("cocoa",[4,19,17,9,50,9,60,17,60,64,50,71,12,71,4,63])
	fill("shade",[5,20,51,9,59,18,59,62,49,69,13,69,5,62])
	fill("fold",[8,24,56,20,56,62,50,66,14,66,8,61])
	fill("white",[6,20,16,11,49,11,59,19,51,52,13,52])
	fill("cream",[9,23,18,14,45,14,56,21,50,49,15,49])
	_path("whitegold",[8,20,16,13,48,13,57,20])
	for i in 93:
		var x:=14+(i*727+i*i*3)%37
		var y:=16+(i*19+i*i*13)%32
		dot(["almond","pearl","petal","whitegold"][i%4],x,y)
	for x in [12,15,17,21,26,27,34,38,43,52]:
		band("shade",55+x%4,x,x+1)
		dot("white",x,60+x%4)
	_path("white",[12,57,15,57,17,59,21,59,23,57])
	_path("gold",[26,32,32,23,37,32,32,40,26,32])
	_path("white",[29,32,32,26,34,32,32,37,29,32])
	dot("gold",32,32)

func _jewel(k:int):
	var tone:=[["river","ice","aqua"],["royal","pansy","pin"],["cinnabar","apple","coral"],["fern","chartreuse","leaf"]][k] as Array
	fill("deep",[3,27,13,13,51,13,60,25,60,63,55,69,8,69,3,63])
	fill(tone[0],[5,28,14,15,49,15,58,25,58,62,54,67,9,67,5,62])
	fill(tone[1],[9,31,55,31,55,58,50,62,13,62,9,58])
	fill(tone[2],[6,26,15,16,49,16,57,26,49,34,13,33])
	fill("white",[12,23,17,18,32,18,28,20,20,21,18,24])
	_path("ivory",[12,32,11,34,11,54,14,58])
	fill(tone[0],[18,40,42,58,56,58,55,44,48,35,38,34])
	fill("deep",[19,51,24,45,38,45,43,49,38,56,24,56])
	_oval("deep",26,51,9,7)
	_oval("whitegold",26,51,7,5)
	_oval("gold",25,53,5,3)
	fill("deep",[31,51,31,36,43,39,45,45,35,43,35,51])
	fill("pin",[32,51,32,37,42,40,43,43,34,41,34,51])
	for side in [false,true]:
		for y in [33,59]:
			fill("brass",_mirror([4,y,14,y,14,y+2,10,y+2,10,y+6,4,y+6],side))
			_path("gold",_mirror([5,y+5,5,y+1,13,y+1],side))
	_path("white",[42,19,48,19,50,22])
	dot("moon",17,38)
	dot("moon",17,39)

func _chest(angle:int):
	for x in [12,50]:
		_oval("deep",x,66,6,5)
		_oval("gold",x,65,4,3)
	fill("deep",[3,39,60,39,57,63,51,66,11,66,6,63])
	fill("brass",[5,40,59,40,55,62,51,64,11,64,8,62])
	fill("gold",[8,44,56,44,54,60,51,62,11,62,9,60])
	fill("toffee",[12,47,51,47,49,58,39,58,32,62,22,58,14,58])
	_path("honey",[8,60,12,60,14,63,49,63,51,60,55,60])
	_path("gold",[19,48,19,52,26,56,38,56,45,52,45,48])
	_path("whitegold",[18,49,17,54,25,59,39,59,45,55])
	for x in [11,52]:
		_oval("bark",x,54,3,3)
		_oval("honey",x,53,2,2)
		dot("pin",x-1,52)
	var delta:=mini(11,angle*3)
	fill("deep",_mirror([2,45,2,34,5,26,11,21,19,18,44,18,52,21,58,26,61,34,61,45],false,delta))
	fill("gold",_mirror([4,43,4,33,8,26,13,23,18,20,44,20,50,23,56,27,59,34,59,43],false,delta))
	fill("cinnabar",_mirror([7,38,8,31,15,25,21,22,42,22,49,25,55,31,56,38],false,delta))
	fill("apple",_mirror([8,34,15,27,24,24,43,24,51,28,54,34],false,delta))
	_path("coral",_mirror([13,31,20,26,41,26,47,28],false,delta))
	for side in [false,true]:
		fill("brass",_mirror([10,40,12,30,18,24,20,21,25,21,17,31,16,40],side,delta))
		_path("whitegold",_mirror([11,39,13,30,20,22,23,22,16,31,15,39],side,delta))
	_oval("gold",32,24-delta,4,3)
	dot("whitegold",31,23-delta)
	band("whitegold",40-delta,6,57)
	band("toffee",43-delta,5,58)
	if angle>0:
		var join:=43-delta
		if angle>=4:
			# Back edge foreshortens as the lid travels beyond vertical.
			paint.fill_rect(Rect2i(0,0,64,39),Color.TRANSPARENT)
			var rim:=8+int(3.04*(angle-4))
			fill("deep",[4,37,6,rim+6,10,rim+2,18,rim,45,rim,53,rim+2,57,rim+6,59,37])
			fill("gold",[6,36,8,rim+6,12,rim+3,19,rim+2,44,rim+2,51,rim+3,55,rim+6,57,36])
			fill("toffee",[8,36,10,rim+7,14,rim+5,18,rim+4,45,rim+4,49,rim+5,53,rim+7,55,36])
			if angle<10:
				fill("cinnabar",[11,34,14,rim+8,21,rim+6,42,rim+6,49,rim+8,52,34])
				_path("apple",[13,33,22,rim+8,31,31,41,rim+8,50,33])
			_path("whitegold",[9,rim+5,15,rim+3,23,rim+2,40,rim+2,48,rim+3,54,rim+5])
			for x in [10,47]:
				_oval("brass",x,33,5,4)
				_oval("gold",x,32,4,2)
				band("whitegold",31,x-2,x+1)
		# Flat, elliptical salver with a rolled gold edge and pale inlay.
		fill("deep",[3,join,60,join,62,43,59,46,4,46,1,43])
		fill("brass",[5,join,58,join,61,43,59,45,5,45,2,43])
		fill("honey",[6,join,57,join,60,42,4,42])
		fill("toffee",[8,join+1,55,join+1,57,41,6,41])
		if angle>=4:
			_oval("brass",31,38,24,5)
			_oval("gold",31,37,24,5)
			_oval("whitegold",31,36,23,4)
			_oval("bark",31,36,20,3)
			_oval("almond",31,36,19,3)
			_oval("ivory",31,36,17,2)
			_oval("brass",31,37,13,1)
			band("white",40,13,35)
		band("pin",42,5,58)
		band("gold",44,6,57)
		for x in [9,18,45,54]:
			band("whitegold",45,x,x+1)
		_gem(32,49,8,0)
	else:
		# A tea-shaped enamel clasp and its keyhole, not a drink.
		_oval("deep",44,41,8,7)
		_oval("gold",44,41,6,5)
		_oval("bark",44,41,4,3)
		fill("deep",[15,35,20,31,38,31,44,35,43,43,38,49,34,50,38,53,35,55,24,55,21,53,25,50,19,47,16,42])
		fill("gold",[17,35,21,33,38,33,42,35,41,42,37,47,32,49,36,53,23,53,27,49,21,46,18,42])
		fill("fold",[18,36,41,36,39,43,36,46,30,48,24,46,20,43])
		fill("white",[19,37,37,37,35,44,29,46,24,44,21,42])
		_path("brass",[17,36,26,38,34,38,42,36])
		band("whitegold",34,21,37)
		band("grass",35,20,39)
		band("leaf",35,22,31)
		band("fern",36,23,36)
		_oval("deep",29,41,3,3)
		fill("deep",[29,40,32,46,26,46])
		dot("shade",28,40)
		band("whitegold",52,25,31)

func _parfait():
	# Transparent pressed glass, 64 columns by 100 rows. Draw the foot and
	# back rim before the contents, then the facets on the front wall.
	paint=Image.create(W,100,false,Image.FORMAT_RGBA8)
	paint.fill(Color.TRANSPARENT)
	for p in [
		["mirror","6dbacecc"],["glass","d2fcff68"],["clear","e5fff6aa"],["frost","9ce3f5"],
		["deepglass","4a819f"],["rim","faffff"],["waterglass","8cebef77"],
		["cream0","fcf3ca"],["cream1","ffe6aa"],["custard","ebb26a"],
		["bean","74243f"],["port","9f3950"],["syrup","d16b70"],
		["greentea","558d39"],["teaice","93c244"],["foam","e9fc99"],
		["grove","234e42"],["lemongrass","d6ee5e"]]:
		ink[p[0]]=Color(p[1])
	_oval("deep",31,92,19,6)
	_oval("deepglass",31,91,18,5)
	_oval("frost",31,91,17,4)
	_oval("glass",31,90,16,4)
	_path("rim",[15,90,20,88,26,87,38,87,43,88,47,90])
	_path("rim",[17,92,24,94,36,94,40,93])
	band("frost",89,20,42)
	band("rim",90,25,33)
	band("mirror",92,22,40)
	_path("white",[43,91,45,91])
	fill("deepglass",[22,67,41,67,35,77,35,85,42,90,35,92,28,92,21,90,28,85,28,77])
	fill("frost",[23,68,40,68,34,77,34,86,40,90,34,91,27,91,23,90,29,86,29,77])
	fill("glass",[25,70,38,70,33,77,33,86,38,89,26,89,30,86,30,76])
	_path("rim",[26,72,30,77,30,86,25,89])
	_path("clear",[31,77,31,87,28,89])
	_path("deepglass",[33,79,33,87,35,89])
	_path("rim",[34,84,34,86,38,89])
	_oval("deepglass",31,76,6,3)
	_oval("frost",31,75,5,3)
	_oval("rim",30,74,3,1)
	band("deepglass",77,32,35)
	_oval("deep",31,35,28,8)
	_oval("deepglass",31,34,27,7)
	_oval("clear",31,34,25,6)
	# Twisted cone biscuit with a darker toasted edge and wrapping stripes.
	fill("deep",[39,34,51,3,53,2,59,4,60,6,47,37])
	fill("brass",[40,34,52,4,54,3,59,5,46,36])
	fill("custard",[41,33,52,4,56,5,45,34])
	_path("cream0",[52,5,42,33])
	for i in 4:
		var x:=52-3*i
		var y:=5+7*i
		fill("toffee",[x,y,x+5,y+2,x+4,y+5,x-1,y+2])
		_path("cocoa",[x+3,y+3,x+4,y+4])
		_path("gold",[x-1,y+2,x+2,y+4])
		dot("custard",x+1,y+1)
	_path("cream1",[53,3,57,4,58,5])
	band("cocoa",4,54,56)
	# Mint sprig and fresh matcha scoop.
	fill("grove",[19,22,11,17,7,10,7,6,13,7,18,11,20,17,21,8,26,5,27,10,24,17])
	fill("grass",[18,19,12,16,9,12,8,7,12,9,17,12])
	_path("leaf",[10,9,17,17])
	fill("grass",[20,18,22,9,25,7,25,11,22,16])
	_path("chartreuse",[21,15,24,9])
	_oval("deep",21,25,14,13)
	_oval("grove",21,25,13,12)
	_oval("greentea",21,24,13,11)
	_oval("teaice",20,22,11,9)
	_oval("chartreuse",19,21,10,7)
	_oval("lemongrass",18,19,7,4)
	_path("foam",[12,20,15,17,18,16,23,16])
	band("pearl",17,15,19)
	_path("greentea",[12,27,15,29,21,30,24,29])
	for grain in [[14,23],[11,25],[17,20],[16,24],[21,26],[25,23],[22,20],[25,17],[27,19],[13,19]]:
		dot("teaice",grain[0],grain[1])
	for grain in [[14,21],[16,19],[11,23],[23,18],[19,24]]:dot("foam",grain[0],grain[1])
	# Whipped vanilla cream piped in three lobes with a saved peak.
	fill("cocoa",[25,36,24,32,26,28,30,26,29,23,31,20,35,18,34,16,38,11,41,14,41,17,45,19,47,22,46,24,50,27,51,31,48,35])
	fill("custard",[26,35,25,32,27,29,31,27,30,23,32,21,36,18,35,16,38,13,40,15,40,18,44,20,46,22,45,25,49,28,50,31,47,34])
	fill("cream1",[26,35,26,31,32,28,42,26,46,26,49,29,46,32,38,33])
	fill("pearl",[27,33,27,31,32,29,41,27,46,27,42,30,36,31])
	fill("rim",[28,31,33,29,38,28,36,30,31,31])
	fill("cream0",[31,25,31,23,34,21,40,19,44,21,45,23,41,24,35,25])
	_path("rim",[31,24,34,22,40,20,43,21])
	_path("cream1",[32,26,39,25,44,23])
	fill("rim",[36,18,36,16,38,14,39,17,40,18,35,20])
	# Ruby cherry and bent stalk.
	_path("grove",[35,11,36,6,39,3,43,2])
	_path("bark",[34,11,35,6,38,3,42,2])
	dot("grass",39,4)
	_oval("deep",33,12,7,6)
	_oval("bean",33,12,6,5)
	_oval("cinnabar",33,12,5,5)
	_oval("apple",32,11,5,4)
	_oval("coral",31,10,3,2)
	band("rim",9,30,32)
	dot("rim",29,10)
	band("bean",8,34,36)
	dot("coral",36,14)
	# Cup bowl. Alternating tea custard, bean paste and soft cream.
	fill("deep",[3,34,7,35,17,38,46,38,55,35,59,34,57,43,52,52,48,62,42,69,37,72,26,72,20,69,14,62,10,53,5,44])
	fill("deepglass",[4,34,17,39,46,39,58,34,56,43,51,52,47,61,41,68,36,71,26,71,21,68,15,61,11,52,6,43])
	fill("frost",[5,35,17,39,46,39,57,35,55,43,50,52,46,61,40,67,36,70,27,70,22,67,16,61,12,52,7,43])
	fill("waterglass",[6,35,17,39,45,39,56,35,54,43,49,52,45,61,39,67,35,69,27,69,23,67,17,61,13,52,8,43])
	fill("grove",[13,51,50,51,44,61,39,65,33,67,27,67,22,64,18,60])
	fill("greentea",[14,51,49,51,43,60,38,64,32,65,26,64,20,60])
	fill("teaice",[16,52,44,53,39,60,31,62,24,61,19,58])
	fill("custard",[10,46,52,46,47,55,38,58,28,59,19,57,14,54])
	fill("cream0",[11,46,51,46,46,54,37,56,28,57,19,55,15,53])
	_path("rim",[17,52,24,54,34,54,41,53])
	fill("cocoa",[8,40,54,40,51,47,46,50,38,51,31,53,22,52,14,49,11,47])
	fill("bean",[9,40,53,40,50,47,41,49,31,51,22,50,15,48,11,46])
	for seed in [[15,45],[20,47],[25,48],[30,49],[35,48],[41,47],[46,46]]:
		_oval("port",seed[0],seed[1],2,1)
		dot("syrup",seed[0]-1,seed[1]-1)
	fill("grove",[6,35,18,34,47,35,56,34,52,42,43,45,33,47,22,46,12,43])
	fill("greentea",[7,35,18,34,47,35,55,34,51,41,44,43,35,45,22,44,13,42])
	fill("chartreuse",[6,34,14,31,43,31,56,34,51,39,41,42,31,43,20,42,12,40])
	# Azuki beans and mochi visible in front of the scoop.
	for seed in [[11,33],[16,32],[15,36],[20,35],[24,37],[29,35],[32,38],[52,33]]:
		_oval("bean",seed[0],seed[1],3,2)
		_oval("port",seed[0],seed[1]-1,2,1)
		band("syrup",seed[1]-2,seed[0]-1,seed[0])
	for seed in [[48,32],[41,35],[34,34]]:
		var x:int=seed[0]
		var y:int=seed[1]
		_oval("beige",x,y,5,5)
		_oval("almond",x,y,4,4)
		_oval("cream0",x,y-1,4,3)
		_oval("rim",x-1,y-2,2,2)
		_path("pearl",[x-2,y+1,x,y+2,x+2,y+1])
	_path("deepglass",[4,34,6,37,12,40,20,42,29,43,40,42,51,40,57,37,58,34])
	_path("frost",[5,33,7,36,13,39,21,41,30,42,40,41,51,39,56,36,57,33])
	_path("rim",[4,33,6,36,12,39,20,41,27,42])
	_path("rim",[38,41,47,40,54,37,57,34])
	for s in [false,true]:
		_path("rim",_mirror([7,38,8,43,11,49,14,53],s))
		_path("clear",_mirror([10,40,12,46,17,54,20,60,24,64],s))
		_path("glass",_mirror([15,43,18,49,20,55,25,62,27,65],s))
		_path("rim",_mirror([16,58,20,64,24,67],s))
		_path("frost",_mirror([19,61,25,66,30,68],s))
	_path("clear",[33,44,35,51,34,56,33,59])
	_path("rim",[12,42,14,47])
	band("rim",43,30,35)
	band("rim",68,28,32)
	dot("rim",46,57)
	band("rim",48,44,46)
	dot("rim",45,47)

func _mushroom(k:int):
	var tone:=[["toffee","cinnabar","apple","coral"],["royal","iris","pansy","pink"],["felt","pool","reef","gale"]][k] as Array
	fill("deep",[22,30,41,30,40,52,47,65,45,70,39,73,21,73,15,68,19,55])
	fill("bark",[23,33,40,33,39,53,45,66,43,70,38,71,23,71,17,67,21,54])
	fill("almond",[24,41,36,41,35,53,42,67,38,70,21,69,19,65])
	fill("ivory",[25,49,34,49,31,56,34,65,25,68,21,64])
	_path("almond",[28,57,26,64,27,66])
	_oval("deep",31,35,30,12)
	_oval("brass",31,35,28,10)
	for i in range(5,59,4):
		_path("almond",[31+(i-31)/3,33,i,43-roundi(.01*(i-32)*(i-32))])
	fill("deep",[1,36,2,29,10,19,18,12,28,8,34,8,47,13,56,22,61,31,62,37,53,40,29,35,11,41])
	fill(tone[0],[3,36,4,29,11,20,18,13,28,10,35,10,47,15,55,23,60,32,60,36,53,38,29,33,10,39])
	fill(tone[1],[4,35,5,29,13,20,22,13,33,10,45,15,55,25,59,34,47,35,30,30,9,37])
	fill(tone[2],[5,32,9,25,16,17,26,12,37,12,46,17,53,25,40,26,29,25,15,32])
	fill(tone[3],[13,24,19,17,27,13,37,13,29,15,20,20])
	for q in [Vector3i(9,31,2),Vector3i(17,24,4),Vector3i(29,16,4),Vector3i(34,28,3),Vector3i(46,22,3),Vector3i(54,32,3)]:
		_oval(tone[0],q.x,q.y+1,q.z,q.z)
		_oval("almond",q.x,q.y,q.z,q.z-1)
		_oval("whitegold",q.x-1,q.y-1,q.z-1,q.z-2+1)
		dot("white",q.x-1,q.y-1)
	for s in [false,true]:
		fill("laurel",_mirror([17,72,8,67,9,63,15,65,14,58,21,64,24,71],s))
		fill("grass",_mirror([17,71,10,65,17,68,16,61,22,69],s))
		_path("leaf",_mirror([16,63,20,68],s))

func _butterfly(k:int):
	for s in [false,true]:
		var tip:=[6,16,24][k] as int
		fill("deep",_mirror([31,39,tip+9,24,tip,21,tip+2,40,tip+9,43,tip+3,51,tip+6,57,tip+13,58,31,49],s))
		if k==2:
			fill("whitegold",_mirror([31,38,25,24,26,39,31,45,26,50,28,55,31,51],s))
			continue
		fill("amber",_mirror([30,39,tip+8,27,tip+2,25,tip+5,37,tip+14,41,30,42],s))
		fill("gold",_mirror([29,39,tip+6,30,tip+4,36,28,40],s))
		fill("honey",_mirror([30,43,tip+12,44,tip+6,50,tip+8,55,tip+13,55,30,48],s))
		_path("white",_mirror([tip+3,26,tip+7,27,tip+13,32],s))
		_path("whitegold",_mirror([tip+7,45,tip+16,45],s))
	_oval("deep",32,42,3,10)
	_path("honey",[31,37,31,44,32,46])
	_path("black",[30,36,26,30,23,30])
	_path("black",[33,36,38,32,41,32])

func item(id:String,k:=0)->ImageTexture:
	var key:=id+str(k)
	if album.has(key):return album[key]
	if id=="hand":
		# Keep authored texels intact. Both the canvas and its viewport use nearest sampling.
		var sheet:=preload("res://set/reel_stock.gd").texture("res://episodes/moss/ch4_hand_64x80_native.png",false,false)
		album[key]=sheet
		return sheet
	_start()
	match id:
		"cup":_parfait()
		"sugar":_sugar()
		"box":_chest(k)
		"note":_jewel(k)
		"cap":_mushroom(k)
		"wing":_butterfly(k)
		"cut":_gem(32,42,18,k)
	return _store(key)

