extends RefCounted
const BOOK=preload("res://wording.gd")
# A physical cross-section behind the wool backdrop. The two end towers
# give permanent movement upgrades. The upper loop is entirely optional.
const SPRING=1
const SILK=2
const BRAKE=4
const SAIL=8
const LIFT=16
const HUB=Vector3(0,0,0)
const WHEEL=Vector3(-23.6,1.43,0)
const GLASS=Vector3(23.6,1.43,0)
const WEIGHT=Vector3(-12.84,8.3,0)
const RECEIVER=Vector3(-6.74,8.3,0)
const UPDRAFT=Vector3(12.7,8.3,0)
const CAB=Vector3(0,14.45,0)
const STOPS=[HUB,WHEEL,GLASS,CAB]
const BLUE="66e7ec"
const PINK="ff85ab"
const GOLD="ffd17c"
const INK="151633"
var game
var banners:=[]
var radio=preload("radio.gd").new()
var inside:=false
var flags:=0
var stop:=0
var phase:=0
var origin:=1
var deck:Node3D
var floor_data:=[]
var wheels:=[]
var colored:=[]
var cabins:=[]
var tapes:=[]
var bellows:=[]
var pins:=[]
var ports:=[]
var sockets:=[]
var express:Node3D
var latch:Node3D
var doll_placed:=false
var sail_time:=0.
var elapsed:=0.
var step_jump:=false
var step_dash:=false
var walking_on:=-1
var spare_dash:=false
var lift_move:=0.
var lift_target:=4
var turn_time:=0.
var travel_start:=Vector3.ZERO

func bind(g,data:Dictionary):
	game=g
	var cfg:Dictionary=data.get("wings",{})
	flags=clampi(int(cfg.get("flags",0)),0,31)
	radio.load_state(g,cfg.get("radio",{}))
	# Existing saves beyond the first gate must never be stranded behind it.
	if cfg.is_empty() and (g.roll>0 or g.seam>1 or g.clasp_open):flags|=3
	phase=clampi(int(cfg.get("phase",0)),0,1)
	stop=clampi(int(cfg.get("stop",0)),0,3)
	inside=bool(cfg.get("inside",false))
	origin=clampi(int(cfg.get("origin",1)),1,4)


func save()->Dictionary:
	return {"flags":flags,"inside":inside,"phase":phase,"stop":stop,"origin":origin,"radio":radio.store()}

func has(bit:int)->bool:return (flags&bit)==bit
func v(x:float,y:float,z:=0.)->Vector3:return Vector3(x,y,z)

func install():
	ports.clear()
	express=game.group(game.cloth)
	express.hide()
	game.STONE.ledge(express,Vector3.ZERO,2.55,2,"lift")
	game.FLEET.make(express,"Cradle",Vector3.ZERO,Vector3.ONE,2)

	if game.roll==0:
		for x in [1,4]:
			var p:Vector3=game._at(x*game.WIDTH,.0)
			var n:Node3D=game.group(game.cloth,p+v(0,0,-.66))
			_arch(n,BLUE if x==1 else GOLD)
			ports.append([x,n])
		latch=game.group(game.cloth,game._at(game.WIDTH+2.7,0.))
		for i in 2:
			game.filament(latch,v(.143*i,-.09),v(.143*i,13),.037,BLUE if i==0 else PINK,1.89)
			for j in 4:
				var spot:=v(.143*i,j*2.96+i*1.48,.12)
				game.FLEET.make(latch,"Charge",spot,Vector3.ONE*.611)

		latch.visible=not has(3)
	elif has(LIFT):
		for x in [2,4]:
			var n:Node3D=game.group(game.cloth,game._at(x*game.WIDTH,0.,-.66))
			_arch(n,GOLD)
			ports.append([x,n])
	if inside:enter(origin,true)

func hue(c:String)->int:
	return 0 if c==BLUE else (7 if c==PINK else 2)
func _arch(n:Node3D,c:String):
	game.STONE.gate(n,Vector3.ZERO,hue(c))

