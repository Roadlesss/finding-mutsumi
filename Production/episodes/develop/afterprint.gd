extends Node3D

# Existing service gallery. Every flight is already supported. Contact
# negatives from both chambers operate the suspended light baffles.
const Plate=preload("res://episodes/develop/argent/plates.gd")
const REG=[Vector3(6.587,-.004,-23.965),Vector3(13.301,2.336,-26.139)]
const END=[Vector3(10.914,2.335,-23.965),Vector3(13.301,2.336,-31.818)]
const DESK=Vector3(13.301,2.336,-34.971)
const PORTRAIT=DESK+Vector3(0,.97,.09)
const ENTRY=Vector3(5.993,.0,-22.155)
const TONE="ff262d"
var g
var origin:=-1
var known:=false
var developed:=false
var hand_down:=false
var bath:=.0
var error:=.0
var detail:=.0
var light:=.0
var flash:=.0
var duration:=.0
var retries:=0
var guide:Node3D
var door:Node3D
var sheet:MeshInstance3D
var red:OmniLight3D
var image:Texture2D
var raised:MeshInstance3D
var wall:MeshInstance3D
var glints=[]
var brakes=[]
var clips=[]

func save()->Dictionary:
	return {"asked":known,"done":developed,"tests":mini(retries,4)}

func build(game,saved:Dictionary):
	g=game
	var info=saved.get("taki_roll",{})
	if info is Dictionary:
		known=bool(info.get("asked",false))
		developed=bool(info.get("done",false))
		retries=clampi(int(info.get("tests",0)),0,4)
	image=Plate.image("Band.jpg")
	_architecture()
	guide=g.actor(self,"taki",ENTRY,-1.014)
	g.host.perform(guide,"formal",1.33,g.cam.position)
	for i in 2:
		_hinge(i)
		var fixed=g.group(self)
		fixed.transform=mount(i)
		g._lane(fixed,1,.927,REG[i].distance_to(END[i])/7.667)
	_basin()
	_redraw()

func reset_attempt():
	bath=.0
	hand_down=false
	error=.0
	detail=.0
	flash=.0
	light=1. if developed else .0
	duration=2. if developed else .0
	_redraw()

func _wall(from:Vector3,to:Vector3,turn:float):
	var count=maxi(1,roundi(from.distance_to(to)/4.))
	for i in count:
		var center=from.lerp(to,(float(i)+.5)/count)
		var tile=g._metal(self,"Wall",center,turn)
		tile.scale.x=from.distance_to(to)/(4.*count)
	var length=(from-to).abs()
	g._solid(self,(from+to)*.5+Vector3.UP*4.2,Vector3(length.x+.08,8.54,length.z+.08))

