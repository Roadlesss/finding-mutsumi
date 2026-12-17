extends "res://episodes/moss/embroider.gd"

# Companion plate for the 64 x 80 Mutsumi sheet. Both dolls share the
# same stitch size, ground line, edge ink and face colours.
var poses:={}
func _init():
	super()
	for row in [
		["graphite","514757"],["pewter","6b6c81"],["slate","8491a5"],
		["ash","9aacc0"],["silver","b9c8d2"],["silk","cfdee8"],
		["shine","e8f5ee"],["frost","f9ffef"],["strand0","7c8ba0"],
		["blueblack","28335c"],["lapis","406aa3"],["corn","78c9ff"],
		["glow","e0fcff"],["bronze","7f4d22"],["citrine","b0831d"],
		["jonquil","ffdb2e"],["lemon","fff491"],["brick","8a3036"],
		["ruby","c23135"],["scarlet","f6493a"],["poppy","ff8761"],
		["espresso","55303a"],["chocolate","77474b"],["suede","966056"],
		["toast","ad7964"],["fawn","c69273"],["buff","dba883"],
		["butter","efc9a2"],["oat","ffe3bd"],["charcoal","302739"],
		["plum","47394c"],["iris","68536a"],["denim","4f5570"],
		["grey","8989a0"],["dove","aeb6ca"],["linen","dde2e6"]]:
		ink[row[0]]=Color(row[1])

func _skirt():
	# Only the centre pleat is visible between the two rounded boots.
	fill("deep",[20,55,43,55,43,73,39,75,33,74,27,75,20,74])
	twin("denim",[20,57,31,58,32,72,20,71])
	twin("grey",[18,59,27,60,31,64,31,71,17,69])
	for s in [false,true]:
		_path("dove",_mirror([24,65,24,70],s))
		_path("dove",_mirror([28,65,28,70],s))
		_path("linen",_mirror([24,66,31,67],s))
		_path("denim",_mirror([24,68,31,69],s))
		_path("dove",_mirror([24,70,31,71],s))
		_path("shade",_mirror([26,64,26,71],s))
		_path("linen",_mirror([29,64,29,71],s))
	_path("dove",[31,65,32,65,32,72])

func _cardigan():
	fill("deep",[17,44,45,44,49,55,46,64,34,66,22,65,17,64,14,54])
	twin("chocolate",[18,45,32,46,32,64,22,64,16,61,17,54])
	twin("suede",[18,46,32,46,32,63,26,62,19,61,17,55])
	twin("toast",[21,47,32,47,32,62,28,62,23,60,18,56])
	twin("fawn",[22,48,31,49,32,60,28,60,27,58,23,59,20,56])
	twin("buff",[23,50,31,50,31,58,27,58,24,56])
	twin("butter",[24,51,31,52,31,56,28,56,27,54,23,54])
	_path("chocolate",[18,60,25,62,37,62,45,60])
	_path("buff",[23,62,28,63,36,63,40,62])
	_path("toast",[32,49,32,61])
	_path("oat",[31,54,31,60])
	dot("suede",31,60)
	dot("pin",31,59)
	for s in [false,true]:
		fill("deep",_mirror([19,44,24,51,17,54,12,60,8,59,3,54,9,48,14,46],s))
		fill("toast",_mirror([18,45,23,50,17,52,12,58,10,58,5,54,11,48],s))
		fill("fawn",_mirror([17,46,20,48,13,54,10,56,6,53,11,49],s))
		fill("buff",_mirror([16,46,18,47,14,51,11,54,7,53,11,49],s))
		_path("butter",_mirror([7,52,12,48,16,47],s))
		fill("line",_mirror([5,52,13,58,12,61,9,63,4,63,1,61,1,58],s))
		fill("dust",_mirror([5,54,11,59,10,61,5,62,2,61,2,58],s))
		fill("skin",_mirror([5,55,10,58,8,60,4,61,2,60],s))
		fill("cream",_mirror([5,55,8,58,4,59,3,58],s))
		fill("shade",_mirror([4,53,6,51,13,57,11,60],s))
		fill("white",_mirror([5,53,6,52,12,57,11,58],s))
		_path("fold",_mirror([6,54,10,57],s))
	twin("espresso",[17,44,29,44,32,51,21,50])
	twin("shade",[18,44,30,45,32,50,21,49])
	twin("fold",[19,45,28,45,31,49,21,48])
	twin("white",[19,46,27,46,30,49,24,48,21,48])
	twin("brick",[31,50,25,49,26,54,30,52,28,57,30,58])
	twin("ruby",[31,50,26,50,27,52,30,51,29,56,30,56])
	twin("scarlet",[31,50,27,50,27,51,30,51])
	_path("poppy",[27,50,28,50])
	_path("scarlet",[30,52,29,55])
	band("espresso",52,30,33)
	band("ruby",51,30,33)
	band("scarlet",50,30,32)
	dot("poppy",31,50)

