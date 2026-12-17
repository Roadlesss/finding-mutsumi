extends RefCounted
# The encounter ID is serialized. 3 remains the roof so pre-CI games can resume.
const T=preload("tickets.gd")
const ROLES=[["patrol"],["guard","drone"],["burst","bell"],["sovereign","wing_l","wing_r"],["tower","orb","orb"]]
const HP=[[15],[25,11],[31,16],[72,14,16],[32,20,6]]
const ACTIVE=[0,1,2,4,3]
const DIRTY=["quilt","glare"]

static func initial(bot:int,i:int)->Dictionary:
	var key:String=ROLES[bot][i]
	var hp:int=HP[bot][i]
	var joker:=bot==4 and i==2
	var tag:="joker" if joker else key
	return {"role":key,"joker":joker,"name":T.BOOK.text("3.enemy."+tag),"hp":hp,"max":hp,
		"jam":false,"loss":0,"intent":["prepare",0,1],"plate":0,"timer":0,"echo":false,
		"lamp":0,"charge":0,"shorted":false,"stopped":false,"open":false,"boost":0}

# [move key, damage per pulse, number of pulses].
static func action(e:Dictionary,n:int,phase_turn:int)->Array:
	match e.role:
		"patrol":return [["light",3,1],["prepare",0,1],["heavy",5,1]][(n-1)%3]
		"guard":return ["light" if n%3 else "heavy",3 if n%3 else 5,1]
		"drone":return ["boost" if n%2 else "glare",0,1]
		"burst":return ["barrage",2 if n%2 else 3,3 if n%2 else 2]
		"bell":return ["echo" if n%2 else "repair",0,1]
		"tower":return ["puppet" if n%2 else "heavy",2 if n%2 else 4,1]
		"orb":
			if e.joker:return ["jest",2,1]
			return ["burst",8,1] if e.timer==1 else ["countdown",0,1]
		"wing_l":return ["shield",0,1]
		"wing_r":return ["prepare",0,1] if n%2 else ["heavy",6,1]
		"sovereign":
			if phase_turn>0:return [["sweep",2,3],["seal",3,1],["final",12,1]][(phase_turn-1)%3]
			return ["wing" if n%2 else "light",2 if n%2 else 3,1]
	return ["prepare",0,1]

static func deal(d):
	d.dome=0
	d.sealed=-1
	d.double_attack=false
	var tether:bool=d.bot==4 and d.enemies[0].hp>0 and not d.enemies[0].stopped and not d.enemies[0].jam
	for i in d.enemies.size():
		var e:Dictionary=d.enemies[i]
		var interrupted:bool=e.stopped and e.intent[0]=="prepare"
		e.loss=0
		e.jam=false
		e.stopped=interrupted
		e.shorted=false
		e.echo=e.role=="bell" and d.turn%2==1
		e.lamp=posmod(d.turn-1+d.bot+i,3)
		e.charge=e.boost
		e.boost=0
		if e.role=="patrol":e.lamp=0
		if e.role=="guard":e.plate=mini(12,e.plate+6)
		if e.role=="orb":
			if e.joker:
				# Once severed, a cut string cannot catch again in later rounds.
				if e.hp<=0 and tether and not e.open:e.hp=e.max
				elif e.hp<=0:e.open=true
			elif e.hp>0:e.timer=3 if e.timer<=1 else e.timer-1
			else:e.timer=0
		e.intent=action(e,d.turn,d.turn-d.changed if d.cracked else 0)
		if e.role=="drone" and d.enemies[0].hp==0:e.intent=["light",2,1]
		if e.role=="bell" and d.enemies[0].hp==0 and d.turn%2==0:e.intent=["heavy",3,1]
		if e.intent[0]=="final":e.lamp=0
		e.lamp=d.lamp_for(e.lamp)
		if e.role=="tower" and e.hp>0:d.dome=4
		if e.intent[2]>1:d.double_attack=true
	if d.target<0 or d.target>=d.enemies.size() or d.enemies[d.target].hp<=0:
		for i in d.enemies.size():
			if d.enemies[i].hp>0:
				d.target=i
				break

static func can_interrupt(id:String)->bool:
	return id in ["wedge","rivet","hook"]

static func strips(d,id:String,i:int)->bool:
	return d.breaks_lamp(id,i) or can_interrupt(id) or id=="heavy"

static func open_film(d,id:String)->bool:
	return d.dome>0 and d.aims(id) and (can_interrupt(id) or d.chain>=2)