func _architecture():
	_wall(Vector3(7.327,-.08,-20.),Vector3(7.327,-.08,-21.54),-PI*.5)
	_wall(Vector3(7.327,-.08,-26.32),Vector3(7.327,-.08,-28.),-PI*.5)
	_wall(Vector3(7.327,-.08,-21.535),Vector3(15.765,-.08,-21.535),PI)
	_wall(Vector3(15.765,-.08,-21.535),Vector3(15.765,-.08,-36.61),-PI*.5)
	_wall(Vector3(15.765,-.08,-36.61),Vector3(10.921,-.08,-36.61),.0)
	_wall(Vector3(10.921,-.08,-36.61),Vector3(10.921,-.08,-26.321),PI*.5)
	_wall(Vector3(10.921,-.08,-26.321),Vector3(7.327,-.08,-26.321),.0)
	g._solid(self,Vector3(11.541,8.508,-29.079),Vector3(8.558,.244,15.186))
	for i in 4:
		var cover=g._metal(self,"Floor",Vector3(11.541,8.508,-23.491-i*3.802))
		cover.scale=Vector3(2.122,.62,.954)
	for z in [-23.917,-34.113]:
		var platform=g.group(self,Vector3(13.31,2.336,z))
		var plank=g._metal(platform,"Floor")
		plank.scale=Vector3(1.201,1.,1.195)
		g._solid(platform,Vector3(0,-.16,0),Vector3(4.795,.32,4.783))
		var rim=g._metal(platform,"Cornice",Vector3(0,-.02,-2.36 if z> -26. else 2.36),PI if z< -28. else .0)
		rim.scale.x=1.186
		g._wire(platform,Vector3(1.984,0,.127),-PI*.5,3 if z> -26. else 4)
		g._pool(platform,Vector3(.011,2.67,.03),"fff7f2",5.727,1.73)
		var grille=g._metal(platform,"Louver",Vector3(.256,4.088,.044))
		grille.rotation.x=-PI*.5
		g._gallows(platform,Vector3(-1.429,3.112,.073))
		var water=Plate.tray(platform,Vector3(0,-4.225,2.791 if z< -28. else -.915),true)
		water.scale=Vector3(10.76,4.16,17.91)
	var pit=Plate.tray(self,Vector3(8.985,-2.377,-23.912),true)
	pit.scale=Vector3(12.67,4.17,12.94)
	g._pool(self,Vector3(8.759,-.18,-24.05),TONE,5.976,3.471)
	g._pool(self,Vector3(13.116,1.041,-28.384),TONE,7.683,3.131)
	g._pool(self,Vector3(5.318,2.304,-21.894),"fff1dd",3.321,1.631)
	var bobbin=g._metal(self,"Spool",Vector3(12.628,3.932,-21.877),PI)
	bobbin.scale=Vector3.ONE*4.229
	g.moving_rolls.append(bobbin)
	var bracket=g._metal(self,"Spool",Vector3(14.017,3.819,-21.792),PI)
	bracket.scale=Vector3.ONE*2.671
	g.moving_rolls.append(bracket)

func _hinge(i:int):
	var stand=g.group(self,REG[i])
	if i==0:stand.rotation.y=-PI*.5
	for side in [-1.,1.]:
		var foot=Vector3(1.341*side,.0,.24)
		g._metal(stand,"Safety",foot)
		var lamp=g._pool(stand,foot+Vector3.UP*.301,TONE,2.63,1.07)
		glints.append(lamp)
		
	var film=g.group(stand,Vector3(.0,1.495,.014))
	var sample=Plate.photo(film,Vector3.ZERO,Plate.archive(i+2),Vector2(2.42,2.894),.0,.037,true)
	sample.material_override.set_shader_parameter("negative",1.)
	sample.material_override.set_shader_parameter("glow",.484)
	for x in [-.777,.777]:
		g._metal(film,"Clip",Vector3(x,1.409,.034))
		var line=g._metal(film,"Rail",Vector3(x,3.85,.014))
		line.scale=Vector3(.157,.037,.667)
		line.rotation.x=PI*.5
	clips.append(film)
	brakes.append(g._solid(stand,Vector3(.0,1.37,.0),Vector3(4.838,2.784,.095)).get_child(0))

func _basin():
	var bench=g.group(self,DESK)
	g._metal(bench,"Bench")
	g._solid(bench,Vector3(0,.436,.0),Vector3(2.458,.881,.864))
	g._metal(bench,"Angle",Vector3(-1.078,.864,-.036),-1.764)
	g._metal(bench,"Timer",Vector3(-.706,.867,.092),.303)
	g._metal(bench,"Safety",Vector3(.881,.867,-.123))
	g._metal(bench,"Chemistry",Vector3(.806,.867,.171),-.37)
	g._metal(bench,"Chemistry",Vector3(-.509,.146,.137),1.311)
	g._metal(bench,"Tongs",Vector3(.487,.962,.133),-.28)
	red=g._pool(bench,Vector3(.815,1.272,.127),TONE,2.56,.74)
	red.light_volumetric_fog_energy=.171
	g._pool(bench,Vector3(-.778,1.651,.184),"ffe6ce",2.24,.842)
	var tray=g.group(bench,Vector3(.0,.867,.019))
	tray.scale=Vector3(1.764,1.12,1.764)
	g._metal(tray,"Tray")
	Plate.tray(tray,Vector3.ZERO)
	sheet=Plate.photo(tray,Vector3(.0,.046,.0),image,Vector2(.361,.203),.0,.0,false)
	sheet.rotation.x=-PI*.5
	var easel=g.group(self,Vector3(13.278,4.415,-36.079))
	easel.scale=Vector3.ONE*3.881
	g._metal(easel,"Frame")
	wall=Plate.photo(easel,Vector3(0,0,.015),image,Vector2(.853,.474),1.)
	door=g.group(self,Vector3(13.278,4.365,-35.833))
	raised=Plate.photo(door,Vector3.ZERO,image,Vector2(3.561,2.039),.0,.032,true)
	raised.material_override.set_shader_parameter("negative",1.)
	raised.material_override.set_shader_parameter("glow",.103)
	for x in [-1.363,1.363]:g._metal(door,"Clip",Vector3(x,1.,.038))
	var s=g._metal(door,"Rail",Vector3(0,1.036,.07))
	s.scale=Vector3(1.,.107,.523)
	s.rotation.y=PI*.5