func gate_clamp():
	if game.roll==0 and not has(3):game.pos.x=maxf(game.pos.x,-game.WIDTH-2.23)

func near_port()->int:
	if not game.grounded:return -1
	for item in ports:
		if absf(game._u()-item[0]*game.WIDTH)<2.41 and absf(game.pos.y-game.stem_layer)<.34:return item[0]
	return -1

func designation(tag:int)->String:
	var label:String=game.BOOK.text("6.stop")
	return label.replace("%d",str(tag)) if label.contains("%d") else str(tag)

func prompt():
	if game.roll==0 and is_instance_valid(latch):latch.visible=not has(3)
	var i:=near_port()
	if i<0:return
	if game.roll==0 and i==1:
		game.hud_line=game.key("extra")+"   "+BOOK.text("6.tower") if not has(3) else game.key("extra")+BOOK.text("u6bdef3a40e")
		if has(3) and not has(LIFT):game.hud_note=BOOK.text("ua168669467")
		elif has(LIFT):game.hud_note=game.key("alt_action")+"  "+game.BOOK.text("6.shuttle")+"  ·  "+designation(4)
	elif has(LIFT):
		game.hud_line=game.key("extra")+"  "+game.BOOK.text("key.6.shuttle")+"  ·  "+designation(4 if i!=4 else (1 if game.roll==0 else 2))
	elif i==4:game.hud_line=BOOK.text("key.ua168669467")

func port_input(e:InputEvent)->bool:
	if lift_move>0.:return false
	if e.is_action_pressed("alt_action") and near_port()==1 and has(LIFT):
		ride(4)
		return true
	if not e.is_action_pressed("extra"):return false
	var i:=near_port()
	if i<0:return false
	if game.roll==0 and i==1:
		enter(1,false)
		return true
	if not has(LIFT):return false
	ride(4 if i!=4 else (1 if game.roll==0 else 2))
	return true

func ride(target:int):
	travel_start=game.pos
	lift_move=.001
	express.position=travel_start
	express.show()
	lift_target=target
	game.sfx("rail")
	game.act("reach",.81,true)

func shuttle(dt:float):
	lift_move+=dt
	var t:=clampf(lift_move/1.474,0.,1.)
	var bend:=sin(t*PI)
	var end:Vector3=game._at(lift_target*game.WIDTH,0.)
	game.pos=travel_start.lerp(end,smoothstep(.0,1.,t))+Vector3.UP*bend*6.471
	game.nyamu.position=game.pos
	express.position=game.pos
	game.cam.position=game.pos+v(0,1.45,14.31+bend*5.12)
	game.hud_note=designation(lift_target)
	if t>=1.:
		lift_move=0.
		express.hide()
		game.seam=lift_target
		game._reset_cloth()
		game.follow_x=game.pos.x
		game.follow_y=game.pos.y+1.1
		game._stitch()
		game.sfx("chime")

func enter(index:int,resume:bool):
	territory=0
	dust_age=10.
	inside=true
	origin=index
	if not resume:stop=0
	game.cloth.hide()
	if not is_instance_valid(deck):build()
	game.midnight(3)
	deck.show()
	reset()
	game.sfx("electric")
	game._stitch()

func leave(express:bool):
	inside=false
	deck.hide()
	game.midnight(game.roll)
	_return_doll()
	game.cloth.show()
	game.seam=4 if express else origin
	game._reset_cloth()
	game.follow_x=game.pos.x
	game.follow_y=game.pos.y+1.14
	game.cam.position=game.pos+Vector3(0,1.42,14.31)
	game.cam.fov=41.
	game._stitch()
	game.sfx("chime")

func reset():
	radio.reset()
	walking_on=-1
	game.pos=STOPS[stop]
	game.nyamu.position=game.pos
	game.stride_v=Vector3.ZERO
	game.air=0.
	game.grounded=true
	game.jump_hold=0.
	game.lost_time=0.
	game.edge_t=.128
	game.dash_t=0.
	game.direction=1. if stop!=2 else -1.
	game.dive=false
	game.dash_wait=0.
	game.action_cd=0.
	spare_dash=has(SILK)
	sail_time=0.
	step_jump=true
	step_dash=true
	game.cam.position=game.pos+v(0,1.57,16.29)
	game.cam.fov=43.
	_return_doll()
	update_parts(0.)

