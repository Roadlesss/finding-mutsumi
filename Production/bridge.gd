extends Node3D
const IVORY:="ffe6b5"
const PINK:="ee486b"
const NIGHT:="172543"
const DEEP:="0c172e"
var game
var arch:Node3D
var planks:Node3D
var steps:Node3D
var photo:Node3D
var print_face:MeshInstance3D
var exposure
var flare:OmniLight3D
var behind:=false
var low_on:=false
var high_on:=false
var reached:=false
var tipped:=false
var ctime:=0.0
var flaps:Array[Node3D]=[]
var posts:Node3D
var gorge
var was_crossing:=false
func b(p:Vector3,s:Vector3,t:String,solid:=false,glow:=0.0,n:Node3D=null)->MeshInstance3D:
	return game.box(n if n else arch,p,s,t,solid,glow)
func group(n:Node3D)->Node3D:
	var x:=Node3D.new()
	n.add_child(x)
	return x
func lamp(n:Node3D,p:Vector3,c:String,x:float,e:float)->OmniLight3D:
	var u:=OmniLight3D.new()
	n.add_child(u)
	u.position=p
	u.light_color=Color(c)
	u.omni_range=x
	u.light_energy=e
	return u

func setup(g):
	game=g
	arch=group(self)
	planks=group(arch)
	steps=group(arch)
	posts=group(self)
	# Cutaway backlot. The foreground face of each deck is exactly at the cable trough.
	b(Vector3(0,-.29,-23.0),Vector3(8,.58,6),"66546a",true)
	b(Vector3(0,-.29,-30.5),Vector3(8,.58,5),"65536b",true)
	b(Vector3(0,-.29,-36),Vector3(8,.58,6),"66546a",true,0,posts)
	for i in range(18):
		if i==6 or i==7:continue
		var z:float=-20.5-i
		var parent:=posts if z< -33 else arch
		for j in range(4):
			var color:String=["ab7163","875465","996761","a87360"][(i+2*j)%4]
			b(Vector3(-3+2*j,.001,z),Vector3(1.98,.018,.978),color,false,0,parent)
		for side in [-1,1]:
			b(Vector3(side*3.67,.016,z),Vector3(.042,.012,.94),IVORY,false,.3,parent)
			if i%2==0:b(Vector3(side*3.49,.02,z),Vector3(.08,.02,.42),"e7ad61",false,.15,parent)
	b(Vector3(0,-6.21,-27),Vector3(8,.42,2),"070b16",true)
	b(Vector3(0,-3.08,-28.01),Vector3(8,6.04,.04),"282132")
	b(Vector3(0,-3.08,-25.99),Vector3(8,6.04,.04),"282132")
	# A suspended scenery bridge leaves walking clearance below the high route.
	b(Vector3(-1.04,2.18,-27),Vector3(5.92,.53,2.27),"3b2d41",true)
	for z in [-25.83,-28.17]:
		for h in [1.96,2.37]:
			b(Vector3(-1.03,h,z),Vector3(5.94,.074,.092),"b47c5f")
		for j in range(15):
			b(Vector3(-3.8+j*.39,2.16,z),Vector3(.052,.55,.032),"d7a472").rotation.z=.76 if j%2 else -.76
		for x in [-3.32,1.6]:
			b(Vector3(x,4.48,z),Vector3(.066,4.36,.066),"8694a5")
			b(Vector3(x,2.23,z+.07),Vector3(.224,.36,.10),"334055")
			b(Vector3(x,2.26,z+.132),Vector3(.104,.17,.022),IVORY,false,.91)
	for x in [-1.51,1.51]:
		b(Vector3(x,1.921,-27),Vector3(.043,.018,2.21),IVORY,false,.73)
	for j in 5:
		b(Vector3(-1.35+j*.57,2.15,-25.79),Vector3(.35,.041,.043),"f9bf68",false,.38)
	for x in [2.01,3.69]:
		for z in [-30.12,-26.26]:
			b(Vector3(x,4.43,z),Vector3(.044,4.8,.044),"98a3ab")
			b(Vector3(x,2.15,z),Vector3(.11,.24,.11),"453343")
	gorge=load("res://prologue/pit.gd").new()
	arch.add_child(gorge)
	gorge.setup(self)
	for z in [-25.95,-28.05]:
		b(Vector3(0,.019,z),Vector3(7.97,.024,.074),"ff643a",false,.95)
		for i in range(20):
			b(Vector3(-3.78+i*.4,-.16,z),Vector3(.16,.25,.032),"f89d47",false,.17).rotation.z=-.49
	for side in [-1,1]:
		b(Vector3(side*4.15,3.4,-26.5),Vector3(.3,8,13),NIGHT,true)
		for i in range(7):
			var z:float=-20.5-2*i
			if side<0 or absf(z+24.58)>1.7:b(Vector3(side*3.96,3.35,z),Vector3(.13,7.2,.12),"35516c")
			b(Vector3(side*3.86,4,z),Vector3(.08,2.47,.11),"83a5aa").rotation.x=-.8
			b(Vector3(side*3.82,6.72,z),Vector3(.12,.09,2),"80a3ac")
			if side<0 or absf(z+24.58)>2.64:b(Vector3(side*3.84,1.0,z),Vector3(.045,.04,1.95),"41ccbf",false,.55)
		for i in range(3):
			var z:float=-21.5-5*i
			b(Vector3(side*3.83,5.6,z),Vector3(.056,.1,3.5),"fff6c3",false,1.41)
			b(Vector3(side*3.8,5.4,z),Vector3(.048,.02,3.45),"fa9a57",false,.5)
		for h in [0.53,1.22]:
			b(Vector3(side*3.92,h,-35.98),Vector3(.1,.09,5.93),"42958c",false,.2,posts)
		b(Vector3(side*4.12,2.97,-36.0),Vector3(.24,7.4,6),"285464",true,.13,posts)
		for i in range(3):
			b(Vector3(side*3.96,3.0,-34-i*2),Vector3(.12,6,.13),"438881",false,0,posts)
			b(Vector3(side*3.86,3.92,-34-i*2),Vector3(.05,2.3,1.6),"b2ece3",false,.8,posts)
	b(Vector3(0,6.95,-29.5),Vector3(8,.2,19),DEEP,false,0,posts)
	# Distant corral and multiple flat silhouettes form a small stage cyclorama.
	b(Vector3(0,3,-39.27),Vector3(8,7,.55),"fff1d7",true,.75,posts)
	for i in range(17):
		var ht:float=1.1+sin(i*.39)*.79+.3*cos(i*2.6)
		b(Vector3(-3.78+i*.47,ht*.5,-38.9),Vector3(.48,ht,.04),"448b83",false,.3,posts)
		b(Vector3(-3.78+i*.47,.3,-38.84),Vector3(.49,.59+.3*sin(i*1.3),.05),"264357",false,.22,posts)
	for side in [-1,1]:
		b(Vector3(side*2.48,2.67,-38.41),Vector3(3,5.37,.36),"193049",true,0,posts)
		b(Vector3(side*.97,1.88,-38.15),Vector3(.11,3.7,.1),IVORY,false,1.1,posts)
		b(Vector3(side*.48,1.78,-38.3),Vector3(.88,3.56,.22),"4e7179",true,.02,posts)
		b(Vector3(side*.43,1.52,-38.12),Vector3(.07,.56,.09),IVORY,false,.72,posts)
	b(Vector3(0,4.8,-38.38),Vector3(3.14,2.37,.35),NIGHT,true,0,posts)
	flare=lamp(posts,Vector3(0,2,-37),"ffe0b1",6,2.2)
	lamp(arch,Vector3(.28,2.9,-24.6),"ffae73",7.4,2.3)
	lamp(arch,Vector3(-1,3.2,-30.4),"7fafe9",6.5,1.7)
	for i in range(5):
		var z:float=-21-2.68*i
		for h in [5.85,6.42]:b(Vector3(0,h,z),Vector3(8,.095,.12),"45577b")
		for j in range(12):
			b(Vector3(-3.66+j*.66,6.13,z),Vector3(.056,.82,.078),"4e657d").rotation.z=.88 if j%2==0 else -.88
	for side in [-1,1]:
		# Retain the original foot collision. The taller ceramic capstan and
		# its warning lamp are mounted in the trench scene.
		b(Vector3(side*1.3,.21,-25.59),Vector3(.24,.42,.4),NIGHT,true).hide()
		b(Vector3(side*1.03,.024,-25),Vector3(.115,.018,1.83),"f5c13e",false,.36)
		b(Vector3(side*.17,.023,-23.58),Vector3(.08,.026,.5),IVORY,false,.61).rotation.y=side*.76
	b(Vector3(0,.026,-22.89),Vector3(.083,.022,1),IVORY,false,.6)
	b(Vector3(0,.021,-25.1),Vector3(1.9,.03,1.33),"3d3546")
	game.chalk_target(arch,Vector3(0,.055,-25.1),Vector3.UP,1.7,1.06,"bridge",false)
	# The vertical chalk sightline sits above the real loading ramp, never a menu.
	b(Vector3(3.966,1.7,-24.58),Vector3(.081,1.68,2.96),"172435")
	for z in [-23.43,-25.73]:
		b(Vector3(3.985,1.789,z),Vector3(.079,3.47,.098),"415a71")
		b(Vector3(3.925,2.656,z),Vector3(.082,.204,.138),"b78562")
	game.chalk_target(arch,Vector3(3.91,1.7,-24.58),Vector3.LEFT,2.64,1.45,"stairs",true)
	for i in range(10):
		b(Vector3(0,-.059,-26.1-.2*i),Vector3(2,.123,.194),"d19655" if i%2 else "996347",false,.15,planks)
		for side in [-1,1]:
			b(Vector3(side*.821,.006,-26.1-i*.2),Vector3(.029,.007,.029),"75463e",false,.09,planks).rotation.y=.67
	for side in [-1,1]:
		b(Vector3(side*.945,.012,-27),Vector3(.052,.012,2),"ffffdb",false,1.35,planks)
		b(Vector3(side*.8,-.201,-27),Vector3(.14,.23,2),"a7614e",false,.3,planks)
	ramp(planks,Vector3(0,-.05,-27),Vector3(2,.1,2.02),0)
	for j in range(12):
		var h:float=(j+.6)*.17
		b(Vector3(2.83,h-.099,-22.64-.29*(j+.5)),Vector3(1.78,.18,.28),"c18f65",false,.18,steps)
		b(Vector3(2.83,h-.008,-22.638-.29*j),Vector3(1.81,.028,.045),IVORY,false,.76,steps)
	ramp(steps,Vector3(2.83,.961,-24.26),Vector3(1.8,.16,4.26),atan2(2.04,3.48))
	for x in [1.94,3.72]:
		b(Vector3(x,.85,-24.38),Vector3(.11,.28,4.19),"b47e69",false,.2,steps).rotation.x=atan2(2.04,3.48)
	b(Vector3(2.83,1.94,-28.14),Vector3(1.82,.20,4.16),"735358",true)
	b(Vector3(2.83,1.93,-26.08),Vector3(1.88,.2,.09),IVORY,false,.67)
	b(Vector3(2.83,2.042,-28.14),Vector3(1.43,.012,4.12),"ce9361")
	for side in [1.98,3.74]:b(Vector3(side,2.055,-28.18),Vector3(.073,.034,4.16),IVORY,false,.76)
	photo=group(arch)
	photo.position=Vector3(3.51,3.03,-29.6)
	photo.rotation.y=-.56
	b(Vector3.ZERO,Vector3(.49,.59,.042),"d9caa6",false,.236,photo)
	b(Vector3(0,.046,.026),Vector3(.406,.381,.017),"1a2941",false,.5,photo)
	b(Vector3(-.09,.26,.05),Vector3(.16,.093,.01),PINK,false,.54,photo).rotation.z=.12
	for j in range(4):b(Vector3(-.12+j*.08,-.07+j*.06,.042),Vector3(.092,.025,.011),"ffd159",false,.8,photo)
	print_face=MeshInstance3D.new()
	var paper:=QuadMesh.new()
	paper.size=Vector2(.403,.379)
	print_face.mesh=paper
	print_face.hide()
	print_face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print_face.position=Vector3(0,.044,.0495)
	photo.add_child(print_face)
	exposure=load("res://prologue/still.gd").new()
	photo.add_child(exposure)
	if game.host and game.entry_chapter==1:exposure.expose.call_deferred(print_face,game.host)
	b(Vector3(3.66,3.81,-29.61),Vector3(.064,1.53,.076),NIGHT)
	for j in range(10):
		var flap:=group(posts)
		flap.position=Vector3(-3.6+j*.8,5.91,-33.35)
		b(Vector3(0,-1.18,0),Vector3(.794,2.36,.12),"174b55" if j%2==0 else "236059",false,0,flap)
		b(Vector3(0,-2.33,0),Vector3(.79,.052,.14),"d9e6b1",false,.8,flap)
		flaps.append(flap)
	game.active(planks,false)
	game.active(steps,false)

