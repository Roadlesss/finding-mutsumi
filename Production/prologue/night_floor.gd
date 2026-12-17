extends "res://prologue/night_joinery.gd"
const J=preload("res://prologue/joinery.gd")
const W="res://prologue/campus/Wish.case"
const H:=1.8
const RISE:=2.656
const TREAD:=.296
var s
var q
var entries:Array=[]
var tables:Array=[]
var reserves:Array[Vector3]=[]
var cloaks:Array=[]
var bulbs:Array=[]
var built:Node3D
var vista

func _wall(at:Vector3,size:Vector3,stock:="peel",shade:=""):
	var obj=box(built,at,size,"25362f",true)
	obj.material_override=C.varnish(stock,shade)
	return obj

func _lantern(p:Vector3,shade:String,weight:float,range0:float,red:=false):
	var lamp=group(built,p)
	var tint:=Color(shade)
	bezel(lamp,Vector3(0,.086,0),Vector3(.253,.053,.245),.013,"metal/44433b")
	bezel(lamp,Vector3(0,-.073,0),Vector3(.227,.029,.221),.013,"metal/534a40")
	var glass0:=bezel(lamp,Vector3.ZERO,Vector3(.183,.148,.171),.017,shade,.35)
	var m:StandardMaterial3D=glass0.material_override.duplicate()
	m.set_meta("practical",true)
	glass0.material_override=m
	for d in [-1.,1.]:
		for z in [-1.,1.]:
			rod(lamp,Vector3(d*.095,.0,z*.09),.009,.172,"metal/443e31")
	var b=light(lamp,Vector3(0,-.147,0),shade,weight,range0)
	b.add_to_group("task_light")
	b.light_size=.15
	b.light_volumetric_fog_energy=.76 if red else .47
	bulbs.append([b,m,red,weight,tint])

func _workbench(p:Vector3,yaw:float):
	var t:=group(built,p,"PianoRepair")
	t.rotation.y=yaw
	# Two workbenches pushed together. Leave a full metre clear below.
	for d in [-1.,1.]:
		var wood=J.put(t,"Desk",Vector3(0,.221,d*.336))
		wood.scale=Vector3(1.274,1.,1.)
		for x in [-.692,.692]:
			var foot:=Vector3(x,.137,d*.497)
			casing(t,foot,Vector3(.133,.274,.169),REVEAL,.013)
			wall(t,Vector3(x,.532,d*.497),Vector3(.121,1.064,.144))
	casing(t,Vector3(0,1.07,0),Vector3(1.762,.068,1.468),OAK,.014)
	wall(t,Vector3(0,1.055,0),Vector3(1.73,.066,1.417))
	# One opaque side plus bent cloth. The other three sides remain open.
	casing(t,Vector3(-.786,.519,.0),Vector3(.046,1.028,1.335),REVEAL)
	wall(t,Vector3(-.786,.519,0),Vector3(.046,1.027,1.352))
	for j in 4:
		var fold=bezel(t,Vector3(-.815,.537,(j-1.5)*.314),Vector3(.036,.951,.302),.009,"linen/42524f")
		fold.rotation.y=-.054 if j%2 else .054
	var score=preload("res://prologue/campus/scores/folio.gd").put(t,2,Vector3(.339,1.117,-.28),.292,.398)
	score.rotation=Vector3(-PI*.5,.322,.0)
	for k in 3:
		var binder=bezel(t,Vector3(-.469,1.133+k*.05,.262),Vector3(.309,.049,.421),.013,"hide/40352c")
		binder.rotation.y=sin(7.*k)*.26
	tables.append(t)
	reserves.append(t.to_global(Vector3(.427,0,.105)))

