extends "res://episodes/moss/forest.gd"

# The glasshouse's 20 cm dolls sit on the two records of a turned sugar box.
# Keep the original cloth and the winding-room furniture in this set only.
const STOCK=preload("res://set/reel_stock.gd")
const SOUND=preload("phrase.gd")
const COTTON=preload("fibre.gdshader")
const BANDS=preload("needle.gdshader")
const BEAM=preload("beam.gdshader")
const ROLES:=["sakiko","nyamu","mutsumi","raana","umiri","taki","tomori","anon","soyo","uika"]
const TINTS:=["76cdff","d9a2ff","bbff8a","a5e9ea","4bdebd","c3a7dc","a8bcff","ff8eb9","ffdc81","ffb56b"]
const OLD:={"nyamu":"nyamu","mutsumi":"mutsumi","raana":"rana"}
const TRIM:={"Pitch":"black","Ink":"case","Antique":"brass","Glints":"brass","Cameo":"case","Custard":"glaze","Wall":"brocade","Berry":"case","Candy":"glaze","Slate":"case"}
const DYES:={"Antique":"ce8132","Glints":"ffc451","Ink":"241834","Berry":"86204a","Candy":"dc447e","Wall":"543087","Slate":"0c3b73","Pitch":"251d31","Cameo":"bd65a6","Lamp":"ffd486","Facet":"b4fbff"}
var little
var troupe:=[]
var lights:=[]
var lace:=[]
var shafts:=[]
var shells:={}
var fabric:={}
var moon:Node3D
var dahlia:Node3D
var reducer:=false
var side:=.0
var high:=.0
var swivel:=.0
var tilt:=.0
var downbeat:=.0
var swatch:=.0
var bloom_time:=.0
var lead_side:=.0
var pause_hint:=.0
var punch:=.0
var pm:=SOUND.new()
var hud:Control
var card:=.0
var age:=.0
var shift:=.0
var leaving:=false
var restore:=false
var since_start:=.0
var flashes:=0
var held_clock:=.0
var entry_mode:=0

func _cast_file(path:String)->Node3D:
	if host.party_assets.has(path):return host.party_assets[path].instantiate()
	return STOCK.model(path)

func _stock():
	var original:Node3D=_cast_file("res://episodes/moss/spool/cotton.cast")
	if original:
		for part:MeshInstance3D in original.find_children("*","MeshInstance3D",true,false):
			fabric[String(part.name)]=part.mesh
		original.free()
	for person in OLD:
		original=_cast_file("res://actors/"+OLD[person]+"_doll.cast")
		if not original:continue
		var parts=original.find_children("*","MeshInstance3D",true,false)
		if not parts.is_empty():fabric[person]=parts[0].mesh
		original.free()
	var box:Node3D=_cast_file("res://episodes/moss/spool/carillon.cast")
	if not box:return
	for prop:MeshInstance3D in box.find_children("*","MeshInstance3D",true,false):
		var shape:=prop.mesh
		for i in shape.get_surface_count():
			var stock:StandardMaterial3D=shape.surface_get_material(i)
			var name0:=stock.resource_name.get_slice(".",0)
			var dye:Color=Color(DYES.get(name0,"efe3cd"))
			if name0 in ["Lamp","Facet","Tile"]:
				var shader:=ShaderMaterial.new()
				shader.shader=BANDS
				shader.set_shader_parameter("mother_of_pearl",PIGMENT.sample("paper","tone"))
				shader.set_shader_parameter("kind",["Tile","Lamp","Facet"].find(name0))
				shader.set_shader_parameter("hue",dye)
				shape.surface_set_material(i,shader)
				lace.append(shader)
			else:
				shape.surface_set_material(i,PIGMENT.pigment(TRIM.get(name0,"case"),dye))
		shells[String(prop.name)]=shape
	box.free()

func _ornament(token:String,place:Vector3)->MeshInstance3D:
	var p:=MeshInstance3D.new()
	p.name=token
	p.mesh=shells.get(token)
	add_child(p)
	p.position=place
	return p

