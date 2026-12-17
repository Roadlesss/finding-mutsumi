extends RefCounted
# Taki's optional pursuit follows a film leader spliced into the breakwater.
# Each outside rail carries real film perforations and a tracking camera.
const POINTS:=[
	Vector3(-91.75,.053,-3.713),Vector3(-84.54,.298,-8.775),
	Vector3(-73.077,3.064,-12.65),Vector3(-59.762,8.747,-14.671),
	Vector3(-46.384,13.676,-24.71),Vector3(-47.338,15.56,-42.857),
	Vector3(-62.894,11.533,-54.192),Vector3(-72.313,8.705,-68.672),
	Vector3(-59.331,4.765,-80.408),Vector3(-40.865,3.527,-73.146),
	Vector3(-34.141,5.153,-56.323),Vector3(-20.547,7.94,-48.183),
	Vector3(-4.513,9.159,-55.648),Vector3(4.763,11.111,-73.713),
	Vector3(20.16,12.572,-75.551),Vector3(25.051,12.3,-58.463),
	Vector3(17.557,9.837,-42.421),Vector3(.524,8.389,-27.767),
	Vector3(-19.278,7.71,-24.49),Vector3(-33.806,4.56,-21.02),
	Vector3(-38.034,3.108,-11.296),Vector3(-30.139,.783,-3.43),Vector3(-23.713,.082,-.396),
	Vector3(-17.516,.061,.0)]
const SWITCH:=-91.75
const OPEN:=31.076
const WIDTH:=5.447
var root:Node3D
var first:Node3D
var course:Node3D
var curve=preload("stunt_line.gd").new()
var rival:Node3D
var optic:Node3D
var lamps:Array[MeshInstance3D]=[]
var smoke:Array[MeshInstance3D]=[]
var jet:Array[Node3D]=[]
var tire_idx:=0
func _decal(game,n:Node3D,d:float,left:float,finish:=false):
	var flag:=game.group(n) as Node3D
	flag.transform=curve.frame(d)
	flag.position+=flag.basis.z*left
	var face:=game.group(flag) as Node3D
	face.rotation.y=(-.51 if left<0. else .51)
	game.bar(face,Vector3.ZERO,Vector3.UP*3.113,.055,game.FOIL)
	game.drum(face,Vector3.UP*.443,.123,.841,game.ENAMEL,.19)
	for j in 4:
		for k in 6:
			var fill:String=game.SPRAY if (k+j)%2 else (game.JET if finish else game.SCARLET)
			var p:=Vector3(.037*sin(k*.78),2.38+.217*j-.026*sin(k*.63),(.075+.215*k)*signf(left))
			game.b(face,p,Vector3(.043,.221,.221),fill,.37)
	game.oval(face,Vector3.UP*3.222,Vector3.ONE*.137,game.GLOW,.943)
	game.batch(face)
