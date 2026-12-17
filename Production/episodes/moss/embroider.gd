extends RefCounted

# Each co-ordinate here is an integer cross-stitch. New poses use the
# same swatches and seams. No camera image enters the sprite sheet.
const W:=64
const H:=80
const DYES:={
	"deep":"2a203a","line":"463545","lily":"eaf5ab","pin":"fff7cc","petal":"fffdf5",
	"strand":"d0e78d","mint":"b0d678","green":"8cbd6e","moss":"699764","ivy":"4b7657",
	"pine":"355044","shadow":"454d4a","bite":"99715b","rose":"f08c88",
	"skin":"ffdfc4","cream":"fff1d6","dust":"f6b29a","pink":"ffaba2","red":"bf5864",
	"lashes":"482534","amber":"b95933","tea":"8e4431","gold":"f19b39","honey":"ffdc6f",
	"moon":"f9fbff","ink":"192142","navy":"252d54","seam":"304479","blue":"24569a",
	"sky":"4d8bcd","periwinkle":"79b2e2","white":"eff9ff","fold":"b9d9ec","shade":"798bb8",
	"sole":"3e3651","heel":"715069","leather":"594662","button":"d89352",
	"mocha":"844e4a","cocoa":"b37567","stitch":"e5a798","tread":"282138"}
var turn_left:=false
var paint:Image
var ink:={}
static var memory:Dictionary={}

func _init():
	for k in DYES:ink[k]=Color(DYES[k])

func dot(c:String,x:int,y:int):
	paint.set_pixel(W-1-x if turn_left else x,y,ink[c])

func band(c:String,y:int,a:int,b:int):
	if a>b:return
	paint.fill_rect(Rect2i(W-1-b if turn_left else a,y,b-a+1,1),ink[c])

func _path(c:String,xy:Array):
	var last:=Vector2i(xy[0],xy[1])
	dot(c,last.x,last.y)
	for i in range(2,xy.size(),2):
		var pt:=Vector2i(xy[i],xy[i+1])
		var d:=pt-last
		var n:=maxi(absi(d.x),absi(d.y))
		for j in range(1,n+1):
			var at:=last+Vector2i(roundi(float(d.x*j)/n),roundi(float(d.y*j)/n))
			dot(c,at.x,at.y)
		last=pt

func fill(c:String,xy:Array):
	var pts:=PackedVector2Array()
	var low:=H
	var high:=0
	for i in range(0,xy.size(),2):
		var pt:=Vector2(xy[i],xy[i+1])
		low=mini(low,int(pt.y))
		high=maxi(high,int(pt.y))
		pts.append(pt)
	for i in range(low,high+1):
		var row:Array[float]=[]
		var prev:=pts[-1]
		for pt in pts:
			if (prev.y<=i and pt.y>i) or (pt.y<=i and prev.y>i):
				row.append(prev.x+(i-prev.y)*(pt.x-prev.x)/(pt.y-prev.y))
			prev=pt
		row.sort()
		for k in range(0,row.size()-1,2):band(c,i,ceili(row[k]),floori(row[k+1]))
	_path(c,xy+[xy[0],xy[1]])

func _mirror(xy:Array,back:bool,up:=0)->Array:
	var list:=[]
	for i in range(0,xy.size(),2):
		list.append(63-xy[i] if back else xy[i])
		list.append(xy[i+1]-up)
	return list
func twin(c:String,xy:Array):
	fill(c,xy)
	fill(c,_mirror(xy,true))

func _braids(step:int):
	var tip:=1 if step==1 else 0
	fill("deep",[9,20,54,20,56,47,59,54,58,59,54,63,48,62,47,66,42,63,20,64,14,61,10,63,6,57,8,53])
	twin("ivy",[11,25,30,37,25,56,19,61,14,56,11,61,8,58,7,56,9,48])
	twin("moss",[11,31,22,39,18,56,13,53,11,59,9,56,10,50])
	twin("green",[11,33,17,39,13,44,11,54,10,51])
	_path("pine",[45,45,51,55,53,58-tip])
	_path("mint",[8,39,8,49,6,55-tip,6,57])

# The pose is seated even when moving. The two corded seams belong
# to one continuous pleated skirt. No leg ever drops below this line.
func _hem():
	fill("deep",[17,59,44,59,48,65,55,71,54,73,50,74,47,73,43,75,36,74,33,76,29,76,25,74,20,75,16,73,12,74,8,72,13,66])
	fill("navy",[17,60,44,60,48,67,53,71,50,73,46,72,43,74,36,73,32,75,29,75,25,72,20,74,15,71,11,72])
	for f in [false,true]:
		fill("blue",_mirror([21,60,25,61,20,70,18,72,13,69],f))
		fill("seam",_mirror([21,64,16,70,18,72,20,71],f))
		fill("blue",_mirror([27,61,31,62,30,73,24,71],f))
		_path("sky",_mirror([27,63,26,68,25,69],f))
		_path("periwinkle",_mirror([12,68,18,70,20,70,24,69,31,72],f))
		_path("fold",_mirror([12,68,17,70,18,70],f))
		_path("sky",_mirror([11,70,18,72,20,72,24,71,31,74],f))
	_path("ink",[16,62,22,63,39,63,47,62])