func ramp(n:Node3D,p:Vector3,s:Vector3,rot:float):
	var body:=StaticBody3D.new()
	n.add_child(body)
	body.position=p
	body.rotation.x=rot
	var col:=CollisionShape3D.new()
	var sh:=BoxShape3D.new()
	sh.size=s
	col.shape=sh
	body.add_child(col)

func in_frame()->bool:
	return is_instance_valid(photo) and game.lens and game.cam.global_position.distance_to(photo.global_position)<4.2 and (-game.cam.global_basis.z).dot(game.cam.global_position.direction_to(photo.global_position))>.91

func refresh():
	if game.lens:
		if game.flags.has("moon_board") and game.drawn.has("bridge"):game.flag("bridge_latched")
		if game.flags.has("moon_stair") and game.drawn.has("stairs"):game.flag("stairs_latched")
	var lo:bool=game.drawn.has("bridge") and (game.lens or game.flags.has("bridge_latched"))
	var hi:bool=game.drawn.has("stairs") and (game.lens or game.flags.has("stairs_latched"))
	if lo!=low_on:
		low_on=lo
		game.active(planks,lo)
		if lo:game.sfx("rail")
	if hi!=high_on:
		high_on=hi
		game.active(steps,hi)
		if hi:game.sfx("rail")

