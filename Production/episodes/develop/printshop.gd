extends Node3D
# All distances are in the camera's actual set. Only the first bath is open.
# The gate, enlarger and drying clip are solid until their own print develops.
const Plate=preload("res://episodes/develop/argent/plates.gd")
const RED:="8f2931"
const TIN:="bfa785"
const BLACK:="241b23"
const TABLE:=Vector3(-4.062,.872,-.792)
const FRAME:=Vector3(-2.817,1.376,-26.704)
const WALL:=Vector3(0.,1.39,-32.624)
const MASK:=Vector3(3.02,1.434,-43.081)
const CUE:=Vector3(0.,1.543,-50.317)
const PIN:=Vector3(1.781,1.572,-61.707)
const SUN:=Vector3(0.,1.478,-85.393)
var g
var bench:Node3D
var gate:Node3D
var glass:Node3D
var cavity:Node3D
var keylight:SpotLight3D
var rays:MeshInstance3D
var shade:Node3D
var red:Node3D
var slot:Node3D
var capture:MeshInstance3D
var window:Node3D
var faced:Node3D
var track:Node3D
var weights:=[]
var frame_roll:=0.
var aperture:=0.
var blackout:=0.
var cut_open:=false
var blacked:=false
var pinned:=false
var rebound:=0.
var shelf:={}
var shutters:=[]
var groupings:=[]
var locks:=[]
var grabbed:Node3D
var edit_stamp:=-1
var aim_alpha:=.0
var proof_window:=Rect2(.0,.0,1.,1.)
var aim_point:=Vector2.INF
var wet_time:=.0
var last_scale:=1.
var slide:Node3D
var strip:MeshInstance3D
var friend:Node3D
var progress:=.0
var invite:=false
var held_t:=.0

func sheet(p:Node3D,at:Vector3,size:Vector3,tone:String,material:=5,r:=.021)->MeshInstance3D:
	var face:MeshInstance3D=g.panel(p,at,size,minf(r,minf(size.x,size.y)*.44),tone)
	face.material_override=Plate.coating(material,Color(tone))
	return face

func _root(at:Vector3)->Node3D:
	var q:Node3D=g.group(self,at)
	groupings.append(q)
	return q

func _track(p:Node3D,at:Vector3,width:float):
	for j in [-1.,1.]:
		var tube:MeshInstance3D=g.drum(p,at+Vector3(j*width,.0,.0),.033,6.1,TIN,.0,1.,24)
		tube.material_override=Plate.coating(4,Color(TIN))
		g._metal(p,"Clip",at+Vector3(j*width,-2.91,.022)).scale=Vector3.ONE*1.52

func casework(p:Node3D,w:float,h:float,metal:String,tone:String,thick:=.108):
	for side in [-1.,1.]:
		sheet(p,Vector3((w*.5+.082)*side,.0,.0),Vector3(.166,h+.35,thick),metal,4)
		sheet(p,Vector3(.0,(h*.5+.082)*side,.0),Vector3(w,.166,thick),metal,4)
		for k in [-1.,1.]:
			g.oval(p,Vector3((w*.5+.084)*side,(h*.5+.084)*k,thick*.5),Vector3(.033,.033,.026),tone)
			g.drum(p,Vector3(side*(w*.5+.015),k*h*.353,thick*.539),.019,.243,tone,.0,1.,18)
		g.panel(p,Vector3((w*.5+.036)*side,.0,thick*.523),Vector3(.015,h+.035,.017),.006,tone,.48)
		g.panel(p,Vector3(.0,(h*.5+.036)*side,thick*.523),Vector3(w+.071,.013,.017),.005,tone,.48)

