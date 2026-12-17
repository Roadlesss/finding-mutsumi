extends RefCounted
# A second lookout on the port lip. Incoming beads and the aim point share
# one screen plane, projected back onto the same 3D glass as the raiders.
const FLEET=preload("fleet.gd")
const BOOK=preload("res://wording.gd")
const PORT=Vector3(-2.467,12.,-.763)
const EYE=Vector3(-2.467,13.41,-1.158)
const CYAN=Color("71e9ff")
const PALE=Color("e2fafb")
const HOT=Color("ffaf4c")
const RED=Color("ff5f36")
const NAV=Color("132839")
const LIMIT:=24.
const CELL:=8.
const SIDES:=[-1.,1.]
# Meridian's external anchor locations in the vessel's modelling coordinates.
# Project these before aiming, so the reticle follows the rolling hull.
const MOUNTS:=[Vector3(-5.732,1.317,-5.986),Vector3(4.628,.714,-4.19),Vector3(-.018,.513,1.584)]
const SHIP_SIZE:=.393
const HULL:=12
var g
var rig:Node3D
var show:Node3D
var world:Node3D
var lamp:OmniLight3D
var guide:Node3D
var lens:Node3D
var table:Node3D
var back:Node3D
var brace:Node3D
var cockpit:Array[Node3D]=[]
var escorts:Array[Node3D]=[]
var lamps:Array[OmniLight3D]=[]
var nodes:Array[Node3D]=[]
var focus:Array[Vector2]=[]
var hull:Array[int]=[]
var glints:Array[float]=[]
var armor:Array[Node3D]=[]
var ui:CanvasLayer
var screen:Control
var active:=false
var cleared:=false
var load_time:=.0
var age:=.0
var timer:=.0
var back_pose:=Transform3D.IDENTITY
var back_fov:=65.
var flank:=[false,false]
var rest_bounds:=[.0,.0]
var amp:=.0
var wake:=.0
var recoil:=.0
var cooldown:=.0
var flares:=.0
var wound:=.0
var shield:=.0
var gleam:=.0
var split:=.0
var lock:=.0
var streak:=0
var best:=0
var points:=0
var kills:=0
var count:=0
var saved_high:=0
var escaped:=0
var passed:=0
var harm:=0
var result:=-1
var wave:=-1
var turn:=0
var menu:=.0
var discs:=[]
var embers:=[]
var lasing:=false
var tap:=false
var pad_cd:=.0
var scatter:=.0
var sight:=Vector2.ZERO
var sparkle:=.0
var beams:=[]
var passed_at:=-1.
var sprite:Texture2D
var flare:Texture2D

func w(id:String)->String:
	BOOK.ready()
	return BOOK.text(id) if BOOK._bank.has(id) else ""
func install(game):
	g=game
	cleared=bool(g.mem.get("port_side",false))
	saved_high=clampi(int(g.mem.get("port_high",0)),0,100000)
	rig=g.group(g.night_set,PORT)
	table=FLEET.make(rig,"Console",Vector3.ZERO,Vector3(1.432,.984,1.213),2)
	guide=g.group(rig,Vector3(0.,1.104,-.028))
	FLEET.make(guide,"Tractor",Vector3.ZERO,Vector3.ONE*.918,2)
	for sign in SIDES:
		var n:=FLEET.make(guide,"Laser",Vector3(.579*sign,.108,-.352),Vector3(.671,.711,1.233),2)
		n.rotation=Vector3(.216,-sign*.051,-sign*.116)
		FLEET.make(guide,"LensFrame",Vector3(.584*sign,.133,-.893),Vector3.ONE*.342,2)
	lens=FLEET.make(guide,"Beacon",Vector3(0.,.488,-.12),Vector3.ONE*.409,4 if cleared else 2)
	lamp=g.lamp(rig,Vector3(.0,1.519,.407),"ff935d",1.823,2.442)
	ui=CanvasLayer.new()
	ui.layer=9
	g.add_child(ui)
	screen=Control.new()
	ui.add_child(screen)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.draw.connect(draw)
	ui.hide()

func save(into:Dictionary):
	if cleared:into["port_side"]=true
	if saved_high>0:into["port_high"]=saved_high

func near()->bool:
	return g.summit and not g.leap_arm and g.grounded and g.pos.x< -1.171 and g.pos.distance_to(PORT)<1.646