func _boots():
	for s in [false,true]:
		fill("deep",_mirror([11,61,14,58,20,57,24,58,27,62,27,69,25,73,21,75,15,75,11,72,10,69,10,64],s))
		fill("charcoal",_mirror([12,62,16,59,21,58,24,60,26,64,26,69,24,72,21,73,15,73,12,70,11,67],s))
		fill("plum",_mirror([12,62,15,59,20,58,23,60,25,63,22,62,17,62,12,66],s))
		_path("iris",_mirror([12,63,15,60,18,59,21,59,24,62],s))
		_path("pewter",_mirror([14,61,16,60,18,60],s))
		_path("plum",_mirror([13,69,16,72,21,72,24,70],s))

func _bob():
	fill("deep",[6,23,9,15,15,8,22,4,28,3,37,3,44,5,51,10,56,17,58,26,60,32,63,36,60,37,60,41,56,45,51,47,47,48,42,46,21,46,14,48,8,46,4,43,2,40,2,37,0,37,3,32])
	twin("graphite",[5,31,8,21,31,23,32,43,16,46,12,47,7,44,3,40,4,36,2,36])
	twin("pewter",[8,23,16,22,18,40,23,45,16,45,10,44,6,42,4,38,6,34,2,36])
	twin("slate",[6,28,12,22,13,35,18,42,13,42,7,40,6,37,8,34,3,36])
	twin("ash",[7,28,11,22,11,36,13,39,8,37,9,34,5,35])
	for s in [false,true]:
		_path("ash",_mirror([4,36,4,39,7,42],s))
		_path("deep",_mirror([6,39,7,42,10,45],s))
		_path("slate",_mirror([9,37,11,42,14,45],s))
		_path("graphite",_mirror([12,37,14,43,17,45],s))
		_path("slate",_mirror([15,40,18,44,20,45],s))

func _expression(breath:int):
	fill("line",[11,17,47,17,53,28,52,36,48,42,43,45,38,47,25,47,19,45,14,41,10,34])
	fill("dust",[12,20,48,21,51,33,49,39,45,43,37,46,26,46,18,43,13,38,11,30])
	fill("skin",[13,23,46,22,50,30,48,38,43,42,37,45,26,45,18,41,14,37])
	fill("cream",[16,25,44,23,48,29,46,37,40,42,34,43,27,43,21,40,17,37,14,31])
	# Scattered hand-stitched lower lash and twin reflections. The lit
	# half of each iris is below the pupil, the lash stays dark.
	const EYES:=[
		"...######...",
		"..@kkkkkk#..",
		".@kiiiiiik#.",
		"#kiWWnknnik#",
		".wiWWkkkniw.",
		".winnkkknnw.",
		".winaakaani.",
		".winlaaaWnw.",
		"..waalllao..",
		"...biiiib..."]
	for s in 2:
		var dye:={"#":"lashes","@":"deep","k":"deep","W":"moon","w":"white","b":"bite","o":"dust"}
		var tone:=[["bronze","citrine","jonquil","lemon"],["blueblack","lapis","corn","glow"]][s] as Array
		for i in 4:dye["inal"[i]]=tone[i]
		var x:=15+20*s
		var lift:=1 if breath==2 else 0
		_path("bite",[x+1,27-lift,x+4,26-lift,x+8,26-lift])
		for j in EYES.size():
			for i in EYES[j].length():
				var c:String=EYES[j][i]
				if dye.has(c):dot(dye[c],x+i,28+j)
		if s==0:
			_path("lashes",[x-1,29,x+1,30,x+1,32])
			band("deep",31,x-1,x+2)
		else:
			_path("lashes",[x+12,29,x+10,30,x+11,31])
			band("deep",31,x+10,x+12)
		band("pink",38,15+s*26,20+s*26)
		band("pink",39,16+s*26,20+s*26)
		for i in 3:dot("rose",16+s*26+2*i,38+i%2)
	dot("dust",31,37)
	_path("lashes",[27,40,28,41,30,41,31,40,32,41,34,41,35,40])
	dot("red",28,41)
	dot("red",34,41)
	if breath==2:
		band("red",42,30,32)
		band("rose",41,30,32)

