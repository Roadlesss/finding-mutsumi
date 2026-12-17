extends Node3D

# Classroom at the end of the folded corridor. This module owns only props.
const H := 1.8
const TEAL := "196160"
const SHADE := "122f3e"
const PAPER := "ffefd3"
const BRASS := "f5b746"
const TRIM := "acc9c9"
const CREAM := "fff9dd"
const ALBUM_POS := Vector3(-2.073, H + .834, 33.047)
const REEL_POS := Vector3(2.111, 2.811, 33.564)
const REST_POS := Vector3(-2.02, 2.755, 32.665)
var game
var album: Node3D
var positive: MeshInstance3D
var hinge: Node3D
var spool: Node3D
var pickup: Node3D
var strip: Node3D
var glint: MeshInstance3D
var case_light: OmniLight3D
var reel_light: OmniLight3D
var upper_light: OmniLight3D
var open_time := -1.0
var lid_age := 0.0
var time := 0.0
var held := false
var returned := false
var contact_point := REST_POS
var move_elapsed := 1.0
var move_start: Vector3
var start_rotation: Vector3
var transom:Node3D
var fragments:Array[Node3D]=[]
var door_age:=-1.
var vault_light:OmniLight3D

func _group(parent:Node3D,p:Vector3)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n

func _b(n:Node3D,p:Vector3,s:Vector3,c:String,solid:=false,glow:=0.0)->MeshInstance3D:
	return game.box(n,p,s,c,solid,glow)

