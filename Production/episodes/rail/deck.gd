extends RefCounted
const T=preload("res://episodes/rail/tickets.gd")
# Combat is deterministic within a checkpoint. Discards shuffle only on demand.
const SignalWheel=preload("res://episodes/rail/signal.gd")
const Route=preload("encounters.gd")
const START = ["jab","brace","jab","brace","jab","brace","jab","powder"]
# All gear is earned on the train. Old deck IDs remain legal in saves.
const GIFTS = [
	["stool","table","cloth","fuse","wedge"],
	["heavy","cover","rivet","wind","pad"],
	["spring","shuttle","glass","bash","hook"],
	[],
	["saddle","hook","fuse","heavy","pad"]]
static var DATA = {
	"glare":[T.option("3.overexposed",T.t("quilt")),1,T.option("3.overexposed_effect",T.t("quilt.effect")),"","junk"],
	"jab":[T.option("3.jab",T.t("attack").split(" ")[0]),1,T.t("deal")%5,"","hit"],
	"brace":[T.option("3.brace",T.t("shield")),1,T.t("armour")%5,"","guard"],
	"stool":[T.t("stool"),1,T.t("stool.effect"),T.t("stool.note"),"hit"],
	"table":[T.t("table"),1,T.t("table.effect"),T.t("table.note"),"guard"],
	"cloth":[T.t("cloth"),1,T.t("cloth.effect"),T.t("cloth.note"),"guard"],
	"fuse":[T.t("fuse"),0,T.t("fuse.effect"),T.t("fuse.note"),"link"],
	"heavy":[T.t("heavy"),2,T.t("heavy.effect"),T.t("heavy.note"),"hit"],
	"wedge":[T.t("wedge"),1,T.t("wedge.effect"),T.t("wedge.note"),"link"],
	"powder":[T.t("powder"),1,T.t("powder.effect"),T.t("powder.note"),"hit"],
	"glass":[T.t("glass"),1,T.t("glass.effect"),T.t("glass.note"),"hit"],
	"cover":[T.t("cover"),1,T.t("cover.effect"),T.t("cover.note"),"guard"],
	"pad":[T.t("pad"),1,T.t("pad.effect"),T.t("pad.note"),"guard"],
	"bash":[T.t("bash"),1,T.t("bash.effect"),T.t("bash.note"),"hit"],
	"rivet":[T.t("rivet"),1,T.t("rivet.effect"),T.t("rivet.note"),"hit"],
	"wind":[T.t("wind"),0,T.t("wind.effect"),T.t("wind.note"),"link"],
	"spring":[T.t("spring"),1,T.t("spring.effect"),T.t("spring.note"),"guard"],
	"shuttle":[T.t("shuttle"),1,T.t("shuttle.effect"),T.t("shuttle.note"),"hit"],
	"hook":[T.t("hook"),2,T.t("hook.effect"),T.t("hook.note"),"hit"],
	"saddle":[T.t("saddle"),1,T.t("saddle.effect"),T.t("saddle.note"),"guard"],
	"quilt":[T.t("quilt"),1,T.t("quilt.effect"),T.t("quilt.note"),"junk"]
}
const HP=Route.HP
var sealed:=-1
var seal_next:=false
var changed:=0
var reel:=[]
var double_attack:=false
var deck=START.duplicate()
var hand=[]
var stack=[]
var discard=[]
var enemies=[]
var bot:=0
var turn:=0
var target:=0
var ap:=0
var hp:=10
var armor:=0
var chain:=0
var reflect:=0
var covered:=false
var healed:=false
var found_spare:=false
var easy:=false
var rng:=RandomNumberGenerator.new()
var kept:=""
var moves=[]
var history=[]
var result:=0
var spare_count:=1
var touches:=0
var dealt:=0
var next_ap:=0
var next_guard:=0
var longest:=0
var blocks:=0
var cracked:=false
var dome:=0
var fracture:=0
var inserts:Dictionary={}
var spent:Dictionary={}
var relay:=-1
var breaks:=0
var passes:=0
var last_break:=-1
var last_chain:=-1
var last_stamp:=-1