func _return_doll():
	if doll_placed:
		game.perch.update(.0,true)
		doll_placed=false

func _floor(p:Vector3,w:float,c:String,phase_id:=-1)->Dictionary:
	var n:Node3D=game.group(deck,p)
	var data:={"pos":p,"w":w*.5,"node":n,"color":phase_id,"on":true}
	floor_data.append(data)
	if phase_id!=-1:colored.append(data)
	data["print"]=game.STONE.ledge(n,Vector3.ZERO,w,hue(c),"phase" if phase_id!=-1 else "s",p)
	return data

func build():
	deck=game.group(game.root)
	var scenery:Node3D=game.group(deck)
	for s in [-1.,1.]:
		var c:=BLUE if s<0 else PINK


		game.lamp(scenery,v(s*23.,2.96,-1.5),c,5.21,1.21)

		var tower:Vector3=WHEEL if s<0 else GLASS
		var side:Node3D=game.group(deck,tower+v(0,0,-.811))
		_arch(side,c)
		var orb:Node3D=game.group(deck,tower+v(0,1.46,.12))
		var core:Node3D=game.oval(orb,Vector3.ZERO,Vector3.ONE*.52,c,2.6)
		var r1:Node3D=game.ring(orb,Vector3.ZERO,.88,.048,GOLD,1.8)
		var r2:Node3D=game.ring(orb,Vector3.ZERO,.66,.042,c,2.1)
		r1.rotation=v(.55,.3,.0)
		r2.rotation=v(-.65,.0,.45)
		game.filament(orb,v(0,-1.42,-.06),v(0,6.2,-.06),.042,c,1.65)
		game.lamp(orb,v(0,.0,.35),c,4.8,2.1)
		var badge_txt:String="【二段跳】  左键 / E 斩破" if s<0 else "【二段冲刺】  左键 / E 斩破"
		var badge:Label3D=game.tag(orb,v(0,1.38,.22),badge_txt,.013,GOLD)
		badge.outline_size=14
		orb.set_meta("core",core)
		orb.set_meta("r1",r1)
		orb.set_meta("r2",r2)
		orb.set_meta("base_y",tower.y+1.46)
		pins.append(orb)
		_floor(tower,5.74,c)
		_floor(v(s*20.28,5.17),3.18,c)
		_floor(v(s*23.18,8.3),5.36,c)
		_floor(v(s*17.82,8.3),2.9,c)

		_floor(v(s*4.66,3.77),2.54,c)
		game.cable(scenery,v(0,14.13,-2.),v(s*23.2,8.1,-2.),1.729,.073,c)
	var portal:Node3D=game.group(deck,v(0,0,-.72))
	_arch(portal,GOLD)
	for dir in [-1.,1.]:
		var p:=v(2.257*dir,2.436,-.093)
		var hue:=0 if dir<0. else 2
		var banner:Node3D=game.STONE.stamp(portal,"pennant",p,Vector2(.827,2.169),hue,dir)
		banners.append(banner)
		game.filament(portal,v(1.629*dir,3.367,-.183),p+v(.384*dir,.868,-.09),.027,GOLD,.37)
		game.filament(portal,v(1.566*dir,2.821,-.214),p+v(-.178*dir,.875,-.087),.019,GOLD,.26)
		var lantern:Node3D=game.STONE.gem(portal,p+v(0.,-.966,.224),hue)
		lantern.scale=Vector3.ONE*.421
		game.lamp(portal,p+v(.0,-.78,.342),"72eaff" if dir<.0 else "ff9769",1.93,1.664)
		game.FLEET.make(portal,"Particle",p+v(.0,-.969,.261),Vector3.ONE*.198,hue)

	_floor(HUB,6.57,GOLD)
	for i in 3:
		var p:=v(-6.72-i*5.64,.438+i*.369)
		var floor_part:=_floor(p,3.12,BLUE)
		var axle:Node3D=game.STONE.stamp(deck,"dial",p+v(0,-.14,-1.781),Vector2.ONE*4.323,0)

		wheels.append([floor_part,axle])
		var col:=i%2
		var rail:=_floor(v(6.73+i*5.63,[.57,1.459,.651][i]),3.4,BLUE if col==0 else PINK,col)
		var ribbon:Node3D=game.group(deck,rail.pos+v(0,0,-.951))
		for j in 4:
			var u:float=-1.177+j*.764
			game.filament(ribbon,v(u-.178,.127,.01),v(u+.134,3.254,.01),.022,BLUE if col==0 else PINK,.871)
		game.STONE.gem(ribbon,v(0,3.422),0 if col==0 else 7)

		tapes.append(ribbon)
	_floor(v(-9.82,8.3),9.74,BLUE)
	_floor(v(9.82,8.3),9.74,PINK)
	_floor(CAB,7.61,GOLD)
	for j in 2:
		var at:Vector3=WEIGHT if j==0 else RECEIVER
		var tile:Node3D=game.FLEET.make(deck,"Socket",at,Vector3.ONE,4)

		sockets.append(tile)
	game.cable(scenery,WEIGHT+v(0,-.396,-.31),RECEIVER+v(0,-.396,-.31),.826,.083,GOLD)
	for i in 2:
		var x:float=-6.64 if i==0 else 6.64
		var n:Dictionary=_floor(v(x,11.41),2.858,GOLD)
		cabins.append(n)
		game.FLEET.make(n.node,"Cradle",Vector3.ZERO,Vector3.ONE,2)
		for s in [-1.,1.]:
			game.filament(n.node,v(.113*s,2.638,-.404),v(.113*s,16.,-.404),.023,GOLD,.311)
	for j in 13:
		var feather:Node3D=game.FLEET.make(deck,"Particle",UPDRAFT,v(.564,.299,.299))
		feather.rotation.z=PI*.5
		bellows.append(feather)
	game.FLEET.make(scenery,"Socket",UPDRAFT,Vector3.ONE,7)

	_floor(v(10.18,14.45),3.4,PINK)
	var gate:Node3D=game.group(deck,CAB+v(0,0,-.674))
	_arch(gate,GOLD)
	if is_instance_valid(game.banner):game.banner.draw.connect(_banner)
	radio.build(self)
	game.batch(scenery)