func _cast():
	for i in ROLES.size():
		var role:String=ROLES[i]
		if not fabric.has(role):
			push_error("COTTON_MISSING "+role)
			continue
		var rear:=i>=5
		var col:float=float(i%5-2)
		var spot:=Vector3(.306*col,.142 if rear else .0,-.313 if rear else .208-.016*col*col)
		var record:=_ornament("Record",spot+Vector3.UP*.006)
		var swatch0:=Color(TINTS[i])
		var cradle:=branch(spot+Vector3.UP*.008)
		var toy:=MeshInstance3D.new()
		toy.name=role
		toy.mesh=fabric[role]
		toy.extra_cull_margin=.06
		var original:StandardMaterial3D=toy.mesh.surface_get_material(0)
		var embroidered:=ShaderMaterial.new()
		embroidered.shader=COTTON
		embroidered.set_shader_parameter("embroidery",original.albedo_texture)
		embroidered.set_shader_parameter("dye",swatch0)
		toy.material_override=embroidered
		cradle.add_child(toy)
		var shade:=shadow(self,spot+Vector3.UP*.0105,Vector2(.284,.262),.931)
		troupe.append({"id":i,"basis":cradle,"role":role,"spot":cradle.position,"texture":embroidered,"shade":shade,"record":record,"tint":swatch0})
	# The page deliberately owns all ten. No duplicate sprite is glued over
	# the finished plush while a dancer is showing her side or her back.
	little=null

func _beam(source:Vector3,color:Color,index:int):
	var tilt_arm:=branch(source)
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(.94,1.568)
	var ray:=MeshInstance3D.new()
	var ink:=ShaderMaterial.new()
	ink.shader=BEAM
	ink.set_shader_parameter("gel",color)
	sheet.material=ink
	ray.mesh=sheet
	ray.position.y=-sheet.size.y*.5
	ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt_arm.add_child(ray)
	shafts.append([tilt_arm,ink,index])

func _scene():
	var air:Environment=sky.environment
	air.background_color=Color("2a143e")
	air.ambient_light_energy=.522
	air.ambient_light_color=Color("e0c6ff")
	air.fog_light_color=Color("482464")
	air.fog_light_energy=.271
	air.fog_density=.029
	air.volumetric_fog_albedo=Color("b966ba")
	air.volumetric_fog_density=.018
	air.glow_intensity=.861
	air.glow_bloom=.046
	air.glow_hdr_threshold=1.17
	air.tonemap_exposure=1.232
	air.tonemap_white=5.
	while not prepared:prepare_slice()

var prepared:=false
var stock_ready:=false

