extends RefCounted
# One doorway connects the live concert, three unbroken measures of pursuit
# and the film. Tactical objects use the same floor, colliders and camera as
# exploration. No pause or Engine.time_scale writes at any point.
const Deck=preload("res://episodes/gala/loge.gd")
const Guest=preload("res://episodes/gala/valet.gd")
const SCENE=1|Deck.SPOT|Deck.SCENERY|Deck.ALLY
const RESUME=Vector3(0,1.32,-152.07)
const DOOR=Vector3(0,1.324,-181.24)
const CAP=8
const BOW_ROUTE=[Vector3(-2.041,1.293,-157.271),Vector3(-.664,1.293,-160.164),
	Vector3(-.617,1.293,-173.936),Vector3(-.873,1.293,-181.181),Vector3(-1.562,1.293,-182.712)]
var wing_mark:=0
var running:=false
var lifted:=false
var usher:=.0
var fx=preload("res://episodes/gala/crystal_rain.gd").new()
var view=preload("res://episodes/gala/opera_view.gd").new()
var g
var room
var cast:=[]
var allies:Array[Area3D]=[]
var escort:=[]
var health:=100.
var rounds:=CAP
var tempo:=0
var shot_count:=0
var harm:=0
var reloads:=0
var trick_shots:=0
var stuns:=0
var rings:=0
var starts:=0
var returns:=0
var cards:=0
var failures:=0
var respite:=0.
var delay:=.0
var active:=false
var shot_pending:=.0
var load_pending:=false
var time:=.0
var loading:=-1.
var lockout:=0.
var aim:=0.
var kick:=0.
var shot_angle:=0.
var hit:=0.
var impact:=0.
var warning:=0.
var slip:=0.
var evade:=false
var cleared:=0
var slip_dir:=Vector3.ZERO
var slip_side:=0.
var pain:=0.
var ringing:=0.
var direction:=.0
var film:=[]
var roll:=.0
var finale:=false
var minute:=0.
var rewind:=.0
var iris:=.0
var glare:=.0
var last_mark:=""
var last_slot:=-1
var last_hit:={}
var used_aim:=false
var knock_origin:Transform3D
var fixed_eye:Transform3D
var breath:=.0
var cure:=.0
var hand0:=.0
const BEAT=.047
const PULSES=["ch5_pistol_shot","ch5_pistol_shot_2","ch5_pistol_shot_3"]

static func V(x:float,y:float,z:float)->Vector3:return Vector3(x,y,z)

func mount(episode):
	g=episode
	room=g.loge
	fx.mount(g)
	view.fit(g)
	# Keep identity with the live cast. Their projected silhouettes are
	# never queried beyond the visible side of the scenery.
	for performer in [g.soyo,g.uika,g.anon]:
		var a=room.area(room.agents,V(.0,.76,.0),V(.45,1.531,.32),0,"friend",allies.size())
		allies.append(a)
		escort.append(performer)

func _wipe(continue_gesture:=false):
	for a in cast:a.retire()
	cast.clear()
	for a in allies:a.collision_layer=0
	fx.reset()
	if not continue_gesture:view.reset()
	room.reset()
	for d in room.drops:d[2].set_meta("contact",false)
	hand0=.0
	film.clear()
	g.lens=false
	g.golden=.0
	g.alert=.0
	g.conceal=.0
	g.flare=.0
	g.tilt=.0
	g.fade=.0
	g.cautious=false
	g.jump_queue=.0
	g.spotlight_on=false
	g.prism_cue.extinguish()
	g.tray.hide()
	g.warm_cone.hide()
	for light in g.stage_beams:light.hide()
	shot_pending=.0
	load_pending=false
	warning=.0
	slip=.0
	evade=false
	slip_dir=Vector3.ZERO
	aim=.0
	kick=.0
	loading=-1.
	lockout=.0
	shot_angle=.0
	hit=.0
	pain=.0
	impact=.0
	roll=.0
	breath=.0
	cure=.0
	respite=.0
	ringing=.0
	health=100.
	time=.0
	harm=0
	rounds=CAP
	tempo=0
	delay=0.
	rewind=.0
	iris=.0
	glare=.0
	minute=.0
	finale=false
	wing_mark=0
	running=false
	lifted=false
	usher=.0
	g.cam.fov=68.
	active=true

