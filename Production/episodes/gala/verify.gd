extends SceneTree
# QA alone. The campaign's active remappings are honoured, including mouse buttons.
var args=OS.get_cmdline_user_args()
var h
var g
var screen:Window
var held={}
var presses=0
var turns=0
var trace:FileAccess
var folder=""
var first:=0
var errors=[]
var count:=0
var photos:=[]
var fast:=false
var saved_mark=0
func _initialize():
	if "--quiet" not in args or AudioServer.get_driver_name()!="Dummy":
		quit(2)
		return
	for a in args:
		if a.begins_with("--out="):folder=a.substr(6)
	if folder=="":quit(2);return
	fast=DisplayServer.get_name()=="headless"
	screen=root
	h=load("res://campaign.tscn").instantiate()
	root.add_child(h)
	first=Engine.get_physics_frames()
	trace=FileAccess.open(folder.path_join("gala_walk.jsonl"),FileAccess.WRITE)
	run.call_deferred()

func elapsed():return Engine.get_physics_frames()-first
func wait(n:=1):
	for i in n:await physics_frame

func proof(what:String):
	var report={"n":what,"tick":elapsed(),"ch":h.chapter,"part":h.journal.section,"keys":presses,"turns":turns}
	if is_instance_valid(g) and not g.gone:
		report.merge({"phase":g.phase,"at":str(g.pos),"focus":g.focus,"where":g.save_id,"alert":g.alert,"style":g.costume,"chains":g.success_chain,"boosts":g.fast_turns,"hits":g.damage,"cover":g.has_cover,"spot":g.covered_secs,"safe":g.covered,"clean":g.clean,"reloads":g.retries})
	if trace:
		trace.store_line(JSON.stringify(report))
		trace.flush()
	print("GALA ",JSON.stringify(report))

func check(ok:bool,what:String)->bool:
	count+=1
	if not ok:
		errors.append(what)
		proof("FAIL "+what)
	return ok

func shot(what:String):
	proof(what)
	if fast:return
	await RenderingServer.frame_post_draw
	var picture=screen.get_texture().get_image()
	check(picture.save_png(folder.path_join("05_"+what+".png"))==OK,"still "+what)
	photos.append(what)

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
	var sensitivity=h.sensitivity()*(.7 if g.lens else 1.)
	var v=Vector2(wrapf(g.yaw-yaw,-PI,PI),g.pitch-pitch)
	if v.length()<.000031:return
	var event=InputEventMouseMotion.new()
	event.device=-42
	event.relative=v/sensitivity
	event.position=screen.get_visible_rect().get_center()
	screen.push_input(event,true)
	turns+=1
	if trace:trace.store_line(JSON.stringify([elapsed(),"aim",event.relative.x,event.relative.y]))

func aim(at:Vector3):
	var d=at-g.cam.position
	view(atan2(-d.x,-d.z),atan2(d.y,Vector2(d.x,d.z).length()))

func lift():
	for key in held.keys():keyboard(key,false)

func go(x:float,z:float,sprint:=false,wait_after:=7,radius:=.28)->bool:
	var target=Vector2(x,z)
	var d=target-Vector2(g.pos.x,g.pos.z)
	var ticks=0
	var budget=roundi(171+44*d.length())
	while d.length()>radius and not g.gone and g.phase not in ["retry","farewell"]:
		ticks+=1
		if ticks>budget:
			lift()
			return check(false,"unreachable "+str(target))
		view(atan2(-d.x,-d.y),-.119)
		keyboard("sprint",sprint and d.length()>1.241)
		keyboard("forward",true)
		await physics_frame
		d=target-Vector2(g.pos.x,g.pos.z)
	keyboard("forward",false)
	keyboard("sprint",false)
	await wait(wait_after)
	return check(g.phase!="retry","path "+str(target))

func sight(name:String,n:=10):
	var anchor:Node3D=g.spots[name][0]
	aim(anchor.global_position)
	await wait(n)
	return check(g.focus==name,"focus "+name)

func from_foyer():
	var role="fur" if "--photo" in args else "vest"
	await wait(65)
	if not await sight(role,32):return false
	await shot("01_"+role)
	press("action")
	await wait(19)
	if not check(g.costume==role and h.resume_state().gala_route==role,"costume"):return false
	if not await go(1.126,-2.172):return false
	if not await go(.617,-6.641):return false
	if not await sight("cart",21):return false
	await shot("02_cart")
	press("action")
	await wait(6)
	return check(g.phase=="ride" and g.section==2,"ice_start")