func _asphalt(game,n:Node3D,lo:float,hi:float,lip:=false):
	curve.start()
	curve.strip(-WIDTH,WIDTH,.0,.0,"263750",5,"293b5a",lo,hi)
	curve.strip(-2.78,2.78,.017,.017,"2d4261",5,"2e4567",lo,hi)
	curve.strip(-.072,.072,.037,.037,"ffcd84",1,"",lo,hi,3)
	for s in [-1.,1.]:
		curve.strip(2.97*s,3.041*s,.021,.021,"79bbc4",1,"",lo,hi)
		curve.strip(3.981*s,4.132*s,.019,.019,"c3f0de",1,"",lo,hi)
		curve.strip(4.196*s,4.828*s,.022,.022,"bc4355",3,"ffdfa4",lo,hi)
		curve.strip(4.863*s,WIDTH*s,.021,.021,"151e31",1,"",lo,hi)
		curve.strip(4.936*s,5.268*s,.034,.034,"e8b377",1,"",lo,hi,2)
		var end:=hi if lip else hi-15.625
		var from:=lo+(12.442 if lip else .0)
		curve.strip(5.248*s,5.248*s,-.71,.473,"233355",1,"",from,end)
		curve.strip(5.222*s,5.222*s,.197,.286,"f7b570",1,"",from,end)
		curve.strip(5.177*s,5.476*s,.478,.478,"8bddd6",1,"",from,end)
		curve.strip(5.438*s,5.438*s,-.77,.481,"334563",1,"",from,end)
		curve.strip(5.453*s,5.453*s,-.673,-.581,"eeb374",1,"",from,end)
		if not lip:
			curve.strip(6.219*s,6.267*s,.221,.25,"f8b85c",1,"",lo,hi-13.137)
			curve.strip(6.774*s,6.821*s,.221,.25,"f8b85c",1,"",lo,hi-13.137)
	curve.strip(-5.45,5.45,-.681,-.681,"1d253b",1,"",lo,hi)
	curve.finish(n)
	if lip:
		_decal(game,n,8.65,-3.459)
		_decal(game,n,16.41,5.147,true)
		var entry:=game.group(n) as Node3D
		entry.transform=curve.frame(21.451)
		for side in [-1.,1.]:
			var p:=Vector3(0.,.0,5.312*side)
			game.bar(entry,p,p+Vector3.UP*4.826,.314,game.STEEL)
			game.bar(entry,p+Vector3(-.073,1.128,-.191*side),p+Vector3(-.073,4.18,-.191*side),.086,game.GLOW,1.121)
		game.b(entry,Vector3(.0,4.572,.0),Vector3(.367,1.124,11.181),game.JET)
		for j in 22:
			for k in 2:
				game.b(entry,Vector3(-.239,4.306+.519*k,.498*(j-10.5)),Vector3(.088,.493,.487),game.MILK if (k+j)%2 else game.SCARLET,.31)
		game.batch(entry)
		return
	for j in range(28,floori(hi)-12,11):
		var mount:=curve.frame(j) as Transform3D
		var p:=mount.origin
		var v:=mount.basis.z
		var u:=mount.basis.y
		if not (j-28)%22:
			game.bar(n,p-u*.55,p-Vector3.UP*37.,.591,game.JET)
			for s in [-1.,1.]:
				game.bar(n,p-Vector3.UP*3.38,p+v*s*4.58-u*.579,.266,game.STEEL)
				game.bar(n,p+v*s*5.13-u*.364,p+v*s*6.981+u*.159,.109,game.BRASS)
		var bend:float=curve.curvature(j,7.3)
		var side:=-1. if bend>.0 else 1.
		var top:=p+v*5.284*side
		game.bar(n,top,top+u*1.287,.064,game.ENAMEL)
		game.oval(n,top+u*1.34,Vector3.ONE*.196,game.GLOW,1.448)
		if absf(bend)>.064:
			_decal(game,n,j,side*5.36)
			var apex:=p-v*side*4.53
			game.oval(n,apex+u*.237,Vector3.ONE*.409,game.MINT,1.139)
			game.oval(n,apex+u*.068,Vector3(.655,.091,.655),game.JET,.35)
	for j in 2:_decal(game,n,hi-27.,(-1. if not j else 1.)*5.167,true)
	var tape:=game.group(n) as Node3D
	tape.transform=curve.frame(hi-27.)
	for row in 3:
		for k in 22:game.b(tape,Vector3(-.539+.478*row,.066,.478*(k-10.5)),Vector3(.481,.017,.481),game.JET if (k+row)%2 else game.MILK,.129)
	game.batch(tape)
	game.batch(n)

func _competitor(game):
	rival=game.group(course)
	var base:=game.group(rival) as Node3D
	game.panel(base,Vector3(.0,.517,.0),Vector3(2.12,.511,1.123),.174,game.FOIL,.421)
	game.panel(base,Vector3(.0,.684,.0),Vector3(1.944,.441,1.132),.15,game.TEAL,.16)
	game.drum(base,Vector3(.0,.929,.0),.428,.188,game.BRASS,.447)
	for side in [-1.,1.]:
		for x in [-.78,.78]:
			var hub:=Vector3(x,.203,.374*side)
			game.drum(base,hub,.202,.284,game.JET).rotation.x=PI*.5
			game.drum(base,hub+Vector3.BACK*side*.157,.137,.072,game.GLOW,.524).rotation.x=PI*.5
		game.oval(base,Vector3(-1.036,.579,side*.381),Vector3(.117,.202,.205),game.HOT,1.14)
		game.oval(base,Vector3(1.036,.579,side*.381),Vector3(.128,.223,.206),game.GLOW,1.172)
	optic=game.group(base,Vector3(.0,1.088,.0))
	game.panel(optic,Vector3(.0,.268,.0),Vector3(1.186,.76,.694),.137,game.CHERRY)
	for q in [-1.,1.]:
		var point:=Vector3(.332*q,.818,.0)
		game.drum(optic,point,.353,.318,game.JET).rotation.x=PI*.5
		game.drum(optic,point+Vector3.BACK*.155,.271,.044,game.BRASS,.376).rotation.x=PI*.5
		for j in 4:
			var m:=point+Vector3(.154*cos(j*PI*.5),.154*sin(j*PI*.5),.188)
			game.drum(optic,m,.069,.031,game.STEEL).rotation.x=PI*.5
	var nose:=Vector3(.69,.361,.0)
	game.drum(optic,nose,.233,.268,game.STEEL).rotation.z=PI*.5
	game.drum(optic,nose+Vector3.RIGHT*.188,.263,.167,game.ENAMEL,.398).rotation.z=PI*.5
	game.drum(optic,nose+Vector3.RIGHT*.276,.193,.042,game.AZURE,1.35).rotation.z=PI*.5
	game.bar(base,Vector3(-.936,.819,.31),Vector3(-1.134,2.674,.31),.043,game.BRASS)
	for j in 2:game.b(base,Vector3(-1.381,2.337+.186*j,.307),Vector3(.679,.191,.044),game.SCARLET if j else game.GLOW,.719)
	game.batch(base)