func enter(loading_checkpoint:=false,finished:=false):
	_wipe(not loading_checkpoint and room.handoff.handed and view.rig.visible)
	starts+=1
	room.hall.show()
	g.cam.environment.volumetric_fog_density=.0029
	g.cam.environment.fog_density=.00413
	g.recital.end()
	g._enter("terrazza")
	if loading_checkpoint:
		g.host.cancel_voice()
		room.handoff.reset(true)
	g.host.foley.underscore("coast" if finished else "ch5_gunfight_007",-17.)
	if loading_checkpoint:
		g._locate(DOOR if finished else RESUME,.0,-.041)
	else:
		g._checkpoint(g.APPLAUSE,"terrazza",RESUME)
	if not loading_checkpoint:
		g.host.perform(g.soyo,"run",1.12,room.handoff.WING)
		g.soyo.posture=""
	for j in 3:
		var actor=escort[j]
		allies[j].position=actor.position-Deck.ORIGIN+Vector3.UP*.776
		allies[j].collision_layer=Deck.ALLY
		if j>0:
			g.host.perform(actor,"idle",24.,RESUME)
			actor.posture="rest_day"
	if finished:
		tempo=3
		finale=true
		wing_mark=BOW_ROUTE.size()
		lifted=true
		usher=1.41
		g.soyo.position=BOW_ROUTE[-1]
		g.soyo.rotation.y=.827
		g.host.perform(g.soyo,"relief",2.172,DOOR)
		room.gate(1.)
		return
	_score()
	if loading_checkpoint:g.host.foley.play_cue("ch5_pistol_cock",-2.8)

func _procession(dt:float):
	var a=g.soyo
	var finished=wing_mark>=BOW_ROUTE.size()
	if not finished:
		# Wait at the next bar if the player stops for a look around.
		var move0=a.position.z>=g.pos.z-5.47 or g.pos.z< -177.52
		var mark:Vector3=BOW_ROUTE[wing_mark]
		if running!=move0:
			running=move0
			g.host.perform(a,"run" if running else "idle",9.112,mark if running else g.cam.position)
			a.posture="" if running else "rest_day"
		if running:
			a.gaze=mark+Vector3.UP*1.186
			a.rotation.y=lerp_angle(a.rotation.y,atan2(mark.x-a.position.x,mark.z-a.position.z),1.-exp(-dt*10.))
			a.position=a.position.move_toward(mark,dt*5.163)
			if a.position.distance_to(mark)<.045:
				wing_mark+=1
				if wing_mark>=BOW_ROUTE.size():
					g.host.perform(a,"reach",.847,Vector3(-1.56,2.338,-183.15))
	else:
		a.rotation.y=lerp_angle(a.rotation.y,.791,1.-exp(-dt*3.17))
		a.gaze=g.cam.global_position
	if finished or g.pos.z< -178.138:
		if not lifted:
			lifted=true
			g.host.foley.point(room.gates[0],"cloth",-4.,.784,14.,false,"velvet")
		usher+=dt
		room.gate(smoothstep(.0,1.027,usher))

func _company(dt:float):
	var at=room.handoff.WING
	var a=g.soyo
	if finale:_procession(dt)
	elif a.position.distance_to(at)>.002:
		var goal=V(-1.891,1.293,-152.563) if a.position.z>-152.51 else at
		a.rotation.y=lerp_angle(a.rotation.y,atan2(goal.x-a.position.x,goal.z-a.position.z),1.-exp(-dt*9.))
		a.position=a.position.move_toward(goal,dt*3.54)
		if a.position.distance_to(at)<.003:
			g.host.perform(a,"idle",45.,g.cam.global_position)
			a.posture="rest_day"
	else:
		a.rotation.y=lerp_angle(a.rotation.y,.88,1.-exp(-dt*3.87))
	for j in allies.size():
		var q=escort[j]
		allies[j].position=q.global_position-Deck.ORIGIN+Vector3.UP*.776
		allies[j].rotation.y=q.rotation.y
		allies[j].collision_layer=Deck.ALLY if j==0 and q.is_visible_in_tree() and not finale else 0