func observe(dt:float):
	pad_cd=maxf(.0,pad_cd-dt)
	guide.rotation.y=.113+.276*sin(g.clock*.808)
	lens.rotation.z=.17*g.clock
	lens.position.y=.546+.056*sin(2.3*g.clock)
	lamp.light_color=Color("61ecdd" if cleared else "ffac57")
	lamp.light_energy=1.07+.47*sin(g.clock*3.054)
	if near():
		g.hud_line=g.key("extra")+"   "+w("key.6.enter")
		if Input.is_action_just_pressed("extra") and pad_cd<=.0:
			begin()

func _build():
	show=g.group(g.night_set)
	world=g.group(show,EYE)
	world.hide()
	back=FLEET.make(world,"Meridian",Vector3(1.44,-1.218,-48.9),Vector3.ONE*SHIP_SIZE)
	back.rotation=Vector3(-.084,-.431,-.136)
	FLEET.make(back,"GateL",Vector3.ZERO,Vector3.ONE*SHIP_SIZE)
	FLEET.make(back,"GateR",Vector3.ZERO,Vector3.ONE*SHIP_SIZE)
	var frontal:OmniLight3D=g.lamp(world,Vector3(-2.21,.551,-38.12),"e45b27",10.412,6.374)
	frontal.light_specular=.568
	for j in 3:
		var pt:Node3D=g.group(world)
		FLEET.make(pt,"Charge",Vector3.ZERO,Vector3(2.,1.71,1.91),1)
		FLEET.make(pt,"LensFrame",Vector3(0,0,-.129),Vector3.ONE*1.281,1)
		FLEET.make(pt,"Beacon",Vector3(0.,0.,.444),Vector3.ONE*.606,2)
		armor.append(pt)
	for j in 4:
		var parent:Node3D=g.group(world)
		var wing:=FLEET.make(parent,"Lance" if j%2 else "Corvette",Vector3.ZERO,Vector3.ONE*(.762 if j%2 else .561),1)
		wing.rotation.x=-.164
		if j%2:wing.rotation.y=PI
		var l:OmniLight3D=g.lamp(parent,Vector3(0.,.391,1.241),"ff7041",.782,3.124)
		lamps.append(l)
		nodes.append(parent)
		focus.append(Vector2.ZERO)
		hull.append(0)
		glints.append(.0)
	for s in SIDES:
		var pivot:Node3D=g.group(world,Vector3(s*1.183,-.861,-1.184))
		var p:=FLEET.make(pivot,"Laser",Vector3.ZERO,Vector3(.647,.691,1.553),0)
		p.rotation.z=-s*.371
		FLEET.make(pivot,"LensFrame",Vector3(0.,.051,-.714),Vector3.ONE*.321,0)
		FLEET.make(pivot,"Coupler",Vector3(.061*s,-.122,.174),Vector3(.651,.811,1.226))
		cockpit.append(pivot)
	for j in 5:
		var pod:=FLEET.make(world,"Corvette",Vector3.ZERO,Vector3.ONE*(.22+.044*j),0)
		pod.rotation=Vector3(-.2,PI*.56,.371)
		escorts.append(pod)
	if DisplayServer.get_name()!="headless":
		sprite=preload("res://vfx/motes.gd").stamp("spark_03")
		flare=preload("res://vfx/motes.gd").stamp("light_01")

func begin():
	active=true
	rig.hide()
	g.nyamu.hide()
	g.skyline.hide()
	g.bells.tender.show(false)
	if not is_instance_valid(show):_build()
	show.show()
	world.hide()
	g.host.capture(true)
	g.banner.hide()
	g.jump_hold=.0
	g.stride_v=Vector3.ZERO
	g.hud_line=""
	back_pose=g.cam.global_transform
	back_fov=g.cam.fov
	ui.show()
	age=.0
	reset()
	g.sfx("electric")
	g.motion(g.plush,"reach",1.177)
	g._record_sky()

func reset():
	result=-1
	menu=.0
	timer=.0
	wave=-1
	count=0
	streak=0
	best=0
	points=0
	kills=0
	escaped=0
	passed=0
	harm=0
	shield=.0
	flared(false)
	passed_at=-1.
	gleam=.0
	color_reset()
	amp=.0
	wake=1.
	sight=Vector2.ZERO
	cooldown=.0
	wound=.0
	lock=.0
	turn=0
	tap=false
	lasing=false
	for j in nodes.size():
		nodes[j].hide()
		hull[j]=0
		glints[j]=.0
	for k in armor:k.show()
	discs.clear()
	beams.clear()
	embers.clear()
