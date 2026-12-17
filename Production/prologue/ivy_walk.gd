extends RefCounted
# Starts with the running 02.1 scene. Only sends remapped input to its
# window. The real physics callbacks advance the body, collisions, journal
# and transition. No scene state is authored or assigned by the probe.
var folder:=""
var snap:=false
var trace:FileAccess
var tree:SceneTree
var screen:Window
var h
var g
var s
var garden
var annex
var held:={}
var tally:=0
var presses:=0
var turns:=0
var errors:=[]
var evidence:=[]
var first_frame:=0
var mix:=false
var cuts_before:=0
var cut_frame:=-1

func elapsed()->int:return Engine.get_physics_frames()-first_frame

func mark(label:String,details:Dictionary={}):
	var state:={"e":label,"tick":elapsed(),"chapter":h.chapter,"section":h.journal.section,
		"keys":presses,"turns":turns,"generation":h.journal._route.generation,"proof":details}
	if is_instance_valid(g) and is_instance_valid(g.player):
		state["position"]=str(g.player.position)
		state["rewind"]=str(g.checkpoint_reason) if g.rewinding else ""
		state["lens"]=g.lens
		state["checkpoint"]=s.checkpoint
		state["chase"]=s.chase
	evidence.append(state)
	print("IVY ",JSON.stringify(state))
	if trace:
		trace.store_line(JSON.stringify(state))
		trace.flush()

func check(valid:bool,label:String)->bool:
	tally+=1
	if not valid:
		errors.append(label)
		if errors.size()<4:mark("failure",{"why":label})
	return valid

func still(name:String):
	if not snap or folder.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var picture:=screen.get_texture().get_image()
	check(picture.save_png(folder.path_join("02_"+name+".png"))==OK,"save "+name)

func keyboard(k:String,on:bool):
	if held.has(k)==on:return
	if on:
		held[k]=true
		presses+=1
	else:held.erase(k)
	# Viewport events drive _input. Held state is also polled by the engine.
	if on:Input.action_press(k)
	else:Input.action_release(k)
	var key:int=h.controls.keys[k]
	if key<0:
		var button:=InputEventMouseButton.new()
		button.device=InputMap.action_get_events(k)[0].device
		button.position=screen.get_visible_rect().get_center()
		button.pressed=on
		button.button_index=-key
		screen.push_input(button,true)
	else:
		var event:=InputEventKey.new()
		event.device=InputMap.action_get_events(k)[0].device
		event.physical_keycode=key
		event.keycode=key
		event.pressed=on
		screen.push_input(event,true)
	if trace:trace.store_line(JSON.stringify([elapsed(),k,key,on]))

func press(k:String):
	keyboard(k,true)
	keyboard(k,false)

func view(yaw:float,pitch:float):
	var sens:float=(.00235 if g.painting>=0 else (.00146 if g.lens else .00196))*float(g.controls.prefs.speed)
	var v:=Vector2(wrapf(g.player.rotation.y-yaw,-PI,PI),g.cam.rotation.x-clampf(pitch,-1.46,1.42))
	if v.length_squared()<.00000001:return
	var event:=InputEventMouseMotion.new()
	event.device=-42
	event.relative=v/sens
	event.position=screen.get_visible_rect().get_center()
	if held.has("action"):event.button_mask=MOUSE_BUTTON_MASK_LEFT
	screen.push_input(event,true)
	turns+=1
	if trace:trace.store_line(JSON.stringify([elapsed(),"aim",event.relative.x,event.relative.y]))

func aim(p:Vector3):
	var v:Vector3=p-g.cam.global_position
	view(atan2(-v.x,-v.z),atan2(v.y,Vector2(v.x,v.z).length()))

func click(p:Vector3):
	aim(p)
	press("action")

func lens(on:bool):
	if g.lens!=on:press("lens")

func wait(n:=1):
	for i in n:
		if h.changing or not is_instance_valid(g) or g.rewinding:break
		await tree.physics_frame

func stop():
	keyboard("forward",false)
	keyboard("sprint",false)
	await wait(21)

