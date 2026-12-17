extends "res://episodes/rail/verify.gd"
# Run an isolated --headless --audio-driver Dummy copy. No real host profile or audio.
class Replay extends StandIn:
	var controls={"prefs":{}}
	var contacts=[]
	var stores:=0
	var journal_ok:=true
	func checkpoint(part,data={}):
		stores+=1
		journal_ok=journal_ok and preload("res://journal.gd")._plain(data)
		super.checkpoint(part,data)
	func perform(_a,_m,_t=1.0,_v=Vector3.ZERO):
		if _m in ["push","reach","roll","talk"]:contacts.append(_a)

var reels_seen:={}
var express_count:=0
var ride_count:=0
var saves:={}
var max_streamed:=0
var widths:={}
var bonus:=false
var elapsed:=0.
var dt_run:=.04
var collected:=0

func across_lift(point:Vector3):
	var steps:=0
	var keys0=["left","right","forward","back"]
	for act0 in keys0:Input.action_release(act0)
	while steps<160:
		var move:Vector3=point-g.station_pos
		if move.length()<.32:break
		if absf(move.x)>.111:Input.action_press("left" if move.x<0. else "right")
		if absf(move.z)>.111:Input.action_press("forward" if move.z<0. else "back")
		tick(1,.042)
		for act0 in keys0:Input.action_release(act0)
		steps+=1
	check(steps<160,"walk "+str(point))

func dispatch_to(choice:int,reload_state:=false):
	var prior:int=g.stumble_count
	var board:int=g.station_index
	var target:float=g.RIBBON_X[board]
	tick(8,.04)
	check(g.engaged and g.guide.visible,"partner is present")
	across_lift(Vector3(target,0.,-8.914))
	send("jump")
	Input.action_press("forward")
	tick(16,.04)
	Input.action_release("forward")
	check(g._has_baton(),"jump into the tossed wheat")
	if reload_state:
		var saved:int=g.stamped_mask
		open_episode("wheat",2,false)
		check(g.engaged and g.stamped_mask==saved and g.station_index==board,"load on relay")
	across_lift(Vector3((choice-1.)*g.STEP,0.,-17.417))
	Input.action_press("forward")
	tick(20,.04)
	Input.action_release("forward")
	check(not g.engaged and g.lane==choice and g.lane_route==choice,"selected route")
	check(h.state.lines[board]==choice,"route persisted")
	check(g.stumble_count==prior,"no penalty for exploration")
var wanted_deck:=1
func steer_car():
	match g.shot:
		g.Shot.ROAD:
			var target:float=[3.387,-3.433,3.617,0.][g.gate_no]
			var delta0:float=target-g.salt_z
			Input.action_release("left")
			Input.action_release("right")
			if absf(delta0)>.74:Input.action_press("left" if delta0<0. else "right")
		g.Shot.AIM:
			Input.action_release("left")
			Input.action_release("right")
			if g.shot_t<.451:return
			if wanted_deck==3:send("jump")
			elif wanted_deck!=g.request_lane:send("left" if wanted_deck<g.request_lane else "right")
			elif absf(g.catches[wanted_deck].position.z)<.74 and g.shot_t>.741:send("action")
		g.Shot.CABLE:
			if g._project_cut()>21.:send("action")