func tick(dt:float):
	var p:Vector3=game.player.position
	if p.z< -21.9 and not reached:
		reached=true
		game.save_point(Vector3(0,.06,-23.06),0)
	if p.z< -19.9:gorge.tick(dt,p)
	if p.z< -25.98 and p.z> -28.02 and p.y< -1.87:
		game.fail("trough")
		return
	if p.z< -26.04 and p.z> -30.35 and p.y>1.91 and p.x>1.84 and game.player.is_on_floor() and game.drawn.has("stairs"):
		game.flag("bridge_high")
		game.flag("ACH_SKILL_01")
	if p.z< -26.37 and p.z> -27.8 and low_on and absf(p.x)<=1.05 and game.player.is_on_floor():game.flag("bridge_low")
	if p.z< -30.8 and not behind:
		game.flag("bridge_cross")
		behind=true
		game.save_point(Vector3(0,.08,-31.28),0)
	if p.z< -33.56 and not tipped:
		tipped=true
		game.sfx("whistle")
		game.overlay.opening.cast("anon",game.overlay.opening.anchors.anon)
	if tipped:
		ctime+=dt
		flare.light_energy=1.6+.6*sin(ctime*4.1)
		for j in flaps.size():flaps[j].rotation.x=-.94*smoothstep(j*.046,.92+j*.046,ctime)
		if p.z< -33.52 and game.cam.global_basis.z.z<.16:
			game.changeover()

func detach():
	arch.hide()
	arch.position.x=360
	for j in flaps.size():
		var tw:=flaps[j].create_tween()
		tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(flaps[j],"rotation:x",-1.58,.55+j*.04)
