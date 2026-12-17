extends RefCounted
# A side walk off the terrace. Nothing on the jetty is stamped or consumed:
# only the original chapter can grant a keepsake. Temporary camera plates
# (open journal / no side episodes) are never promoted to a missing memory.
const MEMORIES=["anon_memento","film_return_prop","umiri:proof","tea:04","soyo_musicbox","raana:jam","uika:radio","taki_portrait"]
const PITCH=[1.,1.258,1.4983,1.8878,1.68179,1.4983]
const LENGTH=[.415,.415,.747,.415,.747,1.4]
const RAIL=preload("res://episodes/rail/exhibits.gd")
const ORBIT=preload("res://episodes/orbit/vestige.gd")
const PIGMENT=preload("saltprint.gdshader")
const CENTER=-2.804
const START=6.587
const APRON=-3.982
const HEIGHT=-1.29
const SPAN=2.4
const BASE=Vector3(CENTER,HEIGHT,APRON)
const UP=Vector3.UP
const HOME=Vector3.BACK
const DIRECTION=Vector3.FORWARD
const SHELF="soyo_musicbox"
var dock:Node3D
var anchorage=preload("anchorage.gd").new()
var festival=preload("festival.gd").new()
var pictures:Array=[]
var bells:Array=[]
var pens:Array=[]
var cases:Array=[]
var levers:Array=[]
var crank:Node3D
var cover:Node3D
var near:=-1
var seen:={}
var station:=-1
var elapsed:=.0
var count:=-1
var wait:=.0
var heart:=.0
var distance:=.0
var lateral:=.0
var lookout:=-21.
var end:=28.
var walk_speed:=.0
var footfall:=.0
var at_end:=false
var seen_once:=false
var salt:Node3D
var seq:=0
var phrases:=[]
var voice_key:=""
var timer:=.0
var blink:=.0

func _photo(g,parent:Node3D,t:Texture2D,width:float,height:float,at:Vector3,twist:=.0):
	if not t:return
	var node:=MeshInstance3D.new()
	parent.add_child(node)
	var paper:=QuadMesh.new()
	var para:=t.get_size()
	if para.x<1. or para.y<1.:return
	paper.size=para*minf(width/para.x,height/para.y)
	node.mesh=paper
	node.position=at
	node.rotation.z=twist
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pigment:=ShaderMaterial.new()
	pigment.shader=PIGMENT
	pigment.set_shader_parameter("emulsion",t)
	pigment.set_shader_parameter("tooth",g.coast._texture(4,"normal"))
	pigment.set_shader_parameter("tint",.317+twist*.71)
	node.material_override=pigment
	pens.append(pigment)

func _band()->Texture2D:
	var pic:=Image.new()
	if pic.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://episodes/develop/argent/Band.jpg"))!=OK:return null
	pic.generate_mipmaps()
	return ImageTexture.create_from_image(pic)

func _catalogue(g):
	for id in MEMORIES:
		if not g.host.has_mark(id):continue
		var print0:Texture2D
		if id in ["anon_memento","tea:04","taki_portrait"]:
			if "journal" in g.host:print0=g.host.journal.album_texture(id)
			if not print0:continue
		pictures.append([id,print0])
	# Small collections display the player's photographs beside the one or
	# two quest objects they brought back. Full collections keep all 8 bays.
	if "journal" in g.host and pictures.size()<4:
		for key in g.host.journal.album_selection(4,8,false):
			if pictures.size()>=4:break
			if key in MEMORIES or key=="08:selfie":continue
			var still:Texture2D=g.host.journal.album_texture(key)
			if still:pictures.append(["plate",still])

func _music_box(g,carrier:Node3D):
	var n:Node3D=g.group(carrier)
	n.scale=Vector3.ONE*1.746
	g.coast.place(n,"tune/Coffer")
	cover=g.coast.place(n,"tune/Lid",Vector3(.0,.127,-.159))
	cover.rotation.x=.94
	crank=g.coast.place(n,"tune/Barrel",Vector3(.0,.183,.021))
	for k in 2:
		var pin:Node3D=g.coast.place(n,"tune/Gear",Vector3(-.084+.168*k,.18,-.039),.0,Vector3.ONE*.629)
		pin.rotation.x=-PI*.5
		levers.append(pin)
	var glow:=OmniLight3D.new()
	n.add_child(glow)
	glow.position=Vector3(.063,.396,.163)
	glow.omni_range=1.461
	glow.light_color=Color("ffcb93")
	glow.light_energy=.897
	glow.light_size=.127