func update_parts(dt:float):
	for i in wheels.size():
		var d:Dictionary=wheels[i][0]
		var p:Vector3=d.node.position
		var a:=elapsed*(.854 if game.safe else 1.29)+i*2.116
		var rotor:Node3D=wheels[i][1]
		rotor.rotation.z=a
		d.node.position=d.pos+v(cos(a)*.823,sin(a)*.769)
		if walking_on==floor_data.find(d) and game.grounded:game.pos+=d.node.position-p
	for i in colored.size():
		var d:Dictionary=colored[i]
		d.on=has(SILK) or phase==d.color
		d.node.position.z=move_toward(d.node.position.z,.0 if d.on else -2.66,dt*27. if dt>0. else 3.)
		d.node.scale.y=1. if d.on else .14
		tapes[i].visible=not d.on
	for i in pins.size():
		var orb:Node3D=pins[i]
		orb.visible=not has(1<<i)
		if not orb.visible:continue
		var by:float=float(orb.get_meta("base_y",orb.position.y))
		orb.position.y=by+sin(elapsed*2.9+i*1.7)*.18
		var r1:Node3D=orb.get_meta("r1",null)
		var r2:Node3D=orb.get_meta("r2",null)
		var core:Node3D=orb.get_meta("core",null)
		if is_instance_valid(r1):
			r1.rotation.y=elapsed*1.85
			r1.rotation.z=sin(elapsed*1.3)*.45
		if is_instance_valid(r2):
			r2.rotation.x=elapsed*-2.35
			r2.rotation.y=elapsed*1.2
		if is_instance_valid(core):
			var pulse:=1.+.13*sin(elapsed*5.2+i)
			core.scale=Vector3.ONE*pulse
	for i in cabins.size():
		var d:Dictionary=cabins[i]
		d.on=has(BRAKE if i==0 else SAIL)
		d.node.position.y=move_toward(d.node.position.y,d.pos.y if d.on else d.pos.y+7.,dt*8. if dt>0. else 8.)
		sockets[i].position.y=8.3-(.198 if has(BRAKE) or (i==0 and doll_placed) else 0.)
	for i in bellows.size():
		var n:Node3D=bellows[i]
		n.position=UPDRAFT+v(sin(i*2.087)*1.28,fposmod(elapsed*4.36+i*.674,7.),-.461)
	if doll_placed:game.doll.global_position=WEIGHT+v(0,.211,.079)