func _fringe0(breath:int):
	fill("deep",[6,26,9,16,14,10,21,5,27,3,36,3,44,5,51,10,56,17,58,26,58,34,54,38,52,32,49,30,47,26,45,28,43,23,39,27,37,24,35,28,31,30,29,27,29,30,26,28,24,24,22,27,19,24,17,28,14,25,11,31,9,35,5,34])
	fill("slate",[7,25,10,16,15,10,22,6,28,4,36,4,44,6,50,11,55,18,57,27,57,32,54,35,52,30,49,28,47,23,45,26,43,21,39,25,37,22,35,27,31,29,28,24,28,28,26,26,24,22,22,25,19,22,17,26,14,23,10,30,6,33])
	fill("ash",[7,25,12,15,16,10,23,6,29,4,35,4,42,6,49,10,54,18,56,26,55,32,51,28,47,21,45,25,44,19,40,23,37,20,35,26,32,28,29,22,27,26,24,20,22,24,19,20,17,24,14,22,12,26,8,30])
	fill("silver",[9,23,12,16,17,10,24,6,30,4,36,4,43,6,48,10,52,16,53,22,50,23,46,18,45,22,43,17,40,21,37,17,35,24,32,27,29,19,28,22,24,18,22,21,19,18,16,22,14,20,11,24])
	fill("silk",[11,20,14,14,19,9,25,6,28,5,37,5,44,7,49,12,51,17,47,15,43,15,41,18,38,15,36,17,33,23,30,15,26,16,23,15,20,16,18,14,15,17])
	_path("shine",[13,16,16,12,21,8,27,6,37,6,42,7,47,11])
	_path("frost",[17,11,21,9,25,8])
	_path("ash",[24,21,23,17,23,13,25,9,29,6])
	_path("silver",[32,18,32,12,30,8])
	_path("silver",[37,9,40,13,41,18])
	_path("silk",[37,16,35,22,32,25])
	_path("shine",[15,19,18,16,22,15])
	_path("shine",[24,14,28,14,29,15])
	_path("shine",[38,14,43,14,46,16])
	band("frost",16,17,19)
	band("frost",15,20,21)
	dot("frost",25,15)
	band("frost",14,40,41)
	for s in [false,true]:
		var end:=43 if breath!=1 else 42
		fill("graphite",_mirror([8,23,14,20,15,27,14,35,18,end,14,42,10,39,7,35],s))
		fill("slate",_mirror([8,22,13,18,14,26,13,35,16,end-2,11,38,8,35],s))
		fill("ash",_mirror([9,21,14,18,13,25,12,33,14,39,11,37,8,33],s))
		fill("silver",_mirror([10,21,15,16,12,26,11,34,9,32],s))
		_path("silk",_mirror([12,19,9,26,9,30],s))
		_path("shine",_mirror([10,23,9,26],s))
		_path("slate",_mirror([8,26,7,31,4,34],s))
		_path("silk",_mirror([5,33,7,30,7,26],s))

func seated(frame:=0)->ImageTexture:
	if poses.has(frame):return poses[frame]
	paint=Image.create(W,H,false,Image.FORMAT_RGBA8)
	paint.fill(Color.TRANSPARENT)
	_bob()
	_skirt()
	_cardigan()
	_boots()
	_expression(frame)
	_fringe0(frame)
	var out:=ImageTexture.create_from_image(paint)
	poses[frame]=out
	return out

