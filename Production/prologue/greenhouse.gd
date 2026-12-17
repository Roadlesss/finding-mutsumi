extends "res://prologue/garden_fixture.gd"
const Campus=preload("res://prologue/campus/pigment.gd")
# The old school's music room and the broadcast corridor are one continuous floor.
const BARK:="27525d"
const SEED:="d08c52"
const MOSS:="368969"
const SKY:="a3eed2"
const H:=1.8
var panes:=ShaderMaterial.new()
var s
var annex
var gate:Node3D
var open:=false
var entering:=false
var paper
var alcove
var entered_day:=false
var stage_light
var runner
var sunset
var dropped_glass:=false

func setup(school):
	panes.shader=preload("res://prologue/campus_glass.gdshader")
	s=school
	g=s.game
	position=Vector3(-4,H,12.83)
	rotation.y=PI
	passage()
	canopy()
	alcove=preload("res://prologue/music_corner.gd").new()
	add_child(alcove)
	await preload("res://set/reel_stock.gd").next_frame(25.0/100.)
	alcove.build(self)
	await preload("res://set/reel_stock.gd").next_frame(27.0/100.)
	bake()
	annex=load("res://prologue/greenhouse_fold.gd").new()
	s.add_child(annex)
	await preload("res://set/reel_stock.gd").next_frame(28.0/100.)
	await annex.setup(s)

func passage():
	gate=joint(s,Vector3(0,H,16.81))
	var board=box(gate,Vector3(0,2.039,0),Vector3(7.79,4.078,.138),BARK,true)
	board.material_override=Campus.varnish("maple","7f5656")
	for i in 35:
		var curtain=box(gate,Vector3((i-17.)*.225,2.049,-.153-.03*cos(i*PI)),Vector3(.297,4.098,.089),INK)
		curtain.rotation.y=.633 if i%2 else -.633
		curtain.material_override=preload("res://set/surface.gd").pigment("velvet",Color("973658" if i%2 else "b44852"))
		box(curtain,Vector3(0,-1.876,-.053),Vector3(.295,.04,.019),GILT)
	for side in [-1.,1.]:
		var z=12.835+side*1.968
		box(s,Vector3(-3.933,H+1.644,z),Vector3(.445,3.284,.179),SEED,true).material_override=Campus.varnish("maple","b77645")
		box(s,Vector3(-3.685,H+.179,z),Vector3(.081,.356,.205),BARK)
		box(s,Vector3(-3.686,H+1.598,z),Vector3(.076,2.412,.047),GILT)
		box(s,Vector3(-3.673,H+3.16,z),Vector3(.108,.216,.266),CORK)
	box(s,Vector3(-3.92,H+3.53,12.83),Vector3(.47,.51,4.19),BARK,true).material_override=Campus.varnish("maple","28404d")
	box(s,Vector3(-3.665,H+3.35,12.83),Vector3(.058,.042,3.927),GILT,false,.164)
	box(s,Vector3(-3.618,H+3.236,12.83),Vector3(.07,.033,3.44),VELLUM,false,.72)
	stage_light=lit(Vector3(.957,2.48,0.),"ffc680",1.73,4.03)
	box(self,Vector3(4.,-.159,0),Vector3(8.,.318,4.073),BARK,true).material_override=Campus.varnish("strips")
	for side in [-1.,1.]:
		trim(Vector3(4,.012,1.929*side),Vector3(7.997,.012,.069),GILT)
	trim(Vector3(.036,.015,0),Vector3(.066,.017,3.872),BARK)
	for side in [-1.,1.]:
		var spans:=[[0.,3.],[7.,8.]] if side<0. else [[0.,8.]]
		for extent in spans:
			Campus.fit(box(self,Vector3((extent[0]+extent[1])*.5,2.16,2.15*side),Vector3(extent[1]-extent[0],4.32,.22),BARK,true),"wall","peel")
		for j in 8:
			if side<0. and j>=3 and j<7:continue
			var at0=Vector3(j+.51,1.86,side*1.997)
			box(self,at0,Vector3(.927,2.23,.08),SKY).material_override=panes
			preload("res://prologue/joinery.gd").put(self,"Fanlight",at0-Vector3.BACK*(.067*side),PI if side>0 else .0)
			preload("res://prologue/joinery.gd").put(self,"Panelling",Vector3(j+.499,.0,side*2.016),PI if side>0 else .0).scale.y=.779
			box(self,Vector3(j+.495,.67,side*1.923),Vector3(.987,.14,.28),SEED).material_override=Campus.varnish("maple","b9835b")
			trim(Vector3(j+.49,3.003,side*1.889),Vector3(.99,.113,.219),BARK)
			if j%2:trim(Vector3(j+.47,3.72,0),Vector3(.28,.4,4.03),BARK)
	Campus.fit(box(self,Vector3(4,4.1,0),Vector3(8,.17,4.22),SKY,true),"wall","peel")
	_echo_bay()
	lit(Vector3(4,2.8,0),"ffeeaf",1.5,6.)
	box(self,Vector3(24.,-.152,0.),Vector3(32.,.304,36.1),BARK,true).material_override=Campus.varnish("terrazzo")
	for z in [-10.,-4.5,1.,6.5,11.,15.]:
		trim(Vector3(9.95,.013,z),Vector3(2.49,.008,.18),BARK,.2)
	Campus.fit(box(self,Vector3(24,0.,-18.25),Vector3(33,23,.4),BARK,true),"wall","peel")
	Campus.fit(box(self,Vector3(24,0.,18.25),Vector3(33,23,.4),BARK,true),"wall","peel")
	Campus.fit(box(self,Vector3(40.25,0.,0),Vector3(.4,23,36),BARK,true),"wall","peel")
	for side in [-1.,1.]:Campus.fit(box(self,Vector3(7.89,0.,side*10.05),Vector3(.22,23,16.05),BARK,true),"wall","peel")
	Campus.fit(box(self,Vector3(7.88,6.6,0),Vector3(.24,5.6,4.23),BARK,true),"wall","peel")
	for i in 7:trim(Vector3(10.3,.019,i*4.68-15.6),Vector3(4.32,.011,.023),BARK)