func color_reset():
	flares=.0
	recoil=.0
	scatter=.0
	sparkle=.0
func flared(hit:bool):
	if hit:
		wound=.591
		harm+=1
		streak=0
		g.sfx("lock")
		g.spark(g.cam.global_position+Vector3.DOWN*.21,g.HOT,6)
	else:split=.0

func close():
	g.cam.global_transform=back_pose
	g.cam.fov=back_fov
	g.host.capture(true)
	ui.hide()
	show.hide()
	g.nyamu.show()
	g.skyline.show()
	rig.show()
	active=false
	pad_cd=.617
	g.jump_hold=0.
	g.hud_line=""
	g.banner.show()
	g._record_sky()
	g.sfx("smallbell" if result==1 else "paper")

func unit()->float:
	return maxf(.1,minf(screen.size.x/1334.,screen.size.y/801.))
func input(e:InputEvent):
	if e.is_action_pressed("alt_action"):
		close()
		return
	if result>=0:
		if menu>.312 and (e.is_action_pressed("retry") or e.is_action_pressed("jump")):
			reset()
			age=.95
			g.sfx("rail")
		elif menu>.312 and (e.is_action_pressed("extra") or e.is_action_pressed("action")):
			close()
		return
	if e.is_action_pressed("retry"):
		reset()
		age=.95
		g.sfx("rail")
		return
	if e is InputEventMouseMotion:
		sight=(sight+e.relative*1.244/unit()).clamp(Vector2(-551,-307),Vector2(551,273))
	elif e.is_action_pressed("action") or e.is_action_pressed("extra"):
		lasing=true
		tap=true
	elif e.is_action_released("action") or e.is_action_released("extra"):lasing=false
	elif e.is_action_pressed("lens") or e.is_action_pressed("jump"):
		if wake>=.999 and shield<=.0:
			wake=.0
			shield=.369
			sparkle=.431
			g.sfx("smallbell")

func ship_point(pos:Vector2,z:float)->Vector3:
	return g.cam.project_position(screen.size*.5+pos*unit(),z)
func life()->int:
	return (7 if g.safe else 5)-harm
func _anchor(i:int)->Vector2:
	var at:Vector3=back.to_global(MOUNTS[i]*(8.64*SHIP_SIZE))
	var mark:Vector2=g.cam.unproject_position(at)
	return (mark-screen.size*.5)/unit()
func arm()->Vector2:
	return _anchor(clampi(wave,0,2))
func has_cover()->bool:
	return wave>=0 and turn<HULL and result<0
func on_target(a:Vector2,b:Vector2,r:float)->bool:
	return a.distance_squared_to(b)<r*r
func _step_wave(w:int):
	wave=w
	flank=[false,false]
	rest_bounds=[.0,.0]
	turn=0
	split=.0
	lock=.615
	count=0
	scatter=.432
	for j in armor.size():armor[j].visible=j>=wave
	for j in 4:
		if j>2 and wave<1:continue
		hull[j]=2+int((j+wave)%3==1)
		glints[j]=0.
		nodes[j].show()
	g.sfx("chime")

func _position_ships(dt:float):
	back.position.y=-1.73+sin(.23*age)*.163
	back.rotation.y=-.418+sin(.136*age)*.184
	var f:=maxf(.0,timer-maxi(0,wave)*CELL)
	if f>4.08:
		for j in [0,1]:
			if hull[j]>0 or flank[j] or f>5.23:continue
			flank[j]=true
			rest_bounds[j]=f
			hull[j]=2+(wave%2)
			glints[j]=.0
			nodes[j].show()
			g.sfx("rail")
	for i in 4:
		if hull[i]<=0:continue
		var side:float=SIDES[i%2]
		var z:=18.82+.51*i-2.33*sin(i*.92+f*.691)
		var begin_at:=Vector2(side*681.,(i-1.33)*151.)
		var x:float=(120.22 if i<2 else 378.)+sin(i+f*.912+wave)*85.
		var y:float=(-229. if i<2 else -6.)+sin(i*2.05-f*1.153)*62.
		if wave==1:y+=63.*sin(.681*f+i)
		if wave==2:x+=64.*cos(1.904*f+i)
		var dest:=Vector2(side*x,y)
		var local:float=f-float(rest_bounds[i]) if i<2 else f
		focus[i]=begin_at.lerp(dest,smoothstep(.0,.88+.183*i,local+.081))
		nodes[i].global_position=ship_point(focus[i],z)
		nodes[i].rotation=Vector3(.072*sin(f*.839),-.426*side,.115*side+.308*sin(f*2.14+i))
		glints[i]=maxf(.0,glints[i]-dt)
		lamps[i].light_energy=.96+glints[i]*69.1
	for i in 3:
		if not armor[i].visible:continue
		var p:Vector2=_anchor(i)
		armor[i].global_position=ship_point(p,32.62+.389*sin(timer*1.472+i))
		armor[i].rotation=Vector3(-.211,.081,.14*sin(timer*4.691+i*1.35))
		armor[i].scale=Vector3.ONE*(1.471 if i==wave else .837)
	for j in escorts.size():
		escorts[j].position=Vector3(fposmod(j*13.171-4.81*age,75.)-37.,5.42+.214*j+2.46*sin(j+age*.314),-25.-j*2.431)