static func visual(id:String)->String:
	return "quilt" if id=="glare" else "stool" if id=="jab" else "table" if id=="brace" else id

func is_lesson()->bool:
	return bot==0

func category(id:String)->int:
	return SignalWheel.group(DATA[id][4])

# A colour is a relay suit, not a target. Buckler and table even share
# their physical model, but only the latter has a hit on the opponent.
static func aims(id:String)->bool:
	return id in ["jab","stool","powder","heavy","glass","bash","rivet","shuttle","hook","table","cloth","wedge"]

func lamp_for(suit:int)->int:
	if suit<0:return -1
	var fallback:=-1
	for card in deck:
		if not aims(card):continue
		var c:=category(card)
		if c==suit:return c
		if fallback<0 or c==SignalWheel.HIT:fallback=c
	return fallback

func breaks_lamp(id:String,idx:int)->bool:
	if not aims(id) or idx<0 or idx>=enemies.size():return false
	var e:Dictionary=enemies[idx]
	return e.hp>0 and not e.shorted and e.lamp>=0 and (e.lamp==category(id) or Route.can_interrupt(id))

func carries(id:String)->bool:
	return id not in Route.DIRTY and relay>=0 and category(id)!=relay

func sticker(id:String)->int:
	return int(inserts.get(id,-1)) if not spent.has(id) else -1

func extra_ap(id:String)->int:
	return int(carries(id) and category(id)==SignalWheel.FEED)+int(sticker(id)>=0 and sticker(id)%10==SignalWheel.FEED)

func extra_draw(id:String)->int:
	return int(carries(id) and category(id)==SignalWheel.FEED)+SignalWheel.draw_charge(sticker(id))

func imprint(id:String,group:int)->int:
	var item=sticker(id)
	return SignalWheel.value(item) if item>=0 and item%10==group else 0

func cost(id:String)->int:
	return DATA[id][1]

func start(which:int,assist:bool,seed_no:=121,bonuses:Dictionary={}):
	inserts=bonuses.duplicate()
	breaks=0
	passes=0
	moves.clear()
	longest=0
	blocks=0
	cracked=false
	double_attack=false
	dome=0
	fracture=0
	next_ap=0
	next_guard=0
	bot=which
	changed=0
	sealed=-1
	seal_next=false
	reel.clear()
	spare_count=1
	result=0
	turn=0
	ap=0
	hp=10
	armor=0
	target=0
	easy=assist
	kept=""
	history.clear()
	covered=false
	found_spare=false
	rng.seed=seed_no+bot*113
	enemies.clear()
	hand.clear()
	stack.clear()
	discard=deck.duplicate()
	for i in HP[bot].size():enemies.append(Route.initial(bot,i))
	deal()

func deal():
	reel.clear()
	fracture=0
	turn+=1
	spent.clear()
	relay=-1
	last_break=-1
	last_chain=-1
	last_stamp=-1
	ap=3+next_ap
	next_ap=0
	touches=0
	dealt=0
	chain=0
	reflect=0
	healed=false
	if not covered:armor=0
	armor=mini(18,armor+next_guard)
	next_guard=0
	Route.deal(self)
	discard.append_array(hand)
	hand.clear()
	if kept!="":
		hand.append(kept)
		kept=""
	# A real first two-card hand. Both actions have a guaranteed visible
	# effect in either order, and neither alone can end the lesson early.
	var intro_pair:=["jab","brace"] if "jab" in discard and "brace" in discard else ["stool","table"]
	if is_lesson() and turn==1 and intro_pair[0] in discard and intro_pair[1] in discard:
		ap=2
		for card in intro_pair:
			hand.append(card)
			discard.erase(card)
	else:
		draw(4-hand.size())
	if seal_next and hand.size()>1:
		sealed=rng.randi_range(0,hand.size()-1)
	seal_next=false