func slippery():
	var next=0
	var attempts=0
	var before=g.fast_turns
	var checked_mid=false
	var brake=false
	if "--crash" in args:
		await shot("A1_ice_start")
		var tr=g.retries
		keyboard("forward",true)
		while g.phase=="ride" and attempts<1412:
			attempts+=1
			if g.damage>0 and g.damage>next:
				next=g.damage
				await shot("A%d_impact"%(next+1))
			await physics_frame
		lift()
		if not check(g.phase=="retry" and g.retries>tr and not g.clean,"ice_failed"):return false
		await wait(61)
		await shot("A4_impact")
		await wait(72)
		await shot("A5_restart")
		if not check(g.phase=="ride" and g.damage==0 and absf(g.pos.z-g.save_place.z)<3.631 and g.save_id==h.resume_state().gala_start,"ice_retry"):return false
		next=0
		attempts=0
	while g.phase=="ride" and attempts<1830:
		attempts+=1
		var j:int=g.next_bend
		var goal:Vector3=g.follow_points[mini(j,6)]
		if j==7:goal.x=.0
		var dz=g.pos.z-goal.z
		var dx=goal.x-g.pos.x
		var fast_corner=j==0 or j==2 or j==4
		var drifting=fast_corner and (absf(dx)>1.227 or absf(g.vx)>5.427 and absf(dx)>.756)
		var slowing=dz<6.589 and absf(dx)>1.41 and not drifting
		var steer=dx-g.vx*(.179 if drifting else (.088 if not slowing else .087))
		keyboard("left",steer<-.13)
		keyboard("right",steer>.13)
		keyboard("back",slowing)
		keyboard("jump",drifting)
		if slowing:brake=true
		if j==0 and attempts==50:await shot("03_drift")
		if j==1 and next==0:
			next=1
			await shot("04_first_turn")
		if j==3 and not checked_mid:
			if not check(g.save_id=="ice_mid" and h.resume_state().gala_start=="ice_mid","mid"):return false
			checked_mid=true
			await shot("05_midway")
			if "--continue" in args and not await reenter("ice"):return false
		if j==6 and next==1:
			next=2
			await shot("06_last_turn")
		await physics_frame
	lift()
	if not check(g.phase=="park","arrived"):return false
	if not check(g.fast_turns>=before+1 and brake and checked_mid,"steer"):return false
	await wait(65)
	await shot("07_dismount")
	for i in 175:
		if g.phase!="park":break
		await physics_frame
		if i in [41,76,116]:await shot("07_rose_%03d"%i)
	return check(g.phase=="ballroom" and g.section==3 and h.resume_state().gala_start=="foyer_steps","ballroom")

func under_table():
	if not await go(-3.826,-94.237):return false
	aim(g.tables[0][0].position+Vector3.UP*.731)
	await wait(22)
	if not check(g.focus=="table","table_pool"):return false
	await shot("08_table")
	press("action")
	await wait(17)
	await shot("09_lift")
	await wait(63)
	await shot("10_shelter")
	if not check(g.hidden and g.phase=="concealed" and g.alert<.012,"concealed"):return false
	await wait(61)
	await shot("11_patrol")
	press("action")
	await wait(68)
	if not check(g.phase=="ballroom" and not g.hidden,"stand"):return false
	var before=g.pos.y
	press("jump")
	await wait(29)
	await shot("12_jump")
	if not check(g.pos.y>before+.51,"jump"):return false
	await wait(51)
	return true

func passage():
	if not await under_table():return false
	if g.costume=="fur":
		var guard=g.guards[2][0].get_node("Follow")
		aim(guard.global_position)
		await wait(9)
		press("photo")
		await wait(9)
		await shot("13_blind")
		if not check(g.stuns>0 and g.cooldown>.0,"flash"):return false
	else:
		keyboard("lens",true)
		view(.0,-.123)
		await wait(17)
		await shot("13_serve")
		if not check(g.cautious,"serve"):return false
	if not await go(.0,-107.41,false,3):return false
	if not check(g.save_id=="gallery" and h.resume_state().gala_start=="gallery","gallery"):return false
	await shot("14_mid")
	if "--continue" in args and not await reenter("guests"):return false
	if not await go(.0,-120.16,false,3):return false
	if not check(g.save_id=="stalls","stalls"):return false
	await shot("15_late")
	if not await go(.0,-130.45):return false
	lift()
	await wait(26)
	await shot("16_landing")
	return check(g.phase=="stage" and h.resume_state().gala_start=="landing" and g.pos.y>.4,"apron")

func applause():
	if not await go(.0,-134.647):return false
	if not await sight("cover",27):return false
	await shot("17_silver")
	press("action")
	await wait(41)
	if not check(g.has_cover and g.save_id=="apron","transfer"):return false
	await shot("18_catch")
	if "--continue" in args and not await reenter("cover"):return false
	if not await go(1.637,-136.473):return false
	if not await go(2.463,-140.045):return false
	if "--plain" in args:
		if not check(not g.colour and not g.curtain_open,"plain"):return false
		await shot("19_no_disco")
	else:
		if not await sight("disco",24):return false
		await shot("19_switch")
		press("action")
		await wait(61)
		if not check(g.colour and h.has_mark("ACH_EXPLORE_03"),"reward"):return false
		aim(g.anon.position+Vector3.UP*1.075)
		await wait(43)
		await shot("20_colour")
	if not await go(.0,-144.713):return false
	view(.0,-.103)
	await wait(112)
	if "--plain" in args and not check(not g.colour and g.curtain_open,"optional"):return false
	await shot("21_open")
	if "--continue" in args and not await reenter("curtain"):return false
	await wait(91)
	if not check(g.curtain_open and g.save_id=="curtain","release"):return false
	if not await go(.0,-149.):return false
	await shot("22_star")
	if not await go(.0,-152.41):return false
	if not check(g.phase=="farewell","farewell"):return false
	await wait(77)
	await shot("23_moon")
	await wait(135)
	var clear=not is_instance_valid(g) or g.gone
	return check(clear and h.has_mark("ACH_MAIN_05"),"advance")