func _board(g,i:int):
	var id:String=pictures[i][0]
	var picture:Texture2D=pictures[i][1]
	var s:=1. if i%2 else -1.
	var z:=-SPAN*(i+.5)
	var pos:=Vector3(s*1.383,2.032,z)
	var angle:=-s*1.127
	var seat:Node3D
	var center:Vector3
	var images:=DisplayServer.get_name()!="headless"
	if id in [SHELF,"film_return_prop"]:
		seat=g.group(dock,Vector3(s*1.312,.0,z))
		seat.rotation.y=angle
		g.coast.place(seat,"ConcertShelf")
		if id==SHELF:
			var box:Node3D=g.group(seat,UP*1.002)
			_music_box(g,box)
			center=Vector3(.0,1.309,.0)
		else:
			g.coast.place(seat,"tin/Memory",Vector3(-.221,1.003,.041),-.69,Vector3.ONE*1.474)
			if images:
				var page:=preload("res://prologue/campus/scores/folio.gd").put(seat,3,Vector3(.108,1.01,.08),.257,.357)
				page.rotation=Vector3(-PI*.5,.315,.0)
				picture=_band()
	if id!=SHELF:
		g.coast.place(dock,"Outrigger",Vector3(s*1.857,.0,z),PI if s>.0 else .0)
		seat=g.coast.place(dock,"Sweep",pos,angle)
		center=Vector3(.0,-.464,.014)
		if images:
			match id:
				"umiri:proof":
					_photo(g,seat,RAIL.picture(0),.521,.551,center+Vector3(-.127,.0,.001))
					_photo(g,seat,RAIL.picture(2),.267,.271,center+Vector3(.195,-.089,.006),.183)
					_photo(g,seat,RAIL.picture(1),.266,.266,center+Vector3(.241,.137,.003),-.162)
				"raana:jam","uika:radio":
					_photo(g,seat,ORBIT.page("crystal" if id=="raana:jam" else "antenna"),.824,.564,center)
				_:
					_photo(g,seat,picture,.882,.525,center)
	var scene={"item":id,"node":seat,"mark":center,"z":APRON+z,"turn":angle,"side":s}
	cases.append(scene)
	# Framed photos move independently about two-axis hooks.
	var edge:Node3D=g.coast.place(dock,"Outrigger",Vector3(-s*1.857,.0,z),PI if s<.0 else .0)
	var bell:Node3D=g.coast.place(edge,"MarchBell",Vector3(.474,2.031,.0))
	bells.append(bell)

func _build(g):
	dock=g.group(g.shore,BASE)
	_catalogue(g)
	var size:=maxi(4,pictures.size()+1)
	lookout=APRON-size*SPAN
	end=START-lookout-anchorage.STANCE
	anchorage.install(dock,g.coast,-SPAN*size)
	festival.install(dock,g.coast,-SPAN*size,g.steady)
	for i in size:
		var z:=-SPAN*(i+.5)
		g.coast.place(dock,"Driftwood"+str(i%2),Vector3(.0,.0,z))
		for s in [-1.,1.]:
			var v:=Vector3(1.831*s,.0,z)
			g.coast.place(dock,"Quarterdeck",v+HOME*SPAN*.5)
			g.coast.place(dock,"Lifeline",v)
		if i<pictures.size():_board(g,i)
	for s in [-1.,1.]:
		g.coast.place(dock,"Quarterdeck",Vector3(s*1.831,.0,-SPAN*size))
		g.coast.place(dock,"Lifeline",Vector3(s*.914,.0,-SPAN*size),PI*.5,Vector3(1.,1.,.762))
	g.coast.place(dock,"Quarterdeck",Vector3(.0,.0,-SPAN*size))
	for j in 2:
		# Remaining place to lean at the sunset end.
		var p:=Vector3(1.442*(2.*j-1.),.0,-SPAN*size+1.156)
		g.coast.place(dock,"Bollard",p)
		g.coast.scatter(dock,"Cornflower",p+UP*.401,Vector2(.257,.271),2,.621)
		g.coast.scatter(dock,"Ears",p+UP*.398,Vector2(.191,.177),9,.571)
	preload("res://set/lighting.gd").zone(dock,Vector3(0.,1.712,-size*SPAN*.5),Vector3(6.,5.0,size*SPAN+2.),false,.536)