func _shirt():
	fill("deep",[18,44,44,44,48,61,45,64,19,64,15,61])
	fill("navy",[19,46,43,46,46,61,41,63,20,63,17,61])
	fill("blue",[21,47,42,47,44,60,31,62,19,60])
	_path("seam",[20,58,29,60,36,60,43,57])
	twin("shade",[15,45,27,45,32,53,23,57])
	twin("fold",[16,45,27,45,31,53,24,55])
	twin("white",[17,45,25,45,29,51,23,54])
	twin("navy",[25,46,31,47,31,53,28,50])
	_path("sky",[28,48,31,49,35,48])
	twin("ink",[30,53,26,55,26,62,29,60,32,55])
	twin("shade",[30,54,27,55,27,60,30,58,31,55])
	twin("fold",[30,54,28,56,28,59,30,57])
	band("fold",53,30,33)
	band("shade",54,31,32)
	band("gold",56,38,40)
	dot("honey",39,55)
	dot("honey",38,56)

func _front_shoes():
	for f in [false,true]:
		fill("deep",_mirror([12,61,15,58,22,58,25,60,27,65,26,72,23,76,15,76,11,73,10,66],f))
		fill("mocha",_mirror([12,63,15,59,22,59,25,62,26,66,25,72,22,75,15,75,12,72],f))
		fill("tread",_mirror([12,62,15,59,21,59,24,62,25,66,24,72,21,75,16,75,12,72,11,67],f))
		fill("sole",_mirror([13,62,16,60,20,60,23,63,22,67,18,68,13,66],f))
		_path("leather",_mirror([12,64,13,62,15,61,18,61],f))
		_path("cocoa",_mirror([23,60,25,64,25,68],f))

# A small pale clasp sits on her left temple. On the opposite side
# we see the loose curl, never a copy of this clasp.
func _clasp(x:int,y:int,edge:=false):
	var rows:=["..ll....",".lwwlll.","lwwpwwwl","lplppwpl",".lssspl.","..llll.."]
	if edge:rows=[".ll..","lwwl.","lwpwl","lpppl",".lsl.","..l.."]
	var yarn:={"l":"pine","w":"petal","p":"fold","s":"shade"}
	for j in rows.size():
		for i in rows[j].length():
			var thread:String=rows[j][i]
			if yarn.has(thread):dot(yarn[thread],x+i,y+j)

func _ear(x:int,y:int,s:=0):
	var arch:=[0,2,2,0,5,0,7,2,7,6,5,9,2,9,0,7]
	for i in range(0,arch.size(),2):
		arch[i]+=x
		arch[i+1]+=y
	fill("line",arch)
	fill("dust",[x+1,y+3,x+2,y+1,x+5,y+1,x+6,y+3,x+6,y+6,x+4,y+8,x+2,y+8,x+1,y+6])
	fill("skin",[x+1,y+3,x+3,y+1,x+5,y+2,x+4,y+6,x+2,y+7,x+1,y+5])
	_path("rose",[x+2+s,y+4,x+3+s,y+3,x+4+s,y+5])

func _sleeve(right:bool,up:int):
	var outer= _mirror([19,43,22,52,14,60,8,60,4,57,5,52,9,48,13,46],right)
	if up==0:
		fill("ink",outer)
		fill("blue",_mirror([18,44,20,51,14,58,8,56,7,52,12,48],right))
		fill("sky",_mirror([16,46,13,50,13,53,9,52,12,48],right))
		_path("fold",_mirror([8,51,15,57],right))
		fill("line",_mirror([6,53,12,59,9,62,5,62,3,59,3,56],right))
		fill("dust",_mirror([6,54,10,59,9,61,5,61,4,59,4,56],right))
		fill("skin",_mirror([6,55,9,59,6,60,4,58],right))
	else:
		fill("ink",_mirror([4,40,12,37,18,47,18,51,13,55,7,52,4,47],right,up))
		fill("blue",_mirror([5,42,12,39,17,47,15,53,12,53,8,50],right,up))
		fill("sky",_mirror([8,42,11,41,13,46,11,49,8,47],right,up))
		_path("white",_mirror([6,44,12,41],right,up))
		fill("line",_mirror([2,40,2,35,4,32,8,32,11,34,12,39,5,42],right,up))
		fill("dust",_mirror([3,39,3,35,5,33,8,33,10,35,11,38,5,41],right,up))
		fill("cream",_mirror([3,38,4,35,6,33,8,34,8,37,5,39],right,up))
		_path("rose",_mirror([9,37,9,39],right,up))