func _cloud(p:Vector2,c:Color,amount:int,force:=1.):
	var k:=points*.37+timer*7.04
	for i in amount:
		var a:=Vector2.from_angle(k+i*2.399963)
		var speed:=force*(113.+fposmod(.371*i+timer*3.391,1.)*328.)
		embers.append([p,a*speed,c,.231+fposmod(.387*i+k,.44)])
func _points(p:Vector2,n:int):
	streak+=1
	best=maxi(streak,best)
	points+=n+mini(streak,24)
	amp=.193
	_cloud(p,CYAN,6)
func _hit(p:Vector2):
	var radius:=74. if g.safe else 58.
	for i in range(discs.size()-1,-1,-1):
		var bead:Array=discs[i]
		if on_target(p,bead[0],radius+7.):
			_cloud(bead[0],PALE,7)
			_points(bead[0],26)
			discs.remove_at(i)
			escaped+=1
			if sparkle<=.04:
				g.sfx("chime")
				sparkle=.071
	for j in 4:
		if hull[j]<=0:continue
		if on_target(p,focus[j],radius+14.):
			hull[j]-=1
			glints[j]=.138
			_cloud(p,HOT,11)
			if hull[j]==0:
				kills+=1
				_points(focus[j],102)
				_cloud(focus[j],RED,36,1.32)
				g.spark(nodes[j].global_position,g.HOT,15,1.33)
				g.burst(nodes[j].global_position,g.HOT,1.377)
				g.sfx("boom")
				nodes[j].hide()
			return
	if has_cover() and on_target(p,arm(),radius+3.) and lock<=.0:
		turn+=1
		_cloud(p,HOT,10)
		_points(p,12)
		if turn==HULL:
			passed+=1
			passed_at=timer
			points+=250
			split=.76
			gleam=.391
			_cloud(arm(),RED,61,1.71)
			g.spark(armor[wave].global_position,g.HOT,21,2.1)
			g.burst(armor[wave].global_position,g.HOT,2.411)
			armor[wave].hide()
			g.sfx("chime")
func _salvo():
	var source:=Vector2(.0,-93.)
	var launch:=-1
	for j in 4:
		var t:=(j+wave+count)%4
		if hull[t]>0:
			source=focus[t]
			launch=t
			break
	if launch<0:
		source=arm() if has_cover() else Vector2(sin(count*1.791)*383.,-244.)
		if not has_cover() and count%2==0:
			count+=1
			return
	var amount:=1 if wave==0 else (2 if wave==1 else 3)
	var steps:float=2.411-.34*wave+.37*int(g.safe)
	for j in amount:
		var q:=float(j)-.5*(amount-1)
		var end:=Vector2(clampf(source.x*.32+q*219.78+116.*sin(count*2.64),-492.,492.),263.)
		var bend:float=(82.+32.*wave)*(q+.32*sin(count*1.05))
		discs.append([source,source,end,bend,.0,steps+.218*absf(q)])
	if launch>=0:glints[launch]=.117
	count+=1

