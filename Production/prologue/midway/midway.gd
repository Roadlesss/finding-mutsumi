extends RefCounted
const GLASS=preload("glass.gd")
const LIMIT:=30.
const HULL:=63
const CAP:=99999
const MARKS:=[99990,88880,1200]
var endless:=false
var round_endless:=false
var wave:=1
var total_time:=.0
var wave_grazes:=0
var best_at_start:=0
var next_rank:=3
var flare:=.0
var wing:=.0
var select_age:=.0
var selecting:=false
func personal()->int:
	return clampi(int(g.flags.get("midway_best",0)),0,CAP)
func rank_for(value:int)->int:
	for pos in MARKS.size():
		if value>MARKS[pos]:return pos
	return MARKS.size()
func standing()->int:
	return rank_for(maxi(best,points))
func choose():
	if mode==1:return
	endless=not endless
	select_age=2.04
	g.sfx("cab_mode")
	face.paint(self,.0)
func _rank():
	var row:=standing()
	if row<next_rank:
		flare=1.
		g.sfx("cab_rank")
		next_rank=row
func _music(choice:String=""):
	if g.sounds:g.sounds.arcade_track(choice)
func difficulty()->float:
	return minf(1.,float(wave-1)*.127) if round_endless else .0
func flight_rate()->float:
	return 1.+difficulty()*.316
func resume_music():
	_music("cab_flight" if wave%2==1 else "cab_rush")
const MIN_X:=14.
const MAX_X:=301.
const MIN_Y:=33.
const MAX_Y:=205.
var g
var cabinet:Node3D
var face=GLASS.new()
var mode:=0
var best:=0
var points:=0:
	set(value):points=clampi(value,0,CAP)
var won:=false
var life:=.0
var time:=.0
var outcome_age:=.0
var pilot:=Vector2(54.,121.)
var motion:=Vector2.ZERO
var velocity:=Vector2.ZERO
var craft:=[]
var sparks:=[]
var bolts:=[]
var pulses:=[]
var trinkets:=[]
var parts:=[]
var shooting:=false
var delay:=.0
var muzzle:=.0
var bloom:=.0
var pump:=false
var damaged:=.0
var grace:=.0
var lives:=4
var count:=0
var chain:=0
var next:=.0
var index:=0
var power:=.0
var chain_life:=.0
var convoy:=.0
var fan:=.0
var boss
var phase:=0
var cleared:=false
var sound_timer:=.0
var sweep_at:=.0
var sweep_line:=.0
var sweep_delay:=.0
var sweep_ready:=false
var sweep_now:=false
var grazes:=0
var shots:=0
var drops:=0
var hull_broken:=0
var prev_axis:=Vector2.ZERO
var preview:=[]
var rolls:=RandomNumberGenerator.new()
var fire_held:={}
func setup(owner,parent:Node3D):
	g=owner
	cabinet=parent
	best=personal()
	face.install(cabinet,self)
	show_demo()
	face.paint(self,.0)
func _clear():
	wave=1
	total_time=.0
	wave_grazes=0
	flare=.0
	wing=.0
	best_at_start=best
	next_rank=rank_for(best)
	time=.0
	outcome_age=.0
	phase=0
	points=0
	chain=0
	chain_life=.0
	pump=false
	bloom=.0
	muzzle=.0
	damaged=.0
	count=0
	lives=4
	grace=.0
	power=.0
	boss=null
	sweep_ready=false
	sweep_now=false
	sweep_delay=.0
	cleared=false
	convoy=.0
	fan=.0
	grazes=0
	drops=0
	shots=0
	hull_broken=0
	won=false
	pilot=Vector2(54.,121.)
	velocity=Vector2.ZERO
	motion=Vector2.ZERO
	prev_axis=Vector2.ZERO
	next=.541
	index=0
	sound_timer=.0
	delay=.0
	shooting=false
	fire_held.clear()
	rolls.seed=938101
	for pool in [craft,sparks,bolts,pulses,trinkets,parts]:pool.clear()
func show_demo():
	_clear()
	mode=0
	preview=[]
	for i in range(7):preview.append(Vector2(188.+19.*(i%4),56.+36.*(i%3)))
func credit():
	_clear()
	mode=0
	bloom=1.
	face.paint(self,.0)
func start():
	_clear()
	round_endless=endless
	resume_music()
	mode=1
	face.paint(self,.0)