func mark(bit:int,msg:String):
	if has(bit):return
	flags|=bit
	game.sfx("chime")
	game.spark(game.pos+Vector3.UP,GOLD,20)
	game.hint(msg,2.47)
	game._stitch()

func use(e:InputEvent):
	if game.lost_time>0.:return
	if radio.intercept(e):return
	var p:Vector3=game.pos
	if e.is_action_pressed("extra") and game.grounded:
		if p.distance_to(HUB)<2.11:
			leave(false)
			return
		for i in 2:
			if not has(1<<i) and p.distance_to(STOPS[i+1])<3.05:
				game._racket()
				hit_stop()
				return
		if p.distance_to(CAB)<2.11 and has(3) and (has(BRAKE) or has(SAIL)):
			mark(LIFT,BOOK.text("6.shuttle"))
			leave(true)
			return
		if p.distance_to(WEIGHT)<1.23 and not has(BRAKE):
			doll_placed=not doll_placed
			if doll_placed:
				game.perch.release()
				game.motion(game.plush,"wave",1.1)
			else:game.perch.update(.0,true)
			game.sfx("snap")
			return
	if e.is_action_pressed("alt_action") and not has(SILK) and turn_time<=0.:
		phase=1-phase
		turn_time=.131
		game.sfx("electric")
		game.burst(game.pos+Vector3.UP,PINK if phase==1 else BLUE,.833,true)
	if e.is_action_pressed("sprint") and game.dash_wait<=0. and (step_dash or spare_dash):
		var is_second:bool=not step_dash
		if is_second:spare_dash=false
		game.dash_wait=.22 if has(SILK) else .397
		step_dash=game.grounded
		game.dash_t=.165
		game.air=maxf(game.air,0.)
		game.act("dash",.221,true)
		game.sfx("dash")
		if is_second:
			game.sfx("electric")
			game.burst(game.pos+Vector3.UP*.85,PINK,1.65,true)
			game.spark(game.pos+Vector3.UP*.85,GOLD,20)
		else:
			game.burst(game.pos+Vector3.UP*.85,BLUE,1.25,true)
			game.spark(game.pos+Vector3.UP*.85,BLUE,14)
	if e.is_action_pressed("action"):game._racket()

func hit_stop()->bool:
	for i in 2:
		if not has(1<<i) and game.pos.distance_to(STOPS[i+1])<3.05:
			var label:String=("已解锁【二段跳】  ·  空中再按 "+game.key("jump")+" 二次起跳") if i==0 else ("已解锁【二段冲刺】  ·  空中可连续 "+game.key("sprint")+" 冲刺两次")
			mark(1<<i,label)
			game.ring_contact(true)
			game.host.foley.play_cue("timpani",-3.,1.08)
			game.tower_freeze=.08
			var orb_p:Vector3=STOPS[i+1]+v(0,1.46,.12)
			game.burst(orb_p,BLUE if i==0 else PINK,2.6,true)
			game.burst(orb_p,GOLD,1.9,false)
			game.spark(orb_p,GOLD,36)
			stop=i+1
			game._stitch()
			return true
	return false