func prepare_slice():
	if prepared:return
	if not stock_ready:
		_stock()
		stock_ready=true
		preload("res://set/review.gd").mark("ballroom.stock")
		return
	_ornament("Carousel",Vector3.ZERO)
	dahlia=_ornament("Dahlia",Vector3(.0,.384,-1.149))
	dahlia.scale=Vector3.ONE*1.1
	moon=_ornament("Moon",Vector3(.0,.593,-.585))
	make("Table",Vector3(.0,-1.376,.0),.0,1.388)
	make("Harp",Vector3(.0,-.077,-1.436),.0,1.361)
	for s in [-1.,1.]:
		make("Curtain",Vector3(s*.658,-.243,-1.248),.0 if s>0 else PI,.569)
		make("Confection",Vector3(s*1.095,-.29,-.784),-s*.31,.59)
		make("Gateau",Vector3(s*1.038,-.236,-1.676),.0,.586)
		make("Briar",Vector3(s*1.123,.028,-.768),s*.31,.872)
		make("Crown",Vector3(s*1.05,-.254,-.164),s*.06,.62)
		make("Candle",Vector3(s*.843,.142,-.304),.0,.441)
		make("Toadstool",Vector3(s*.941,-.074,.091),s*.21,.783)
		var gram:=_ornament("Brass",Vector3(s*.692,.12,-.551))
		gram.rotation.y=-s*.78
		gram.scale=Vector3.ONE*.772
		for j in 3:
			var x:float=s*(.507+j*.187)
			var gel:Color=Color(["d499ff","86f8f8","ff65a7","ffc287","73a7ff","91ffcf"][j+(3 if s>0 else 0)])
			_beam(Vector3(x,.96+.087*j,-.641-j*.06),gel,j+(3 if s>0 else 0))
		for j in 7:
			var pt:=Vector3(s*(.84+.094*cos(j*1.267)),-.018+.084*j,-.171-.092*j)
			instance(FLOWERS[(j+int(s))%4],pt,.579-j*.024,s*j*.764,1.446,.51*sin(j))
		lights.append(lamp(Vector3(.572*s,.72,-.425),.644,1.88,"fc518c" if s<0 else "64baff"))
	for i in 21:
		var a:=TAU*float(i)/21.
		var p:=Vector3(1.18*cos(a),.254+.686*sin(a),-1.248)
		instance("Twinkle",p,.223+.097*absf(sin(i*5.41)),.12*sin(a),-.09,.24*sin(4.*a))
	for j in 33:
		var a:float=TAU*j/33.
		var z:float=sin(a)
		var pt:=Vector3(1.051*cos(a),-.167,.783*z)
		instance(CAKES[j%3],pt,.341,a,.087*cos(j),.127*sin(j))
		if j%2==1:instance("Berry",pt+Vector3.UP*.033,.34,a,-.16)
	season()
	_cast()
	prepared=true

func enter(_owner,data:Dictionary):
	name="CottonBallroom"
	weather()
	_scene()
	preload("res://set/review.gd").mark("ballroom.scene")
	reducer=host.controls.prefs.reduced
	pm.settled=bool(data.get("party_done",false))
	pm.best=clampi(int(data.get("party_top",0)),0,231)
	pm.stars=clampi(int(data.get("party_stars",0)),0,3)
	if pm.settled:
		pm.mode=SOUND.BOW
		pm.hits=pm.best
	host.book.vanishing=true
	host.book.now=-1.
	host.book.callout("",[])
	host.book.petals.clear()
	hud=preload("tapline.gd").new()
	host.layer.add_child(hud)
	hud.setup(self)
	_camera(.0,true)
	_drive(.0)
	tree_exiting.connect(_leave,CONNECT_ONE_SHOT)

func _leave():
	pm.stop()
	if is_instance_valid(host) and is_instance_valid(host.host):
		var desk=host.host.get("foley")
		if is_instance_valid(desk) and desk.has_method("close_room"):desk.close_room()
	if is_instance_valid(hud):
		hud.hide()
		hud.queue_free()

func _begin():
	pm.begin(host.host.get("foley"),pm.settled or host.host.assist(),host.host.assist())
	age=.0
	punch=.0
	card=.0
	held_clock=.0
	flashes=0
	hud.pop()

func _mark():
	host.save({"party_done":true,"party_top":pm.best,"party_stars":pm.stars})

func look(delta:Vector2):
	swivel=clampf(swivel-delta.x,-.39,.39)
	tilt=clampf(tilt+delta.y,-.131,.22)
	pause_hint=2.83