func attract(dt:float):
	select_age=maxf(.0,select_age-dt)
	if mode!=0:return
	life+=dt
	time+=dt
	var t:=time
	pilot=Vector2(56.+13.*sin(t*1.72),68.+24.*sin(t*2.61))
	muzzle=.49+.49*sin(t*17.)
	bloom=maxf(.0,bloom-dt*1.266)
	for i in preview.size():
		var x:=316.-fposmod(39.*t+i*19.,164.)
		preview[i]=Vector2(x,75.+25.*sin(t*1.45+.77*i))
	face.paint(self,dt)
func handle(e:InputEvent):
	for tag in ["action","jump"]:
		if e.is_action_pressed(tag):
			fire_held[tag]=true
			if delay<.04:delay=.0
			pump=true
			shooting=true
		elif e.is_action_released(tag):
			fire_held.erase(tag)
			shooting=not fire_held.is_empty()
func step(dt:float):
	life+=dt
	sound_timer=maxf(.0,sound_timer-dt)
	if mode==2:
		outcome_age+=dt
		_particles(dt)
		bloom=maxf(.0,bloom-dt*1.89)
		damaged=maxf(.0,damaged-dt*2.75)
		face.paint(self,dt)
		return
	time=minf(LIMIT,time+dt)
	total_time+=dt
	flare=maxf(.0,flare-dt*1.23)
	wing=maxf(.0,wing-dt*.91)
	bloom=maxf(.0,bloom-dt*3.05)
	muzzle=maxf(.0,muzzle-dt*14.)
	damaged=maxf(.0,damaged-dt*3.04)
	grace=maxf(.0,grace-dt)
	power=maxf(.0,power-dt)
	chain_life=maxf(.0,chain_life-dt)
	if chain_life<=0:chain=0
	_move(dt)
	_deploy()
	_fleet(dt)
	_exchange(dt)
	_harvest(dt)
	_particles(dt)
	if lives<=0:_finish()
	elif time>=LIMIT-.0001:
		if round_endless:_advance()
		else:_finish()
	_rank()
	face.paint(self,dt)
# No additional credit, score reset or new life pool at the end of a wave.
# Breaking the flagship earns one repair and a chain-safe route into the next sky.
func _advance():
	if cleared:
		points+=280*lives+(grazes-wave_grazes)*5+220*mini(wave,8)
		lives=mini(4,lives+1)
		power=maxf(power,3.18)
		chain_life=maxf(chain_life,2.2)
		g.sfx("cab_jump")
	else:
		chain=0
		chain_life=.0
		g.sfx("cab_alarm")
	wave+=1
	wave_grazes=grazes
	time=.0
	phase=0
	index=0
	hull_broken=0
	next=.76
	convoy=.0
	fan=.0
	boss=null
	sweep_ready=false
	sweep_now=false
	sweep_delay=.0
	cleared=false
	wing=1.
	grace=maxf(.84,grace)
	for pool in [craft,bolts,pulses,trinkets,parts]:pool.clear()
	resume_music()
func _finish():
	_music()
	won=cleared and lives>0 and not round_endless
	if won:points+=280*lives+grazes*5
	best=maxi(best,points)
	mode=2
	outcome_age=.0
	motion=Vector2.ZERO
	fire_held.clear()
	shooting=false
	bloom=1.
	g.sfx("cab_win" if won else "cab_lose")
func _move(dt:float):
	var wish:=Input.get_vector("left","right","forward","back")
	motion=wish
	velocity=velocity.move_toward(wish*133.,dt*1009.)
	pilot+=velocity*dt
	pilot.x=clampf(pilot.x,MIN_X,MAX_X)
	pilot.y=clampf(pilot.y,MIN_Y,MAX_Y)
	delay-=dt
	shooting=not fire_held.is_empty() or Input.is_action_pressed("jump") or Input.is_action_pressed("action")
	if (shooting or pump) and delay<=.0:
		pump=false
		delay=.086
		muzzle=1.
		shots+=1
		bolts.append([pilot+Vector2(8.,0.),Vector2(356.,.0),false])
		if power>.0:
			for side in [-1.,1.]:
				bolts.append([pilot+Vector2(3.,side*3.),Vector2(312.,34.*side),true])
		if shots%2==1:_sound("cab_fire",.082)
	prev_axis=wish