func _partition(pos:Vector3,colour:String,arch:=2.363)->Node3D:
	var p:=_root(pos)
	var tall:=2.*pos.y
	var width:float=(14.346-arch)*.5
	for s in [-1.,1.]:
		var x:float=(arch+width)*.5*s
		sheet(p,Vector3(x,4.193-pos.y,.0),Vector3(width,8.442,.252),colour,1)
		g._solid(p,Vector3(x,4.193-pos.y,.0),Vector3(width,8.442,.253))
		for j in 4:
			var px:float=s*(arch*.5+.064+1.59*j)
			sheet(p,Vector3(px,4.169-pos.y,.172),Vector3(.125,8.382,.216),BLACK,4)
			for y in [.202,3.613,6.871]:
				sheet(p,Vector3(px,y-pos.y,.174),Vector3(.181,.194,.254),TIN,4)
		var lamp:OmniLight3D=g._pool(p,Vector3(s*(arch*.5+.259),.653,.77),"ff4d37",3.056,1.321)
		lamp.light_volumetric_fog_energy=.531
		g._metal(p,"Safety",Vector3(s*(arch*.5+.259),.173,.337)).scale=Vector3.ONE*1.418
		sheet(p,Vector3(s*(arch*.5+.259),.138,.27),Vector3(.481,.081,.487),BLACK,4)
		for j in 3:
			var frame:Node3D=g.group(p,Vector3(s*(arch*.5+2.41),.379+1.38*j,.157))
			g._metal(frame,"Frame").scale=Vector3(2.572,2.351,1.)
			var plate:=Plate.photo(frame,Vector3(.0,.0,.034),Plate.archive((int(absf(pos.z))+j+(1 if s<.0 else 0))%9),Vector2(2.192,1.15),.15)
			plate.material_override.set_shader_parameter("glow",.114)
	var top:=Vector3(.0,4.231,.0)
	var capsize:=Vector3(arch,8.462-tall,.25)
	sheet(p,top,capsize,colour,1)
	g._solid(p,top,capsize)
	for y in [pos.y+.173,pos.y+.296]:sheet(p,Vector3(.0,y,.179),Vector3(14.37,.081,.138),BLACK,4)
	var door_stop:StaticBody3D=g._solid(p,Vector3.ZERO,Vector3(arch,tall,.286))
	locks.append(door_stop.get_child(0))
	return p

func _side_table():
	bench=_root(Vector3(TABLE.x,.0,TABLE.z))
	bench.rotation.y=PI*.5
	var leg:MeshInstance3D=g._metal(bench,"Bench")
	leg.scale.x=2.49
	leg.scale.z=1.42
	g._solid(bench,Vector3(.0,.431,.0),Vector3(5.996,.866,1.25))
	for side in [-1.,1.]:
		g._metal(bench,"Safety",Vector3(side*2.74,.866,.443))
		g._pool(bench,Vector3(side*2.74,1.211,.443),"ffd399",3.76,1.216)
		for at in [.455,-.455]:
			g.drum(bench,Vector3(2.673*side,.873,at),.034,.082,TIN,.0,1.,24)
	g._metal(bench,"Chemistry",Vector3(-1.985,.112,-.041))
	g._metal(bench,"Timer",Vector3(-1.93,.866,.23),-.233)
	g._metal(bench,"Tray",Vector3(1.864,.867,.071))
	# A long rim of light follows the actual tabletop and the copy.
	for z in [-.608,.608]:
		g.panel(bench,Vector3(.0,.845,z),Vector3(5.953,.031,.034),.009,"ffc57b",1.44)
	var find:Node3D=g.group(bench,Vector3(.0,2.833,.0))
	find.rotation.y=-PI*.5
	g._gallows(find,Vector3(0,.37,0),true)
	Plate.beam(find,Vector3(.0,-.904,.0),2.235,.118,.891,"ffe0b3",.156)
	g._pool(bench,Vector3(.0,2.046,.37),"ffe6c3",4.619,2.276,true)