func _landing(before:float):
	var top:=-100.
	var chosen:=-1
	for i in floor_data.size():
		var d:Dictionary=floor_data[i]
		if not d.on:continue
		var p:Vector3=d.node.position
		if absf(game.pos.x-p.x)>d.w+(.221 if game.safe else .131):continue
		if p.y<=before+.129 and p.y>top:
			top=p.y
			chosen=i
	if game.air<=0. and top>=game.pos.y-.039 and chosen>=0:
		game.grounded=true
		game.air=.0
		game.pos.y=top
		walking_on=chosen
		var p:Vector3=game.pos
		for i in STOPS.size():
			if p.distance_to(STOPS[i])<1.789 and stop!=i:
				stop=i
				game.sfx("chime")
				game._stitch()
		if doll_placed and p.distance_to(RECEIVER)<1.12:
			mark(BRAKE,BOOK.text("u60cfc7e3fa"))
			_return_doll()
		if p.distance_to(v(10.18,14.45))<1.856:mark(SAIL,BOOK.text("uef1b665a0b"))
	else:
		game.grounded=false
		walking_on=-1

func tick(dt:float):
	elapsed+=dt
	if game.lost_time>0.:
		game.lost_time-=dt
		if game.lost_time<=0.:reset()
		return
	turn_time=maxf(0.,turn_time-dt)
	game.dash_t=maxf(.0,game.dash_t-dt)
	game.dash_wait=maxf(.0,game.dash_wait-dt)
	update_parts(dt)
	radio.before(dt)
	var x:=Input.get_axis("left","right")
	if absf(x)>.06:game.direction=signf(x)
	if game.grounded:
		game.edge_t=.115
		step_jump=true
		step_dash=true
		spare_dash=has(SILK)
	else:
		game.edge_t=maxf(.0,game.edge_t-dt)
	if game.jump_hold>0. and (game.edge_t>0. or (has(SPRING) and step_jump)):
		var is_double:bool=game.edge_t<=0.
		if is_double:step_jump=false
		game.air=11.55 if is_double else 11.173
		game.jump_hold=0.
		game.edge_t=0.
		game.grounded=false
		if is_double:
			game.sfx("chime")
			game.host.foley.play_cue("sword_slash_1",-6.5,1.42)
			game.burst(game.pos+Vector3.UP*.14,BLUE,1.48,false)
			game.spark(game.pos+Vector3.UP*.16,GOLD,16)
			game.ribbon_cut(game.pos+Vector3.UP*.15,Vector3.UP,1.18,0.,TAU*.88,BLUE,.28)
		else:
			game.sfx("paper")
		game.act("jump",.414,true)
	var wind:bool=absf(game.pos.x-UPDRAFT.x)<1.496 and game.pos.y>=8.23 and game.pos.y<15.86 and Input.is_action_pressed("jump")
	if wind:
		game.air=move_toward(game.air,8.21,dt*64.)
		if sail_time<=0.:game.sfx("motor")
		sail_time=.25
	else:sail_time=maxf(0.,sail_time-dt)
	game.stride_v.x=move_toward(game.stride_v.x,x*5.76,(51. if game.grounded else 34.)*dt)
	if game.dash_t>0.:game.stride_v.x=game.direction*12.11
	radio.velocity()
	var prev_x:float=game.pos.x
	game.pos.x=clampf(game.pos.x+game.stride_v.x*dt,-36.826,26.)
	radio.wall(prev_x)
	var before:float=game.pos.y
	if game.dash_t<=0.:
		game.air-=22.193*dt
		game.pos.y+=game.air*dt
	_landing(before)
	game.nyamu.rotation.y=rotate_toward(game.nyamu.rotation.y,game.direction*1.429,dt*22.)
	game.nyamu.position=game.pos
	if game.pos.y< -4.832:
		game.lost_time=.386
		game.sfx("drop")
	var goal:Vector3=game.pos+v(game.direction*1.782,1.818,16.29)
	goal.y=clampf(goal.y,1.03,20.17)
	game.cam.position=game.cam.position.lerp(goal,1.-exp(-dt*5.84))
	instructions()
	radio.observe(dt)
	_stars(dt)