func _deploy():
	if cleared:
		if time>=convoy and time<29.74:
			fan+=.51
			var center:=116.+58.*sin(fan)
			_drop(Vector2(299.,center),true)
			convoy=time+.228
		return
	if time<next:return
	var level:=0 if time<6.32 else 1 if time<12.11 else 2 if time<18.334 else 3
	if level>phase:
		phase=level
		index=0
	if phase==3:
		if boss==null:
			for q in craft:q.v=Vector2(-141.,q.v.y)
			boss=_arrive(4,366.,116.,0)
			sweep_at=20.856
			parts=[
				{"side":-1.,"hp":9,"heat":.0,"p":Vector2(384.,94.)},
				{"side":1.,"hp":9,"heat":.0,"p":Vector2(384.,138.)}]
			next=LIMIT+2.
			_music("cab_boss")
			g.sfx("cab_entry")
		return
	match phase:
		0:
			var lane:float=75.+((index+wave-1)%3)*44.
			for i in 3:_arrive(1,333.+i*25.,lane,i+index)
			next+=1.544-difficulty()*.314
		1:
			for i in 2:_arrive(2,332.+27.*i,78.+i*74.,index*2+i)
			if index%2:_arrive(1,389.,121.,index)
			next+=1.328-difficulty()*.248
		2:
			var y:=148. if (index+wave-1)%2 else 73.
			_arrive(3,328.,y,index+1)
			for i in 2:_arrive(1,353.+i*29.,224.-y,index+i)
			next+=1.534-difficulty()*.265
	index+=1
func _arrive(kind:int,x:float,y:float,seed_id:int):
	var q={
		"k":kind,"slot":seed_id+(wave-1)*3,"p":Vector2(x,y),"level":y,"v":Vector2([-44.,-67.,-53.,-49.,.0][kind],.0),
		"age":.0,"reload":.945+.193*(seed_id%3),"hp":[0,2,3,6,HULL][kind],
		"heat":.0,"r":[0.,7.4,8.62,10.3,23.][kind],"alive":true}
	if wave>1:
		q.v*=flight_rate()
		if kind==4:q.hp+=mini(14,(wave-1)*2)
		if kind==3 and wave%3==0:q.hp+=1
	craft.append(q)
	return q
func _fleet(dt:float):
	for q in craft:
		if not q.alive:continue
		q.age+=dt
		q.heat=maxf(.0,q.heat-dt*6.12)
		if q.k==4:
			_dreadnought(q,dt)
			continue
		var i:float=q.slot
		q.p+=q.v*dt
		match q.k:
			1:q.p.y=q.level+18.*sin(q.age*2.71+.729*i)
			2:q.p.y=q.level+31.*sin(q.age*2.097+i*3.1)
			3:q.p.y=q.level+37.*cos(q.age*1.828+i*2.1)
		q.reload-=dt*(1.+.193*difficulty())
		if q.reload<=0. and q.p.x<300. and q.p.x>45.:
			var ray:Vector2=(pilot-q.p).normalized()
			if ray.x>-.54:ray=Vector2.LEFT
			match q.k:
				1:
					_orb(q.p,ray*69.,false)
					q.reload=2.26
				2:
					for j in [-1.,0.,1.]:_orb(q.p,ray.rotated(j*.271)*75.,true)
					q.reload=1.83
				3:
					for j in range(10):_orb(q.p,Vector2.from_angle(TAU*j/10.+.217+(wave-1)*.294)*65.,false)
					q.reload=1.629
		if q.p.x< -23.:q.alive=false
func _dreadnought(q,dt:float):
	var u:=smoothstep(.0,1.379,q.age)
	q.p.x=lerpf(366.,257.,u)+7.*sin(q.age*1.522)
	q.p.y=117.+u*46.*sin(q.age*(1.216+.184*difficulty())+(wave-1)*1.26)
	for p in parts:
		p.p=q.p+Vector2(-13.+sin(q.age*1.871)*12.,p.side*(33.+cos(q.age*2.1)*7.))
		p.heat=maxf(0.,p.heat-dt*8.)
	q.reload-=dt*(1.+.193*difficulty())
	if q.reload<=.0 and u>.793:
		var ray:Vector2=(pilot-q.p).normalized()
		if ray.x>-.42:ray=Vector2.LEFT
		for j in range(-2,3):_orb(q.p-Vector2(17.,.0),ray.rotated(j*.219)*86.,true)
		for p in parts:
			if p.hp>0:_orb(p.p,Vector2(-93.,p.side*23.*sin(q.age*2.667)),false)
		q.reload=.747 if q.hp<27 else .927
	if time>=sweep_at and not sweep_ready:
		sweep_delay=.972-.153*difficulty()
		sweep_line=pilot.y
		sweep_ready=true
		sweep_now=false
		g.sfx("cab_alarm")
	if sweep_ready:
		sweep_delay-=dt
		sweep_now=sweep_delay<.0
		if sweep_now and absf(pilot.y-sweep_line)<5.9:_hit()
		if sweep_delay<-.31:
			sweep_ready=false
			sweep_now=false
			sweep_at+=2.847-.427*difficulty()