func _join(kind:int,marks:Array,pause:float):
	var a=Guest.new()
	a.setup(self,cast.size(),kind,marks,pause)
	cast.append(a)

func _score():
	tempo+=1
	delay=.0
	film.clear()
	g.host.foley.play_cue("chime",-3.2,.96+.06*tempo)
	match tempo:
		1:
			for s in [-1.,1.]:
				_join(Guest.Role.PORTER,[V(s*2.596,0,-15.77),V(s*1.149,0,-15.63),V(s*3.781,0,-15.74)],2.14+.556*s)
		2:
			room.resonate()
			_join(Guest.Role.SILVER,[V(0,0,-19.917),V(0,0,-7.673)],2.42)
			for s in [-1.,1.]:
				_join(Guest.Role.FOX,[V(s*6.172,0,-16.661),V(s*5.6,0,-12.31),V(s*5.74,0,-9.871),V(s*2.044,0,-10.751),V(s*5.54,0,-11.34)],1.98+s*.371)
		3:
			_join(Guest.Role.COUNT,[V(.0,.0,-27.666),V(.0,0,-25.076)],1.628)
			_join(Guest.Role.CROW,[V(12.142,Deck.LANDING,-21.46),V(11.863,Deck.LANDING,-17.366),V(11.936,Deck.LANDING,-24.884)],2.176)
			_join(Guest.Role.PORTER,[V(-5.635,0,-25.821),V(-5.936,0,-19.716)],1.68)
	if g.host.automated:print("GALLERY WAVE ",tempo," roster ",cast.size()," t=",time)

func _coda():
	finale=true
	delay=.0
	warning=.0
	shot_pending=.0
	room.pool.hide()
	for zone in allies:zone.collision_layer=0
	g.lens=false
	g.host.foley.play_cue("lock",1.,.79)
	g.host.foley.underscore("coast",-17.66)
	g._checkpoint(g.APPLAUSE,"curtain_call",DOOR)
	if g.host.automated:
		var broken:=0
		for piece in room.vase:
			if piece[2]:broken+=1
		print("GALLERY CLEAR shots=",shot_count," reloads=",reloads," chains=",trick_shots," stunned=",stuns," glass=",broken)

func _exit():
	active=false
	view.reset()
	g.lens=false
	g._enter("farewell")
	g.host.sfx("whoosh")
	g.host.prepare_film("A5-02")
	g.tuck_origin=g.cam.position
	g.hud.bloom.set_shader_parameter("tragedy",Vector4.ZERO)
	g.hud.bloom.set_shader_parameter("memory",Vector4.ZERO)

# Event edges are consumed by a physics tick. Actions are remappable, including R.
func command(e:InputEvent):
	if g.phase!="terrazza":return
	if e is InputEventMouseMotion:
		g.look_input(e)
		if not g.host.controls.prefs.reduced:view.move(e.relative)
	elif e.is_action_pressed("jump"):
		if warning>.0 and not finale:evade=true
		elif slip<=.0:g.jump_queue=.184
	elif e.is_action_pressed("action") and not finale:shot_pending=.124
	elif e.is_action_pressed("retry") and not finale:load_pending=true

func cast_ray(a:Vector3,b:Vector3,layers:int)->Dictionary:
	var query=PhysicsRayQueryParameters3D.create(a+Deck.ORIGIN,b+Deck.ORIGIN,layers,[g.body.get_rid()])
	query.collide_with_areas=layers!=1
	var result:Dictionary=g.body.get_world_3d().direct_space_state.intersect_ray(query)
	return result