func _strike(g,i:int):
	if i<0 or i>=cases.size():return
	var id:String=cases[i].item
	salt=cases[i].node
	voice_key=id
	wait=.038
	count=0
	match id:
		SHELF:
			phrases=[]
			for n in PITCH.size():phrases.append(["bowl0",PITCH[n],LENGTH[n]])
		"tea:04":
			phrases=[]
			for key in [0.,4.,7.,9.]:phrases.append(["bowl0",pow(2.,key/12.),.319])
		"raana:jam":phrases=[["g60",1.,.242],["g64",1.,.242],["g67",1.,.475],["g69",1.,.236],["g67",1.,.274],["g72",1.,1.3]]
		"uika:radio":phrases=[["electric",.74,.471],["click",.912,.42],["chime",1.27,.9]]
		"umiri:proof":phrases=[["paper",1.,.31],["g60",.762,.34],["g64",.763,.418],["g67",.751,.9]]
		"film_return_prop":phrases=[["lock",.929,.769],["paper",1.,1.]]
		"anon_memento","taki_portrait":phrases=[["snap",.883,.38],["paper",1.029,.0]]
		_:phrases=[["paper",1.,.63]]
	var companion:Node3D=g.mutsu if i%2==0 else g.nyamu
	g.motion(companion,"smile" if i%3 else "relief",1.419,_center(cases[i]))

func _ring(g,dt:float):
	if count>=0:
		wait-=dt
		if wait<=.0:
			var p:Array=phrases[count]
			if "foley" in g.host and is_instance_valid(g.host.foley):
				g.host.foley.point(salt,p[0],-12.4,p[1],8.19)
				if voice_key==SHELF:g.host.foley.point(salt,"tick",-22.,.93+.026*count,5.314)
			seq+=1
			wait+=float(p[2])
			count+=1
			if count>=phrases.size():count=-1
	if is_instance_valid(crank):
		var musical:=voice_key==SHELF and count>=0
		heart=move_toward(heart,1. if musical or station>=0 and cases[station].item==SHELF else .0,dt*2.8)
		cover.rotation.x=lerpf(1.287,-.317,smoothstep(.0,1.,heart))
		crank.rotation.x+=dt*2.524*heart
		for i in levers.size():levers[i].rotation.y+=dt*(-1. if i==0 else 1.)*1.49*heart
	for i in cases.size():
		var row:Dictionary=cases[i]
		if row.item==SHELF:continue
		var card:Node3D=row.node
		var shift:float=g.age*2.21+row.z*.631
		var quiet:float=.125 if g.steady else 1.
		if station==i:quiet*=.29
		var a:=sin(shift)*.032+.013*sin(shift*2.287)
		card.rotation=Vector3(-.076+a*1.91*quiet,row.turn+a*1.371*quiet,(.035*sin(shift*.61)+.026*sin(i*8.72))*quiet)
	for i in bells.size():
		var bell:Node3D=bells[i]
		bell.rotation.z=sin(2.31*g.age+bell.global_position.z*.66)*(.013 if g.steady else .173)
	for pen in pens:pen.set_shader_parameter("wind",fmod(g.age*1.33,TAU))

func _center(item:Dictionary)->Vector3:return item.node.to_global(item.mark)
func _nearest(p:Vector3)->int:
	var best:=1.442
	var j:=-1
	for i in cases.size():
		var d:=absf(cases[i].z-p.z+.339)
		if d<best:
			j=i
			best=d
	return j