func _bullets(dt:float):
	for i in range(discs.size()-1,-1,-1):
		var a:Array=discs[i]
		a[4]+=dt
		var q:float=a[4]/a[5]
		a[0]=a[1].lerp(a[2],q)+Vector2(sin(q*PI)*float(a[3]),-sin(q*PI)*(77.-wave*13.))
		if shield>0.:
			escaped+=1
			_points(a[0],43)
			discs.remove_at(i)
			continue
		if q>=1.:
			if wound<=.0:flared(true)
			_cloud(a[2],RED,27,1.16)
			discs.remove_at(i)
	scatter-=dt
	if scatter<=0.:
		scatter=(1.073 if wave==0 else .864 if wave==1 else .721)*(.961 if not g.safe else 1.193)
		_salvo()

func _trigger(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	if not lasing and not tap:return
	if cooldown>.0:return
	tap=false
	cooldown=.102
	recoil=.102
	beams.append([sight,cooldown,points%2])
	_hit(sight)
	if flares<=0.:
		g.sfx("electric")
		flares=.346
func _fade(dt:float):
	for i in range(embers.size()-1,-1,-1):
		var e:Array=embers[i]
		e[0]+=e[1]*dt
		e[1]*=exp(-dt*3.76)
		e[3]-=dt
		if e[3]<=.0:embers.remove_at(i)
	for i in range(beams.size()-1,-1,-1):
		beams[i][1]-=dt
		if beams[i][1]<=.0:beams.remove_at(i)
	for i in 2:
		cockpit[i].position.z=-1.424+recoil*.378
		cockpit[i].rotation=Vector3(-.245-sight.y*.00087,.216*SIDES[i]-sight.x*.00069,-.014*SIDES[i])
	amp=maxf(.0,amp-dt)
	wake=minf(1.,wake+dt*.221)
	wound=maxf(.0,wound-dt)
	flares=maxf(.0,flares-dt)
	recoil=maxf(.0,recoil-dt)
	sparkle=maxf(.0,sparkle-dt)
	shield=maxf(.0,shield-dt)
	lock=maxf(.0,lock-dt)
	gleam=maxf(.0,gleam-dt)
	split=maxf(.0,split-dt)
func _finish(won:bool):
	result=1 if won else 0
	menu=.0
	if won:
		points+=life()*100
		cleared=true
		g.sfx("chime")
		g.burst(back.global_position,g.HOT,4.013)
		_cloud(Vector2(0,-147),HOT,115,2.14)
		gleam=.49
	else:g.sfx("lock")
	saved_high=maxi(saved_high,points)
	g._record_sky()
func tick(dt:float):
	age+=dt
	if g.has_method("fx_step"):g.fx_step(dt)
	screen.queue_redraw()
	var q:=smoothstep(.0,.783,age)
	var kick:float=(wound*.076+gleam*.078+recoil*.033)*sin(age*98.) if not g.steady else .0
	var pose:=Transform3D(Basis.from_euler(Vector3(.012+kick,-.008*sight.x/511.,kick*.184)),EYE+Vector3(kick,.0,.0))
	g.cam.global_transform=back_pose.interpolate_with(pose,q)
	g.cam.fov=lerpf(back_fov,56.781+kick*4.6,q)
	_fade(dt)
	if result>=0:
		menu+=dt
		return
	if age<.818:
		# Keep all animated pieces off the sight line while taking the seat.
		# Imported rigs start with their pivot at EYE and must be posed before visibility.
		_position_ships(dt)
		for i in 2:
			var side:float=SIDES[i]
			var settle:=smoothstep(.332,.816,age)
			var loc:=Vector3(side*1.183,-.861-.637*(1.-settle),-1.424)
			var rot:=Basis.from_euler(Vector3(-.245,.216*side,-.014*side))
			var seated:=Transform3D(rot,EYE+loc)
			cockpit[i].global_transform=(g.cam.global_transform*Transform3D(rot,loc)).interpolate_with(seated,settle)
		world.visible=age>.283
		return
	world.show()
	timer=minf(LIMIT,timer+dt)
	var row:=mini(2,floori(timer/CELL))
	if row!=wave:_step_wave(row)
	var a:=Input.get_vector("left","right","forward","back")
	if a.length_squared()>.01:
		var speed:=829. if not Input.is_action_pressed("sprint") else 421.
		sight=(sight+a*speed*dt).clamp(Vector2(-551,-307),Vector2(551,273))
	_position_ships(dt)
	_trigger(dt)
	_bullets(dt)
	if life()<=0 or timer>=LIMIT:_finish(life()>0 and passed>=3)


func _ink(p:Vector2,q:Vector2,c:Color,width:=1.):
	screen.draw_line(p,q,c,width,true)
func _shine(p:Vector2,r:float,c:Color):
	if flare:screen.draw_texture_rect(flare,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,c)
func _arc(p:Vector2,r:float,a:float,b:float,c:Color,s:=2.):
	screen.draw_arc(p,r,a,b,49,c,s,true)
func _gem(at:Vector2,r:float,ink:Color):
	var v:=Vector2(1.,.0)*r
	var y:=Vector2(.0,1.4)*r
	screen.draw_colored_polygon([at-y,at+v,at+y,at-v],ink)
func _type(text:String,at:Vector2,fs:int,ink:Color):
	if text.is_empty():return
	var font:Font=g.font
	var sz:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	var pos:=at+Vector2(-sz.x*.5,fs*.341)
	screen.draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,4,Color(NAV,ink.a*.961))
	screen.draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,ink)