func _side_frame():
	var p:=_root(FRAME)
	p.rotation.y=.936
	casework(p,1.61,2.572,"976b3e","f8c58e",.184)
	for side in [-1.,1.]:
		g._solid(p,Vector3(side*.862,.0,.0),Vector3(.149,2.873,.245))
		g.bar(p,Vector3(side*.842,1.279,-.055),Vector3(side*.842,-1.299,-.932),.037,TIN)
		g.drum(p,Vector3(side*.842,-1.291,-.418),.046,1.426,BLACK,.0,1.,24).rotation.x=PI*.5
	_track(p,Vector3(.0,4.36,.0),.687)
	var leaf:Node3D=g.group(p,Vector3(-.772,.0,-.042))
	leaf.rotation.y=1.111
	sheet(leaf,Vector3(.781,.0,.0),Vector3(1.556,2.503,.074),"6d3332",5)
	for y in [-.693,.494]:
		var inset:Node3D=g.group(leaf,Vector3(.781,y,.043))
		inset.scale=Vector3(.777,.733,.587)
		casework(inset,1.344,1.065,BLACK,TIN,.077)
	g.oval(leaf,Vector3(1.422,-.143,.098),Vector3.ONE*.081,TIN)
	g._solid(leaf,Vector3(.781,.0,.0),Vector3(1.556,2.503,.081))
	g._pool(p,Vector3(.11,.723,-1.126),"ffde91",4.716,1.384,true)
	Plate.beam(p,Vector3(.0,-.086,-.48),2.718,.431,1.127,"ffbe77",.121)
	gate=_partition(WALL,RED,1.958)
	cavity=g.group(gate)
	sheet(cavity,Vector3.ZERO,Vector3(1.958,2.776,.251),RED,1)
	# No fake door. The bare plaster is replaced by the printed aperture.
	for s in [-1.,1.]:
		sheet(cavity,Vector3(s*.981,.0,.142),Vector3(.014,2.78,.038),"592029",1,.006)
	glass=g.group(gate,Vector3(.0,.0,.162))
	casework(glass,1.917,2.755,TIN,"e6ce93",.061)
	glass.hide()
	g._pool(gate,Vector3(.0,1.651,1.445),"ff3813",4.449,1.692)


func _enlarger():
	var bench2:=_root(Vector3(MASK.x,.0,MASK.z))
	bench2.rotation.y=-1.074
	g._metal(bench2,"Bench")
	g._solid(bench2,Vector3(.0,.433,.0),Vector3(2.464,.866,.797))
	g._metal(bench2,"Angle",Vector3(.892,.867,-.041),-1.72)
	g._metal(bench2,"Timer",Vector3(-.84,.867,.073),-.422)
	var flag:Node3D=g.group(bench2,Vector3(.0,MASK.y,.0))
	casework(flag,.752,.476,"554c50","ffd59e",.056)
	sheet(flag,Vector3.ZERO,Vector3(.754,.481,.042),"211d24",2)
	for side in [-1.,1.]:
		g.drum(flag,Vector3(side*.419,-.483,.0),.031,.236,TIN,.0,1.,36)
		g.drum(flag,Vector3(side*.419,-.56,.0),.098,.035,BLACK,.0,1.,36)
	g._solid(flag,Vector3.ZERO,Vector3(1.027,.739,.072))
	g._pool(bench2,Vector3(.024,1.823,.917),"ffe697",3.385,1.77)
	red=_partition(CUE,"50373e",2.638)
	keylight=SpotLight3D.new()
	red.add_child(keylight)
	keylight.position=Vector3(0.,3.864,.0)
	keylight.rotation.x=-PI*.5
	keylight.spot_range=7.66
	keylight.light_size=.209
	keylight.spot_angle=15.24
	keylight.light_color=Color("fff6dc")
	keylight.light_energy=4.433
	keylight.shadow_enabled=true
	keylight.light_volumetric_fog_energy=.362
	keylight.shadow_normal_bias=.04
	keylight.shadow_bias=.01
	rays=Plate.beam(red,Vector3(.0,1.142,.0),5.313,.073,1.427,"ffd3a6",.56)
	var mount:Node3D=g.group(red,Vector3(.0,3.902,.0))
	for i in 5:
		var stem:MeshInstance3D=g.drum(mount,Vector3(.0,.121*i,.0),.219+.036*i,.126,BLACK,.0,1.,48)
		stem.material_override=Plate.coating(4,Color("3d3538" if i%2 else TIN))
	g.drum(mount,Vector3(0.,-.06,.0),.194,.073,"ffe8d3",3.211,1.,48)
	for s in [-1.,1.]:
		sheet(mount,Vector3(s*.333,.847,.0),Vector3(.044,1.371,.314),BLACK,4)
		sheet(mount,Vector3(s*1.527,.64,.0),Vector3(2.447,.081,.122),BLACK,4)
	track=g.group(red)
	for i in 5:
		var bar:Node3D=g.group(track,Vector3((-2.+i)*.557,.0,.0))
		var trap:=Plate.photo(bar,Vector3(.0,.064,.0),Plate.archive(3+i),Vector2(.504,3.226),.0,.042,true)
		trap.material_override.set_shader_parameter("negative",.923)
		trap.material_override.set_shader_parameter("glow",.447)
		g._metal(bar,"Clip",Vector3(0.,1.362,.071))
		weights.append(bar)
	# A portrait under the light cannot leave until the flag interrupts it.
	friend=g.actor(track,"tomori",Vector3(-.16,-CUE.y+.03,.51),.177)
	friend.set_gel(Color("fff2e3"),.84,.177)
	g.host.perform(friend,"reach",2.063,g.cam.position)
	shade=g.group(red,Vector3.ZERO)
	sheet(shade,Vector3.ZERO,Vector3(1.122,.058,.911),BLACK,2,.013)
	for x in [-.456,.456]:g.bar(shade,Vector3(x,.0,-.443),Vector3(x,.0,.443),.02,TIN)
	for z in [-.414,.412]:g.bar(shade,Vector3(-.516,.0,z),Vector3(.516,.0,z),.022,TIN)
	shade.hide()