func stop_at(a:Vector3,b:Vector3)->Vector3:
	var contact=cast_ray(a,b,1)
	if contact.is_empty():return b
	return contact.position-Deck.ORIGIN

func visible_line(a:Vector3,b:Vector3)->bool:
	return not fx.clouded(a,b) and cast_ray(a,b,1).is_empty()

func focus()->Dictionary:
	var p:Vector3=g.cam.global_position-Deck.ORIGIN
	return cast_ray(p,p-g.cam.global_basis.z*72.,SCENE)

func _break_link(id:int):
	var d=room.drops[id]
	if d[5]>=.0:return
	d[5]=time
	d[1].collision_layer=0
	d[6].collision_layer=0
	d[0].hide()
	d[8].hide()
	fx.shards(d[0].position,"spark",18)
	g.host.foley.point(d[2],"ch5_metal_chain_shell",-2.,.744,38.)
	trick_shots+=1

func _cascade(t:float,live:bool):
	for d in room.drops:
		if d[5]<.0:continue
		var age=t-d[5]
		var size:float=d[4]
		var h:float=d[3].y-.994*size
		var p:Vector3=d[3]
		var speed=sqrt(h/8.74)
		var a=maxf(.0,age)
		var fraction=minf(1.,a/speed)
		d[0].visible=age<.0
		d[8].visible=age<.0
		d[2].visible=a<=speed+.058
		d[2].rotation=V(.21,.649,.171)*fraction*fraction
		d[2].position=p-Vector3.UP*h*fraction*fraction
		d[7].light_energy=5.379+4.*fraction+11.*smoothstep(.83,1.,fraction)
		if live and a>speed and d[2].get_meta("contact",false)==false:
			d[2].set_meta("contact",true)
			impact=1.
			p.y=.237
			fx.shards(p,"glass",46)
			fx.shards(p+.693*Vector3.UP,"spark",29)
			g.host.foley.point(d[2],"ch5_chandelier_shards",1.,.913,42.)
			for a0 in cast:
				if a0.hp>0 and a0.body.position.distance_to(p)<3.626*size:
					a0.hit(14)
					rings+=1
					hit=1.
	if not live:
		for row in room.vase:row[0].visible=not row[2] or t<row[0].get_meta("spill",.0)

func _spill(id:int,style:String):
	var row=room.vase[id]
	if row[2]:return
	row[2]=true
	row[0].set_meta("spill",time)
	row[1].collision_layer=0
	row[0].hide()
	var p:Vector3=row[1].global_position-Deck.ORIGIN
	fx.shards(p,style,31)
	fx.flourish(p)
	g.host.foley.point(row[0],"ch5_glass_shatter",-1.,.889 if style=="carafe" else 1.06,38.)
	var range0=4.351 if style=="carafe" else 3.86
	for a in cast:
		if a.hp<=0:continue
		var distance=a.body.position.distance_to(p)
		if distance<range0:
			a.hit(6 if distance<2.512 else 2,3.63)
			stuns+=1
			hit=1.
	impact=.734