func chamber()->int:
	if g.stage!=2:return -1
	if g.pos.x<6.831 and g.pos.z< -13.547 and g.pos.z> -30.745:return 0
	if g.pos.x>10.875 and g.pos.y>1.763 and g.pos.z< -20. and g.pos.z> -26.772:return 1
	return -1

func _view_of(target:Vector3,reach:float,aim:float)->bool:
	var delta:Vector3=target-g.cam.global_position
	return delta.length()<reach and delta.normalized().dot(-g.cam.global_basis.z)>aim

func approach()->int:
	if g.stage!=2:return -1
	for i in 2:
		if g.paths.has(str(3+i)):continue
		if i==1 and not g.paths.has("3"):continue
		if chamber()!=i:continue
		if _view_of(REG[i]+Vector3.UP*1.231,3.746,.581):return i
	return -1

func fix(i:int,im:Texture2D):
	if i not in [0,1] or im==null:return
	var plate=clips[i].get_child(0)
	plate.material_override.set_shader_parameter("frame",im)
	plate.material_override.set_shader_parameter("negative",.0)
	plate.material_override.set_shader_parameter("glow",.342)
	if g.host.automated:print("LIGHT BARRIER ",i," ",im.get_size())

func mount(i:int)->Transform3D:
	var basis=Basis(Vector3.UP,-PI*.5) if i==0 else Basis.IDENTITY
	if i==0:basis=basis*Basis(Vector3.RIGHT,atan2(END[0].y-REG[0].y,END[0].x-REG[0].x))
	return Transform3D(basis,REG[i].lerp(END[i],.5))

func _tray()->bool:
	return g.paths.has("4") and g.pos.x>11.27 and _view_of(PORTRAIT,2.39,.563)
func _album()->bool:
	return developed and g.pos.x>11.27 and _view_of(Vector3(13.278,4.415,-36.079),4.164,.796)
func objective()->String:
	if developed or not known:return ""
	if g.pos.x<3.796 or g.pos.z> -19.836:return ""
	if g.pos.x<6.963 and (g.pos.z< -26.332 or g.paths.has("3") and -g.cam.global_basis.z.x<-.24):return ""
	return "7.bath_goal" if g.paths.has("4") else "7.band_goal"

func prompt()->String:
	if g.lens:return ""
	var i=approach()
	if i>=0:
		if i==origin and not g.last_frame.is_empty():return "7.ink|action"
		return "7.shutter|photo"
	if detail>.0:return ""
	if _tray() or _album():
		if developed:return "7.band|action"
		return "7.expose|action"
	return ""

func _ask():
	if known:return
	known=true
	g.host.mark("met:taki")
	g.host.voice("7.taki_quest",7.137)
	if g.host.get("signs") and g.host.signs.has_method("alert"):
		g.host.signs.alert("【立希支线】拍照片贴在前方负片帘即可显影升起放行（主线在左侧红墙）")
	g.host.perform(guide,"wave",1.664,g.cam.position)
	g._save(g.last_safe)

func respond(e:InputEvent)->bool:
	if detail>.0 and (e.is_action_pressed("action") or e.is_action_pressed("lens") or e.is_action_pressed("photo")):
		detail=.0
		return true
	if e.is_action_released("action") and hand_down:
		hand_down=false
		if error<=.0 and _tray() and _accurate():
			_finish()
		elif error<=.0:_spoil()
		return true
	if not e.is_action_pressed("action") or g.lens:return false
	if not _tray() and not _album():return false
	if developed:
		detail=4.738
		g.sfx("paper")
		return true
	if error<=.0:
		hand_down=true
		bath=.0
		g.host.foley.point(sheet,"lock",-15.,1.119,3.)
	return true