func run():
	await wait(17)
	g=h.live
	if not check(h.chapter==5 and is_instance_valid(g) and g.loaded,"loaded"):finish();return
	proof("start")
	if "--wings" in args:
		if not await catch_patrol():finish();return
		if not await reenter("pursuit"):finish();return
		if not await wing():finish();return
		if not await reenter("behind_screens"):finish();return
		if not check(h.has_mark("raana:05"),"remember guest"):finish();return
		proof("side_completed")
		finish()
		return
	if g.section==1 and not await from_foyer():finish();return
	if g.section==2 and not await slippery():finish();return
	if g.section==3 and not await passage():finish();return
	if g.section==4 and not await applause():finish();return
	proof("complete")
	finish()
func finish():
	lift()
	print("MINUIT RESULT ",count-errors.size(),"/",count," ",errors," frames ",elapsed()," controls ",presses," turns ",turns," photos ",photos.size())
	if trace:trace.close()
	if is_instance_valid(h):h.queue_free()
	await wait(4)
	quit(0 if errors.is_empty() else 1)


func reenter(note:String):
	var state=h.resume_state()
	var phase0=g.phase
	var mark0=g.save_id
	var style=g.costume
	var cleaned=g.clean
	var costume0=g.has_cover
	var color0=g.colour
	var chain0=g.success_chain
	var retries0=g.retries
	var gate=g.curtain_open
	var center=g.save_place
	var epoch=h.epoch
	lift()
	h._install()
	await wait(11)
	g=h.live
	if not check(h.epoch>epoch and h.resume_state()==state,"persist "+note):return false
	if not check(g.phase==phase0 and g.save_id==mark0 and g.pos.distance_to(center)<1.753,"position "+note):return false
	if not check(g.costume==style and g.has_cover==costume0 and g.clean==cleaned,"props "+note):return false
	if not check(g.colour==color0 and g.curtain_open==gate and g.retries==retries0,"events "+note):return false
	if note=="ice" and not check(g.success_chain==chain0,"ice_chain"):return false
	await shot("R_"+note)
	return true

func catch_patrol():
	var tr=g.retries
	var early=""
	var lamp=g.guards[1][0]
	keyboard("forward",true)
	keyboard("sprint",true)
	var qualified=false
	for i in 1871:
		var delta=lamp.global_position-g.pos
		view(atan2(-delta.x,-delta.z),-.137)
		if g.alert>.37 and not qualified:
			qualified=true
			early=g.save_id
			await shot("B0_alarm")
		if g.phase=="retry":break
		await physics_frame
	lift()
	if not check(qualified and g.retries==tr+1 and g.caught_by=="caught","pursuit"):return false
	await wait(63)
	await shot("B1_red")
	await wait(59)
	if not check(g.save_id==early and g.pos.distance_to(g.save_place)<.221 and g.phase=="ballroom" and g.alert<.07,"restart"):return false
	await shot("B2_restored")
	return true

func wing():
	keyboard("lens",true)
	if not await go(1.532,-89.993):return false
	if not await go(7.942,-90.062):return false
	if not await go(8.253,-97.251):return false
	keyboard("lens",false)
	aim(g.curtains[1].position+Vector3.UP*.913)
	await wait(14)
	if not check(g.focus=="drape","curtain_near"):return false
	await shot("D0_screen")
	press("action")
	await wait(19)
	await shot("D1_screen")
	await wait(54)
	await shot("D2_inside")
	if not check(g.hidden and g.hide_kind=="drape" and g.age>.466,"draped"):return false
	press("action")
	await wait(59)
	keyboard("lens",true)
	if not await go(7.963,-96.483):return false
	if not await go(7.962,-87.159):return false
	if not await go(12.96,-87.126):return false
	if not await go(12.943,-96.603):return false
	if not await go(12.964,-101.56):return false
	aim(Vector3(13.971,5.95,-103.498))
	await wait(25)
	await shot("D3_rehearsal")
	if not await go(12.96,-107.669):return false
	keyboard("lens",false)
	aim(g.cat.face.global_position if g.cat.has_meta("tour_collectible") else g.cat.global_position+Vector3.UP*.74)
	await wait(72)
	await shot("D4_song")
	if not check(h.has_mark("raana:05"),"guest"):return false
	return true