# Movement is sampled from the actual audible beat grid, including the
# 31.7 s pickup in the short arrangement. The dolls keep the same steps.
func _camera(dt:float,snap:=false):
	var cam:Camera3D=host.cam
	var ratio:float=get_viewport().get_visible_rect().size.aspect()
	pause_hint=maxf(.0,pause_hint-dt)
	if pause_hint<=.0:
		swivel=move_toward(swivel,.0,dt*.46)
		tilt=move_toward(tilt,.0,dt*.211)
	var s:=1. if snap else 1.-exp(-dt*7.84)
	side=lerpf(side,swivel,s)
	high=lerpf(high,tilt,s)
	var yaw:=.0
	var pitch:=.348
	var length:=1.845
	var eye:=Vector3(.0,.239,.0)
	var zoom:=1.
	var roll:=.0
	if pm.mode==SOUND.LIVE and not reducer:
		var beat:=maxf(.0,SOUND.beat(pm.timecode))
		var bar:=floori(beat/4.)
		var group_no:=floori(beat/16.)
		var shot:=bar%4
		var fill:=SOUND.doubled(beat)
		var local:=fposmod(beat,4.)*.25
		var u:=.35*local+.65*smoothstep(.0,1.,local)
		var dir:=1. if group_no%2==0 else -1.
		var chorus:=beat>=68.
		var kick:float=1.-smoothstep(.0,.49,fposmod(beat,1.))
		var accent:=kick*(.055 if fill else .028)+.029*punch
		if beat>=172.:
			var resolve:=smoothstep(172.,177.,beat)
			yaw=dir*.43*(1.-resolve)
			pitch=lerpf(.67,.296,resolve)
			length=lerpf(1.54,1.897,resolve)
			zoom=1.-accent*(1.-resolve)
		else:
			match shot:
				0: # jib from just above the footlights to a full two-row portrait
					yaw=lerpf(-.362,.179,u)*dir
					pitch=lerpf(.014,.364,u)
					length=lerpf(1.419 if chorus else 1.63,1.91,u)
					eye.y=lerpf(.146,.239,u)
					zoom=1.-accent
				1: # side dolly past the front trio
					yaw=lerpf(.837,.348,u)*dir
					length=lerpf(1.35,1.033 if chorus else 1.233,u)
					eye=Vector3(dir*lerpf(-.094,.127,u),.165,.156)
					pitch=lerpf(.21,.044,u)
					zoom=.92-accent
					roll=-.043*dir*sin(PI*u)
				2: # hand the closeup to the lead on the answer
					var lead:=2+int(dir) if chorus else 2
					var close:Vector3=troupe[lead].spot
					eye=close.lerp(troupe[2].spot,smoothstep(.32,1.,u))+Vector3.UP*.142
					yaw=lerpf(-.604,-.116,u)*dir
					length=lerpf(.982,.724 if fill else .842,u)
					pitch=lerpf(.039,.214,u)
					zoom=.888-accent
					roll=dir*.027*(1.-u)
				3: # crane over both turntables, landing with all ten in view
					var sweep:=sin(PI*u)
					pitch=lerpf(.582,1.281 if chorus else .982,sweep)
					yaw=dir*lerpf(-.684,.507,u)
					length=1.94+.341*sweep
					eye=Vector3(.0,.162,-.038)
					zoom=1.013-accent
					roll=.057*dir*sweep
	else:
		yaw=.0 if reducer else .089*sin(time*.61)
		if pm.mode==SOUND.INTRO and not reducer:
			var settle:=smoothstep(.0,1.34,age)
			length=lerpf(2.38,1.845,settle)
			pitch=lerpf(.656,.348,settle)
	var hand:=1.-smoothstep(.0,.35,absf(side))
	yaw=yaw*hand+side
	pitch=clampf(pitch+high,-.081,1.476)
	cam.position=eye+length*Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	cam.look_at(eye,Vector3.UP)
	cam.rotate_object_local(Vector3.BACK,roll*hand)
	cam.fov=rad_to_deg(2.*atan(maxf(.278,.496/maxf(.7,ratio))*zoom))