func _accurate()->bool:
	return bath>=1.118 and bath<=_deadline()

func _deadline()->float:
	return 2.551 if g.assist else minf(2.321,1.962+retries*.095)

func _spoil():
	hand_down=false
	bath=.0
	error=.511
	retries+=1
	# Cap persistent calibration writes once the longest exposure window
	# has been reached. A manual reset cancels a hold without spoiling it.
	if retries<=4:g._save(g.last_safe)
	g.host.foley.point(sheet,"click",-12.,.772,4.)
	if g.host.automated:print("CONTACT spoiled ",retries)

func _finish():
	hand_down=false
	var original=image.get_image()
	if original.has_mipmaps():original.clear_mipmaps()
	# Souvenir records outlive individual runs. A second successful
	# exposure keeps the original print. A missing image can be taken again.
	if not g.host.has_mark("album:taki_portrait") and not g.host.album_obj("taki_portrait",original):
		_spoil()
		return
	if not g.host.has_mark("taki_portrait") and not g.host.mark("taki_portrait"):
		_spoil()
		return
	developed=true
	flash=1.
	g._save(g.last_safe)
	g.host.voice("7.taki_thanks",6.163)
	g.host.foley.point(wall,"motor",-15.,1.097,5.)
	g.host.foley.point(sheet,"paper",-10.,.893,5.)
	if g.host.automated:print("CONTACT portrait ",bath," ",original.get_size())

func tick(dt:float):
	visible=g.stage==2 or (g.stage==1 and g.pos.z< -3.) or (g.stage==3 and g.pos.z> -41.)
	if not visible:return
	for i in 2:
		var hanging=clips[i]
		var lifted:bool=g.paths.has(str(3+i))
		hanging.position.y=move_toward(hanging.position.y,4.92 if lifted else 1.495,dt*5.476)
		if brakes[i].disabled!=(hanging.position.y>3.33):brakes[i].disabled=hanging.position.y>3.33
		for j in 2:glints[i*2+j].light_energy=.468 if lifted else 1.221+.278*sin(g.clock*2.382)
	if g.stage!=2:
		detail=.0
		return
	if not known and (approach()>=0 or _view_of(ENTRY+Vector3.UP*1.22,3.544,.616)):_ask()
	if known and not developed and not g.paths.has("3") and guide.position.distance_to(g.pos)<3.27:guide.gaze=g.cam.position
	if hand_down:
		bath+=dt
		if not _tray() or g.lens or bath>_deadline():_spoil()
		elif bath>=1.118 and bath-dt<1.118:g.host.foley.point(sheet,"lock",-9.,1.368,4.)
	if developed:
		duration+=dt
		if not (_tray() or _album()):detail=.0
	error=move_toward(error,.0,dt)
	flash=move_toward(flash,.0,dt*1.806)
	detail=move_toward(detail,.0,dt)
	light=move_toward(light,1. if developed else smoothstep(.037,1.216,bath),dt*3.988)
	_redraw()

func _redraw():
	var clear=1. if developed else .0
	var level=1. if _accurate() and hand_down else .0
	var raise=smoothstep(.12,1.196,duration)
	door.position.y=4.365+raise*2.579
	red.light_energy=.683+level*.429+.083*sin(g.clock*2.15)+.629*flash
	red.light_color=Color("ff8d65") if level>.5 else Color(TONE)
	wall.material_override.set_shader_parameter("glow",.147+raise*.392)
	wall.material_override.set_shader_parameter("develop",raise)
	raised.material_override.set_shader_parameter("develop",.836+light*.164)
	raised.material_override.set_shader_parameter("negative",1.-.882*light)
	sheet.material_override.set_shader_parameter("develop",light)
	sheet.material_override.set_shader_parameter("sepia",clear)
	sheet.material_override.set_shader_parameter("glow",.126+level*.093+clear*.319)
	sheet.material_override.set_shader_parameter("negative",smoothstep(.014,.353,error))