func draw(n:int):
	for i in n:
		if stack.is_empty():
			stack=discard.duplicate()
			discard.clear()
			for j in range(stack.size()-1,0,-1):
				var k=rng.randi_range(0,j)
				var v=stack[j]
				stack[j]=stack[k]
				stack[k]=v
		if not stack.is_empty():hand.append(stack.pop_back())

func hold(i:int)->bool:
	if (is_lesson() and turn==1) or kept!="" or i>=hand.size() or i<0 or i==sealed or hand[i] in Route.DIRTY:return false
	kept=hand.pop_at(i)
	if i<sealed:sealed-=1
	return true

func next_action(i:int)->String:
	var action:=Route.action(enemies[i],turn+1,turn+1-changed if cracked else 0)
	return T.t("threat")+" "+str(action[1]*action[2])

func aim(i:int):
	if i>=0 and i<enemies.size() and enemies[i].hp>0:target=i

func incoming(i:int,card:="",idx:=-1,_hit_points:=0)->int:
	if card!="" and idx>=0:return forecast(card,idx).hits[i]
	var total:=0
	for n in Route.pulses(self,i):total+=n
	return total

func forecast(id:String,idx:int)->Dictionary:
	# Use a throw-away game state for previews. Even a reflection that kills
	# a multi-shot attacker mid-volley must match the final health meter.
	var q=get_script().new()
	q.bot=bot
	q.easy=easy
	q.enemies=enemies.duplicate(true)
	for k in SCALARS:q.set(k,get(k))
	for k in PILES:q.set(k,get(k).duplicate())
	q.spent=spent.duplicate()
	q.inserts=inserts
	q.rng.state=rng.state
	var selected:=-1
	var impact:=0
	var targeted:=aims(id)
	if id!="" and (not targeted or (idx>=0 and idx<enemies.size() and enemies[idx].hp>0)):
		var i:=hand.find(id)
		if i==sealed:i=hand.find(id,i+1)
		if i>=0:
			if targeted:q.aim(idx)
			if q.play(i) and targeted:
				selected=idx
				impact=enemies[idx].hp-q.enemies[idx].hp
	var guard:int=q.armor
	var parts:=[]
	var hits:=[]
	for i in enemies.size():
		parts.append([])
		hits.append(0)
	q.finish()
	for hit in q.moves:
		var n:int=hit.damage+hit.blocked
		parts[hit.idx].append(n)
		hits[hit.idx]+=n
	return {"target":selected,"impact":impact,"armor":guard,"hits":hits,"parts":parts,"loss":maxi(0,hp-q.hp)}

func pending()->int:
	return forecast("",-1).loss

func _hit(i:int,n:int):
	var e=enemies[i]
	e.hp=maxi(0,e.hp-n)
	Route.after_hit(self,i)

func steady()->bool:
	if bot!=3 or ap<2 or healed or hp>=10 or result!=0:return false
	ap-=2
	hp=mini(10,hp+2)
	healed=true
	return true

func raw_power(id:String,idx:int)->int:
	if not aims(id):return 0
	var jammed:bool=enemies[idx].jam
	var n:=3 if jammed and DATA[id][1]<2 and id not in Route.DIRTY else 0
	n+=imprint(id,SignalWheel.HIT)
	match id:
		"jab":n+=5
		"stool":n+=7 if jammed else 5
		"table":n+=2
		"glass":n+=6
		"heavy":n+=12
		"powder":n+=3+chain*3
		"bash":n+=3+armor
		"rivet","shuttle":n+=3
		"hook":n+=10
	# A relay and an already staggered foe can each double the hit, never quadruple it.
	return n*2 if carries(id) or jammed else n

func power(id:String,idx:int)->int:
	return Route.damage(self,id,idx)

func protection(id:String)->int:
	var amount:=imprint(id,SignalWheel.GUARD)+SignalWheel.buffer_charge(sticker(id))
	match id:
		"brace","table":amount+=5
		"cover","spring":amount+=4
		"pad":amount+=8
		"saddle":amount+=6
	return amount*2 if carries(id) else amount

