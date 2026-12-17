extends "res://episodes/rail/verify.gd"
# Run with --headless --audio-driver Dummy. Walk the observatory without a live save.
class Stage extends StandIn:
	var controls={"prefs":{}}

func walk_axis(axis:int,goal:float):
	for n in 190:
		var delta:float=goal-g.pos[axis]
		if absf(delta)<.05:break
		var key0=("left" if delta<0 else "right") if axis==0 else ("forward" if delta<0 else "back")
		Input.action_press(key0,minf(1.,absf(delta)*2.56))
		tick(1,.025)
		Input.action_release(key0)
	tick(5,.025)
	check(absf(goal-g.pos[axis])<.183,"walk to "+str([axis,goal,g.pos]))

func duel_flight():
	walk_axis(0,9.21)
	walk_axis(2,18.601)
	send("alt_action")
	tick(8,.021)
	check(g.links[0]==2,"heavy directly hit gold target")
	open_episode("orbit",2,false)
	tick(14,.021)
	check(g.on_lenses and g.links[0]==2,"reload on hangar floor")
	send("action")
	tick(19,.021)
	check(g.boss_light==1,"gold upgrade")
	walk_axis(0,12.058)
	walk_axis(2,21.128)
	for n in 990:
		if g.boss_light==3:break
		if g.beam_step==2 and g.returning.position.distance_to(g.pos-g.LENS_ORIGIN+Vector3.UP*.973)<1.923 and g.contact_t<=0.:send("lens")
		tick(1,.016667)
	check(g.boss_light==3,"three reflected beams award light upgrade")

func leap_to(point:Vector3,platform:int):
	send("jump")
	for j in 78:
		var x:float=point.x-g.pos.x
		var z:float=point.z-g.pos.z
		var ax:float=x-g.stride_v.x*.14
		var az:float=z-g.stride_v.z*.14
		var kx:String="right" if ax>0. else "left"
		var kz:String="back" if az>0. else "forward"
		if absf(ax)>.05:Input.action_press(kx,minf(1.,absf(ax)*1.9))
		if absf(az)>.05:Input.action_press(kz,minf(1.,absf(az)*1.9))
		tick(1,.021)
		Input.action_release(kx)
		Input.action_release(kz)
		if j>10 and g.grounded:break
	check(g.active_pad==platform and g.grounded,"jump on "+str([platform,g.active_pad,g.pos]))

func traverse(mask:int):
	h.state={"pad":3,"light":mask}
	open_episode("orbit",2,false)
	tick(11,.021)
	check(g.boss_light==mask,"choose a single route")
	if mask==0:
		for i in [4,5,6,7,8,9]:leap_to(g.air_steps[i][2],i)
	else:
		walk_axis(0,6.931)
		walk_axis(2,13.211)
		if mask==1:
			leap_to(g.VARIANTS[0][1],13)
			leap_to(g.VARIANTS[1][1],14)
			leap_to(g.air_steps[7][2],7)
			leap_to(g.air_steps[8][2],8)
		else:
			leap_to(g.VARIANTS[2][1],15)
			leap_to(g.VARIANTS[3][1],16)
			leap_to(g.air_steps[8][2],8)
		leap_to(g.air_steps[9][2],9)
	check(g.summit and h.state.light==mask,"summit keeps available light")

func boss_trial(mask:int):
	h.state={"boss":1,"light":mask}
	open_episode("orbit",3,false)
	check(g.boss_light==mask and h.state.light==mask,"boss memory")
	var level:float=.285 if mask&2 else .18
	send("lens")
	check(absf(g.block_cd-level)<.0001,"parry window")
	g.block_cd=0.
	g.pos=g.rig.position+Vector3(0,0,1.841)
	g._windup("reel",1.45)
	g.axe_power=true
	g._swing()
	check(g.poise>80. if mask&1 else g.poise<60.,"heavy counter "+str([mask,g.poise]))
	send("retry")
	tick(67,.021)
	check(g.phase==1 and g.boss_light==mask,"boss retry")

func exercise():
	h=Stage.new()
	root.add_child(h)
	h.state={"pad":3}
	open_episode("orbit",2,false)
	tick(12,.021)
	check(g.active_pad==3 and not g.on_lenses and g.boss_light==0,"air checkpoint")
	walk_axis(0,6.893)
	check(g.on_lenses,"walk into hangar")
	duel_flight()
	check(g.boss_light==3 and h.state.light==3,"both optional flight upgrades")

	for n in g.lamp_routes:check(n.visible,"lit path")
	walk_axis(0,g.LENS_ORIGIN.x-2.431*g.SEGMENT)
	walk_axis(2,13.272)
	leap_to(g.VARIANTS[0][1],13)
	send("retry")
	check(g.active_pad==13 and g.boss_light==3,"recovery on activated platform")
	open_episode("orbit",2,false)
	check(g.active_pad==13 and g.boss_light==3,"reopen after landing")
	leap_to(g.VARIANTS[4][1],17)
	leap_to(g.air_steps[8][2],8)
	leap_to(g.air_steps[9][2],9)
	check(g.summit and h.has_mark("ACH_EXPLORE_05") and not h.has_mark("raana:06"),"moon and optional cameo")
	Input.action_press("forward")
	tick(97,.022)
	Input.action_release("forward")
	check(g.section==3 and g.boss_light==3 and h.state.light==3,"carry dual light into arena")
	for mask in 3:traverse(mask)
	for mask in 4:boss_trial(mask)
	print(test_count," orbit checks, ",errors.size()," failed")
	quit(0 if errors.is_empty() else 1)