func _charge_lamps(game):
	var panel:=game.group(game.frame,Vector3(-2.172,.94,.0)) as Node3D
	game.b(panel,Vector3.ZERO,Vector3(.053,.172,.969),game.JET,.061)
	for j in 7:
		var diode:=game.oval(panel,Vector3(-.029,.0,.134*(j-3)),Vector3(.074,.106,.108),game.MINT,1.341) as MeshInstance3D
		lamps.append(diode)
	for q in [-1.,1.]:
		var trace:=game.group(game.frame,Vector3(-2.01,.275,.649*q)) as Node3D
		for j in 3:
			var plume:=game.drum(trace,Vector3(-.709-j*.194,.0,.0),.134-j*.039,1.46+j*.344,[game.MINT,game.GLOW,game.MILK][j],1.37,.072,8) as Node3D
			plume.rotation.z=PI*.5
		jet.append(trace)
		trace.hide()
	panel.hide()
func _stadium(game):
	# Painted tin skyline running behind the reverse angle of the first set.
	var shore:=game.group(course) as Node3D
	for i in 82:
		var wing:=floori(i/21.)
		var k:=i%21
		var x:float=(k-10)*7.011
		var dx:=cos(1.163*i)*4.352
		var at:Vector3
		match wing:
			0:at=Vector3(x-29.,-14.38,-121.33+dx)
			1:at=Vector3(-126.+dx,-14.41,x-39.)
			2:at=Vector3(72.+dx,-14.57,x-54.)
			_:at=Vector3(x-32.,-14.46,-148.+dx)
		var top:=11.56+3.47*(i%4)+4.902*sin(2.112*i)
		var c:String=["744b66","75526c","644960","514664","946173"][i%5]
		var width0:=3.751+float(i%3)*1.09
		var body:=game.group(shore,at) as Node3D
		body.rotation.y=PI*.5 if wing==1 else -PI*.5 if wing==2 else 0.
		game.b(body,Vector3(.0,top*.5,.0),Vector3(width0,top,5.11),c,.32)
		game.b(body,Vector3(.0,top+.348,.0),Vector3(width0*.72,.82,3.069),c,.23)
		game.b(body,Vector3(.0,top-.636,2.585),Vector3(width0+.161,.126,.223),game.GLOW,.537)
		if i%4==0:
			game.bar(body,Vector3(.0,top+.76,.0),Vector3(.0,top+5.861,-.269),.106,c)
			game.oval(body,Vector3(.0,top+5.928,-.269),Vector3.ONE*.184,game.GLOW,1.351)
		for j in 9:
			var light:=Vector3((j%3-1)*width0*.258,top-2.064-floori(j/3.)*2.16,2.581)
			game.b(body,light,Vector3(width0*.147,.47,.069),game.FOIL if (i+j)%3 else game.GLOW,.364)
		game.batch(body)
	for n in 16:
		var angle:=n*.393
		var p:=Vector3(-35.+90.4*cos(angle),8.953+6.514*sin(angle*3.22),-47.816+70.22*sin(angle))
		game._gull(shore,p,.864)
func create(game):
	root=game.group(game.runway)
	first=game.group(root)
	curve.flare=true
	curve.bake(POINTS,2.173,.809)
	_asphalt(game,first,.0,OPEN,true)
	lamps.clear()
	smoke.clear()
	jet.clear()
	course=game.group(root)
	_asphalt(game,course,OPEN,curve.length)
	_stadium(game)
	_competitor(game)
	for i in 64:
		var tread:=game.b(course,Vector3.ZERO,Vector3.ONE,game.JET,.114) as MeshInstance3D
		tread.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tread.hide()
		smoke.append(tread)
	_charge_lamps(game)
	course.hide()
func show_time(active:bool):
	course.visible=active
	lamps[0].get_parent().visible=active
	for j in jet:j.hide()
	if not active:
		for ob in smoke:ob.hide()
func camera_truck(progress:float,driver:Vector3):
	var t:Transform3D=curve.frame(progress)
	t.origin+=t.basis*Vector3(0.,.27,6.517)
	rival.transform=t
	var eye:=optic.to_local(driver)
	optic.rotation.y=lerp_angle(optic.rotation.y,-atan2(eye.z,eye.x)+optic.rotation.y,.41)
func dashboard(game,bank:float,boost:float):
	for j in lamps.size():
		var c:String=game.STEEL
		if boost>.0:c=game.GLOW
		elif bank*7.+.233>j:c=game.MINT
		lamps[j].material_override=game.mat(c,1.374 if c!=game.STEEL else .087)
	for q in jet:
		q.visible=boost>.0
		q.scale.x=clampf(boost*3.91,.02,1.)*(1.+.149*sin(game.travel_t*39.83))
func mark_tyre(game,t:Transform3D,s:float,l:float,light:bool):
	var ob:=smoke[tire_idx]
	tire_idx=(tire_idx+1)%smoke.size()
	ob.visible=true
	ob.transform=t
	ob.position+=t.basis*Vector3(.0,.079,.848*s)
	ob.scale=Vector3(l,.028,.134)
	ob.material_override=game.mat(game.MINT if light else game.JET,.714 if light else .101)