func _fire(contact:Dictionary):
	shot_pending=.0
	shot_count+=1
	rounds-=1
	lockout=.217
	var p:Vector3=g.cam.global_position-Deck.ORIGIN
	var a:Vector3=view.muzzle.global_position-Deck.ORIGIN
	var where=p-g.cam.global_basis.z*53. if contact.is_empty() else contact.position-Deck.ORIGIN
	g.host.foley.play_cue(PULSES[(shot_count-1)%PULSES.size()],-1.4,1.)
	fx.flare(a,where,true)
	fx.shards(view.rig.global_position+g.cam.basis*V(.045,.036,-.085)-Deck.ORIGIN,"brass",1)
	hand0=time+.251
	if contact.is_empty():return
	var what:CollisionObject3D=contact.collider
	last_mark=what.get_meta("kind","marble")
	last_slot=what.get_meta("slot",-1)
	match last_mark:
		"plate","marble":
			fx.shards(where,"spark",14)
			if last_mark=="plate":
				cast[last_slot].answer(self)
				ringing=.29
		"mask","coat","trousers":
			var a0=cast[last_slot]
			if a0.hp<=0:return
			var critical=last_mark=="mask"
			a0.hit(4 if critical else (2 if last_mark=="coat" else 1))
			fx.shards(where,"spark",19 if critical else 7)
			if critical or a0.hp<=0:fx.flourish(where)
			g.host.foley.point(a0.head,"card_impact",-6.7 if critical else -8.29,1.081 if critical else .912,32.,false,"porcelain" if critical else "cloth")
			hit=1.
			if critical:impact=.96
			if a0.kind==Guest.Role.COUNT and a0.hp<=0:room.pool.hide()
		"link":_break_link(last_slot)
		"glass","carafe":_spill(last_slot,last_mark)
		"friend":
			harm+=1
			g.host.foley.play_cue("tray_plate_2",-3.8,.88)
			g.host.foley.play_cue("fail",-7.5,.92)
			if harm>=3:
				cards+=1
				g._enter("black_card")
				g.host.cancel_voice()
				g.host.foley.underscore("ch5_gunfight_007",-36.)
				view.reset()
				g.lens=false
			else:
				var actor=escort[last_slot]
				g.host.perform(actor,"shock",.426,g.cam.global_position)
	if g.host.automated:print("GALLERY CLICK ",shot_count," t=",snappedf(time,.01)," ",last_mark," ",last_slot," at ",where," remaining=",rounds)

func wound(amount:float,source:Vector3,final_blow:bool):
	if g.phase!="terrazza" or finale or (not final_blow and time<respite):return
	var scalar=.568 if g.assist else maxf(.673,1.-.078*returns)
	health=.0 if final_blow else maxf(.0,health-amount*scalar)
	respite=time+.284
	pain=1.
	cure=3.5
	shot_angle+=.017
	direction=clampf((g.cam.global_basis.inverse()*(source+Deck.ORIGIN-g.cam.global_position)).normalized().x,-1.,1.)
	if health<=.0:
		failures+=1
		g._enter("eclipse")
		g.lens=false
		g.host.cancel_voice()
		knock_origin=g.cam.transform
		g.host.foley.play_cue("horror_heartbeat_slow",.0,.798)
		g.host.foley.play_cue("rewind_witch_call",-.73,.982)
		g.host.foley.underscore("ch5_gunfight_007",-34.)
		if g.host.automated:print("GALLERY FALL t=",time," watch=",final_blow," stamps=",film.size())
	else:g.host.foley.play_cue("card_impact",-2.7,.801,false,"cloth")

func _record(dt:float):
	roll+=dt
	if roll<BEAT:return
	roll=fmod(roll,BEAT)
	var row=[time,g.cam.transform,g.cam.fov,view.snapshot(),g.soyo.transform]
	for actor in cast:row.append(actor.snapshot())
	film.append(row)
	if film.size()>52:film.pop_front()

func _unspool(calm:bool):
	var t:float=g.age
	if t<.623:
		var s=smoothstep(.0,.623,t)
		rewind=smoothstep(.006,.18,t)
		iris=s*.41
		g.cam.transform=knock_origin
		g.cam.rotation.z+=s*(.174 if calm else 1.102)
		g.cam.position.y-=minf(.694,g.eye*.74)*s
		g.cam.fov=lerpf(g.cam.fov,62.,.12)
		view.flash.light_energy=.0
		view.muzzle.hide()
		return
	var f=smoothstep(.621,2.169,t)
	iris=.41+.776*smoothstep(.752,1.,f)
	rewind=1.
	if not film.is_empty():
		var at=int(round((1.-f)*float(film.size()-1)))
		var row=film[at]
		g.cam.transform=row[1]
		g.cam.fov=row[2]
		view.frame(row[2])
		view.reverse(row[3])
		g.soyo.transform=row[4]
		for j in mini(row.size()-5,cast.size()):cast[j].recall(row[5+j])
		_cascade(row[0],false)
		fx.settle(row[0])
	if t<2.211:return
	_wipe()
	g._locate(RESUME,.0,-.029)
	fixed_eye=g.cam.transform
	g._enter("returning")
	g.soyo.position=V(-1.906,1.293,-154.86)
	g.soyo.rotation.y=.927
	g.host.perform(g.soyo,"idle",8.,RESUME)
	g.soyo.posture="rest_day"
	returns+=1
	glare=1.
	g.host.foley.play_cue("horror_heartbeat_fast",-.47,1.)
	var accepted=g.host.signs.exclamation("ch5_asuka_pain_rewind")
	if g.host.automated:print("GALLERY WAKE vocal=",accepted," count=",returns)

