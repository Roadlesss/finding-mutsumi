extends RefCounted
# Chartered route used by the memory-only integration run. Drives only the
# configured buttons and movement axes; all interactions remain the real ones.
var path:=[
	["look",.97,"chart"],
	["at",31.,34.,.0,"quays"],
	["at",31.37,24.,.0,"marina"],
	["tap","extra"],
	["aim"],
	["hold"],
	["bite"],
	["land"],
	["look",1.04,"fish"],
	["tap","photo"],
	["look",.529,"lens"],
	["tap","extra"],
	["at",31.,.0,.0,"domes"],
	["at",24.15,.0,.0,"wheel"],
	["tap","action"],
	["look",1.142,"hoist"],
	["at",13.22,.0,.0,"lock"],
	["at",.0,.0,.0,"canal"],
	["at",.0,-14.18,.0,"arch"],
	["tap","extra"],
	["look",1.05,"plunge"],
	["at",.0,-15.2,-7.53,"deep"],
	["look",.42,"vent"],
	["at",.0,-24.41,-8.321,"roots"],
	["at",-4.22,-30.,-10.953,"wreck"],
	["at",-4.16,-37.13,-11.531,"saloon"],
	["at",.282,-37.16,-11.517,"roll"],
	["look",.981,"cabin"],
	["tap","photo"],
	["look",.529,"proof"],
	["at",13.17,-37.,-11.957,"vent2"],
	["at",13.15,-37.,.0,"sunrise"],
	["at",-32.,-37.,.0,"north"],
	["at",-32.,-24.71,.0,"tower"],
	["at",-33.32,-17.63,.0,"toll"],
	["at",-29.,.0,.0,"pilings"],
	["at",-24.121,.0,.0,"sluice"],
	["tap","extra"],
	["look",1.01,"dawn"],
	["at",.0,.0,.0,"inner"],
	["at",.0,36.,.0,"berth"],
	["tap","extra"],
	["end"]
]
var phase:=0
var t:=.0
var winding:=true
var launched:=false
var complete:=false
var caught:=false
var dived:=false
var when:=.0
func turn(p,dt:float):
	var s=p.g.port
	if not s.active:
		if launched:
			complete=true
			p.verify(s.channels==7 and s.tokens==7 and s.fish_log==1,"two outer releases, the bell, the ship's reel and the catch")
			p.verify(not p.movie or (p.book.has_mark("album:08-1") and p.book.has_mark("album:08-2")),"player photographs")
			print("HARBOUR ",s.channels," ",s.tokens," ",s.fish_log," ",snappedf(when,.01))
			return
		if not s.near(p.g):
			p.walk(s.STEPS-p.g.station_pos)
			p.capture("board")
		else:
			p.capture("sub")
			p.tap0("extra")
			launched=true
		return
	if p.failures>0:return
	when+=dt
	t+=dt
	var task:Array=path[phase]
	var done:=false
	if t>28.:
		p.verify(false,"stalled "+str([task,s.boat,s.angling,s.strain]))
		return
	match task[0]:
		"tap":
			p.tap0(task[1])
			done=true
		"end":
			pass
		"look":
			if phase==0:
				p.ask("lens")
				if t<.134:p.capture("entrance")
			done=t>task[1]
		"at":
			var delta:=Vector3(task[1],task[3],task[2])-s.boat as Vector3
			var within:=.74 if absf(task[2]+24.41)>.1 else 1.21
			if delta.length()<within:done=true
			else:
				var v:Vector3=s.current_speed
				delta.x-=v.x*absf(v.x)*.025
				delta.z-=v.z*absf(v.z)*.025
				delta.y-=v.y*.213
				if absf(delta.x)>.243:p.ask("right" if delta.x>.0 else "left")
				if absf(delta.z)>.243:p.ask("back" if delta.z>.0 else "forward")
				if absf(delta.y)>.225:p.ask("jump" if delta.y>.0 else "crouch")
			if s.depth_view:dived=true
			if phase==1 and t>1.216:p.capture("mews")
		"aim":
			if t>.919:
				p.capture("rod")
				p.ask("action")
				done=true
		"hold":
			if t<.083:p.ask("action")
			else:done=true
		"bite":
			if s.angling==s.Rod.CAST and s.fishing_timer>.269:p.capture("cast")
			if s.angling==s.Rod.WAIT and s.fishing_timer>1.:p.capture("wait")
			if s.angling==s.Rod.STRIKE and s.fishing_timer>.263:
				p.capture("strike")
				if s.fishing_timer>.366:
					p.tap0("action")
					done=true
		"land":
			if s.strain>.74:winding=false
			elif s.strain<.35:winding=true
			if winding:p.ask("action")
			if absf(s.bank_left)>.591:p.ask("right" if s.bank_left<.0 else "left")
			if s.strain>.686:p.capture("haul")
			if s.give<4.35:p.capture("pull")
			if s.angling==s.Rod.PHOTO:
				p.capture("land")
				caught=true
				done=true
	if done:
		if task.size()>2:p.capture(task[-1])
		phase+=1
		t=.0