func _lamp(p:Vector3,c:String,reached:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.light_color=Color(c)
	light.omni_range=reached
	light.light_energy=0.0
	add_child(light)
	light.position=p
	return light

func _pane(parent:Node3D):
	# Overlapping thin triangles fracture independently about their own centres.
	var shades:=["8ec9bb","80bdc1","bfe1d8"]
	for j in 21:
		var x:=(floori(float(j)/7.)-1)*1.137+(j%7-3)*.157
		var a:=Vector3(x-.081,-.31,.093)
		var b:=Vector3(x+.081,-.31,.093)
		var c:=Vector3(x+.081,.31,.093)
		var d:=Vector3(x-.081,.31,.093)
		var t:=Vector3(x+.041*sin(j*8.55),.135*sin(j*2.93),.093)
		for k in 4:
			var start:Vector3=[a,b,c,d][k]
			var end:Vector3=[b,c,d,a][k]
			var mid:=(start+end+t)/3.
			var fr:=_group(parent,mid)
			fr.set_meta("rest",mid)
			fragments.append(fr)
			var part:=MeshInstance3D.new()
			var mesh:=SurfaceTool.new()
			mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
			for pts in [t,end,start,t,start,end]:
				mesh.set_smooth_group(-1)
				mesh.add_vertex(pts-mid)
			mesh.generate_normals()
			part.mesh=mesh.commit()
			part.material_override=game.mat(shades[(k+j)%3],.257)
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fr.add_child(part)

func _doors()->void:
	# The speaker backs end at Z 30.715. Do not cover either floor lane or the cabinet.
	var frame:=_group(self,Vector3(0,H,30.88))
	_b(frame,Vector3(0,4.617,0),Vector3(7.84,1.246,.15),TEAL,true)
	_b(frame,Vector3(0,3.224,0),Vector3(7.84,.214,.15),TEAL,true)
	for s in [-1,1]:
		_b(frame,Vector3(s*2.828,3.658,0),Vector3(2.199,.681,.15),TEAL,true)
	_b(frame,Vector3(0,3.08,0),Vector3(7.84,.18,.22),SHADE)
	_b(frame,Vector3(0,2.99,0),Vector3(5.6,.048,.15),PAPER,false,.55)
	for i in [-1,1]:
		_b(frame,Vector3(0,3.659+.364*i,0),Vector3(3.58,.103,.18),SHADE)
		_b(frame,Vector3(1.753*i,3.657,0),Vector3(.092,.757,.18),SHADE)
	transom=_group(frame,Vector3(0,3.66,0))
	_pane(transom)
	vault_light=_lamp(Vector3(0,H+2.84,31.22),"ff652b",4.71)
	for i in [-1,1]:
		_b(frame,Vector3(.6*i,3.65,0),Vector3(.075,.78,.2),SHADE)
		_b(frame,Vector3(3.37*i,1.52,0),Vector3(1.1,3.04,.18),"c0d4bd",true)
		_b(frame,Vector3(3.37*i,.54,0),Vector3(1.1,1.08,.22),TEAL)
		_b(frame,Vector3(3.37*i,1.08,0),Vector3(1.1,.052,.25),BRASS)
		_b(frame,Vector3(2.83*i,1.5,0),Vector3(.14,3.0,.25),SHADE)
		_b(frame,Vector3(2.75*i,1.48,0),Vector3(.055,2.96,.22),PAPER)
		_b(frame,Vector3(i*2.6,.018,0),Vector3(1.47,.018,.085),PAPER,false,.25)

func _page(book:Node3D,pos:Vector3,width:float,depth:float,thickness:float,tone:String)->MeshInstance3D:
	var page=keepsakes.bezel(book,pos,Vector3(width,depth,thickness),.011,tone)
	page.rotation.x=-PI*.5
	return page

func _lectern()->void:
	# The only tin in this room is Tomori's. Her memento appears inside
	# the music folio, sharing the actual print loaded by the lantern.
	var stand=game.school._furniture(self,Vector3(ALBUM_POS.x,H,ALBUM_POS.z),true)
	stand.rotation.y=PI*.5
	album=_group(self,ALBUM_POS)
	album.rotation.y=PI*.5
	_page(album,Vector3(0,.012,0),.508,.366,.021,"hide/204740")
	for i in 4:
		_page(album,Vector3(.001*sin(i*3.5),.025+.005*i,.0),.491,.344,.005,"linen/ebd7b0" if i%2 else "linen/ceae83")
	_page(album,Vector3(0,.044,0),.446,.281,.003,"hide/503730")
	var stock=preload("res://prologue/campus/scores/folio.gd")
	var music=stock.put(album,4,Vector3(.0,.047,.0),.418,.258)
	music.rotation.x=-PI*.5
	music.material_override=music.material_override.duplicate()
	music.material_override.set_shader_parameter("curl",.0016)
	music.material_override.set_shader_parameter("excerpt",true)
	var print0=QuadMesh.new()
	print0.size=Vector2(.419,.2357)
	positive=MeshInstance3D.new()
	positive.mesh=print0
	album.add_child(positive)
	positive.position=Vector3(.0,.051,.0)
	positive.rotation.x=-PI*.5
	var photo=StandardMaterial3D.new()
	photo.albedo_texture=keepsakes.shot.albedo_texture
	photo.roughness=.465
	photo.metallic_specular=.182
	positive.material_override=photo
	positive.hide()
	hinge=_group(album,Vector3(.0,.058,-.176))
	_page(hinge,Vector3(.0,.0,.176),.502,.366,.011,"hide/275658")
	_page(hinge,Vector3(.0,.006,.176),.461,.329,.002,"metal/cc984b")
	_page(hinge,Vector3(.0,.007,.176),.453,.321,.002,"hide/2f5252")
	var stave=stock.put(hinge,7,Vector3(.0,-.007,.176),.463,.311)
	stave.rotation.x=PI*.5
	stave.material_override=music.material_override.duplicate()
	stave.material_override.set_shader_parameter("score",stock._sheet(7,false).get_shader_parameter("score"))
	for j in [-1.,1.]:
		var bound=keepsakes.rod(album,Vector3(.16*j,.048,-.177),.014,.113,"metal/c99152")
		bound.rotation.z=PI*.5
	var marker=stock.put(album,5,Vector3(-.46,-.009,.0),.267,.384)
	marker.rotation=Vector3(-PI*.5,.116,.0)
	var sheet=stock.put(album,2,Vector3(.432,-.008,.0),.217,.329)
	sheet.rotation=Vector3(-PI*.5,-.178,.0)
	case_light=_lamp(ALBUM_POS+Vector3(.2,.54,-.08),"ffdd98",1.33)
	case_light.add_to_group("task_light")
	upper_light=_lamp(Vector3(.05,H+1.3,39.08),"ffbb48",2.15)
	album.hide()
	album.set_meta("spent",true)
	game.hot(album,Vector3.ZERO,.351,_inspect,3.0)

var keepsakes
var speaking:=.0
var speaking_key:=""
var shelter_key:=0
var pending:=""
var pending_length:=0.
var pending_shelter:=0
const TOMORI_LINES=["2.tomori_lost","2.tomori_hint","2.reel_found_1","2.reel_found_2","2.lyric_first","2.strip_last","2.reel_found","2.tomori_thanks","2.charge","2.tomori_window"]
func safe_room()->int:
	if not game.school_lights or not game.school_lights.blackout or not game.school_lights.vigil:return 0
	return game.school_lights.vigil.shelter(game.player.position)

func quiet(hard:=false):
	if hard and speaking_key!="" and game.host:game.host.cancel_voice(speaking_key)
	speaking=.0
	shelter_key=0
	speaking_key=""
	pending=""

func audible()->bool:
	var patrol=game.school
	if not patrol.company or not patrol.company.root.is_visible_in_tree():return false
	var pos:Vector3=patrol.company.root.global_position
	if game.player.global_position.distance_to(pos)>4.731:return false
	return patrol.pursuit.nav.unobstructed(game.cam.global_position,pos+Vector3.UP*(.921+.477*patrol.company.carry))

var gave_hint:=false
var mentioned_door:=false

func _negative()->void:
	keepsakes=preload("res://prologue/still_life.gd").new()
	add_child(keepsakes)
	keepsakes.dress(self)
	pickup=keepsakes.projector
	spool=_group(self,REEL_POS)
	preload("res://prologue/joinery.gd").put(spool,"Reel",Vector3.ZERO,.0,"res://prologue/campus/Wish.case")
	spool.rotation=Vector3(.0,PI*.997,.193)
	strip=_group(self,REEL_POS)
	spool.hide()
	reel_light=_lamp(REEL_POS+Vector3(-.216,.444,-.198),"ffc362",4.06)
	reel_light.add_to_group("task_light")

func say(key:String,duration:float)->bool:
	if not game.host or game.host.line(key).is_empty():return false
	var close:=key in TOMORI_LINES
	var room:=safe_room()
	if close and room==0:return false
	if close and (not audible() or speaking>.058):
		pending=key
		pending_length=duration
		pending_shelter=room
		return true
	var span:float=game.host.voice_span(key,duration) if game.host.has_method("voice_span") else duration
	if not game.host.voice(key,span):return false
	speaking_key=key
	shelter_key=room if close else 0
	speaking=span+.12
	return true

func _speak(dt:float):
	speaking=maxf(.0,speaking-dt)
	var room:=safe_room()
	if pending!="" and pending_shelter!=room:pending=""
	# Let an already-started Tomori line finish naturally while running together;
	# never hard-cut her mid-sentence on room boundary or brief occlusion.
	if speaking<=.0:
		speaking_key=""
		shelter_key=0
	if speaking<=.0 and pending!="" and pending_shelter==room and audible():
		var key:=pending
		pending=""
		say(key,pending_length)

func remember():
	if not game.flags.has("tin_memory") and safe_room()==1:
		game.flag("tin_memory")
		say("2.tomori_lost",6.53)

# Either classroom may be visited first. Only the projector depends on
# the pair. missing() is still useful to order *suggestions*, never actions.
func offered(index:int)->bool:
	if returned or held:return false
	match index:
		0:return not game.flags.has("tin_pebble")
		1:return not game.flags.has("tin_lyrics")
		2:return game.flags.has("tin_pebble") and game.flags.has("tin_lyrics")
	return false

func missing()->int:
	if returned:return 4
	if not game.flags.has("tin_pebble"):return 0
	if not game.flags.has("tin_lyrics"):return 1
	return 3 if held else 2

func side_goal()->String:
	if not game.flags.has("tin_memory") or returned or game.school.asked:return ""
	return "2.reel_side_goal"

func action_for(at)->String:
	if not is_instance_valid(at):return ""
	if safe_room()==0:return ""
	if at==pickup and offered(2):return "2.project"
	if (at==keepsakes.first and offered(0)) or (at==keepsakes.lyric and offered(1)):return "2.reel"
	return ""

func _save_memory():
	game.sfx("pickup")
	game.school.pursuit.safe=maxf(game.school.pursuit.safe,.971)
	keepsakes.cooldown=.41
	keepsakes.index=0
	game.request_save()

func collect_strip():
	if not offered(0) or game.rewinding or safe_room()!=2:return
	game.flag("tin_pebble")
	say("2.strip_last" if game.flags.has("tin_lyrics") else "2.reel_found_1",3.53)
	keepsakes.first.hide()
	_save_memory()

func collect_lyric():
	if not offered(1) or game.rewinding or safe_room()!=3:return
	game.flag("tin_lyrics")
	say("2.reel_found_2" if game.flags.has("tin_pebble") else "2.lyric_first",3.39)
	keepsakes.lyric.hide()
	_save_memory()

func collect_photo():
	if not offered(2) or game.rewinding or safe_room()!=4:return
	keepsakes.projection=true
	spool.show()
	_save_memory()
	say("2.reel_found",2.482)
	_collect()

func _collect()->void:
	if held or returned or game.rewinding:return
	held=true
	keepsakes.projection=true
	strip.visible=false
	move_elapsed=0
	move_start=spool.position
	start_rotation=spool.rotation
	game.flag("extra_film")

func _palm()->Vector3:
	return game.cam.global_transform*Vector3(-.14,-.24,-.44)

func _inspect()->void:
	if not returned or game.rewinding or (open_time>=0 and open_time<.6):return
	if open_time>.61:
		open_time=-1.
		positive.hide()
		game.sfx("paper")
		return
	open_time=0
	lid_age=0.
	game.sfx("click")

func give_to(tomori:Node3D)->void:
	# The handoff is a distinct target. The tin remains a repeatable clue.
	if not held or returned or game.rewinding or game.school.trapped or safe_room()==0 or not audible():return
	if not tomori.is_visible_in_tree() or game.player.global_position.distance_to(tomori.global_position)>3.6:return
	contact_point=to_local(game.school.company.contact)
	held=false
	returned=true
	move_start=spool.position if spool.visible else _palm()
	move_elapsed=0.0
	start_rotation=spool.rotation
	spool.visible=true
	game.school.pursuit.handoff()
	game.sfx("paper")
	game.flag("film_return_prop")
	say("2.tomori_thanks",6.667)
	game.flag("ACH_EXPLORE_02")
	_inspect()

func _fly(dt:float)->void:
	if move_elapsed>=1.0:return
	move_elapsed=minf(move_elapsed+dt/(1.336 if returned else .47),1.0)
	var t:=smoothstep(0.0,.411 if returned else 1.,move_elapsed)
	var end_pos:=to_local(game.school.company.contact) if returned else _palm()
	spool.position=move_start.lerp(end_pos,t)+Vector3.UP*.17*sin(t*PI)
	spool.rotation=start_rotation.lerp(Vector3(.18,1.22,.53) if returned else Vector3(0,1.2,1.1),t)
	if returned:
		var settle:=smoothstep(.587,1.,move_elapsed)
		spool.position=end_pos+Vector3.UP*.045*sin(settle*PI) if settle>.0 else spool.position
		spool.rotation=spool.rotation.lerp(Vector3.ZERO,settle)
		spool.scale=Vector3.ONE*lerpf(.43,.61,t)*(1.-settle)
	elif held:
		spool.scale=Vector3.ONE*lerpf(1.0,.4,t)
	if move_elapsed>=1.0:
		spool.visible=false
		if returned:game.sfx("click")

func setup(g)->void:
	game=g
	_doors()
	_negative()
	_lectern()

func restore(f:Dictionary):
	held=f.has("extra_film") and not f.has("film_return_prop")
	returned=f.has("film_return_prop")
	if held or returned:
		f["tin_pebble"]=true
		f["tin_lyrics"]=true
		keepsakes.projection=true
		strip.hide()
		spool.visible=false
		if returned:
			spool.position=REST_POS
			spool.rotation=Vector3.ZERO
			spool.scale=Vector3.ONE*.769
			open_time=4.
			lid_age=4.

func reset_entry():
	door_age=-1.
	vault_light.light_energy=0.
	for i in fragments.size():
		var n:=fragments[i]
		n.position=n.get_meta("rest")
		n.rotation=Vector3.ZERO
		n.show()

func _threshold(dt:float):
	var patrol=game.school
	if patrol.trapped:
		vault_light.light_energy=0.
		for n in fragments:n.hide()
		return
	if patrol.chase==2 and door_age<0.:
		door_age=0.
		game.sfx("snap")
	if door_age>=0.:
		if door_age>1.377:return
		door_age+=dt
		vault_light.light_energy=3.118*exp(-door_age*4.621)
		for i in fragments.size():
			var pane:=fragments[i]
			var t:=maxf(0.,door_age-.021*float(i%4))
			var drift:=Vector3(.873*sin(i*1.55),.477+.407*sin(i*11.)-5.84*t,1.149+.72*cos(i*31.))
			pane.position=Vector3(pane.get_meta("rest"))+drift*t
			pane.rotation=Vector3(t*(7.+i%5),t*(i%4-1.),i*t)
			if pane.position.y< -3.46:pane.hide()
		return
	vault_light.light_energy=move_toward(vault_light.light_energy,0.,dt*5.)

func tick(dt:float)->void:
	if game.rewinding:return
	time+=dt
	_threshold(dt)
	_fly(dt)
	var beat:=.5+.5*sin(time*3.9)
	_speak(dt)
	if game.flags.has("power_cut"):
		keepsakes.tick(dt)
		spool.visible=(missing()==2 or move_elapsed<1.)
		reel_light.light_energy=1.37+.343*beat if missing()==2 else .0
		if not returned and not game.school.asked and game.school.pursuit.stop<7:
			var p:Vector3=game.player.position
			if not gave_hint and missing()==0 and safe_room()==2 and speaking<=.22:
				gave_hint=say("2.tomori_hint",4.217)
			elif not mentioned_door and absf(p.x)<2.54 and p.z>17.12 and p.z<23.55 and speaking<=.12 and game.school.pursuit.alert>.26:
				mentioned_door=say("2.chase_shortcut",2.35)
	album.visible=returned
	album.set_meta("spent",not returned)
	positive.visible=returned and open_time>=0. and (not spool.visible or move_elapsed>=.92)
	case_light.light_energy=(.213+.119*beat) if returned else .0
	if open_time>=0.0:
		open_time+=dt
		lid_age+=dt
		var angle:=smoothstep(0,.42,lid_age)
		hinge.rotation.x=-angle*1.867-.041*exp(-5*lid_age)*sin(18*lid_age)
		upper_light.position.y=H+1.0+2.14*smoothstep(.48,1.54,open_time)
		upper_light.position.z=39.04+2.92*smoothstep(1.1,2.34,open_time)
		upper_light.light_energy=2.35*smoothstep(.3,.55,open_time)*(1.0-smoothstep(2.18,3.02,open_time))
	else:
		hinge.rotation.x=.0