func _dry():
	slot=_root(PIN)
	var stand:Node3D=g.group(slot,Vector3(0.,-PIN.y,.0))
	var base:MeshInstance3D=g._metal(stand,"Rack")
	base.scale=Vector3(.746,1.11,1.084)
	for s in [-1.,1.]:
		g._metal(slot,"Clip",Vector3(s*.27,.506,.099)).scale=Vector3.ONE*1.319
		g.drum(stand,Vector3(.961*s,1.148,.0),.024,2.257,TIN,.0,1.,24)
	g.bar(slot,Vector3(-.98,.55,.043),Vector3(.98,.55,.043),.024,TIN)
	g._pool(slot,Vector3(.016,.43,.857),"ff8c5a",3.861,1.473)
	g._solid(stand,Vector3(.0,.974,.0),Vector3(2.269,1.953,.246))
	capture=Plate.photo(slot,Vector3(.0,.0,.101),Plate.archive(4),Vector2(1.523,.884),.036,.012)
	capture.material_override.set_shader_parameter("negative",.44)
	capture.material_override.set_shader_parameter("develop",.0)
	capture.material_override.set_shader_parameter("glow",.248)
	# Physical sprocket curtain stops the chase. It rolls up in three staggered strips.
	grabbed=_partition(Vector3(.0,1.448,-65.992),"352934",2.979)
	for i in 3:
		var chain:Node3D=g.group(grabbed,Vector3(-.981+i*.981,.0,.0))
		var veil:=Plate.photo(chain,Vector3.ZERO,Plate.archive(i*4),Vector2(1.018,3.101),.019,.071,true)
		veil.material_override.set_shader_parameter("negative",.991)
		veil.material_override.set_shader_parameter("glow",.437)
		g.bar(chain,Vector3(-.478,-1.385,.063),Vector3(.478,-1.385,.063),.048,TIN)
		shutters.append(chain)
	# Shelter remains usable in the original pursuit even between exposures.
	for x in [-4.174,4.344]:
		var recess:=_root(Vector3(x,.0,-55.792))
		var tunnel:MeshInstance3D=g._metal(recess,"Tunnel")
		tunnel.scale=Vector3(.899,.59,.794)
		_sheet_rail(recess)
		var cover=Vector3(0.,1.546,.0)
		g._solid(recess,cover,Vector3(2.127,.152,4.722))
		g.sources.append([recess,2,.874])

func _sheet_rail(p):
	for x in [-1.,1.]:
		var rail:MeshInstance3D=g._metal(p,"Rail",Vector3(x,.0,.0))
		rail.scale.z=.628
		g._solid(p,Vector3(x,.493,.0),Vector3(.113,.978,4.667))

func build(game):
	g=game
	g.root.add_child(self)
	_side_table()
	_side_frame()
	_enlarger()
	_dry()
	window=_partition(SUN,"64413d",2.808)
	faced=g.group(window)
	var cover:=Plate.photo(faced,Vector3(.0,.0,.121),Plate.archive(9),Vector2(2.858,3.021),.628,.017)
	cover.material_override.set_shader_parameter("frame_rect",Vector4(.699,.033,.3,.582))
	cover.material_override.set_shader_parameter("glow",.947)
	cover.material_override.set_shader_parameter("develop",.837)
	casework(window,2.833,2.942,TIN,"ffe4a3",.274)
	g._pool(window,Vector3(.0,.387,1.762),"ffe8bb",5.346,1.977,true)
	slide=g.group(g.root)
	strip=Plate.photo(slide,Vector3.ZERO,Plate.archive(9),Vector2(1.,1.),.824)
	strip.material_override.set_shader_parameter("glow",.637)
	slide.hide()