func _reticle(at:Vector2,r:float,ink:Color,theta:float,now:float):
	for i in 4:
		var a:=TAU*.25*i+theta
		var b:=a+1.211
		_arc(at,r,a,b,Color(NAV,ink.a*.667),4.8)
		_arc(at,r,a,b,ink,1.719)
		_ink(at+Vector2.from_angle(a)*(r+1.3),at+Vector2.from_angle(a)*(r+5.99),ink,2.612)
	if now>=.0:
		_arc(at,r+8.,-PI*.5,PI*1.5,Color(NAV,.613),6.4)
		_arc(at,r+8.,-PI*.5,TAU*now-PI*.5,ink,4.862)

func _indicators():
	# The horizon itself is the arrival line. Every incoming trajectory
	# finishes at an actual segment, without relying on a lane minigame.
	var y:=263.
	for side in SIDES:
		for j in 42:
			var a:=Vector2((j*12.+9.)*side,y)
			_ink(a,a+Vector2(side*7.5,0.),Color(CYAN,.779),1.81)
			if j%5==0:_ink(a,a+Vector2(.0,-4.),Color(CYAN,.733),1.44)
	for i in 3:
		var p:=Vector2(168.+float(i)*24.,-343.)
		_gem(p,9.,HOT if i<passed else Color(CYAN,.594))
		if i>=passed:_gem(p,5.,Color(NAV,.963))
	var hp:=7 if g.safe else 5
	for i in hp:
		var p:=Vector2(-184.-float(i)*38.,-342.)
		var active_hp:=i<life()
		var c:=HOT if wound>.0 else CYAN
		_ink(p,p+Vector2(30.,0.),Color(NAV,.86),15.)
		_ink(p,p+Vector2(30.,0.),c if active_hp else Color(c,.234),9.)
		_ink(p,p+Vector2(30.,0.),PALE if active_hp else Color(PALE,.113),1.387)
	_type("%04d"%points,Vector2(304.,-342),27,PALE)
	if streak>2:_type("×"+str(streak),Vector2(391.,-342),18,Color(HOT,.954))
	_type("%02d"%ceili(LIMIT-timer),Vector2(0,-346),38,PALE)
	for side in SIDES:
		_ink(Vector2(36.*side,-343.),Vector2(141.*side,-343),Color(NAV,.691),7.7)
		_ink(Vector2(36.*side,-343.),Vector2((36.+105.*(1.-timer/LIMIT))*side,-343),HOT if LIMIT-timer<5. else CYAN,3.4)
	var alpha:=1.-smoothstep(3.66,4.7,timer)
	if age<.521:alpha*=smoothstep(.06,.518,age)
	if wound>.234:alpha=maxf(alpha,wound)
	if alpha>.01:
		_type(g.key("action")+"   "+w("key.6.fire"),Vector2(-224.,347.),21,Color(PALE,alpha))
		_type(g.key("lens")+"   "+w("key.6.intercept"),Vector2(0.,347.),21,Color(PALE,alpha))
		_type(g.key("alt_action")+"   "+w("key.6.leave"),Vector2(228.,347.),21,Color(PALE,alpha))
	if result>=0:return
	var pulse:=1.-wake
	var r:=24.19-8.*recoil/.102
	_reticle(sight,r,PALE if amp<=0. else HOT,age*1.293,wake)
	screen.draw_circle(sight,2.516,PALE)
	for i in 4:
		var b:=Vector2.from_angle(i*PI*.5)
		_ink(sight+b*(r+8.),sight+b*(r+16.),CYAN if pulse>.0 else PALE,1.716)

