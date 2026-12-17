extends RefCounted
# Deterministic QA. Rank legal plays by the published card previews.
# Identical player input works with a replay host, a raw deck and the full campaign.
static func choose(d,aggressive:=false)->Array:
	var best:=[]
	var score:=-1.
	if d.bot==3 and d.hp<10 and d.ap>=2 and not d.healed and d.pending()==0 and (d.hp<=6 or not aggressive):
		if d.enemies[0].hp>7:return ["heal",0,0]
	for j in d.enemies.size():
		if d.enemies[j].hp<=0:continue
		for i in d.hand.size():
			var card:String=d.hand[i]
			if d.cost(card)>d.ap:continue
			var out:int=d.power(card,j)
			var points:=float(mini(d.enemies[j].hp,out))
			var block:int=d.protection(card)
			var total:=0
			for k in d.enemies.size():total+=d.incoming(k,card,j,out)
			var lose:=maxi(0,total-mini(18,d.armor+block))
			var counter:=0
			if card=="spring" and total>0 and lose==0:counter=4
			if card=="pad" and total>0 and lose==0:counter=6
			if card=="cover" and total>0 and lose==0:counter=5
			points+=float(counter)*(2. if d.double_attack else 1.)
			points+=float(d.pending()-lose)*(3.72 if aggressive and d.hp>=6 else 6.18)
			if d.breaks_lamp(card,j):points+=3.44 if not d.dome else 8.
			if out>=d.enemies[j].hp:points+=10.
			if card=="fuse":points+=13.
			if card=="cover":points+=3.7
			if card=="shuttle":points+=6.
			if card in ["rivet","wedge"] and not d.enemies[j].jam:points+=6.7
			if card=="powder" and d.ap>=2 and d.hand.size()>1:points-=2.1
			if card=="heavy" and d.ap>=2:points-=3.5
			if card=="cloth" and d.incoming(j)<=0:points-=2.
			if d.extra_ap(card)>0:points+=8.
			if points>score:
				best=["card",i,j]
				score=points
	if best.is_empty():
		if d.bot==3 and d.hp<10 and d.ap>=2 and not d.healed:return ["heal",0,0]
		return ["pass",0,0]
	return best

static func drive(g):
	if g.cooldown>0. or g.d.result!=0:return
	var next:=choose(g.d)
	if next[0]=="card":
		if next[2]!=g.d.target:g.command("enemy"+str(next[2]))
		g.command("p"+str(next[1]))
	else:g.command(next[0])