func clear_carry():
	g.held_photo=null
	g.last_frame.clear()
	g.potential.clear()
	g.preview.hide()
	slide.hide()
	proof_window=Rect2(.0,.0,1.,1.)
	frame_roll=.0
	wet_time=.0
	edit_stamp=-1

func save()->Dictionary:
	return {"door":cut_open,"mask":blacked,"trap":pinned,"pinned":shelf.get("pinned",""),"size":last_scale}

func load_plate(saved:Dictionary):
	var info=saved.get("emulsion",{})
	if not info is Dictionary:info={}
	var advanced:bool=g.stage>3 or g.last_safe in ["glass","chase"]
	cut_open=g.stage>2 or bool(info.get("door",false))
	blacked=advanced or bool(info.get("mask",false))
	pinned=g.stage>3 or bool(info.get("trap",false))
	shelf.pinned=String(info.get("pinned",""))
	last_scale=clampf(float(info.get("size",1.794)),.36,2.43)
	if pinned:
		var im:Texture2D=g._picture(shelf.pinned)
		if im:capture.material_override.set_shader_parameter("frame",im)
	rewind()

func rewind():
	clear_carry()
	aperture=1. if cut_open else .0
	blackout=1. if blacked else .0
	progress=1. if pinned else .0
	invite=false
	rebound=.0
	held_t=.0
	if blacked:shade.scale=Vector3(last_scale,.973,last_scale)
	for c in locks:c.disabled=false
	commit(.0)


func _sees(pt:Vector3,distance:float,score:float,occlusion:=true)->bool:
	var start:Vector3=g.cam.global_position
	var path:=pt-start
	if path.length()>distance or path.length()<.086 or path.normalized().dot(-g.cam.global_basis.z)<score:return false
	if not g.cam.is_position_in_frustum(pt):return false
	if not occlusion:return true
	var ray:=PhysicsRayQueryParameters3D.create(start,pt,1)
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or hit.position.distance_to(pt)<.362

func _exposure(pt:Vector3,h:float)->float:
	var roof:Vector2=g.cam.unproject_position(pt+Vector3.UP*h*.5)
	var toe:Vector2=g.cam.unproject_position(pt-Vector3.UP*h*.5)
	var view:Vector2=g.get_viewport().get_visible_rect().size
	return clampf(roof.distance_to(toe)/maxf(1.,view.y),.015,1.)

# Crop the latest exposure round the physical subject without squeezing
# the full landscape image down to the width of a door. Stored in unit UV.
func _region(at:Vector3,reach:float,ratio:float)->Rect2:
	var extent:Vector2=g.get_viewport().get_visible_rect().size
	var center:Vector2=g.cam.unproject_position(at)/extent
	var wide:=ratio/extent.aspect()
	var height:=minf(_exposure(at,reach),minf(1.,1./wide))
	var dim:=Vector2(height*wide,height)
	return Rect2((center-dim*.5).clamp(Vector2.ZERO,Vector2.ONE-dim),dim)

func subject()->Dictionary:
	if g.stage==1:
		if not g.paths.has("0") and _sees(TABLE,11.,.949):
			return {"kind":"table","style":0,"breadth":.929,"gear":0}
	elif g.stage==2:
		if not cut_open and _sees(FRAME,9.47,.951):
			var face:Vector3=g.cam.global_position-FRAME
			if face.x>.862 and face.z>.052 and face.normalized().dot(Vector3(.813,.0,.586))>.545:
				return {"kind":"door","rotated":false,"window":_region(FRAME,2.97,1.937/2.827)}
		var room:int=g.contact.chamber()
		if room>=0 and not g.paths.has(str(3+room)) and (g.pos.x>3.216 or room>0):
			return {"kind":"support","stage":2,"chamber":room}
	elif g.stage==3:
		if not blacked and _sees(MASK,10.78,.967):
			return {"kind":"mask","window":_region(MASK,.79,1.161/.781),"scale":clampf(_exposure(MASK,.808)*4.971,.462,2.431)}
		if g._sighted():return {"kind":"shade"}
	return {}