func instructions():
	var p:Vector3=game.pos
	game.hud_note=OS.get_keycode_string(KEY_M)+"   "+BOOK.text("6.map") if elapsed<3.51 and dust_age>2.794 else ""
	if p.distance_to(HUB)<2.36:
		game.hud_line=game.key("extra")+("   "+BOOK.text("6.return") if has(3) else "   "+BOOK.text("6.deck"))
	elif (p.distance_to(WHEEL)<3.2 and not has(SPRING)) or (p.distance_to(GLASS)<3.2 and not has(SILK)):
		var skill_name:String="解锁【二段跳】" if p.x<0. else "解锁【二段冲刺】"
		game.hud_line=game.key("action")+" / "+game.key("extra")+"   斩破技能球 · "+skill_name
	elif p.distance_to(CAB)<2.411:
		if not has(3):
			var need:Array[String]=[]
			if not has(SPRING):need.append("西塔【二段跳】")
			if not has(SILK):need.append("东塔【二段冲刺】")
			game.hud_line="需先前往" + " 与 ".join(need) + "（按 M 查看双塔地图）"
		else:
			game.hud_line=game.key("extra")+"  "+game.BOOK.text("key.6.shuttle")+"  ·  "+designation(4) if has(BRAKE) or has(SAIL) else BOOK.text("key.u2872b8a746")
	elif p.distance_to(WEIGHT)<2.14 and not has(BRAKE):
		game.hud_line=game.key("extra")+(BOOK.text("uc94847322e") if doll_placed else BOOK.text("u5dac2ba3aa"))
	elif p.distance_to(UPDRAFT)<2.213:game.hud_line=BOOK.text("u8833430d4d")+game.key("jump")+BOOK.text("u52a67f94f0")
	elif p.x>3. and p.y<4. and not has(SILK):game.hud_line=game.key("alt_action")+BOOK.text("ue986105085")
	elif (p.y<3.42 or p.y>7.) and has(SPRING):game.hud_line=game.key("jump")+BOOK.text("ubc422dc84e")
	

func draw():
	if not inside or not Input.is_physical_key_pressed(KEY_M):return
	var c:Control=game.banner
	var size:=c.size
	var centre:=size*.5+Vector2.RIGHT*size.x*.053
	var s:=minf(size.x/84.,size.y/47.)
	var view:=PackedVector2Array()
	for pt in [Vector2(-39,-10),Vector2(-36,-15),Vector2(26,-13),Vector2(30,-9),Vector2(30,11),Vector2(28,13),Vector2(-36,13),Vector2(-39,11)]:view.append(centre+pt*s)
	c.draw_colored_polygon(view,Color("041629ed"))
	view.append(view[0])
	c.draw_polyline(view,Color("36cce9ad"),2.,true)
	for k in range(-5,6):c.draw_line(centre+Vector2(k*5.,-11.)*s,centre+Vector2(k*5.,11.)*s,Color("5fdce621"),1.,true)
	for k in range(-2,3):c.draw_line(centre+Vector2(-28.,k*5.)*s,centre+Vector2(28.,k*5.)*s,Color("5fdce621"),1.,true)
	for d in floor_data:
		var p:Vector3=d.pos
		var a:=centre+Vector2(p.x,6.-p.y)*s
		var color:=Color(BLUE if p.x<0 else PINK)
		if not d.on:color=color.darkened(.69)
		c.draw_line(a-Vector2.RIGHT*s*d.w,a+Vector2.RIGHT*s*d.w,color,.24*s,true)
	var labels=[designation(origin),game.BOOK.text("6.west"),game.BOOK.text("6.east"),game.BOOK.text("uc3af5fa0e4")]
	for i in STOPS.size():
		var a:=centre+Vector2(STOPS[i].x,6.-STOPS[i].y)*s
		var color:=Color(GOLD) if i==0 or has([0,SPRING,SILK,LIFT][i]) else Color(INK).lightened(.57)
		game._text(labels[i],a+Vector2.DOWN*1.427*s,18,color)
	for x in [radio.LEFT,radio.RIGHT]:
		c.draw_line(centre+Vector2(x,5.92-radio.MOUTH)*s,centre+Vector2(x,5.92-radio.HEIGHT)*s,Color(GOLD),.143*s,true)
	var antenna:=centre+Vector2(radio.STATION.x,4.4-radio.HEIGHT)*s
	for i in 3:c.draw_arc(antenna,(.59+.275*i)*s,PI*1.23,PI*1.789,23,Color(GOLD if radio.done else BLUE),2.,true)
	var point:=centre+Vector2(game.pos.x,5.4-game.pos.y)*s
	c.draw_circle(point,.412*s,Color("fffce3"))
	c.draw_arc(point,.802*s,0,TAU,24,Color(GOLD),.087*s,true)