func _pose(member:Dictionary,beat:float,quick:bool,live:bool):
	var j:int=member.id
	var sign_x:=1. if (j%2==0)!=(floori(beat/16.)%2==0) else -1.
	var hero:bool=j==pm.lead
	var front:=j<5
	var spring:=.0
	var turn:=.0
	var pulse:=.0
	var landing:=.0
	var stretch:=1.
	var presence:=1. if j==2 else (.985 if front else .929)
	var charge:float=pm.accent/.347 if hero else .0
	var phase:=beat+(float(j%5)-2.)*.012
	var active:=smoothstep(.0,.185,pm.elapsed)*(1.-smoothstep(pm.duration-.72,pm.duration,pm.elapsed)) if live else .0
	if live:
		var f:=fposmod(phase*(2. if quick else 1.),1.)
		# Squash lands precisely on the kick; the peak follows the seat's
		# ballistic flight, not the scale curve. Each record stays on its deck.
		var airtime:=clampf((f-.088)/.859,.0,1.)
		spring=4.*airtime*(1.-airtime)
		landing=1.-smoothstep(.0,.175,minf(f,1.-f))
		pulse=sin(TAU*airtime)*sin(PI*airtime)
		var rebound:=smoothstep(.04,.258,f)*(1.-smoothstep(.274,.584,f))
		var sink:=.604 if quick else .478
		stretch=1.+active*(-sink*landing+rebound*(.568 if quick else .419)+.055*pulse)
		# Back row and front row trade the solo; whole-ensemble spins in
		# the refrain. Every full turn resolves facing out, never a snap cut.
		var twist:=.0
		var bar:=floori(beat/4.)
		var local:=fposmod(beat,4.)
		var who:bool=front==(bar%2==0)
		if SOUND.doubled(4.*bar+1.) and not reducer:
			var n:=fposmod(beat,2.)
			twist=smoothstep(.071,1.394,n)
		elif who or (bar%4==3):
			twist=smoothstep(.094,3.613 if reducer else 2.152,local)
		turn=TAU*sign_x*twist
		if bar*4.<SOUND.beat(pm.offset) or bar*4.>=176.:turn=.0
	if reducer:
		stretch=lerpf(1.,stretch,.574)
		spring*=.719
	var lift:float=(.099 if front else .111)*spring*active
	lift+=.046*charge*spring
	var sway:float=.033*sin(time*1.675+j*.71)
	var linger:float=.036*sin(time*3.941+.85*j)*active
	var pose:Node3D=member.basis
	var shade:MeshInstance3D=member.shade
	var at:Vector3=member.spot
	pose.position=at+Vector3(.031*sway+.017*spring*active*sign_x,lift,.014*linger)
	var weight:=.41 if reducer else 1.
	var grin:float=smoothstep(.0,.162,pm.accent)*(1. if hero else .0)
	var cheer:=sin(time*5.2+j)*.019
	if not live:
		cheer=.016*sin(time*1.752+j)
		stretch+=.018*sin(time*2.776+.77*j)
	var width:=clampf(pow(stretch,-.407),.788,1.387)
	var b:=Basis.from_euler(Vector3(-.036+.081*spring*active+cheer,-.269*at.x+turn+linger,sway+weight*(.135*spring*sign_x*active+.21*grin*sign_x)))
	b.x*=width*presence
	b.y*=stretch*presence
	b.z*=(.68+.32*width)*presence
	pose.basis=b
	member.record.rotation.y=(1. if j%2==0 else -1.)*.167*time
	shade.mesh.material.set_shader_parameter("weight",.91-.59*smoothstep(.0,.143,lift))
	var material:ShaderMaterial=member.texture
	var swing:=phase*PI if live else time*2.687+j*.57
	var greet:=1. if not live and (int(time*.56)%5==j%5) else .0
	material.set_shader_parameter("face",Vector3(-.071+.123*active*landing+.029*sin(swing),.082*sin(swing*.453+j)-.198*at.x+.23*greet*sign_x,.041*sin(swing*.75)+sway*1.3))
	material.set_shader_parameter("motion",Vector4(swing,sin(swing*.31),.005+.012*maxf(.0,sin(swing))+.014*greet,.005+.012*maxf(.0,-sin(swing))+.012*grin))
	material.set_shader_parameter("exposure",1.088+grin*.198+.051*active*spring)
	