func _fix_shadow():
	g.hunter.hide()
	g.phantom=false
	g.scent.clear()
	g.danger=.0
	g.hunger=.0
	g.panic=.0
	g.blood=-1.
	g.frozen=.0
	g.afterimage=.757
	g.host.foley.point(g.hunter,"cap",-8.,1.016,12.,false,"negative-tin")
	g.host.foley.play_cue("paper",-6.,.897,false,"emulsion")
	held_t=21. if g.assist else 15.769

func carry(d:Dictionary,tex:Texture2D):
	if d.is_empty() or not d.has("kind"):return
	if d.kind=="shade":_fix_shadow()
	if d.kind=="mask":last_scale=d.scale
	frame_roll=-PI*.5 if d.kind=="door" else .0
	proof_window=d.get("window",Rect2(.0,.0,1.,1.))
	edit_stamp=-1
	g.last_frame=d.duplicate()
	g.held_photo=tex
	g.contact.origin=d.get("chamber",-1)
	g.guide_material.set_shader_parameter("slide",tex)
	g.exposure_t=.0
	g.arm_turn=.0
	g.shot_shift=.0
	g._pin_photos()
	if g.host.automated:print("OPTICAL SHEET ",d," ",tex.get_size())

func point()->bool:
	if g.phase!="walk" or g.lens or g.held_photo==null:return false
	match g.last_frame.get("kind",""):
		"door":return g.stage==2 and not cut_open and _sees(WALL,8.764,.903,false)
		"mask":return g.stage==3 and not blacked and _sees(CUE,10.367,.904,false)
		"shade":return g.stage==3 and not pinned and _sees(PIN,5.779,.878)
	return false

func turn()->bool:
	if g.last_frame.get("kind","")!="door" or g.phase!="walk" or g.lens:return false
	g.last_frame.rotated=not g.last_frame.rotated
	g.host.foley.play_cue("page1",-4.,1.044,false,"rotated-paper")
	return true

func _release():
	g.frame_count+=1
	g.marking=.84
	g.host.foley.play_cue("paper",-2.114,.973,false,"photo-paper")
	g.last_frame={}
	g.held_photo=null
	g.preview.hide()

func paste()->bool:
	if not point():return false
	var d:Dictionary=g.last_frame
	if d.kind=="door":
		if not d.rotated:
			rebound=.407
			g.host.foley.point(cavity,"lock",-9.4,.836,10.,false,"frame-register")
			return true
		cut_open=true
		frame_roll=.0
		g.host.foley.point(cavity,"door_heavy",-6.,1.109,13.,false,"negative-gate")
	elif d.kind=="mask":
		if last_scale<1.397:
			rebound=.563
			g.host.voice("7.scale_miss",3.673)
			clear_carry()
			return true
		blacked=true
		shade.scale=Vector3(last_scale,.96,last_scale)
		g.host.foley.point(shade,"clicker",-6.,.773,12.,false,"matte-runner")
	elif d.kind=="shade":
		shelf.pinned=String(d.image)
		pinned=true
		held_t=.0
		capture.material_override.set_shader_parameter("frame",g.held_photo)
		g.host.foley.point(capture,"lock",-4.612,.966,10.,false,"negative-clip")
	else:return false
	if g.host.automated:print("OPTICAL DEVELOP ",d)
	wet_time=.763
	_release()
	return true

func _guide(dt:float):
	if g.last_frame.get("kind","")=="door":frame_roll=move_toward(frame_roll,.0 if g.last_frame.rotated else -PI*.5,dt*7.831)
	rebound=move_toward(rebound,.0,dt)
	wet_time=move_toward(wet_time,.0,dt)
	if wet_time>.001:
		var thaw:=smoothstep(.0,.739,wet_time)
		slide.scale.y=maxf(.018,thaw)
		slide.visible=wet_time>.012
		return
	slide.hide()
	if not point():return
	var kind:String=g.last_frame.kind
	if edit_stamp!=g.camera_shot_count:
		edit_stamp=g.camera_shot_count
		strip.material_override.set_shader_parameter("frame",g.held_photo)
		var uv:=proof_window
		strip.material_override.set_shader_parameter("frame_rect",Vector4(uv.position.x,uv.position.y,uv.size.x,uv.size.y))
		strip.material_override.set_shader_parameter("negative",.68 if kind=="shade" else .0)
		strip.mesh.size=Vector2(1.937,2.827) if kind=="door" else Vector2(1.161,.781)*last_scale if kind=="mask" else Vector2(1.527,.879)
	slide.position=WALL+Vector3(.0,.0,.262) if kind=="door" else CUE+Vector3(.0,.454,1.211) if kind=="mask" else PIN+Vector3.BACK*.171
	slide.rotation.z=frame_roll+.082*rebound*sin(48.*rebound)
	slide.scale=Vector3.ONE
	slide.show()