static func would_stop(d,id:String,i:int)->bool:
	if not d.aims(id):return false
	var e:Dictionary=d.enemies[i]
	if e.intent[0]=="prepare" or (e.intent[0]=="heavy" and e.role in ["patrol","wing_r"]):return d.breaks_lamp(id,i) or can_interrupt(id)
	if e.role in ["guard","burst","patrol","wing_r"]:return false
	if e.role=="tower":return open_film(d,id)
	if e.role=="bell":return can_interrupt(id) or (d.category(id)==2 and id not in DIRTY)
	if e.role=="sovereign" and e.intent[0]=="final":return d.breaks_lamp(id,i) or can_interrupt(id)
	if e.role=="orb":return not e.joker and (can_interrupt(id) or (d.chain>=2 and id not in DIRTY))
	if e.role=="sovereign" and e.intent[0] not in ["final","seal"]:return false
	return can_interrupt(id) or d.breaks_lamp(id,i)

static func damage(d,id:String,i:int)->int:
	if not d.aims(id):return 0
	var e:Dictionary=d.enemies[i]
	var force:int=d.raw_power(id,i)
	if e.role=="tower" and d.dome>0 and not open_film(d,id):return maxi(0,force-d.dome)
	if e.role=="sovereign":
		if not e.open and not d.cracked:force=mini(1,force)
		elif e.open and not d.cracked:force*=2
	if not strips(d,id,i):force=maxi(0,force-e.plate)
	return force

static func prepare_hit(d,id:String,i:int):
	var e:Dictionary=d.enemies[i]
	var breach:=strips(d,id,i)
	var n:int=d.raw_power(id,i)
	d.fracture=e.plate if breach else mini(n,e.plate)
	e.plate-=d.fracture
	if would_stop(d,id,i):e.stopped=true
	if e.role=="tower" and open_film(d,id):
		d.fracture+=d.dome
		d.dome=0
	if e.stopped:
		if e.role=="orb":e.timer=0
		e.echo=false
		e.charge=0
	if d.breaks_lamp(id,i):e.charge=0

static func after_hit(d,i:int):
	var e:Dictionary=d.enemies[i]
	if e.hp<=0:
		e.timer=0
		e.echo=false
	if d.bot==3:
		var core:Dictionary=d.enemies[0]
		if not core.open and (d.enemies[1].hp<=0 or d.enemies[2].hp<=0):
			core.open=true
			core.plate=0
		if core.hp*2<=core.max and not d.cracked:
			d.cracked=true
			d.changed=d.turn
			for j in [1,2]:d.enemies[j].hp=0
			core.plate=0
			core.open=true
			core.stopped=true # the transition never replaces the telegraphed attack
	if d.bot==4 and d.enemies[0].hp==0:
		d.dome=0
		d.enemies[2].hp=0
	if d.bot==3 and d.enemies[0].hp==0:
		for u in d.enemies:u.hp=0
	if d.enemies[d.target].hp<=0:
		for j in d.enemies.size():
			if d.enemies[j].hp>0:
				d.target=j
				return
		d.result=1

static func pulses(d,i:int)->Array:
	var e:Dictionary=d.enemies[i]
	if e.hp<=0 or e.stopped:return []
	var amount:int=e.intent[1]+e.charge
	var count:int=e.intent[2]
	if amount<=0:return []
	var first:=maxi(0,amount-e.loss)
	var rest:=amount
	if d.easy:
		first=maxi(0,first-2)
		rest=maxi(0,rest-1)
	var shots:=[first]
	for k in range(1,count):shots.append(rest)
	return shots

static func trigger(d,i:int):
	var e:Dictionary=d.enemies[i]
	if e.hp<=0 or e.stopped:return
	var lead:Dictionary=d.enemies[0]
	match e.intent[0]:
		"boost":
			if lead.hp>0:lead.boost=2
			else:e.boost=2
		"repair":
			if lead.hp>0:lead.hp=mini(lead.max,lead.hp+4)
		"shield":
			if not lead.open:lead.plate=mini(12,lead.plate+6)
			d.seal_next=true
		"glare":d.discard.append("glare")
		"seal":d.seal_next=true
		"burst":
			# A struck clock remains in play; a destroyed clock never respawns.
			e.timer=0
			for other in d.enemies:
				if other.hp>0:other.plate=mini(12,other.plate+4)