func _orb(p:Vector2,v:Vector2,hot:bool):
	pulses.append([p,v*(1.+.226*difficulty()),hot,false])
func _hit():
	if grace>.0:return
	lives-=1
	grace=1.79
	power=maxf(.0,power-2.)
	damaged=1.
	chain=0
	chain_life=.0
	g.sfx("cab_hit")
	_burst(pilot,Color("ff5756"),17)
	for p in pulses:
		if pilot.distance_squared_to(p[0])<74.*74.:p[0].x=-117.
func _exchange(dt:float):
	for b in bolts:
		b[0]+=b[1]*dt
		var p:Vector2=b[0]
		if p.x>332.:continue
		if not parts.is_empty() and not cleared:
			for n in parts:
				if n.hp<=0 or p.distance_squared_to(n.p)>94.:continue
				n.hp-=1
				n.heat=1.
				b[0].x=344.
				if n.hp==0:
					hull_broken+=1
					points+=521
					_burst(n.p,Color("fed269"),25)
					_drop(n.p)
					g.sfx("cab_plate")
				break
		if b[0].x>332.:continue
		for q in craft:
			if not q.alive or p.distance_squared_to(q.p)>(q.r+2.)*(q.r+2.):continue
			if q.k==4 and b[2] and hull_broken<2 and absf(p.y-q.p.y)>7.:
				_burst(p,Color("65b4e1"),2)
				b[0].x=348.
				break
			q.hp-=1
			q.heat=.881
			b[0].x=348.
			_burst(p,Color("8dfcf9"),3)
			if q.hp<=0:_destroy(q)
			break
	for q in craft:
		if q.alive and q.p.distance_squared_to(pilot)<pow(q.r+1.61,2.):_hit()
	for p in pulses:
		p[0]+=p[1]*dt
		var d:=pilot.distance_squared_to(p[0])
		if d<(23. if p[2] else 18.) and grace<=.0:_hit()
		elif d<118. and not p[3] and grace<=.0:
			p[3]=true
			points+=17
			grazes+=1
			_burst(p[0],Color("ffe5a4"),3)
	craft=craft.filter(func(q):return q.alive)
	bolts=bolts.filter(func(b):return b[0].x<332. and b[0].y>11. and b[0].y<226.)
	pulses=pulses.filter(func(b):return b[0].x> -5. and b[0].x<339. and b[0].y>12. and b[0].y<225.)
func _destroy(q):
	q.alive=false
	count+=1
	chain=mini(chain+1,15)
	chain_life=2.03
	points+=int([0,92,151,238,2360][q.k])*(1+floori(chain/5.))
	var major:bool=q.k==4
	if major:
		cleared=true
		convoy=time+.267
		sweep_ready=false
		sweep_now=false
		for n in parts:
			if n.hp>0:points+=100
		for p in pulses:_burst(p[0],Color("ffe8c1"),2)
		pulses.clear()
		bloom=1.
		g.sfx("cab_burst")
		for i in 9:_drop(q.p+Vector2(rolls.randf_range(-23.,41.),rolls.randf_range(-66.,66.)),true)
	else:
		if count%3==1 or q.k==3:_drop(q.p)
		_sound("cab_pop",.079)
	_burst(q.p,Color("ffad55"),61 if major else 14)
func _drop(pos:Vector2,bonus:=false):
	trinkets.append([pos,rolls.randf_range(0.,TAU),bonus])
func _harvest(dt:float):
	for item in trinkets:
		item[1]+=dt*3.
		item[0]+=Vector2(-126. if item[2] else -73.,17.*sin(item[1]))*dt
		var d:=pilot.distance_squared_to(item[0])
		if d<1222.:item[0]=item[0].move_toward(pilot,dt*96.)
		if d<158.:
			points+=179 if item[2] else 71
			if not item[2]:power=6.171
			drops+=1
			item[0].x=-100.
			_burst(pilot,Color("6fecc6"),11)
			_sound("cab_prize",.109)
	trinkets=trinkets.filter(func(v):return v[0].x> -8.)
func _burst(p:Vector2,c:Color,n:int):
	for i in n:
		var ray:=Vector2.from_angle(rolls.randf_range(.0,TAU))
		sparks.append([p,ray*rolls.randf_range(27.,107.),c,rolls.randf_range(.16,.48)])
func _particles(dt:float):
	for s in sparks:
		s[0]+=s[1]*dt
		s[1]*=maxf(.0,1.-dt*3.)
		s[3]-=dt
	sparks=sparks.filter(func(s):return s[3]>.0)
func _sound(key:String,t:float):
	if sound_timer>.0:return
	sound_timer=t
	g.sfx(key)