func _latch(i:int,free:bool):
	var stop:CollisionShape3D=locks[i]
	if stop.disabled!=free:stop.disabled=free

func commit(dt:float):
	if cut_open:aperture=move_toward(aperture,1.,dt*1.012)
	if blacked:blackout=move_toward(blackout,1.,dt*.867)
	if pinned:progress=move_toward(progress,1.,dt*.916)
	_latch(0,aperture>.813)
	_latch(1,blackout>.782)
	_latch(2,progress>.732)
	var width:=smoothstep(.204,.954,aperture)
	cavity.position.y=width*1.398
	cavity.scale.y=maxf(.001,1.-width)
	cavity.visible=aperture<.968
	glass.visible=aperture>.089
	glass.scale.y=maxf(.037,smoothstep(.083,.463,aperture))
	var safe:=smoothstep(.138,.651,blackout)
	var appear:=smoothstep(.0,.648,blackout)
	shade.visible=blacked
	shade.position=Vector3(-3.737*(1.-appear),2.07,.0)
	keylight.light_energy=(4.537+.09*sin(g.clock*5.11))*(1.-safe)
	rays.material_override.set_shader_parameter("strength",.568*(1.-safe))
	rays.visible=safe<.984
	for i in weights.size():
		var clear:=smoothstep(.231+i*.027,.776+i*.039,blackout)
		weights[i].position.y=3.415*clear
	if g.stage==3:
		friend.visible=blackout<.996
		friend.position=Vector3(-.16-2.311*smoothstep(.295,1.,blackout),-CUE.y+.03,.51+.273*safe)
		if blacked and not invite and blackout>.223 and blackout<.996:
			invite=true
			g.host.perform(friend,"run",.951,Vector3(-3.,1.,CUE.z+1.6))
		if blacked:friend.rotation.y=-1.331*safe
	else:friend.hide()
	capture.material_override.set_shader_parameter("develop",smoothstep(.017,.528,progress))
	for i in shutters.size():shutters[i].position.y=smoothstep(.097*i,.634+.109*i,progress)*3.16
	for q in groupings:q.visible=absf(q.position.z-g.cam.position.z)<29.
	if held_t>0. and g.phase=="walk" and g.stage==3:
		held_t=maxf(.0,held_t-dt)
		if held_t<=.0 and not pinned:
			clear_carry()
			g._awaken()
	_guide(dt)
	_focus_marks(dt)

func _focus_marks(dt:float):
	# These marks follow the subject on the ground glass. No screen-space
	# arrows through scenery, and no prompts over the companion photographs.
	var obj:=aim()
	var carry_shadow:bool=held_t>.0 and not pinned
	var clear:bool=g.phase=="walk" and (g.held_photo==null or carry_shadow) and obj.is_finite() and (carry_shadow or g.pos.x<3.26)
	if clear:
		clear=_sees(obj,10.26,.776)
		if clear and g.stage==2:
			var sight:Vector3=g.cam.global_position-FRAME
			clear=sight.x>.862 and sight.z>.052
	if clear:aim_point=g.cam.unproject_position(obj)
	aim_alpha=move_toward(aim_alpha,1. if clear else .0,4.47*dt)

func aim()->Vector3:
	if g.stage==1 and not g.paths.has("0") and g.last_frame.is_empty():return TABLE
	if g.stage==2 and not cut_open:return WALL if g.last_frame.get("kind","")=="door" else FRAME
	if g.stage==3 and not blacked:return CUE if g.last_frame.get("kind","")=="mask" else MASK
	if g.stage==3 and held_t>.0:return PIN
	return Vector3.INF

func close_up()->bool:
	var aim_at:=aim()
	return aim_at.is_finite() and _sees(aim_at,9.31,.911,false)