func _crown():
	fill("deep",[7,19,9,14,13,9,17,6,23,3,38,3,44,4,50,8,54,13,57,20,58,28,56,35,54,42,48,46,40,48,21,47,10,39,7,30])
	fill("moss",[8,19,11,12,17,7,24,4,39,4,45,6,51,10,54,15,57,22,56,31,51,42,19,44,12,37,8,29])
	fill("mint",[9,20,12,12,17,7,24,4,39,4,45,6,51,10,54,15,56,21,53,29,16,31,9,27])
	fill("strand",[11,18,14,11,21,6,27,4,38,4,45,7,50,11,53,17,37,20,24,18,14,24,12,22])
	fill("lily",[15,13,20,8,26,5,36,5,41,7,30,8,20,13,18,13,15,16])
	_path("pin",[18,10,21,8,28,6,33,6])
	_path("green",[19,9,23,7,30,5,37,5])
	_path("lily",[40,6,47,9,53,15])
	_path("pin",[45,7,49,10,51,12])
	_path("strand",[20,11,26,9,34,8])
	_path("mint",[36,5,40,8,42,11])
	_path("green",[50,13,53,20,53,28])
	_path("moss",[54,20,55,24,54,30])

func _light():
	fill("pin",[12,17,16,14,18,14,16,17,14,18,13,21])
	_path("lily",[12,22,14,18,18,17])
	band("pin",15,21,24)
	band("lily",16,20,23)
	dot("pin",26,15)
	_path("lily",[28,15,31,14,34,14])
	_path("pin",[34,12,39,12,40,14,36,13,34,14])
	_path("lily",[42,14,45,13,47,16,44,16])
	dot("pin",44,14)

func _fringe():
	fill("moss",[14,14,43,12,50,22,52,29,48,23,43,19,38,26,35,27,23,29,22,23,17,30,13,36])
	fill("mint",[15,14,43,12,50,22,50,25,43,17,39,24,34,26,24,27,22,21,17,28,14,32])
	fill("strand",[17,13,41,11,44,15,40,16,36,23,32,25,33,20,29,25,24,26,23,18,21,22,16,26])
	fill("lily",[24,15,29,12,25,18,25,23,23,19])
	_path("green",[25,27,29,26,32,19])
	_path("moss",[34,26,38,24,41,19,42,16])
	_path("lily",[37,15,36,19,34,23])
	_path("green",[19,18,16,22,15,26])
	_path("pin",[12,15,8,17,5,23,4,28,4,33,6,37])
	_path("pine",[12,13,7,16,4,22,3,28,3,34,6,38,6,32])
	_path("mint",[10,15,6,20,5,24,5,33,6,35])
	_light()
	for s in [false,true]:
		fill("pine",_mirror([10,24,14,25,15,38,19,45,21,48,16,46,11,40,9,33],s))
		fill("green",_mirror([10,25,13,25,14,38,18,45,15,43,11,38],s))
		fill("strand",_mirror([11,24,13,25,13,36,11,33],s))
		_path("lily",_mirror([12,27,12,30,13,33],s))
	_clasp(50,19,true)

func _eyes(expression:String,dx:int):
	# Sewn brow, auburn rim, walnut pupils, two golden facets and catchlights.
	var rows=[
		"..llllll..",
		".lkkkkkkll",
		"lkiiaaaiik",
		".kiWWaaiik",
		".wiWWkkaiw",
		".wiahkkaiw",
		".wiahhaaip",
		".piaghhggp",
		"..tghhWht.",
		"...tttt..."]
	var yarn={"l":"lashes","k":"deep","i":"tea","a":"amber","W":"moon","w":"white","p":"cream","h":"gold","g":"honey","t":"bite"}
	for s in [0,1]:
		for j in 2:
			band("rose",38+j,15+dx+s*27,21+dx+s*27)
		for j in 3:
			dot("dust",16+j*2+s*27+dx,39)
		var x:int=17+19*s+dx
		var height:=28
		band("bite",26,x+1,x+7)
		dot("bite",x,27)
		if expression in ["happy","blink"]:
			var blink:=expression=="blink"
			var y:=34 if blink else 33
			var bump:=1 if blink else -1
			_path("lashes",[x-1,y,x+2,y+bump,x+6,y+bump,x+9,y])
			band("deep",y+1+bump,x+2,x+6)
			_path("lashes",[x-1,y+1,x,y,x+1,y+bump,x+7,y+bump,x+8,y,x+9,y+1])
			dot("lashes",x if s==0 else x+8,y)
			continue
		if expression=="gasp":height=27
		for j in rows.size():
			for i in rows[j].length():
				var key:String=rows[j][i]
				if yarn.has(key):dot(yarn[key],x+i,height+j)
		band("lashes",height+2,x-1 if s==0 else x+8,x if s==0 else x+10)
		dot("lashes",x if s==0 else x+9,height+1)
		dot("lashes",x if s==0 else x+10,height+3)
		dot("tea",x+3,height+6)
		dot("lashes",x+5,height+4)
		dot("lashes",x+5,height+5)
		dot("tea",x+5,height+6)

func _face(expression:String,dx:int):
	fill("line",[12,21,40,15,51,22,53,34,51,39,46,44,38,47,26,47,19,45,14,41,11,36])
	fill("dust",[13,21,40,16,51,23,52,34,50,39,45,43,38,46,26,46,19,44,14,40,12,36])
	fill("skin",[14,23,42,17,49,25,50,33,48,39,43,43,36,45,28,45,18,42,15,37])
	fill("cream",[17,27,42,20,48,26,47,34,42,40,38,43,27,43,21,40,17,33])
	_eyes(expression,dx)
	if expression in ["gasp","talk","happy"]:
		band("lashes",40,30+dx,33+dx)
		band("red",41,30+dx,33+dx)
		band("pink",42,31+dx,32+dx)
	else:
		band("red",41,30+dx,33+dx)
		dot("red",29+dx,40)
		dot("red",34+dx,40)
	dot("dust",32+dx,38)