func walk(x:float,z:float,run:=false,limit:=700)->bool:
	keyboard("sprint",run)
	var goal:=Vector2(x,z)
	var start:=elapsed()
	# Release the key one braking distance before the target.
	while elapsed()-start<limit and not g.rewinding:
		var at:Vector3=g.player.position
		var d:=goal-Vector2(at.x,at.z)
		var v:Vector3=g.player.velocity
		if d.length()<.1+Vector2(v.x,v.z).length_squared()/88.:break
		view(atan2(-d.x,-d.y),-.085)
		keyboard("forward",true)
		await tree.physics_frame
	await stop()
	var pos:Vector3=g.player.position
	return check(goal.distance_to(Vector2(pos.x,pos.z))<.58 and not g.rewinding,"walk "+str(goal))

func run_hall()->bool:
	var jump1:=false
	var jump2:=false
	var slide:=false
	var rail:=false
	var skim:=false
	keyboard("sprint",true)
	keyboard("forward",true)
	for i in 730:
		var p:Vector3=g.player.position
		if g.rewinding or p.z>10.965:break
		view(atan2(p.x-.62,p.z-20.),-.099)
		if p.z> -26.995 and not jump1:
			jump1=true
			press("jump")
		if p.z> -19.65 and not slide:
			slide=true
			keyboard("crouch",true)
		if p.z> -16.52:keyboard("crouch",false)
		if p.z> -13.825 and not jump2:
			jump2=true
			press("jump")
		if p.z> -6.39 and not rail:
			rail=true
			lens(true)
		if s.sliding and p.z>1.46 and not skim:
			skim=true
			await still("02_bridge")
		await tree.physics_frame
	await stop()
	mark("hall",{"jump":jump1,"crouch":slide,"desk":jump2,"skim":skim,"paper":s.paper_hit})
	if not check(not g.rewinding and skim and s.checkpoint==3 and not s.paper_hit and h.has_mark("ACH_SKILL_02"),"folding hallway and camera rail"):return false
	lens(false)
	if not await walk(-1.06,12.76):return false
	view(PI*.5,-.022)
	await wait(8)
	await still("03_door")
	if not await loc(1.31,0.):return false
	if not await loc(10.,0.):return false
	return check(garden.entering and not garden.open and s.chase==0 and not g.school_lights.blackout,"greenhouse in daylight")

func loc(x:float,z:float)->bool:
	var d:Vector3=garden.to_global(Vector3(x,0,z))
	return await walk(d.x,d.z)

func continue_school(host)->bool:
	h=host
	if not h or not h.automated or AudioServer.get_driver_name()!="Dummy" or h.chapter!=2 or h.journal.section!=1:
		printerr("IVY needs a quiet campaign at 02.1 with the Dummy audio driver")
		return false
	tree=h.get_tree()
	screen=tree.root
	g=h.live
	s=g.school
	garden=s.garden
	annex=garden.annex
	if not folder.is_empty():trace=FileAccess.open(folder.path_join("ivy.jsonl"),FileAccess.WRITE)
	first_frame=Engine.get_physics_frames()
	cuts_before=h.foley.cut_count
	mix=not h.foley._muted and not h.foley.dry
	var was_running:bool=g.is_physics_processing()
	g.set_physics_process(true)
	var mixer:bool=h.foley.is_processing()
	if mix:h.foley.set_process(true)
	await wait(6)
	mark("entrance",{"size":str(screen.size),"hz":Engine.physics_ticks_per_second,"disk":not h.journal.no_disk})
	await still("01_gallery")
	var done:=false
	if await sky():
		if await run_hall():
			if await music_room():
				if await escort():
					if await radio_room():
						done=await dais()
	for k in held.keys():keyboard(k,false)
	if is_instance_valid(g):g.set_physics_process(was_running)
	if mix:h.foley.set_process(mixer)
	mark("end",{"ok":done and errors.is_empty(),"checks":tally,"errors":errors.size()})
	if trace:trace.close()
	return done and errors.is_empty()