var district_font:SystemFont
var territory:=0
var dust_age:=10.
func _stars(dt:float):
	dust_age+=dt
	for j in banners.size():banners[j].rotation.z=sin(elapsed*2.368+j)*.033
	var x:float=game.pos.x
	if absf(x)<8.163:territory=0
	if absf(x)>13.774 and territory==0:
		territory=-1 if x<0. else 1
		dust_age=.0

func _banner():
	if not inside or territory==0 or dust_age>2.924 or Input.is_physical_key_pressed(KEY_M):return
	if not district_font:
		district_font=SystemFont.new()
		district_font.font_names=PackedStringArray(["Source Han Serif SC","Noto Serif CJK SC","STSong","SimSun"])
		district_font.font_weight=400
	var word:=BOOK.text("6.west" if territory<0 else "6.east")
	var c:Control=game.banner
	var size:=c.size
	var unit:=minf(size.x/1500.,size.y/900.)
	var at:=Vector2(size.x*.5,size.y*.084)
	var enter:=smoothstep(.0,.392,dust_age)
	var leave:=smoothstep(2.358,2.921,dust_age)
	var alpha:=enter*(1.-leave)
	var travel:=enter*212.*unit
	var hue:=Color("ffe4ae",alpha)
	var r:=183.*unit
	for side in [-1.,1.]:
		var start:=at+Vector2(side*.5*r,0.)
		var end:=start+Vector2(travel*side,.0)
		c.draw_line(start,end,Color("efd8a5",alpha*.928),unit*1.47,true)
		c.draw_line(start+Vector2(.0,unit*3.7),start.lerp(end,.767)+Vector2(.0,unit*3.7),Color("eed29c",alpha*.561),unit,true)
		var p:=end+Vector2(side*8.86*unit,0)
		c.draw_colored_polygon([p+Vector2(0.,-unit*5.4),p+Vector2(unit*3.2,0.),p+Vector2(.0,unit*5.4),p-Vector2(unit*3.2,0.)],hue)
	for j in word.length():
		var px:=maxi(18,roundi(33.*unit))
		var pos:=at+Vector2((j-.5*(word.length()-1))*(55.+16.*leave)*unit-px*.5,px*.316-8.*unit*(1.-enter))
		c.draw_string_outline(district_font,pos+Vector2(0.,1.8*unit),word[j],HORIZONTAL_ALIGNMENT_LEFT,-1,px,maxi(4,roundi(6.*unit)),Color("060c19",alpha*.326))
		c.draw_string_outline(district_font,pos,word[j],HORIZONTAL_ALIGNMENT_LEFT,-1,px,maxi(2,roundi(2.31*unit)),Color("061324",alpha*.859))
		c.draw_string(district_font,pos,word[j],HORIZONTAL_ALIGNMENT_LEFT,-1,px,hue)
	for j in 57:
		var a:=fposmod(.618*j,1.)
		var t:=smoothstep(1.973+.286*a,2.921,dust_age)
		var q:=at+Vector2((a-.5)*(444.+163.*t),-t*(33.+fposmod(11.31*j,85.)))*unit
		c.draw_circle(q,unit*(.82+.59*cos(j*.593)),Color("ffe3a1",4.*t*(1.-t)),true,-1,true)