func _rear(step:int):
	# A turn exchanges left and right. Only the last few rows of the long
	# locks trail the bounce. Her left clasp is hidden by the crown.
	var drift:=1 if step==1 else (-1 if step==2 else 0)
	fill("deep",[7,26,56,25,54,43,55,52,53,58,52,56,47,61,43,62,40,59,36,63,32,64,28,62,26,59,25,64,19,57,16,62,13,58,12,61,9,57,8,50,9,39])
	fill("pine",[8,25,55,27,53,42,54,51,53,56,52,54,46,60,43,61,40,57,36,62,32,63,29,61,26,57,24,61,19,55,16,60,13,56,12,59,10,55,9,49])
	fill("moss",[8,21,55,20,53,35,53,52,51,52,46,59,43,59,40,55,36,61,32,61,26,55,24,59,19,53,16,58,13,54,12,57,10,51])
	fill("green",[9,19,20,12,49,13,55,19,52,37,52,51,50,49,46,56,43,57,40,53,36,59,33,58,27,52,24,56,20,51,16,55,14,51,12,54,11,44])
	fill("mint",[10,18,19,12,44,10,54,18,51,37,51,48,49,46,47,52,44,54,40,49,37,55,34,54,29,50,25,53,20,48,16,51,13,47,11,32])
	fill("strand",[12,18,20,10,43,9,51,16,49,36,46,46,45,42,43,35,40,46,36,49,31,46,31,39,28,49,24,48,20,42,18,36,16,46,14,43])
	for r in [false,true]:
		var d:=-drift if r else drift
		_path("ivy",_mirror([10,34,10,43,10+d,51,12+d,55],r))
		_path("green",_mirror([12,27,13,36,13+d,44,14+d,50],r))
		_path("ivy",_mirror([16,48,17+d,53,16+d,58],r))
		_path("moss",_mirror([19,52,21+d,56],r))
		_path("mint",_mirror([21,28,23,34,24+d,39],r))
		_path("strand",_mirror([13,31,14,37,14+d,41],r))
	_path("lily",[17,16,17,21,18,26,18,34])
	_path("lily",[22,20,24,26,24,29])
	_path("lily",[43,18,42,21,42,26])
	_path("mint",[30,29,30,39,28+drift,47])
	_path("green",[30,49,30+drift,54,27+drift,58])
	_path("moss",[33,54,32+drift,59,34+drift,61])
	_path("mint",[47,26,46,34,46+drift,42])
	_path("strand",[39,43,38+drift,51])
	_light()


# Shared sewing pattern. View 1 shows two soles turned in perspective,
# view 2 foreshortens them into one, view 3 hides them behind the hem.
func _side_hem():
	fill("deep",[19,57,42,57,45,64,50,71,49,73,43,73,39,75,34,74,29,75,24,74,19,76,13,74,10,72])
	fill("navy",[20,58,41,58,48,71,43,72,39,74,34,73,29,74,24,73,19,75,13,73,12,71])
	fill("blue",[21,61,24,61,16,72,12,71])
	fill("blue",[26,61,30,61,28,72,19,72])
	fill("blue",[32,61,37,61,41,71,33,73])
	fill("blue",[39,61,42,61,48,71,44,72])
	_path("sky",[22,64,17,70,19,69])
	_path("sky",[33,64,35,70])
	_path("periwinkle",[13,69,18,71,20,71,25,69,30,71,34,71,39,69,43,70,47,68])
	_path("fold",[14,69,17,70])
	_path("fold",[24,69,26,69,28,70])
	_path("fold",[36,70,39,69,41,69])
	_path("sky",[12,71,17,73,20,73,25,71,30,73,34,73,39,71,43,72,48,70])
	_path("ink",[17,63,26,64,36,64,44,63])

func _rear_boot():
	fill("deep",[34,65,46,64,49,60,53,58,59,59,62,62,62,72,60,75,55,76,47,75,41,73,34,73])
	fill("mocha",[36,66,47,65,51,61,55,59,60,61,61,65,61,72,59,74,53,75,43,72,36,72])
	fill("cocoa",[49,62,52,60,58,60,60,63,59,70,55,73,50,73,47,69])
	_path("stitch",[49,64,51,61,54,60,57,60])
	_path("leather",[46,66,47,71,49,74,51,74])
	_path("sole",[61,63,61,69,60,72])

func _short_boot():
	# Pure side view (view==2) drawn UNDER _side_hem(): skirt drapes over thigh; short stubby shoe peeks cleanly under chin.
	fill("deep",[39,65,45,64,49,62,53,63,55,66,55,72,53,75,48,76,41,75,38,73])
	fill("mocha",[40,66,46,65,49,63,53,64,54,67,54,72,52,74,47,75,41,74])
	fill("cocoa",[45,65,49,64,52,65,52,71,49,73,46,73,44,69])
	_path("stitch",[46,66,49,64,52,65])
	fill("tread",[51,64,53,65,54,67,54,72,52,74,50,73,50,68])
	_path("sole",[52,65,51,68,51,72])