func sky()->bool:
	view(PI,-.083)
	keyboard("sprint",true)
	keyboard("forward",true)
	var a:=false
	var b:=false
	var c:=false
	var span:=false
	var jumped:=false
	for i in 1129:
		if g.rewinding:break
		var p:Vector3=g.player.position
		if p.z> -36.16:break
		if not a and p.z> -90.46:
			a=true
			press("jump")
		if a and not jumped and p.y>1.116:
			jumped=true
			aim(Vector3(.0,.998,-82.646))
			await still("01_jump")
			view(PI,-.143)
		if not b and p.z> -82.492:
			b=true
			press("jump")
		if not c and p.z> -77.2:
			c=true
			lens(true)
		if not span and p.z> -67.31:
			span=true
			await still("01_glass")
		if p.z> -56.21:lens(false)
		await tree.physics_frame
	await stop()
	mark("sky",{"air":jumped,"cross":span})
	return check(jumped and b and span and not g.rewinding and g.player.position.z>-36.28,"first cherry crossings")

func music_room()->bool:
	await still("04_aisle")
	for p in [Vector2(-15.719,11.49),Vector2(-16.1,8.767),Vector2(-19.26,7.812),Vector2(-22.554,6.494)]:
		if not await walk(p.x,p.y):return false
	var q=g.school_lights
	var a=s.pursuit
	var body:Vector3=a.actor.root.global_position+Vector3.UP*.727
	aim(body)
	await wait(12)
	await still("05_piano")
	click(body)
	await wait(6)
	if not check(q.countdown>=0.,"speak to Tomori"):return false
	for i in 1900:
		if q.blackout:break
		await tree.physics_frame
	if not check(q.blackout and q.locker_active and s.sun.visible==false,"power fails at the score"):return false
	return await glance_night()

func glance_night()->bool:
	var a=s.pursuit
	var q=g.school_lights
	var watching:=0
	var opening=elapsed()
	for i in 290:
		if not q.locker_active:break
		if q.hiding>.422 and watching==0:
			watching+=1
			await still("06_slats")
		if q.hiding>1.036 and watching==1:
			watching+=1
			await still("07_pass")
		if q.hiding>1.287 and watching==2:
			watching+=1
			press("action")
		await tree.physics_frame
	mark("observe",{"seconds":float(elapsed()-opening)/Engine.physics_ticks_per_second,"observed":a.observed_for,"radians_per_frame":a.max_turn,"steps":a.gait,"requests":a.nav.requests,"polygons":a.nav.mesh0.get_polygon_count()})
	if not check(not q.locker_active and a.observed_for<2.05 and not g.rewinding and s.shadow.visible and a.max_turn<.093,"leave when ready"):return false
	await wait(11)
	aim(a.actor.root.global_position+Vector3.UP*.746)
	await wait(13)
	await still("08_emerge")
	if not a.following:press("action")
	await wait(8)
	if not check(a.following,"set out together"):return false
	mark("meet",{"section":h.journal.section,"dark":q.blackout,"time":a.time})
	return true

func fan()->bool:
	var a=s.pursuit
	if a.distance<10.33 and a.freeze<=.0:
		aim(s.shadow.global_position+Vector3.UP*1.728)
		await wait(2)
		if a.can_blind():
			press("photo")
			await wait(8)
			mark("stun",{"count":a.exposures,"light":s.stunned,"position":str(s.shadow.position)})
			await still("09_shutter"+str(a.exposures))
			return check(s.stunned>0.,"flash slows pursuer")
	return true

func along(path:Array,sprint:=false)->bool:
	var a=s.pursuit
	for pt in path:
		if a.distance<7.116 and a.freeze<=.0:await fan()
		if not await walk(pt.x,pt.y,sprint,255):return false
		mark("along",{"friend":str(a.actor.root.global_position),"state":a.state,"hidden":a.hidden,"stop":a.stop,"seen":a.visible_target,"hunter":str(s.shadow.position),"alert":a.alert})
	return true

func trinket(ob:Node3D,offset:Vector3,key:String,shot:String)->bool:
	var point=ob.global_position+offset
	aim(point)
	await wait(11)
	await still(shot)
	mark("find",{"point":str(point),"to":str(g.targets[g.target][0] if g.target>=0 else null),"why":key,"distance":g.cam.global_position.distance_to(point)})
	click(point)
	await wait(13)
	return check(g.flags.has(key),"keepsake "+key)