func drive_to_next():
	var steps:=0
	while not g.engaged and not g.race_done and g.stumble_count==0 and steps<60000:
		steps+=1
		if g.driving:
			steer_car()
			tick(1,dt_run)
			elapsed+=dt_run
			continue
		var next:Dictionary={}
		var sent:=false
		for rid in range(g.next_row,g.records.size()):
			var row=g.records[rid]
			var d:float=row.d-g.run_d
			if d< -9.:continue
			if "F" in row.notes and row.parried==1 and d< -5.36:
				send("action")
				sent=true
			if row.hit or row.miss:continue
			next=row
			break
		if next.is_empty():
			if g.run_d>g.END_D-37.:
				if g.lane<2:send("right")
		elif not sent and not g._express():
			var d:float=next.d-g.run_d
			if d<22.:
				var pick:=0
				var best:=99
				for j in 3:
					var k0:String=next.notes[j]
					var cost:int=100 if k0 in g.CLOSED or (k0=="?" and g.reel_clips<2) else (0 if k0 in [".","B","J","H"] else 4)
					if bonus and k0 in ["+","-"]:cost=-4
					if bonus and k0=="?" and g.reel_clips>=2:cost=-6
					cost+=absi(j-g.lane)
					if cost<best:
						pick=j
						best=cost
				if pick!=g.lane:send("left" if pick<g.lane else "right")
				else:
					var k:String=next.notes[pick]
					if k in ["C","A","I"]:Input.action_press("lens")
					else:Input.action_release("lens")
					if k=="C" and not g.chalk_d:send("action")
					if k in ["D","F","G","C","+"] and g.grounded and d<3.94 and d>1.:send("jump")
					if k in ["L","V","-"] and d<4.6 and g.bend_t<=0.:send("crouch")
					if k in ["P","F"] and d<1.925 and g.guard_t<=0.:send("action")
		var was_air:bool=g._spring()
		var was_riding:bool=g._express()
		var clips_before:int=g.reel_clips
		tick(1,dt_run)
		elapsed+=dt_run
		if g.current_reel>=0:
			reels_seen[g.current_reel]=true
			if not saves.has(g.current_reel):saves[g.current_reel]=h.state.duplicate(true)
			max_streamed=maxi(max_streamed,g.active_rows.size())
			widths[g.current_reel]=g.reel_rows[g.current_reel][0].notes
		if g._spring() and not was_air:ride_count+=1
		if g._express() and not was_riding:express_count+=1
		if g.reel_clips>clips_before:collected+=1
		if g.stumble_count!=0:printerr("at ",g.current_reel," ",g.run_d," lane ",g.lane," next ",next.get("notes")," speed ",g.pace," y ",g.pos.y," alarm ",g.alarm)
	Input.action_release("lens")
	check(g.stumble_count==0 and (g.engaged or g.race_done),"run "+str([g.run_d,g.alarm,g.stumble_count]))
	return g.stumble_count==0

func exercise():
	h=Replay.new()
	root.add_child(h)
	# Choosing an ordinary exit is free. No input is required to continue.
	open_episode("wheat",2)
	tick(104,.04)
	check(not g.engaged and g.stamped_mask==0 and g.pin==1,"uninterrupted relay without collectible")
	open_episode("wheat",1)
	Input.action_press("forward")
	tick(61,.04)
	Input.action_release("forward")
	check(g.sprinting and not h.has_mark("raana:08"),"start independent of secret cameo")
	var complete:=true
	for choice in [0,1,2]:
		if not drive_to_next() or not g.engaged:
			complete=false
			break
		dispatch_to(choice,choice==0)
		if choice==0:
			check(not g.engaged and g.station_map[0]==0,"exit stored")
			for row in g.records:
				if row.cue==564:check(row.notes[0]=="B","green pass")
		if choice==1:
			tick(26,.04)
			var speed0:float=g.pace
			Input.action_press("lens")
			tick(2,.04)
			check(g.pace<speed0*.85,"gold passage slows time")
			Input.action_release("lens")
		if choice==2:
			send("action")
			check(g.guard_t>.422,"blue passage grants parry time")
	if complete and drive_to_next():
		check(g.race_done and g.pin==7 and g.final_cut==wanted_deck,"arrival after steering and timing")
		check(reels_seen.size()==4,"every reel entered")
		print("sprint took ",elapsed," simulated seconds, springs ",ride_count," express ",express_count," reels ",reels_seen.size()," clips ",collected)
		for member in g.players:
			check(g.players[member] in h.contacts,"received help from "+member)
		check(g.stumble_count==0,"stumble-free finish")
		tick(36,.04)
		check(g.assembled and g.friends.size()==10,"shore and cast")
		tick(226,.04)
		check(g.scene_step==3,"first arrival reaches the camera")
		send("action")
		Input.action_press("forward")
		tick(31,.04)
		Input.action_release("forward")
		tick(128,.04)
		check(g.contact_pad and g.scene_step==8,"natural replay reaches the last page")
		send("extra")
		tick(16,.04)
		check(h.advanced and h.has_mark("ACH_MAIN_08") and h.has_mark("ACH_SKILL_06"),"both awards committed only on closing")
	open_episode("wheat",2)
	dispatch_to(2)
	var initial:int=g.stumble_count
	send("retry")
	tick(46,.04)
	check(g.stumble_count==initial+1 and not g.engaged and g.pin==1 and g.lane==2,"checkpoint after fall")
	open_episode("wheat",2,false)
	check(not g.engaged and g.lane==2 and g.stumble_count==initial+1,"saved after fall")
	check(h.stores>24 and h.journal_ok,"every checkpoint passes the campaign validator")
	print(test_count," wheat checks, ",errors.size()," failed")
	quit(0 if errors.is_empty() else 1)