func _two_boots():
	fill("deep",[27,65,44,64,49,60,53,58,59,59,62,63,62,71,60,75,53,76,47,75,39,73,28,73])
	fill("mocha",[28,66,45,65,49,61,54,59,60,61,61,68,60,74,54,75,47,74,39,72,28,72])
	fill("cocoa",[47,66,49,62,52,60,57,60,53,71,51,74,48,72])
	fill("tread",[54,61,58,59,61,63,61,72,58,75,53,75,52,73,52,66])
	fill("sole",[55,62,58,61,60,64,59,68,54,68,54,65])
	_path("stitch",[51,61,54,59,57,59])
	fill("deep",[28,64,32,62,36,59,43,58,48,61,50,66,50,72,47,75,42,76,35,76,30,74,27,73])
	fill("mocha",[29,65,35,62,37,59,44,59,48,62,49,71,46,74,38,75,32,74,29,72])
	fill("cocoa",[31,66,34,62,38,60,42,60,37,66,37,73,33,73,30,71])
	_path("stitch",[33,64,35,62,38,60,42,59])
	fill("tread",[38,62,41,59,45,60,48,63,49,67,48,72,45,75,39,75,37,72,36,67])
	fill("sole",[39,62,41,60,45,61,47,64,46,68,38,69,37,66])
	_path("leather",[38,65,39,63,41,62,43,62])

func _side_shirt(v:int):
	fill("deep",[22,44,40,43,46,52,47,60,44,64,18,64,18,57])
	fill("navy",[22,45,39,45,45,52,46,61,41,63,20,62,19,55])
	fill("blue",[23,46,39,47,44,54,44,59,35,62,22,60])
	_path("seam",[21,57,28,60,36,59])
	if v==3:
		fill("shade",[28,45,39,44,45,51,39,49,29,50])
		fill("white",[30,46,39,45,43,49,39,48,34,49])
		return
	if v==1:
		fill("ink",[26,46,44,44,48,47,47,57,42,55,35,58,26,52,18,50])
		fill("shade",[25,45,36,46,41,53,35,56,25,50,18,51])
		fill("fold",[25,45,36,46,40,52,35,55,26,49,19,50])
		fill("white",[25,45,35,46,39,52,35,53,27,48,21,49])
		fill("white",[44,45,46,47,47,55,42,53])
		fill("shade",[41,53,38,56,37,62,40,58,41,56,44,60,45,56])
		_path("fold",[39,58,40,55,42,54,44,57])
		if turn_left:band("gold",56,33,35)
	else:
		fill("shade",[28,44,38,45,44,51,45,57,35,50,28,49,18,53,22,47])
		fill("fold",[28,44,38,45,43,51,43,55,35,49,28,48,19,52,23,47])
		fill("white",[28,44,38,45,42,51,36,48,29,47,21,50,24,47])
		_path("shade",[45,55,46,57,46,61,45,59])
		if turn_left:band("gold",56,42,43)

func _mitt(x:int,y:int,rise:int):
	y-=rise
	fill("deep",[x-7,y-1,x-5,y-9,x-1,y-12,x+4,y-12,x+7,y-7,x+7,y-1,x+5,y+4,x+2,y+7,x-3,y+7,x-6,y+5])
	fill("navy",[x-6,y-2,x-4,y-9,x,y-11,x+4,y-11,x+6,y-6,x+6,y,x-5,y+4])
	fill("blue",[x-5,y-3,x-3,y-9,x+1,y-11,x+4,y-9,x+5,y-5])
	_path("sky",[x-4,y-6,x-2,y-9,x+1,y-10])
	_path("fold",[x-6,y-1,x-3,y-4,x+2,y-4,x+6,y-2])
	_path("sky",[x-6,y,x-3,y-3,x+2,y-3,x+6,y-1])
	fill("line",[x-6,y+1,x-3,y-2,x+2,y-2,x+6,y,x+6,y+4,x+2,y+7,x-3,y+7,x-6,y+5])
	fill("dust",[x-5,y+1,x-2,y-1,x+2,y-1,x+5,y+1,x+5,y+4,x+2,y+6,x-3,y+6,x-5,y+4])
	fill("skin",[x-5,y+2,x-2,y-1,x+1,y-1,x+4,y+1,x+2,y+4,x-2,y+5,x-4,y+4])
	_path("cream",[x-4,y+2,x-2,y,x,y])