func escort()->bool:
	var a=s.pursuit
	var q=s.props.keepsakes
	if not await along([Vector2(-21.5,8.683),Vector2(-19.371,9.337),Vector2(-18.97,11.514),Vector2(-14.31,12.656),Vector2(-6.539,12.829),Vector2(.056,13.412)],true):return false
	if not await along([Vector2(-.143,17.63),Vector2(.834,18.723)]):return false
	if "--direct" in OS.get_cmdline_user_args():
		if not await along([Vector2(-.958,19.15),Vector2(-1.09,21.616),Vector2(-.488,22.586),Vector2(.763,23.268),Vector2(.847,25.724),Vector2(.616,26.86),Vector2(-.924,27.61),Vector2(-1.084,29.652),Vector2(-.229,31.819)],true):return false
	else:
		if not await along([Vector2(3.184,18.703),Vector2(5.898,18.703),Vector2(8.19,18.773)]):return false
		if not await trinket(q.first,Vector3.UP*.088,"tin_pebble","10_plaster"):return false
		if not await along([Vector2(7.145,18.87),Vector2(7.026,20.45),Vector2(7.925,21.578),Vector2(8.035,22.837),Vector2(5.883,22.874),Vector2(2.42,22.826),Vector2(.027,22.37),Vector2(-3.46,22.362),Vector2(-6.415,22.354),Vector2(-8.195,23.235),Vector2(-9.092,24.842)],true):return false
		if not await trinket(q.lyric,Vector3.UP*.083,"tin_lyrics","11_score"):return false
		if not await walk(-7.867,24.914,false,258):return false
		if not await along([Vector2(-7.915,26.871),Vector2(-8.481,27.975),Vector2(-8.232,30.388),Vector2(-4.464,30.584),Vector2(-1.494,30.429),Vector2(.0,31.979)],true):return false
	for i in 256:
		if a.stop==7 or g.rewinding:break
		await tree.physics_frame
	mark("arrival",{"friend":str(s.company.root.global_position),"monster":str(s.shadow.global_position),"stop":a.stop,"moving":a.moving,"rays":a.nav.rays,"miss":a.nav.no_path})
	return check(a.stop==7 and g.flags.has("school_radio") and h.journal.section>=3,"radio booth reached")

func radio_room()->bool:
	var a=s.pursuit
	var q=s.props.keepsakes
	if "--direct" not in OS.get_cmdline_user_args():
		if not await walk(1.336,32.296):return false
		if not await trinket(q.projector,Vector3(0,.355,-.11),"extra_film","12_projector"):return false
		aim(q.screen.global_position)
		await wait(49)
		await still("12_projection")
		if not await walk(.032,33.057):return false
		await wait(98)
		if not await trinket(s.company.root,Vector3.UP*.678,"film_return_prop","12_give"):return false
		await still("12_handoff")
		if not check(s.props.returned and q.projection and a.door_protection>0.,"protected handoff"):return false
		await wait(176)
	else:
		if not await walk(.44,33.118):return false
	aim(annex.switch_pos)
	await wait(13)
	await still("13_switch")
	click(annex.switch_pos)
	await wait(39)
	if annex.propped and not annex.rung:
		if not check(s.company.root.visible and s.props.missing()==0,"still can return after pulling switch"):return false
		click(annex.switch_pos)
		await wait(13)
	aim(a.actor.root.global_position+Vector3.UP*.69)
	await wait(31)
	await still("14_escape")
	mark("bell",{"armed":annex.armed,"ring":annex.rung,"stunned":s.stunned,"helper":str(a.actor.root.global_position),"handoff":s.props.returned})
	return check(s.asked and s.is_dazed() and s.chase==2,"pull bell lever")