func canopy():
	# Follow the two slopes under the greenhouse clerestory. Keep the
	# trellises and the open approach to the school completely independent.
	for side in [-1.,1.]:
		var cover=preload("res://prologue/joinery.gd").solid(self,Vector3(24.,9.85,9.*side),Vector3(32.12,.142,18.28))
		cover.rotation.x=.108*side
	# Tall ribs, leaf silhouettes and sloped skylights behind the rail.
	var rng:=RandomNumberGenerator.new()
	rng.seed=57670
	for i in 9:
		var x:=8.+i*4.
		for side in [-1.,1.]:
			if i<8:
				for k in 3:
					box(self,Vector3(x+2.,1.59+3.09*k,side*18.03),Vector3(3.7,2.91,.14),SKY).material_override=panes
					trim(Vector3(x+2.,1.59+3.09*k,side*17.89),Vector3(.074,3.,.13),BARK)
					trim(Vector3(x+2.,2.3+3.09*k,side*17.89),Vector3(3.96,.091,.19),BARK)
				trim(Vector3(x+2.,9.85,side*9.),Vector3(3.91,.09,18.19),SKY,.68,Vector3(.108*side,0,0))
			trim(Vector3(x,9.83,9.*side),Vector3(.164,.34,18.25),BARK,0.,Vector3(.108*side,0,0))
			trim(Vector3(x,4.42,17.82*side),Vector3(.31,9.04,.44),BARK)
			for j in 5:
				var h:=rng.randf_range(1.4,4.75)
				var u:=rng.randf_range(-.64,.64)
				var z:float=(17.51-rng.randf_range(.0,.66))*side
				trim(Vector3(x+u,8.7-h*.5,z),Vector3(.046,h,.074),JADE)
				for k in ceili(h/.29):
					var pitch:=1. if k%2 else -1.
					trim(Vector3(x+u+pitch*.13,8.7-.29*k,z),Vector3(.49,.12,.34),["338362","80a944","b0c32a","286d58"][k%4],.24,Vector3(.31,pitch*.64,.48*pitch))
		trim(Vector3(x,8.03,0.),Vector3(.14,.16,35.6),JADE)
		trim(Vector3(x,8.,0.),Vector3(.25,.22,1.56),BONE,.67)
	for k in 12:
		var z:=k*3.-16.5
		box(self,Vector3(39.97,5.,z),Vector3(.2,8.82,2.79),SKY).material_override=panes
		trim(Vector3(39.77,4.9,z),Vector3(.12,.1,3.),BARK)
		if k%2:trim(Vector3(39.72,2.4,z),Vector3(.39,4.8,.39),JADE)
	for p in [Vector3(11.,4.,0),Vector3(21.,6.7,-11.),Vector3(32.,5.6,-5.),Vector3(20.,5.1,5.),Vector3(27.,5.45,12.)]:
		lit(p,"fff3bd",2.6,14.)
	for j in 8:
		var x:=35.+(j%2)*2.84
		var z:=1.41+floorf(j*.5)*4.46
		box(self,Vector3(x,2.5,z),Vector3(1.1,5.,3.91),INK,true)
		for row in 6:
			for k in 12:
				var h:=rng.randf_range(.34,.64)
				trim(Vector3(x-.4,.17+.84*row+h*.5,z-1.63+.298*k),Vector3(.52,h,.27),[SEED,MOSS,"8d6567",BRASS,BARK][rng.randi_range(0,4)])
			trim(Vector3(x,.11+.84*row,z),Vector3(1.48,.12,3.96),SEED)