func _near_eye(x:int,y:int,expression:String,shape:int):
	# Three stitched silhouettes. A turned face retains the light on
	# the camera side of each iris, even on the narrow temple profile.
	var plate:=[
		["..lllllll..",".lkkkkkkll.","lkiiaaaiikl",".kiWWaaiik.",".wiWWkkaiw.",".wiahkkaiw.",".wiahhaaip.",".piaghhggp.","..tghhWht..","...ttttt..."],
		[".llll..","lkkkkl.",".iaaikl",".Wkaik.",".Wkaiw.",".ihaiw.",".ihahp.",".ighhp.",".thgWt.","..ttt.."],
		[".lll.","lkkkl","kiaik","kWaik","pWkai","pikai","pihai","pighp",".thht","..tt."]]
	var yarn:={"l":"lashes","k":"deep","i":"tea","a":"amber","W":"moon","w":"white","p":"cream","h":"gold","g":"honey","t":"bite"}
	var eye:Array=plate[shape]
	var end:=x+str(eye[0]).length()-1
	_path("bite",[x,y-1,x+1,y-2,end-1,y-2])
	if expression in ["happy","blink"]:
		var bend:=-1 if expression=="happy" else 1
		_path("lashes",[x,y+5,x+1,y+5+bend,end-1,y+5+bend,end,y+5])
		band("deep",y+6+bend,x+1,end-1)
		return
	if expression=="gasp":y-=1
	for j in eye.size():
		for i in eye[j].length():
			var thread:String=eye[j][i]
			if yarn.has(thread):dot(yarn[thread],x+i,y+j)
	if turn_left and shape!=1:
		dot("tea",x+1,y+3)
		dot("gold",x+1,y+4)
		dot("moon",end-2,y+3)
		dot("moon",end-2,y+4)

func _cheek(x:int,y:int):
	band("pink",y,x,x+5)
	for k in 3:dot("rose",x+2*k,y+1)

func _quarter_face(expression:String):
	fill("line",[14,28,33,16,49,14,53,20,53,35,51,41,45,46,39,48,27,47,18,44,12,37])
	fill("dust",[15,28,33,17,48,15,52,21,52,35,50,41,44,46,39,47,27,46,18,43,13,37])
	fill("skin",[16,30,35,18,47,16,51,21,51,36,49,41,43,45,37,46,29,45,19,42,16,36])
	fill("cream",[26,29,39,20,48,21,51,30,49,39,43,43,36,44,29,40])
	_ear(16,31)
	_near_eye(29,28,expression,0)
	_near_eye(45,28,expression,1)
	_cheek(30,38)
	band("rose",38,48,50)
	dot("dust",44,38)
	if expression in ["gasp","talk","happy"]:
		band("lashes",40,41,44)
		band("red",41,41,44)
		band("pink",42,42,43)
	else:
		band("red",41,41,44)
		dot("red",40,40)
		dot("red",45,40)

func _profile_face(expression:String):
	fill("line",[17,31,44,14,49,21,50,32,51,37,50,41,45,46,40,48,25,47,17,43])
	fill("bite",[18,32,44,15,48,21,49,32,50,37,49,41,44,46,38,47,25,46,17,42])
	fill("dust",[18,32,44,16,48,22,48,32,50,37,49,41,44,45,38,46,25,45,18,42])
	fill("skin",[20,33,44,17,47,22,48,33,49,38,48,41,43,45,36,45,26,44,20,42])
	fill("cream",[39,21,47,24,48,35,49,39,45,42,39,41])
	_ear(29,31,1)
	_near_eye(44,28,expression,2)
	band("pink",38,44,48)
	dot("rose",45,39)
	dot("rose",47,39)
	if expression in ["gasp","talk","happy"]:band("red",40,47,49)
	band("red",41,47,48)
	dot("dust",46,41)

func _far_face():
	fill("line",[35,26,50,24,50,41,45,46,39,48,34,46])
	fill("bite",[36,26,49,25,49,41,45,45,39,47,35,46])
	fill("dust",[36,28,48,27,49,40,44,44,38,46,36,45])
	fill("skin",[36,28,47,28,48,38,46,42,40,44,36,44])
	_ear(43,31,1)

func _underhair():
	fill("deep",[9,18,17,8,41,8,49,20,41,36,28,50,23,55,20,64,14,65,9,61,8,63,5,61,3,56,4,47,7,34])
	fill("ivy",[10,18,17,9,40,9,48,20,39,36,21,52,19,63,14,64,9,59,8,62,5,59,4,54,5,47,8,34])
	fill("green",[8,37,16,32,19,39,12,57,9,56,7,59,5,56])
	_path("moss",[8,42,7,51,11,59,13,61])

func _side_crown():
	fill("deep",[8,20,10,14,15,9,20,6,26,3,36,3,43,5,48,8,52,14,54,19,54,25,52,28,48,21,43,17,31,20,22,28,13,29,8,33])
	fill("moss",[9,20,11,14,16,9,21,6,27,4,36,4,43,6,48,9,51,14,53,19,53,25,52,26,48,19,44,15,30,19,21,27,13,28,9,31])
	fill("mint",[10,20,13,13,18,8,26,5,37,5,43,7,48,11,51,16,52,21,48,17,43,14,30,17,19,25,10,28])
	fill("strand",[13,18,16,11,22,7,29,5,37,5,44,8,48,13,36,13,26,16,14,22])
	fill("lily",[17,13,22,8,29,5,34,5,42,8,31,8,23,12,18,17])
	_path("green",[37,5,42,7,45,10])
	_path("pin",[21,10,26,7,33,6])
	_path("lily",[40,6,46,10,49,14])
	_path("mint",[27,6,31,5,35,5])