func _path(z:float)->Vector3:
	var x:=lerpf(-.331,CENTER-.381,smoothstep(.22,4.314,START-z))
	x+=lateral*smoothstep(4.356,5.873,-z)*smoothstep(.567,1.813,z-lookout)
	var y:=-.024*smoothstep(1.31,1.54,-z)-.211*clampf((-z-1.486)/.384,.0,6.0)
	return Vector3(x,y,z)
func _look(g,p:Vector3,dt:float):
	var slope:=smoothstep(.612,2.513,-p.z)
	var offset:=lerpf(.861,.63,slope)
	var from:=p+Vector3(offset,1.65,3.672)
	var target:=p+Vector3(.441,1.171,-.981)
	if p.z>2.214:
		var t:=smoothstep(.0,3.44,distance)
		from=Vector3(.728,1.963,9.019).lerp(from,t)
		target=Vector3(.032,1.186,6.117).lerp(target,t)
	var q:=smoothstep(3.214,5.119,-p.z)
	var z_step:=minf(.0,APRON-p.z)
	var center:=_path(p.z+3.18)
	from.y=lerpf(from.y,center.y+1.691,.814*q)
	from.x=lerpf(from.x,CENTER+.03,q)
	target.x=lerpf(target.x,CENTER,q)
	target.y+=z_step*.041
	if near>=0:
		var row:Dictionary=cases[near]
		target.x+=smoothstep(1.427,.131,absf(row.z-p.z))*.212*float(row.side)
	if at_end:
		var t:=smoothstep(.0,1.72,timer)
		from=from.lerp(p+Vector3(1.847,1.632,1.771),t)
		target=target.lerp(p+Vector3(-.533,1.162,-.983),t)
	var field:float=lerpf(43.,46.,smoothstep(.0,3.38,distance))
	if station>=0:
		var active:Dictionary=cases[station]
		var item:Node3D=active.node
		var face:=_center(active)
		var wide:float=maxf(.971,1.721/maxf(.57,g.get_viewport().get_visible_rect().size.aspect()))
		var fwd:=item.global_basis.z.normalized()
		var aside:=item.global_basis.x.normalized()
		var drift:float=sin(elapsed*.616)*.153 if not g.steady else .0
		from=face+fwd*(1.463*wide)+UP*.041+aside*drift
		target=face
		field=36.5
		if active.item==SHELF:
			from=face+fwd*(1.537*wide)+UP*.617+aside*(.353+drift)
			target=face+UP*.027
			field=40.3
		elif active.item=="film_return_prop":
			var lower:float=1.-smoothstep(1.116,2.48,elapsed)
			from+=UP*(-.169*lower)
			target-=UP*(.197*lower)
			field+=9.44*lower
	# Lift on the walk up to a print and again on the turn back.
	var priority:=12.4 if station>=0 else 7.12
	if blink>.0:
		blink=maxf(.0,blink-dt*1.71)
		var lift:=sin(blink*PI)*.337
		from.y+=lift
		target.y+=lift*.47
	g._shoot(from,target,field,dt,priority)