func draw():
	if DisplayServer.get_name()=="headless" or not active:return
	var size:=screen.size
	var u:=unit()
	var origin:=size*.5
	if wound>.01 or gleam>.01:
		screen.draw_rect(Rect2(Vector2.ZERO,size),Color(RED if wound>.0 else HOT,wound*.21+gleam*.149))
	if result>=0:screen.draw_rect(Rect2(Vector2.ZERO,size),Color("041327",.661*smoothstep(.0,.47,menu)))
	screen.draw_set_transform(origin,0.,Vector2.ONE*u)
	if wave<0:return
	for i in 4:
		if hull[i]<=0:continue
		var p:Vector2=focus[i]
		var a:=Color(HOT,.924)
		for s in SIDES:
			var v:=p+Vector2(61.*s,-13.)
			_ink(v,v+Vector2(4.*s,16.),a,1.61)
			_ink(v,v-Vector2(13.*s,.0),a,2.1)
		for j in hull[i]:
			var q:=p+Vector2(j*15.-(hull[i]*7.5),-32.)
			_ink(q,q+Vector2(11.,0.),NAV,6.)
			_ink(q,q+Vector2(11.,0.),RED,3.15)
		if glints[i]>.0:_shine(p,88.,Color(HOT,glints[i]*5.767))
	if has_cover():
		var pos:=arm()
		var rem:=1.-float(turn)/HULL
		var c:=HOT if lock<=0. else NAV
		_reticle(pos,49.,c,-age*.67,rem)
		if lock<=.0:_shine(pos,42.,Color(HOT,.348))
		for j in 3:
			var q:=pos+Vector2.from_angle(j*TAU/3.-age*.67)*65.
			_gem(q,3.746,c)
	elif split>.0:
		_arc(arm(),82.+(.76-split)*176.,.0,TAU,Color(PALE,split*.692),1.97)
		_shine(arm(),192.,Color(HOT,split*.738))
	for m in discs:
		var p:Vector2=m[0]
		var limit:Vector2=m[2]
		var q:float=m[4]/m[5]
		var r:=6.+10.3*q
		var c:=RED if q>.67 else HOT
		_shine(p,r*3.6,Color(RED,.72))
		_ink(p,limit,Color(RED,.117+.121*q),1.197)
		_ink(limit-Vector2(13.,.0),limit+Vector2(13.,.0),Color(c,q),3.09)
		screen.draw_circle(p,r,Color(NAV,.86))
		_arc(p,r,.0,TAU,c,3.841)
		_arc(p,r+5.,-PI*.5,TAU*q-PI*.5,PALE,1.911)
		_gem(p,r*.61,c)
	if shield>.0:
		var t:=1.-shield/.369
		_arc(sight,810.*t,.0,TAU,Color(CYAN,1.-t),16.*(1.-t)+1.)
		_arc(sight,761.*t,.0,TAU,Color(PALE,1.-t),2.667)
		_shine(sight,399.,Color(CYAN,1.-t))
	for m in beams:
		var p:Vector2=m[0]
		var alpha:float=clampf(m[1]/.102,.0,1.)
		for s in SIDES:
			var to:=Vector2(467.*s,309.)
			_ink(to,p,Color(CYAN,.29*alpha),13.)
			_ink(to,p,Color(CYAN,alpha),4.28)
			_ink(to,p,Color(PALE,alpha),1.827)
			_shine(to,67.,Color(PALE,alpha*.549))
		_shine(p,46.,Color(CYAN,alpha*.831))
	for p in embers:
		var alpha:float=smoothstep(.0,.213,p[3])
		_ink(p[0],p[0]-p[1]*.037,Color(p[2],alpha),1.61)
		if p[3]>.231 and sprite:
			screen.draw_texture_rect(sprite,Rect2(p[0]-Vector2.ONE*9.,Vector2.ONE*18.),false,Color(p[2],alpha*.814))
	_indicators()
	if result>=0:
		var c:=HOT if result==1 else RED
		_type(w("6.turret_done" if result==1 else "6.turret_retry"),Vector2(0.,-96.),31,PALE)
		_type("%05d"%points,Vector2.ZERO,71,c)
		_type("×"+str(best)+"    /    "+str(passed)+"   /   3",Vector2(0.,72.),23,PALE)
		_type(g.key("retry")+"   "+w("key.6.retry")+"            "+g.key("extra")+"   "+w("key.6.leave"),Vector2(0.,183.),25,PALE)