func _side_shine():
	_path("lily",[13,22,15,17,17,15])
	fill("pin",[14,18,17,14,20,14,18,17,16,18,14,20])
	band("pin",14,23,26)
	band("lily",15,22,25)
	_path("lily",[28,14,31,13,34,13])
	_path("pin",[36,12,39,12,41,14,38,13])
	dot("lily",43,14)
	_path("strand",[45,12,48,16])

func _edge(view:int,step:int):
	# Silhouette of the long curtain changes all the way down to the
	# asymmetric points. The far side never exposes a second cheek.
	var sway:=1 if step==1 else (-1 if step==2 else 0)
	var x:int=[0,19,33,46][view]
	var toe:int=[0,13,16,30][view]
	fill("deep",[8,21,15,17,x,18,x,28,x-2,31,toe+4,53,toe,61,toe-1,59,toe-3,64,7,62,5,65,3,60,2+sway,54,5,41,7,31])
	fill("moss",[9,21,15,18,x-1,19,x-1,28,x-3,31,toe+3,53,toe,59,toe-1,57,toe-3,63,7,61,5,63,4,60,3+sway,54,6,41,8,31])
	fill("green",[9,19,15,17,x-2,19,x-2,27,x-4,30,toe+2,52,toe,57,toe-2,55,toe-3,61,7,58,5,61,4+sway,54,7,41,8,30])
	fill("mint",[10,17,15,14,x-4,15,x-3,26,x-5,29,toe,49,toe-3,55,toe-5,53,8,56,6+sway,54,7,44,9,32])
	fill("strand",[13,16,15,14,x-6,16,x-5,24,x-8,29,toe-2,44,toe-4,49,10,43,12,30])
	_path("ivy",[7,35,6,44,4+sway,51,4+sway,56,5,61])
	_path("green",[12,23,11,32,10,38,8+sway,45,7+sway,52])
	_path("lily",[15,22,14,29,12,35])
	if view==1:
		_path("ivy",[13,36,10,48,8+sway,56,9,59])
		_path("mint",[10,46,9,52,10,55])
	elif view==2:
		_path("ivy",[15,45,13,54,11,58])
		_path("lily",[23,25,20,31,15,38])
		_path("green",[25,25,21,33,16,39,13,49])
		_path("strand",[17,19,16,28,15,31])
		_path("mint",[13,37,11,45,10,49])
	else:
		# The swept-away hair catches a different highlight on each side.
		var a:=-1 if turn_left else 1
		fill("pine",[13,53,22,54,36,43,38,45,33,55,32,60,29,56,27,59,25,63,19,64,14,62,11,60])
		fill("moss",[12,52,23,52,35,43,36,44,33,52,31,57,29,54,24,61,20,63,15,61,12,58])
		fill("green",[11,47,22,46,38,34,36,43,33,49,32,53,30,50,24,59,19,61,14,59])
		fill("mint",[11,35,15,20,38,22,36,35,31,48,28,46,24,55,21,57,18,53,17,55,13,50])
		fill("strand",[13,22,19,14,37,13,39,24,34,35,27,45,24,43,21,50,16,47,13,39])
		_path("lily",[19,22,19,28,16,36])
		_path("lily",[25,19,22,26,21,29])
		_path("mint",[31,23,28,31,26,36,23+a,42])
		_path("green",[33,31,32,36,27+a,44,24+a,50])
		_path("moss",[26,51,23+a,57,19+a,60])
		_path("ivy",[16,52,15+a,57,17+a,61])
		_path("mint",[15,29,14,39,14,43])

func _locks(view:int):
	if view==1:
		fill("pine",[19,18,28,11,44,12,48,19,47,25,40,27,39,24,37,27,34,27,34,22,29,29,28,34,29,40,35,49,30,47,27,44,29,49,25,47,21,42,20,36,20,28])
		fill("green",[20,18,29,12,43,13,47,18,46,24,41,26,40,20,36,26,35,26,35,19,28,28,27,33,28,39,33,47,29,45,25,41,28,47,24,44,21,38])
		fill("mint",[20,16,28,11,43,12,46,17,45,23,42,25,42,18,40,18,37,25,36,25,35,18,33,20,28,27,26,31,26,39,30,44,24,40,22,34])
		fill("strand",[22,16,36,10,42,11,45,15,43,22,42,15,37,20,36,17,33,18,28,23,25,30,24,36,22,29])
		_path("lily",[25,21,23,27,24,35,26,40])
		_path("moss",[31,19,28,24,27,27])
		_path("lily",[42,16,41,20,39,22])
		_path("pine",[49,18,53,24,54,35,52,42,50,45,51,39,52,30])
	elif view==2:
		fill("pine",[30,23,36,13,48,13,51,18,51,26,50,27,48,22,47,27,45,27,45,22,43,28,44,38,47,44,51,49,46,48,42,43,43,49,39,47,35,40,34,31,30,28])
		fill("green",[30,22,35,14,47,14,50,18,50,25,48,20,46,26,45,21,42,26,43,39,47,46,44,44,40,40,42,48,38,44,35,37,35,30,30,27])
		fill("mint",[30,21,36,12,46,13,48,16,46,22,46,18,42,24,41,32,42,41,39,38,40,44,36,38,36,31,34,27,30,26])
		fill("strand",[29,16,38,11,45,13,44,18,40,24,39,34,36,25,30,23])
		_path("lily",[38,19,38,26,39,30])
		_path("moss",[42,17,41,23,41,27])
		_path("green",[35,22,36,25,37,30])
	else:
		fill("pine",[40,15,49,16,52,23,52,38,49,48,48,46,48,38,47,31,44,30,42,27])
		fill("green",[40,16,48,17,51,23,51,39,49,45,49,33,46,29,43,29])
		fill("mint",[39,14,47,15,50,21,50,30,46,27,43,28])
		_path("strand",[44,16,46,21,46,26])
	_side_shine()
	if turn_left:
		if view==1:_clasp(20,18)
		elif view==2:_clasp(33,18)
		else:_clasp(46,19,true)
	if not turn_left or view==1:_curl(view)