func _drive(dt:float):
	var live:=pm.mode==SOUND.LIVE
	var beat:=SOUND.beat(pm.timecode) if live else time*1.26
	var fast:=live and SOUND.doubled(beat)
	var kick:=1.-smoothstep(.0,.43,fposmod(beat,1.))
	if not live:kick=.247+.193*cos(time*2.61)
	if reducer:kick=.135
	downbeat=kick
	swatch=beat if live else time*.737
	for member in troupe:_pose(member,beat,fast,live)
	for glaze0:ShaderMaterial in lace:
		glaze0.set_shader_parameter("spin",swatch*(.104 if reducer else .72))
		glaze0.set_shader_parameter("power",kick*.81+.19*punch)
		glaze0.set_shader_parameter("quiet",1. if reducer else .0)
	for n in shafts:
		var i:int=n[2]
		var dir:float=1. if i<3 else -1.
		var motion:float=.336*sin(time*.921+i*.746)*(.165 if reducer else 1.)
		n[0].rotation.z=dir*((i%3)*.244+.065+motion)
		n[1].set_shader_parameter("turn",time*.819+i*.712)
		n[1].set_shader_parameter("power",.47+kick*.381+.121*cos(time*1.412+i))
	for i in lights.size():
		lights[i].light_energy=.722+.456*kick
		lights[i].light_color=Color.from_hsv(fposmod(.52*i+.056*time,.999),.66,.945)
	dahlia.rotation.z=sin(time*.119)*(.116 if reducer else .43)
	moon.rotation.y+=dt*(.408 if reducer else 1.367+kick*.741)
	punch=move_toward(punch,.0,dt*2.828)
	bloom_time=maxf(.0,bloom_time-dt)

func _celebrate():
	var hero:Dictionary=troupe[pm.lead] if troupe.size()==ROLES.size() else {}
	flashes+=1
	if not hero.is_empty() and not reducer and bloom_time<=.0:
		var stage:Vector3=hero.spot
		puff(stage+Vector3(.0,.071,.045),13 if pm.combo%4 else 27,.372,false,hero.tint)
		bloom_time=.127
	if pm.combo%4==0:
		punch=1.
		if not reducer:
			host.book.burst(host.book.size*Vector2(.226,.77),21)
			host.book.burst(host.book.size*Vector2(.774,.77),21)

func strike(action:String):
	if pm.mode!=SOUND.LIVE:return
	if pm.tap(action,pm.position()):_celebrate()

func tick(dt:float,_axis:Vector2):
	if leaving:return
	reducer=host.controls.prefs.reduced
	var help:bool=host.host.assist()
	age+=dt
	card+=dt
	if pm.mode==SOUND.INTRO:
		var desk=host.host.get("foley")
		if is_instance_valid(desk) and desk.has_method("room_mix") and is_instance_valid(desk.room_take):
			var tail:=smoothstep(1.17,3.1,age)
			desk.room_mix(-10.-70.*tail,18400.,.08+.92*tail)
			if age>=3.1:desk.close_room()
		if age>.43 and (host.press("extra") or host.press("jump") or host.press("action")):_begin()
	elif pm.mode==SOUND.LIVE:
		if host.press("retry") and age>.664:
			_begin()
			return
		pm.advance(dt,help)
		if pm.mode==SOUND.BOW:
			age=.0
			_mark()
			hud.pop()
			if not reducer:host.book.burst(host.book.size*Vector2(.5,.55),57,true)
		elif help:
			var pressed:=Input.is_action_pressed("jump") or Input.is_action_pressed("action")
			held_clock=held_clock+dt if pressed else .0
			if held_clock>.182 and pm.next<pm.chart.size() and pm.elapsed>=pm.chart[pm.next].x:
				strike("jump")
	elif age>.41:
		if host.press("retry"):
			_begin()
		elif host.press("extra") or host.press("action") or host.press("jump"):
			leaving=true
			host.change=4
	_drive(dt)
	_camera(dt)