func outlook(id:String,idx:int)->String:
	var n:=power(id,idx)
	var protection_value:=protection(id)
	var out:String=DATA[id][2] if n==0 and protection_value==0 else (T.t("deal")%n if n>0 else T.t("armour")%protection_value)
	if n>0 and protection_value>0:out+=T.t("add_shield")%protection_value
	if extra_ap(id)>0:out+=T.t("add_ap")%extra_ap(id)
	if extra_draw(id)>0:out+=T.t("draw")%extra_draw(id)
	return out

func play(i:int)->bool:
	if i>=hand.size() or i<0 or i==sealed or result!=0:return false
	var id=hand[i]
	var needed:=cost(id)
	if ap<needed:return false
	var t=target
	var e=enemies[t]
	var bonus:=power(id,target)
	var ap_plus:=extra_ap(id)
	var draw_plus:=extra_draw(id)
	var lamp:=breaks_lamp(id,t)
	fracture=0
	if aims(id):Route.prepare_hit(self,id,t)
	var transfer:=carries(id)
	last_break=-1
	last_chain=-1
	last_stamp=sticker(id)
	hand.remove_at(i)
	if i<sealed:sealed-=1
	ap-=needed
	armor+=protection(id)
	ap+=ap_plus
	if last_stamp>=0:spent[id]=true
	if transfer:
		last_chain=category(id)
		passes+=1
	# Only the card immediately after a break can take this pass.
	relay=-1
	if lamp:
		last_break=target
		breaks+=1
		e.shorted=true
		relay=category(id)
	# Draw while the played card is still out, including when the draw pile
	# has to be rebuilt. An insert cannot draw itself and re-arm in one play.
	draw(draw_plus)
	var drop:=true
	match id:
		"rivet":e.jam=true
		"wind":next_ap+=1
		"spring":reflect+=4
		"shuttle":draw(2)
		"hook":e.loss+=3
		"saddle":next_guard+=2
		"cloth":e.loss+=5
		"fuse":
			ap+=1
			draw(1)
		"wedge":
			e.jam=true
			e.loss+=5
		"glass":
			if e.jam:
				e.loss+=10
				draw(1)
		"cover":
			covered=true
			drop=false
		"pad":
			reflect+=6
		"quilt","glare":
			draw(1)
			drop=false
	if drop:discard.append(id)
	history.append(id)
	armor=mini(armor,18)
	if bonus:
		if e.echo:
			var blocked:=mini(2,armor)
			armor-=blocked
			hp=maxi(0,hp-2+blocked)
		_hit(t,bonus)
		if hp<=0:result=-1
	dealt+=bonus
	if aims(id):touches|=1<<t
	chain+=1
	longest=maxi(longest,chain)
	return true

func finish(wait_second:=false):
	moves.clear()
	reel.clear()
	if result!=0:return
	for i in enemies.size():
		if enemies[i].hp<=0 or enemies[i].stopped:continue
		var series:=Route.pulses(self,i)
		if series.is_empty():series=[0]
		for j in series.size():
			reel.append([i,series[j],j+1==series.size()])
	if wait_second:second_shot()
	else:
		while not reel.is_empty():second_shot()

func second_shot():
	if result!=0:
		reel.clear()
		return
	if reel.is_empty():return
	var frame:Array=reel.pop_front()
	var i:int=frame[0]
	if enemies[i].hp<=0 or enemies[i].stopped:return
	_take_hit(i,frame[1])
	if result==0 and frame[2]:Route.trigger(self,i)

func _take_hit(i:int,n:int):
	var blocked:=mini(n,armor)
	var loss:=n-blocked
	var ret:=(reflect+(5 if covered else 0)) if n>0 and loss==0 else 0
	if n>0 and loss==0:
		blocks+=1
		if covered:
			covered=false
			discard.append("cover")
	armor-=blocked
	hp=maxi(0,hp-loss)
	moves.append({"idx":i,"out":ret,"damage":loss,"blocked":blocked,"name":enemies[i].intent[0]})
	if ret:_hit(i,ret)
	if hp==0:result=-1
	if result!=0:return