func _curl(view:int):
	if turn_left or view==3:
		fill("pine",[44,10,49,12,54,17,57,23,58,29,56,36,54,34,55,27,52,20,47,15])
		fill("mint",[44,10,49,13,53,17,56,23,57,30,56,34,56,27,53,20,48,14])
		_path("pin",[47,12,52,16,54,20,55,24])
		return
	var x:=18 if view==1 else 34
	fill("pine",[x,11,x+4,15,x+7,21,x+7,30,x+6,36,x+4,35,x+2,29,x+2,22,x,15])
	fill("mint",[x,11,x+4,16,x+6,21,x+6,30,x+5,35,x+3,28,x+3,22])
	fill("strand",[x,11,x+3,15,x+5,21,x+5,29,x+4,25,x+2,18])
	_path("lily",[x+1,13,x+3,17,x+4,21])

func _seated_front(emotion:String,step:int,wave:int,dx:int):
	_braids(step)
	if wave==0:_sleeve(false,0)
	_sleeve(true,0)
	_hem()
	_shirt()
	_front_shoes()
	_crown()
	_ear(8,31)
	_ear(49,31)
	_face(emotion,dx)
	_fringe()
	if wave>0:_sleeve(false,wave)

func _seated_back(step:int,wave:int):
	for f in [false,true]:
		if f and wave>0:
			_sleeve(f,wave)
			continue
		fill("ink",_mirror([17,46,19,54,13,64,8,64,3,59,9,51],f))
		fill("blue",_mirror([15,48,18,54,12,63,6,59,5,57,10,51],f))
		_path("sky",_mirror([7,55,12,51,14,51],f))
		_path("fold",_mirror([6,56,12,62],f))
		fill("line",_mirror([5,57,11,63,8,66,4,66,1,64,1,61],f))
		fill("dust",_mirror([5,58,10,63,7,65,4,65,2,63,2,61],f))
		fill("skin",_mirror([4,59,7,62,6,64,3,64,2,62],f))
	fill("navy",[16,45,46,45,46,64,17,64])
	_hem()
	_ear(8,31)
	_crown()
	_rear(step)
	_curl(3)

func _seated_side(view:int,emotion:String,step:int,wave:int):
	var rise:=1 if step==1 else 0
	if view<3:_underhair()
	if view==1:
		fill("ink",[39,47,48,53,52,61,48,65,41,61])
		fill("blue",[40,48,47,53,51,60,48,63,43,61])
		_path("fold",[46,61,50,58])
	if view==3:
		_rear_boot()
		_sleeve(false,0)
	elif view==2:
		_short_boot()
	_side_hem()
	_side_shirt(view)
	if view==1:_two_boots()
	if view==1:_quarter_face(emotion)
	elif view==2:_profile_face(emotion)
	else:_far_face()
	_side_crown()
	_edge(view,step)
	_locks(view)
	if view==1:_mitt(17,59,rise+wave)
	elif view==2:_mitt(34,59,rise+wave)
	else:_mitt(47,59,rise+wave)

# Octants rotate clockwise from the front-facing portrait through screen
# right to the back. The back and both rear quadrants have no walking feet.
func stamp(expression:="soft",walk:=0,wave:=0,dx:=0,view:=0)->ImageTexture:
	view=posmod(view,8)
	if view==4 or expression=="back":
		view=4
		expression="soft"
	if view in [3,5]:expression="soft"
	var key:=str(view,"/",expression,"/",walk,"/",wave,"/",dx)
	if memory.has(key):return memory[key]
	paint=Image.create(W,H,false,Image.FORMAT_RGBA8)
	paint.fill(Color(0.,0.,0.,0.))
	turn_left=view>4
	if view==0:_seated_front(expression,walk,wave,dx)
	elif view==4:_seated_back(walk,wave)
	else:_seated_side(mini(view,8-view),expression,walk,wave)
	turn_left=false
	var out:=ImageTexture.create_from_image(paint)
	memory[key]=out
	return out