func _walk(g,dt:float):
	var axis:=Input.get_vector("left","right","forward","back")
	if station>=0:axis=Vector2.ZERO
	var previous:=distance
	var fast:=Input.is_action_pressed("sprint")
	var rate:=4.154 if fast else 2.191
	walk_speed=move_toward(walk_speed,-axis.y*rate,dt*(8.69 if absf(axis.y)>.073 else 17.51))
	distance=clampf(distance+walk_speed*dt,.0,end)
	lateral=clampf(lateral+axis.x*dt*1.732,-.366,.294)
	var stride:=distance-previous
	var z:=START-distance
	var point:Vector3=_path(z)
	var companion_z:=z-.555*(1.-smoothstep(.0,2.481,distance))+.126*smoothstep(3.142,5.121,distance)*smoothstep(.521,2.,z-lookout)
	var friend:Vector3=_path(companion_z)
	friend.x=point.x+lerpf(.998,.741,smoothstep(.0,3.204,distance))
	if station<0:near=_nearest(point)
	if distance>=end-.191:
		if not at_end:
			at_end=true
			timer=0.
			g.motion(g.mutsu,"relief",3.223,g.nyamu.position+UP*1.27)
			g.motion(g.nyamu,"smile",2.281,g.mutsu.position+UP*1.27)
		timer+=dt
	else:at_end=false
	var stepping:=absf(stride)>.00028
	anchorage.advance(distance,end,stepping,dt)
	festival.process(dt,g.steady)
	if stepping:
		footfall-=absf(stride)
		if footfall<=.0:
			footfall=.519 if not fast else .703
			if "foley" in g.host and is_instance_valid(g.host.foley):
				g.host.foley.point(g.nyamu,"step",-21.,1.048 if z<APRON else .96,7.26)
	var humans:Array=[g.nyamu,g.mutsu]
	for i in 2:
		var n:Node3D=humans[i]
		var destination:Vector3=point if i==0 else friend
		var delta:=destination-n.position
		n.position=destination
		var clip:="jog" if fast else "walk"
		var target:=Vector3(CENTER,1.226,z-3.8)
		var face:=PI
		if stepping:
			face=atan2(delta.x,delta.z)
			target=n.position+Vector3(sin(face),.0,cos(face))*2.34+UP*1.226
			g.motion(n,clip,.217,target)
		elif station>=0 or near>=0:
			var active:Dictionary=cases[station if station>=0 else near]
			target=_center(active)
			var view:=target-destination
			face=atan2(view.x,view.z)
		elif at_end:
			face=PI+(.171 if i else -.157)
			target=humans[1-i].position+UP*1.327
		if "gaze" in n:n.gaze=target
		if "velocity" in n:n.velocity=delta.length()/maxf(.0001,dt)
		n.rotation.y=rotate_toward(n.rotation.y,face,dt*5.83)
	g.pos=point
	_look(g,point,dt)

func enter(g):
	if not is_instance_valid(dock):_build(g)
	dock.show()
	anchorage.reset()
	festival.arrive(g,lookout)
	g._go_scene(9)
	g.gild.show()
	g.press_t=.0
	g.sea_camera.hide()
	g.cap.hide()
	g.sfx("page1")
	near=-1
	station=-1
	blink=.0
	distance=.0
	lateral=.0
	walk_speed=.0
	footfall=.0
	at_end=false
	elapsed=.0
	if not seen_once:
		seen_once=true
		if g.host.has_method("voice"):g.host.voice("8.saki_side",6.871)
		g.motion(g.friends.sakiko,"talk",6.591,g.mutsu.position+UP*1.32)
	g.motion(g.mutsu,"nod",1.449,g.friends.sakiko.position+UP*1.531)
	g.motion(g.nyamu,"relief",1.864,g.mutsu.position+UP*1.32)
func leave(g):
	g.host.cancel_voice("8.saki_side")
	g.whiteout=.651 if not g.steady else .193
	dock.hide()
	festival.depart(g)
	count=-1
	for member in [g.nyamu,g.mutsu]:
		if "velocity" in member:member.velocity=.0
	g.cam.position=Vector3(1.101,1.667,8.642)
	g.sea_focus=Vector3(.032,1.286,7.193)
	g.cam.look_at(g.sea_focus)
	g.cam.fov=42.79
	g.press_t=.0
	g._choice()
func key(g,e:InputEvent):
	if g.step_t<.31:return
	if e.is_action_pressed("extra") or e.is_action_pressed("alt_action"):
		leave(g)
		return
	if e.is_action_pressed("action"):
		if station>=0:
			station=-1
			elapsed=.0
			blink=1.
			g.sfx("paper")
		elif near>=0:
			station=near
			walk_speed=.0
			elapsed=.0
			blink=1.
			seen[cases[near].item]=true
			_strike(g,station)
func step(g,dt:float):
	elapsed+=dt
	if station>=0 and elapsed>.429 and Input.get_vector("left","right","forward","back").length()>.214:
		station=-1
		blink=1.
		elapsed=.0
	_walk(g,dt)
	_ring(g,dt)
	var key0:String=g.key("extra")+" "+g.chart.text("8.rejoin")
	if station<0 and near>=0:key0=g.key("action")+" "+g.chart.text("8.recall")+"      "+key0
	elif station<0 and distance<.688:key0=g.key("forward")+"       "+key0
	elif station>=0:key0=g.key("action")+"       "+key0
	g.hud_line=key0