func unlock(now:bool):
	if open:return
	open=true
	if now:g.active(gate,false)
	else:
		var tw=gate.create_tween()
		tw.tween_property(gate,"position:y",H+4.49,1.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(g.active.bind(gate,false))
	alcove.dark()

func extra(_p:Vector3)->bool:return false

func tick(dt:float,p:Vector3)->bool:
	var q=to_local(p)
	entering=q.x>-.2 and p.z> -5.
	if not open:
		t+=dt
		alcove.tick(dt,p)
		if entering and q.x>8.7 and q.x<12.1 and not entered_day and g.player.is_on_floor():
			entered_day=true
			g.save_point(to_global(Vector3(9.851,.054,.235)),.982)
	return entering and not open

func save()->Dictionary:
	return {"v":2,"fold":annex.save()}

func recall(data:Dictionary):
	var props:Dictionary=data.get("garden",{})
	annex.recall(props.get("fold",{}))
	if g.flags.has("power_cut") or g.flags.has("glass_clear"):unlock(true)
	entered_day=g.player.position.x< -11.

func _echo_bay():
	# The open wall gives a sightline to the organ before the nursery junction.
	box(self,Vector3(5,-.16,-2.845),Vector3(4.061,.319,1.704),CORK,true)
	Campus.fit(box(self,Vector3(5,2.064,-3.643),Vector3(4.19,4.265,.172),ENAMEL,true),"wall","peel")
	box(self,Vector3(5,4.098,-2.886),Vector3(4.191,.156,1.791),CORK,true)
	for x in [2.983,7.028]:
		box(self,Vector3(x,2.049,-2.812),Vector3(.119,4.117,1.826),BARK,true)
		trim(Vector3(x,1.937,-1.946),Vector3(.116,3.924,.126),CORK)
		trim(Vector3(x,1.932,-1.862),Vector3(.036,3.893,.031),GILT,.24)
		for j in 6:
			var ctr:=Vector3(3.313 if x<5. else 6.746,.483+j*.419,-3.522)
			trim(ctr,Vector3(.482,.383,.027),BARK)
			trim(ctr+Vector3(0,-.211,.11),Vector3(.594,.035,.327),CORK)
			for k in 4:
				var h:=.208+.079*sin(j*4.413+k*1.255)
				trim(ctr+Vector3(-.184+k*.091,h*.5-.201,.084),Vector3(.078,h,.142),[JADE,SEED,"aa6d55","7ca688"][k])
	trim(Vector3(5,3.781,-2.09),Vector3(4.037,.434,.37),BARK)
	# A used piano bench tucked into the recess leaves space for the player.
	for i in 20:
		trim(Vector3(3.253+i*.182,.018,-1.786),Vector3(.176,.017,.772),"ab5553" if i%4 else "904641")
	for edge in [-1.,1.]:
		trim(Vector3(5,.029,-1.786+.314*edge),Vector3(3.626,.012,.041),CORK)
	for x in [3.589,6.478]:
		post(self,Vector3(x,.483,-2.817),.113,.864,ENAMEL)
		post(self,Vector3(x,.041,-2.817),.204,.071,OAK)
		frustum(self,Vector3(x,1.065,-2.817),.202,.142,.317,COPPER)
		for j in 12:petal(self,Vector3(x,1.176,-2.817),.343-.073*sin(j),.113,MOSS if j%2 else "7fac67",Vector3(.217,j*2.324,.769+.346*sin(j*.86)))