func _bay():
	# Two exits from each side room. The west loops through instrument
	# storage. The east climbs to a second open rehearsal gallery.
	for sign0 in [-1.,1.]:
		var east=sign0>0.
		var a:=16.737 if east else 20.278
		var b:=24.766 if east else 32.46
		var z1:=18.775 if east else 22.34
		var z2:=22.819 if east else 30.216
		var ext:=18.711 if east else 11.672
		var split:=10.365 if east else 7.296
		var dx:=ext-10.354
		var mid=Vector3(sign0*(10.354+dx*.5),H,(a+b)*.5)
		var head:=6.713 if east else 4.244
		var elevation:=RISE if east else 0.
		_wall(mid-Vector3.UP*.124,Vector3(dx,.248,b-a),"tiles")
		_wall(mid+Vector3.UP*head,Vector3(dx,.191,b-a),"ruin")
		for z in [a,b]:
			_wall(Vector3(mid.x,H+head*.5,z),Vector3(dx,head,.194))
			for k in int(dx):
				J.put(built,"Panelling",Vector3(sign0*(10.86+k),H,z+.117*(1 if z==a else -1)),.0 if z==a else PI)
		if east:
			var lowest:=elevation+.791
			var highest:=elevation+3.141
			_wall(Vector3(ext,H+lowest*.5,mid.z),Vector3(.191,lowest,b-a),"ruin")
			_wall(Vector3(ext,H+(highest+head)*.5,mid.z),Vector3(.191,head-highest,b-a),"ruin")
			for end0 in [-1.,1.]:
				var extent=(b-a-4.018)*.5
				_wall(Vector3(ext,H+(highest+lowest)*.5,mid.z+end0*(2.009+extent*.5)),Vector3(.191,highest-lowest,extent),"ruin")
			vista=preload("res://prologue/night_vistas.gd").new()
			built.add_child(vista)
			vista.g=g
			vista.make_window(Vector3(ext,H+RISE,mid.z))
		else:_wall(Vector3(sign0*ext,H+head*.5,mid.z),Vector3(.191,head,b-a),"ruin")
		for edge in [[a,z1-1.106],[z1+1.106,z2-1.106],[z2+1.106,b]]:
			var z:float=(edge[0]+edge[1])*.5
			var size:float=edge[1]-edge[0]
			_wall(Vector3(sign0*split,H+head*.5,z),Vector3(.215,head,size),"ruin")
			casing(built,Vector3(sign0*(split-.144),H+.961,z),Vector3(.061,.072,size),REVEAL)
		for z in [z1,z2]:
			_wall(Vector3(sign0*split,H+3.383+(head-3.383)*.5,z),Vector3(.215,head-3.382,2.212))
			var arch=group(built,Vector3(sign0*split,H,z))
			arch.rotation.y=-sign0*PI*.5
			lintel(arch,2.212,2.713)
			_lantern(Vector3(sign0*(split-.237),H+2.966,z),"77ceae",.663,3.571)
		for k in int(b-a):
			if east and k in [2,3,4,5]:continue
			var triad=group(built,Vector3(sign0*(ext-.11),H+elevation,a+.544+k))
			triad.rotation.y=-sign0*PI*.5
			J.put(triad,"Panelling")
			J.put(triad,"Fanlight",Vector3(0,2.131,.018)).scale.y=.929
			glass(triad,Vector3(0,2.12,.071),Vector2(.945,1.91))
	# The two stairs share a hard landing, with no overlaid lower navigation.
	var x0:=10.673
	var x1:=x0+16.*TREAD
	var stair:=group(built,Vector3(.0,H,.0),"RehearsalGallery")
	var shelf:=Vector3(17.06,RISE*.5-.0815,20.752)
	_wall(shelf+Vector3.UP*H,Vector3(3.303,RISE-.163,7.864),"ruin")
	_wall(Vector3(17.047,H+RISE-.038,20.752),Vector3(3.278,.076,7.862),"strips","80543f")
	for z in [18.775,22.819]:
		for k in 16:
			var p:=Vector3(x0+(k+.5)*TREAD,(k+1)*.166,z)
			J.put(stair,"Tread",p,PI*.5,W)
		var incline:=wall(stair,Vector3((x0+x1)*.5,RISE*.5-.089,z),Vector3(Vector2(x1-x0,RISE).length(),.156,1.908))
		incline.rotation.z=atan2(RISE,x1-x0)
		incline.add_to_group("escort_dynamic")
		for d in [-1.,1.]:
			var pos=Vector3(x0,1.057,z+.966*d)
			beam(stair,pos,pos+Vector3(x1-x0,RISE,0),.042,"oak/543831")
			for k in 16:
				var h=(k+.5)/16.
				var foot:=Vector3(x0+(x1-x0)*h,RISE*h,pos.z)
				beam(stair,foot-Vector3.UP*.11,foot+Vector3.UP*1.054,.014,"metal/455a54")
			_wall(Vector3((x0+x1)*.5,H+RISE*.5,pos.z),Vector3(x1-x0,RISE,.078),"ruin").hide()
		_lantern(Vector3(15.937,H+RISE+2.712,z),"ff753f",1.114,4.931,true)
	# Under the handrails, ribbed safety glass closes off the stairwell.
	for z in [17.786,19.767,21.827,23.809]:
		for k in 8:
			var x:=x0+(k+.5)*.592
			var high:=RISE*(k+1.)/8.
			casing(stair,Vector3(x,high*.5-.173,z),Vector3(.593,high+.144,.056),REVEAL)
			glass(stair,Vector3(x,high+1.709,z),Vector2(.596,1.678),true)
			beam(stair,Vector3(x-.296,high+.47,z),Vector3(x-.296,high+2.56,z),.019,BRONZE)
		wall(stair,Vector3((x0+x1)*.5,2.821,z),Vector3(x1-x0,5.646,.081))
	_wall(Vector3(x1,H+RISE*.5,20.796),Vector3(.12,RISE,2.052),"maple",REVEAL)
	var lip:=group(stair,Vector3(x1,RISE,20.796))
	lip.rotation.y=PI*.5
	wall(lip,Vector3(0,1.35,0),Vector3(2.075,2.765,.1))
	for j in 9:beam(lip,Vector3((j-4)*.227,0,.0),Vector3((j-4)*.227,1.,.0),.019,BRONZE)
	casing(lip,Vector3(0,1,0),Vector3(2.078,.067,.097),OAK)
	glass(lip,Vector3(0,1.722,0),Vector2(2.079,2.02),true)
	casing(built,Vector3(18.557,H+RISE+.671,20.748),Vector3(.217,.059,4.11),REVEAL)
	# Storage is a second loop. The shelves face each other across a
	# central island, with a real dark nook and two lines of sight.
	for z in [21.623,26.257,31.106]:
		var rack:=group(built,Vector3(-11.016,H,z))
		J.put(rack,"Locker",Vector3.ZERO,PI)
		J.put(rack,"Louver",Vector3(.494,0,.466),PI)
		wall(rack,Vector3(0,1.071,0),Vector3(1.07,2.156,.964))
	for z in [24.06,28.275]:
		var shelf0=group(built,Vector3(-8.644,H,z))
		J.put(shelf0,"Chair",Vector3(.0,.0,-.334),PI*.5)
		wall(shelf0,Vector3(-.41,.396,-.25),Vector3(.561,.795,.576))
	for d in [-1.,1.]:
		var station:=group(built,Vector3(-7.306+d*.135,H,26.171))
		station.rotation.y=PI*.5*d
		J.put(station,"Screen").scale=Vector3(.871,.953,.48)
		_lantern(Vector3(-9.181,H+2.914,26.03+d*3.867),"d38956",1.193,4.528)
	_lantern(Vector3(-11.032,H+2.89,26.152),"9c2e1d",1.611,5.12,true)
