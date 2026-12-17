extends "res://episodes/wheat/concourse.gd"
# Optional side activities retain their own local cameras and checkpoints.
var winter=preload("skis.gd").new()
var port=preload("soundings.gd").new()
var step_sound:=0.
var camera_anchor:=Vector3.ZERO
var camera_quat:=Quaternion.IDENTITY
var home_fov:=61.
var lens_t:=0.
var lane_route:=-1
var remembered:={}
var leg_up:=0.
func _load_station_data():
	winter.restore(mem)
	port.restore(mem)
	timed_heat=bool(mem.get("photo_heat",false))
	stage_wheel=clampi(int(mem.get("wheel",0)),0,1)
	final_cut=clampi(int(mem.get("final_cut",1)),0,3)
	var visits=mem.get("lines",[])
	if visits is Array:
		for i in mini(3,visits.size()):station_map[i]=clampi(int(visits[i]),-1,2)
	stamped_mask=int(mem.get("stamps",0))&7
	if section==4:return
	var map_data=mem.get("transfer",{})
	if map_data is Dictionary:remembered=map_data
	for id in players:_shadow_for(players[id],id)
	for i in 2:
		var runner:Node3D=[nyamu,mutsu][i]
		if runner is Marker3D or not runner.get_child_count():_shadow_for(runner,["nyamu","mutsumi"][i])

func _save_race():
	var state={"score_rev":3,"relay":relay.spoken.keys(),"wheel":stage_wheel,"final_cut":final_cut,"pin":pin,"reel_start":reel_checkpoint,"stumbles":stumble_count,"lines":station_map.duplicate(),"stamps":stamped_mask}
	if timed_heat:state["photo_heat"]=true
	if engaged:
		state["transfer"]={"pin":pin,"x":station_pos.x,"z":station_pos.z,"auto":coast_auto,"runner":true}
	winter.save(state)
	port.save(state)
	host.checkpoint(section,state)

func _lift_input(ev:InputEvent):
	if port.active:
		port.key(ev)
		return
	if winter.active:
		winter.press_key(self,ev)
		return

func _station_camera(_dt:float):
	run_d=float(PINS[station_index+1])-station_pos.z
	road.position.z=run_d
	_keep_road()
	voyage.spin(self)
	pos=Vector3(station_pos.x,0.,0.)
	stride_v=Vector3.ZERO
	pace=.0
	for i in 2:
		var who:Node3D=[nyamu,mutsu][i]
		who.position=pos+Vector3(-.392+.79*i,0.,-.126*i)
		who.rotation.y=PI
		who.show()
		shadow_pair[i].position=Vector3(who.position.x,.023,who.position.z)
	cam.position=Vector3(station_pos.x*.97,1.711,4.191)
	cam.look_at(Vector3(station_pos.x,1.137,-3.32))
	cam.fov=49.81

func _highlight():
	if winter.near(self) or port.near(self):
		hud_line=key("extra")+"  "+chart.text("8.ridge" if winter.near(self) else "8.basin")