func dais()->bool:
	view(PI,-.079)
	keyboard("forward",true)
	keyboard("sprint",true)
	var path=[Vector2(.0,38.611),Vector2(-1.342,44.1),Vector2(-1.341,46.263),Vector2(1.471,53.097),Vector2(1.55,55.31),Vector2(-1.367,63.141),Vector2(-1.276,65.462),Vector2(1.198,72.7),Vector2(1.107,82.952),Vector2(-1.216,88.372),Vector2(-1.231,90.489),Vector2(1.133,95.491),Vector2(1.161,97.266),Vector2(0,100.8),Vector2(0,106.24)]
	var balcony="--upper" in OS.get_cmdline_user_args()
	if balcony:
		path=path.slice(0,8)+[Vector2(2.68,74.426),Vector2(2.683,77.591),Vector2(2.655,83.92),Vector2(2.69,92.45),Vector2(2.731,96.12),Vector2(1.357,98.617),Vector2(.0,100.8),Vector2(.0,106.24)]
	var jump=false
	var duck=false
	var index=0
	var seen:=[]
	for i in 1612:
		if g.rewinding:break
		var at:Vector3=g.player.position
		if index>=path.size():break
		if at.z>=39.898 and 201 not in seen:
			seen.append(201)
			await still("15_turn")
		if at.z>=58.172 and 202 not in seen:
			seen.append(202)
			await still("15_fall")
		if not jump and at.z>=42.423:
			press("jump")
			jump=true
		if not duck and at.z>=62.691:
			keyboard("crouch",true)
			duck=true
		if at.z>=65.372:keyboard("crouch",false)
		if at.z>44.77 and 101 not in seen:
			seen.append(101)
			await still("15_vault")
		if at.z>63.988 and 102 not in seen:
			seen.append(102)
			await still("15_under")
		if at.z>84.155 and 103 not in seen:
			seen.append(103)
			await still("15_above")
		var goal:Vector2=path[index]
		if at.z>=goal.y-.277:
			mark("sprint",{"row":index,"pursuer":str(s.shadow.position),"gap":s.pursuit.distance,"vy":g.player.velocity.y,"low":g.low})
			index+=1
			continue
		view(atan2(at.x-goal.x,at.z-goal.y),-.098)
		if index in [2,5,8,11,14] and index not in seen:
			seen.append(index)
			await still("15_sprint"+str(index))
		await tree.physics_frame
	await stop()
	mark("dash",{"at":index,"on_stage":s.on_dais,"pursuer":str(s.shadow.position),"distance":s.pursuit.distance,"rays":s.pursuit.nav.rays,"requests":s.pursuit.nav.requests,"max_turn":s.pursuit.max_turn,"errors":s.pursuit.nav.no_path,"elapsed":annex.seconds})
	if not check(s.on_dais and not g.rewinding,"ramp to stage"):return false
	if not check(annex.hurdles.vault and annex.hurdles.slide,"vault and slide clear in collision"):return false
	if not check(not balcony or annex.hurdles.gallery,"upper route"):return false
	click(s.cord.global_position)
	if s.trapped:
		view(.0,-.174)
		await wait(maxi(6,roundi(s.impact_delay*Engine.physics_ticks_per_second)))
		await still("15_shadow")
		await wait(20)
		await still("15_curtain")
		await wait(24)
		await still("15_weight")
	await wait(182)
	view(PI,-.146)
	await wait(21)
	mark("curtain",{"open":s.passage.open,"trapped":s.trapped,"cuts":h.foley.cut_count-cuts_before})
	if not check(s.trapped and s.impact_seen and s.passage.open and h.journal.section==4,"curtain opens on train"):return false
	await still("16_train")
	keyboard("forward",true)
	var leap0:=false
	var airborne:=false
	for i in 235:
		if h.changing or h.chapter!=2 or not is_instance_valid(g) or g.rewinding:break
		if g.player.position.z>=s.OFFSET+43.651 and not leap0:
			leap0=true
			press("jump")
		if leap0 and g.player.position.y>4.54 and not airborne:
			airborne=true
			await still("17_jump")
		await tree.physics_frame
	keyboard("forward",false)
	for i in 76:
		if not h.changing and h.chapter==3 and is_instance_valid(h.live) and h.live!=g:break
		await tree.process_frame
	return check(airborne and h.chapter==3 and h.journal.section==1 and h.has_mark("ACH_MAIN_02") and h.live!=g,"natural train boarding")