func _recover(calm:bool):
	var t:float=g.age
	var fade=1.-smoothstep(.0,5.81,t)
	glare=(1.-smoothstep(.0,.523,t))*.887
	iris=.196*fade
	rewind=.227*fade
	view.startle(t,calm)
	g.cam.transform=fixed_eye
	g.cam.fov=68.+(2.1 if calm else 11.)*glare
	g.cam.position.y-=.291*fade
	g.cam.rotation.x-=.231*fade
	if not calm:
		g.cam.rotation.x+=fade*(.016*cos(25.*t)+.115*sin(t*3.617))
		g.cam.rotation.z+=fade*(.043*sin(t*4.14)+.017*sin(t*28.46))
	if t>7.92 and (not g.host.signs.speaking("ch5_asuka_pain_rewind") or t>10.4):enter(true)

# An input edge during the crimson cue buys a single sideways step.
# Pick the roomier side in camera space. Sweep the capsule, including
# at the balcony rail and the bar, never translate through geometry.
func _sway(dt:float,calm:bool):
	if evade:
		evade=false
		for a in cast:
			if a.kind!=Guest.Role.CROW or a.lock<=.0 or a.hp<=0:continue
			a.hit(0,1.497)
			cleared+=1
			var desire=Input.get_axis("left","right")
			if absf(desire)<.13:desire=-1. if g.pos.x>.0 else 1.
			var across:Vector3=Vector3(cos(g.yaw),.0,-sin(g.yaw))*signf(desire)
			var opening=-1.
			for side in [1.,-1.]:
				var probe=KinematicCollision3D.new()
				var width:float=1.64
				if g.body.test_move(g.body.global_transform,across*side*width,probe):
					width=maxf(0.,probe.get_travel().length()-.057)
				if width>opening:
					opening=width
					slip_dir=across*side*width
					slip_side=side*signf(desire)
			slip=.638
			respite=time+.623
			g.jump_queue=.0
			g.host.foley.play_cue("whoosh",-.81,.889)
			g._footfall(-4.,.856)
			fx.shards(g.pos-Deck.ORIGIN+Vector3.UP*.371,"spark",7)
			break
	if slip<=.0:return
	var elapsed=.638-slip
	slip=maxf(.0,slip-dt)
	var travel=smoothstep(.0,.391,elapsed+dt)-smoothstep(.0,.391,elapsed)
	if travel>.0:
		g.body.move_and_collide(slip_dir*travel)
		g.pos=g.body.position
	var swing=sin(PI*slip/.638)
	var amount=.233 if calm else 1.
	g.cam.rotation.z+=swing*slip_side*amount*.243
	g.cam.rotation.x-=swing*.052*amount
	g.cam.fov+=swing*4.72*amount
	g.cam.position=g.pos+Vector3.UP*(g.eye-.433*amount*swing)