# Search one tool still in the bag, returning one hand card to exactly the same draw slot.
# List only bag contents, never the shuffled order. A held card and a trapped quilt stay inaccessible.
func inventory() -> Array:
	var a:=[]
	for place in ["hand","stack","discard"]:
		var objects:Array=get(place).duplicate()
		if place=="stack":objects.sort()
		for i in objects.size():
			a.append([objects[i],place,i])
	if not kept.is_empty():a.append([kept,"kept",-1])
	if covered:a.append(["cover","rig",-1])
	return a

func exchange(which:String,i:int)->bool:
	if is_lesson() and turn==1:return false
	if found_spare or i<0 or i>=hand.size() or i==sealed or hand[i] in Route.DIRTY or result!=0:return false
	if which in Route.DIRTY or hand[i]==which:return false
	var slot:=stack.find(which)
	if slot<0:return false
	stack[slot]=hand[i]
	hand[i]=which
	spare_count-=1
	found_spare=spare_count<=0
	return true


const SCALARS=["sealed","seal_next","changed","turn","target","ap","hp","armor","chain","reflect","covered","healed",
	"found_spare","kept","spare_count","touches","dealt","next_ap","next_guard",
	"longest","blocks","cracked","double_attack","relay","breaks","passes","dome"]
const PILES=["hand","discard","stack","history"]

func pack_turn()->Dictionary:
	var out={"stage":bot,"rng":str(rng.state),"actors":[],"spent":spent.duplicate()}
	for id in SCALARS:out[id]=get(id)
	for id in PILES:out[id]=get(id).duplicate()
	for m in enemies:
		out.actors.append([m.hp,m.jam,m.loss,m.intent[0],m.intent[1],m.lamp,m.charge,m.shorted,m.intent[2],m.plate,m.timer,m.echo,m.stopped,m.open,m.boost])
	return out

func resume_turn(data:Dictionary)->bool:
	if data.get("stage",-1)!=bot:return false
	if not (data.get("actors") is Array) or data.actors.size()!=enemies.size():return false
	if not str(data.get("rng","")).is_valid_int() or not (data.get("spent") is Dictionary):return false
	for id in SCALARS:
		if not data.has(id):return false
		if typeof(get(id))==TYPE_INT and typeof(data[id]) not in [TYPE_FLOAT,TYPE_INT]:return false
	if int(data.hp)<1 or int(data.hp)>10 or int(data.target)<0 or int(data.target)>=enemies.size():return false
	if int(data.turn)<1 or (data.kept!="" and not DATA.has(data.kept)):return false
	for id in PILES:
		if not (data.get(id) is Array):return false
		for obj in data[id]:
			if not DATA.has(obj):return false
	for row in data.actors:
		if not (row is Array) or row.size()!=15:return false
		if int(row[5])< -1 or int(row[5])>2:return false
	if int(data.actors[int(data.target)][0])<=0:return false
	for id in SCALARS:
		var val=data[id]
		set(id,int(val) if typeof(get(id))==TYPE_INT else val)
	for id in PILES:set(id,data[id].duplicate())
	for i in enemies.size():
		var row:Array=data.actors[i]
		var unit:Dictionary=enemies[i]
		unit.hp=int(row[0])
		unit.jam=row[1]
		unit.loss=int(row[2])
		unit.intent=[row[3],int(row[4]),int(row[8])]
		unit.plate=int(row[9])
		unit.timer=int(row[10])
		unit.echo=bool(row[11])
		unit.stopped=bool(row[12])
		unit.open=bool(row[13])
		unit.boost=int(row[14])
		unit.lamp=lamp_for(int(row[5]))
		unit.charge=int(row[6])
		unit.shorted=row[7]
	rng.state=int(data.rng)
	spent=data.spent.duplicate()
	return true