func _controls(dt:float,calm:bool):
	time+=dt
	g.lens=not finale and Input.is_action_pressed("lens") and loading<0.
	g._stride(dt)
	if not finale:_sway(dt,calm)
	room.handoff.close(dt)
	room.chorus(dt)
	# Keep the camera outside the gallery walls even at the far stairs.
	if not finale and g.pos.z<Deck.ORIGIN.z+Deck.BACK+.793:
		g.pos.z=Deck.ORIGIN.z+Deck.BACK+.793
		g.body.position=g.pos
	_company(dt)
	aim=move_toward(aim,1. if g.lens else 0.,dt*5.6)
	if aim>.94:used_aim=true
	shot_angle=move_toward(shot_angle,.0,dt*.179)
	g.cam.rotation.x+=shot_angle*(.29 if calm else 1.)
	g.cam.rotation.z+=.016*direction*pain*(.0 if calm else 1.)
	kick=maxf(0.,kick-dt*7.74)
	lockout=maxf(0.,lockout-dt)
	hit=maxf(.0,hit-4.9*dt)
	pain=maxf(.0,pain-2.8*dt)
	impact=maxf(.0,impact-3.17*dt)
	ringing=maxf(.0,ringing-dt)
	if hand0>.0 and time>hand0:
		g.host.foley.play_cue("ch5_metal_chain_shell",-12.,1.18)
		hand0=.0
	if finale:
		minute+=dt
		view.play(g,dt,.0,.0,.0,smoothstep(.12,.97,minute))
		if minute>1.:view.reset()
		if g.pos.z< -184.377 and absf(g.pos.x)<3.178:_exit()
		return
	# A press can be buffered near the end of the previous beat. Holding
	# down the button never spends the next round or starts a second volley.
	if loading<.0 and lockout<=.0 and rounds<CAP and (load_pending or rounds==0):
		loading=.0
		reloads+=1
		g.host.foley.play_cue("ch5_pistol_reload",-1.53,1.055)
	load_pending=false
	if loading>=.0:
		loading+=dt/1.508
		if loading>=1.:
			loading=-1.
			rounds=CAP
	# Sample the presented sightline first, then pose both sleeves, light
	# and respond to the accepted input during this same physics tick.
	var contact=focus()
	last_hit=contact
	var strike:=shot_pending>0. and lockout<=0. and loading<0. and time>.449 and rounds>0
	if strike:
		kick=1.
		view.blink=.058
		view.duet.accent(not contact.is_empty())
	view.play(g,dt,aim,kick,maxf(loading,0.))
	if strike:_fire(contact)
	shot_pending=maxf(.0,shot_pending-dt)

func tick(dt:float):
	var calm:bool=g.host.controls.prefs.reduced
	match g.phase:
		"black_card":
			if g.age>2.413:enter(true)
		"eclipse":_unspool(calm)
		"returning":_recover(calm)
		"terrazza":
			_controls(dt,calm)
			if g.phase!="terrazza":return
			var eye:Vector3=g.cam.global_position-Deck.ORIGIN
			_cascade(time,true)
			fx.settle(time)
			var alive=0
			warning=.0
			if not finale:
				for a in cast:
					a.tick(self,dt,eye)
					if a.hp>0:
						alive+=1
						if a.kind==Guest.Role.CROW and a.lock>.0:warning=1.-a.lock/1.201
					if g.phase!="terrazza":break
				if alive==0:
					delay+=dt
					if delay>.92:
						if tempo>=3:_coda()
						else:
							health=minf(100.,health+28.)
							_score()
				_record(dt)
				cure=maxf(.0,cure-dt)
				if health<55. and cure<=.0:health=minf(55.,health+dt*9.)
				if health<39. and time>breath and health>0.:
					breath=time+1.22
					g.host.foley.play_cue("horror_heartbeat_fast",-4.,1.)
	if g.phase!="farewell":
		var intensity=.369 if calm else 1.
		g.hud.bloom.set_shader_parameter("tragedy",Vector4(impact*intensity,pain,warning,direction))
		g.hud.bloom.set_shader_parameter("memory",Vector4(rewind,iris,glare*intensity,(1.-health*.01)*.232))

func goal()->String:
	if g.phase!="terrazza":return ""
	return "5.exit" if finale else "5.gunfight_goal"
