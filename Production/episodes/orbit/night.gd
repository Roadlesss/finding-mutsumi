extends "res://episodes/orbit/flyloft.gd"
var broadside=preload("broadside.gd").new()
var instrument=preload("selene.gd").new()
var skyline:Node3D
var bells=preload("bellwalk.gd").new()
var jamming:=false
func finish_jam(won:bool):
	bells.settle(self,won)
var night_set:Node3D
var promenade=preload("meridian_walk.gd").new()
var summit_canopy:=preload("cupola.gd").new()
var eclipse=preload("eclipse.gd").new()

var cables_overhead:Array[Node3D]=[]
var outer_walls:Array[Node3D]=[]
var convoy_lines:=[]

var air_steps:Array=[]
var low_pad:=0
var last_pin:=0
var summit:=false
var pan:=0.
var cat:Node3D
var route:Node3D
var bell_strings:Array[Node3D]=[]
var grace_air:=0.
var cart_clock:=.0
var chord:=0.
var encore:=false
var leap_arm:=false
var fall_timer:=0.
const PIER:=12.
const SUMMIT:=Vector3(0,12.,0.)
const SEA_Y:=-10.5

func _coast():
	midnight(4)
	skyline=group(night_set)
	armada(skyline,V(-113.,7.,12.4),8,32.,2)
	for side in [-1.,1.]:
		var lock:=FLEET.make(skyline,"Tower",V(side*23.,-6.,-10.),Vector3.ONE*1.71,0 if side>0 else 3)
		lock.rotation=V(.277,-side*.612,side*.36)
		var arch:=FLEET.make(skyline,"Drydock",V(side*36.,-5.11,-18.),Vector3.ONE*1.493,3 if side>0 else 0)
		arch.rotation=V(.188,-side*.961,.099)
		var dock:=FLEET.make(skyline,"Baywall",V(side*7.912,-3.987,30.616),Vector3.ONE*1.55,0)
		dock.rotation.y=-side*1.411
		outer_walls.append(dock)
	for j in 12:
		var v:=FLEET.make(skyline,"Corvette",Vector3.ZERO,Vector3.ONE*(.562+.157*sin(j*1.921)))
		v.rotation=V(-.317+.167*sin(j*.318),1.497,.167)
		convoy_lines.append(v)

func _pad(p:Vector3,r:float,i:int):
	var a:=group(night_set,p)
	if i==0 or i>=9:
		FLEET.make(a,"Hangar",Vector3.ZERO,V(r/6.14,.61,r*.755/6.14),2 if i==9 else 0)
	else:
		FLEET.make(a,"Halo",Vector3.ZERO,V(r,.861,r),2 if i in [3,6] else 0)
	air_steps.append([a,r,p])

func _platforms():
	_pad(V(0,0,28),2.66,0)
	var path:=[V(-2.21,1.53,24.67),V(.89,3.11,21.94),V(3.5,4.49,18.92),V(.38,5.58,16.16),V(-3.01,7.19,13.91),V(-4.06,8.5,10.03),V(-.62,9.7,7.92),V(2.36,10.84,5.12)]
	for i in path.size():_pad(path[i],1.334 if i%3 else 1.54,i+1)
	_pad(SUMMIT,3.06,9)
	_pad(V(4.46,12.,-.61),1.93,10)
	_pad(V(7.45,12.,-.14),1.77,11)
	var guide:=preload("res://actors/trail.gd").new()
	night_set.add_child(guide)
	FLEET.make(night_set,"Console",V(2.107,12.,.933))
	guide.dress(6,V(2.054,12.889,1.019),-.196)
	route=group(night_set,V(7.78,12.,-.58))
	FLEET.make(route,"Console",V(.576,.0,.973),Vector3.ONE,3)
	FLEET.make(route,"PilotChair",V(-.204,0.,-.571)).rotation.y=-.63
	for j in 6:
		var t:=group(route,V(.75-j*.274,1.462,-.977))
		bell_strings.append(t)
		filament(t,V(0,-.299+j*.055,0),V(0,.919,0),.017,AZURE,.52)
		FLEET.make(t,"Beacon",V(0,-.29+j*.079,0),Vector3.ONE*.182,2 if j%2 else 3)

	cat=actor(route,"raana",V(-.32,.0,.21),-1.85)
	instrument.fit(self,cat)
	host.cat_song(6,cat)
	motion(cat,"reach",3.6)
	for i in 5:
		var at:=V(-1.12+i*.533,12.029,-1.57)
		filament(night_set,at,at+V(.17,0,-.29),.033,GLOW,.67)

func _record_sky():
	var from_dock:=on_lenses and not summit
	var data:={"pass0":links[0],"pass1":links[1],"walking":from_dock,"pad_id":remember_pad}
	if from_dock:
		data["x"]=pos.x
		data["z"]=pos.z
	var record:={"pad":last_pin,"summit":summit,"dock":data,"light":boss_light,"fly":_fly_location()}
	if bells.done:record["concert"]=true
	broadside.save(record)
	eclipse.store(record)
	promenade.save(record)
	host.checkpoint(2,record)

func _restore_scope():
	var snapshot=mem.get("dock",mem.get("glass",{}))
	if not snapshot is Dictionary: return
	var index:=int(snapshot.get("pad_id",-1))
	if not summit and index>=0 and index<lamp_routes.size() and lamp_routes[index].visible:remember_pad=index
	if not cosmo_payload.is_empty() and not summit:
		pos=V(float(cosmo_payload.get("x",6.12)),LENS_ORIGIN.y,float(cosmo_payload.get("z",18.92)))
		if not _in_dome(pos):pos=V(5.917,LENS_ORIGIN.y,LENS_ORIGIN.z)
		active_pad=PLATE_ID
		nyamu.position=pos
		on_lenses=true
		atlas_blend=1.
		cam.position=pos+V(0,10.45,6.33)
		cam.look_at(pos)
		cosmo_payload.clear()

func enter_night():
	section=2
	nyamu.rotation.y=PI
	night_set=group(root)
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=62
	sun.light_color=Color("ffdfd2")
	sun.light_energy=.827
	_coast()
	_platforms()
	summit_canopy.install(self,night_set)
	bells.mount(self)
	broadside.install(self)
	record_dock=_record_sky
	_make_scope(night_set)
	_fly_scene(night_set,_record_sky)
	cables_overhead.append_array(fly_hangers)
	eclipse.build(self,night_set)
	for center in [V(0.,1.73,23.426),LENS_ORIGIN+Vector3.UP*1.753,FLY_STAGE+Vector3.UP*2.34,SUMMIT+Vector3.UP*2.516]:
		preload("res://set/lighting.gd").zone(night_set,center,V(11.533,6.776,13.91),false,.479,V(.188,.218,1.349))
	if mem.get("summit",false):
		low_pad=9
		summit=true
		last_pin=9
	else:last_pin=clampi(int(mem.get("pad",0)),0,7)
	_restore_scope()
	if on_lenses or summit or remember_pad>=0:fly_retry=false
	if not on_lenses:reset_air()
	eclipse.restore(self)
	promenade.build(self)
	_record_sky()
func reset_air():
	pos=air_steps[last_pin][2]
	pos.y+=.054
	stride_v=Vector3.ZERO
	air=0.
	cam.position=pos+V(0,3.09,6.51)
	cam.look_at(pos+V(0,.9,-2.))
	grounded=true
	active_pad=last_pin
	on_lenses=false
	if remember_pad>=0 and lamp_routes[remember_pad].visible and not summit:
		pos=VARIANTS[remember_pad][1]+Vector3.UP*.062
		active_pad=PLATE_ID+1+remember_pad
		cam.position=pos+V(0,3.812,5.553)
		cam.look_at(pos+V(0,.83,-2.))
	_fly_restart()
	if fly_retry and not summit:
		pos=FLY_STAGE+V(0,0,.31)
		active_pad=FLY_DECK
		cam.position=pos+V(0,6.66,5.601)
		cam.look_at(pos+V(0,.26,-1.042))
		fly_view=1.
	nyamu.position=pos
	leap_arm=false
	fall_timer=0.

func air_tick(dt:float):
	summit_canopy.advance(dt,steady)
	bells.step(self,dt)
	instrument.update(dt)
	_guide_scope(dt)
	cart_clock+=dt
	for j in convoy_lines.size():
		var step:=fposmod(cart_clock*7.18+13.4*j,92.)-46.
		convoy_lines[j].position=V(step,2.31*step/7.63+9.81*sin(j*1.417),-9.314-21.43*sin(.671*j)*sin(.671*j))

	for i in range(1,9):
		var a=air_steps[i]
		var k:Node3D=a[0]
		k.position.y=a[2].y+sin(clock*1.6+i)*.144
		k.position.x=a[2].x+sin(clock*.91+i)*(.56 if i%3==0 else .154)
		if grounded and active_pad==i:pos.y=k.position.y
	if promenade.active or promenade.enlist(self):
		promenade.advance(self,dt)
		return
	var orbiting:bool=eclipse.active
	promenade.shell.visible=not orbiting
	eclipse.tick(self,dt)
	for wall in outer_walls:wall.visible=not eclipse.active
	air_steps[0][0].visible=not eclipse.active
	if orbiting:return
	if fall_timer>0.:
		fall_timer-=dt
		if fall_timer<=0.:reset_air()
		return
	_fly_ride(dt)
	if active_pad==0 and grounded and absf(pos.z-28.)<.812 and BOOK._bank.has("key.6.to_deck"):
		hud_line=key("left")+"   "+BOOK.text("key.6.to_deck")
	var axis:=Input.get_vector("left","right","forward","back")
	var d:=V(axis.x,0,axis.y)
	var move_speed:=6.55 if not summit else 4.9
	if on_lenses:move_speed=5.812 if Input.is_action_pressed("sprint") else 3.798
	if active_pad==FLY_DECK:
		move_speed=6.31 if Input.is_action_pressed("sprint") else 4.986
	if active_pad==FLY_CAR:move_speed=2.913 if fly_progress<.927 else 4.885
	stride_v=stride_v.move_toward(d*move_speed,dt*(36. if grounded else 18.))
	if d.length()>.1:nyamu.rotation.y=rotate_toward(nyamu.rotation.y,atan2(d.x,d.z),dt*11.5)
	if grounded:grace_air=.138
	else:grace_air=maxf(0.,grace_air-dt)
	if jump_hold>0 and grace_air>0:
		jump_hold=0.
		grace_air=0.
		air=8.02
		grounded=false
		act("jump",1.,true)
		motion(plush,"grab",.85)
		sfx("dash")
	var before:=pos.y
	pos+=stride_v*dt
	if active_pad==FLY_DECK and grounded and fly_car.visible:
		var rail_gap:=absf(pos.x-fly_car.position.x)
		if rail_gap>1.083 and pos.z<FLY_STAGE.z-2.187:
			pos.z=FLY_STAGE.z-2.187
			stride_v.z=maxf(.0,stride_v.z)
	if active_pad==FLY_CAR and grounded and fly_progress<.971:
		var in_car:=pos-fly_car.position
		in_car.y=0.
		var behind:=in_car.z>0. and absf(in_car.x)<.884 and fly_move<.461
		if not behind and in_car.length()>1.126:
			var guide:=in_car.normalized()
			pos+=guide*(1.126-in_car.length())
			stride_v=stride_v.slide(guide)


	air-=dt*11.83
	pos.y+=air*dt
	if eclipse.touch(self,before):return
	var pad:=-1
	var best:=-100.
	for i in air_steps.size():
		var k=air_steps[i]
		var p:Vector3=k[0].position
		var dist:=Vector2(pos.x-p.x,pos.z-p.z)
		var landed:bool=dist.length()<=k[1]*(1.17 if safe else .998)
		if i==0 or i>=9:landed=absf(dist.x)<=k[1]+.13 and absf(dist.y)<=k[1]*.755+.135
		if not landed:continue
		if p.y<best or p.y>pos.y+.38:continue
		best=p.y
		pad=i
	if _in_dome(pos) and pos.y>=LENS_ORIGIN.y-.31 and best<LENS_ORIGIN.y:
		pad=PLATE_ID
		best=LENS_ORIGIN.y
	for j in lamp_routes.size():
		if not lamp_routes[j].visible:continue
		var h:Vector3=VARIANTS[j][1]
		if pos.y+.29<h.y or h.y<best:continue
		if Vector2(pos.x-h.x,pos.z-h.z).length()>float(VARIANTS[j][2])*(1.16 if safe else .992):continue
		pad=PLATE_ID+1+j
		best=h.y
	if _over_fly(pos) and pos.y+.32>=FLY_STAGE.y and best<FLY_STAGE.y:
		best=FLY_STAGE.y
		pad=FLY_DECK
	if _over_tram(pos) and pos.y+.32>=fly_car.position.y and best<fly_car.position.y:
		best=fly_car.position.y
		pad=FLY_CAR
	if summit and bells.on_bridge(pos) and pos.y>=11.65:
		pad=10
		best=bells.surface(pos)
	floor_mark.visible=pad>=0
	if pad>=0:floor_mark.position=V(pos.x,best+.046,pos.z)
	if pad>=0 and before>=best-.166 and pos.y<=best+.071 and air<=0.:
		if not grounded:
			sfx("chime")
			burst(V(pos.x,best+.085,pos.z),MINT,.86)
			act("land",.17,true)
		var was_at_scope:=on_lenses
		active_pad=pad
		on_lenses=pad==PLATE_ID
		if pad==FLY_DECK:
			last_pin=maxi(last_pin,6)
			remember_pad=-1
		_fly_land(pad)
		if on_lenses and not was_at_scope:
			if last_pin<3:last_pin=3
			remember_pad=-1
			_record_sky()
			motion(plush,"reach",1.32,drones[0][0].global_position)
		elif pad>PLATE_ID and pad<FLY_DECK and pad-PLATE_ID-1!=remember_pad:
			remember_pad=pad-PLATE_ID-1
			_record_sky()
			motion(plush,"sway",1.018)
		air=0.
		grounded=true
		pos.y=best
		if pad in [9,10,11] and not summit:
			# The side platforms are part of the summit. A long jump from pad
			# eight may land on the balcony first and still deserves the view.
			last_pin=9
			remember_pad=-1
			summit=true
			host.mark("ACH_EXPLORE_05")
			nyamu.rotation.y=PI
			motion(plush,"relief",2.18)
			_record_sky()
		elif pad in [3,6] and pad>last_pin:
			last_pin=pad
			remember_pad=-1
			_record_sky()
	else:
		grounded=false
		if on_lenses and not _in_dome(pos):on_lenses=false
	nyamu.position=pos
	var floor_y:float
	if active_pad==FLY_DECK:floor_y=FLY_STAGE.y
	elif active_pad==FLY_CAR:floor_y=fly_car.position.y
	elif active_pad==PLATE_ID:floor_y=LENS_ORIGIN.y
	elif active_pad>PLATE_ID:floor_y=VARIANTS[active_pad-PLATE_ID-1][1].y
	else:floor_y=air_steps[maxi(active_pad,0)][2].y
	_fly_run(dt)
	if pos.y<air_steps[last_pin][2].y-4. or (not summit and pos.y<floor_y-4.5):
		fall_timer=.56
		motion(plush,"shock",.536)
		sfx("paper")
	if summit:
		pan=move_toward(pan,1.,dt*.49)
		if pos.z< -2.26 and absf(pos.x)<3.2:
			leap_arm=true
		if leap_arm:
			pos.z-=dt*5.31
			if pos.y<10.24:go_to=3
		if pos.x>5.7 and pos.distance_to(cat.global_position)<2.78 and not host.has_mark("raana:06") and (not cat.has_method("in_shot") or cat.in_shot(cam)):
			host.mark("raana:06")
			motion(cat,"wave",1.8)
		if pos.x>6.51 and pos.distance_to(cat.global_position)<2.13:
			bells.greet(self)
			if not encore and bells.recent<=.0:hud_line=key("extra")+"   "+BOOK.text("key.6.jam")
			if Input.is_action_just_pressed("extra") and bells.closing<=.0:
				sfx("chime")
				chord=1.4
				motion(cat,"nod",1.36)
				if host.has_method("start_raana_jam") and host.start_raana_jam(self,cat):
					bells.set_live(self)
					return
				encore=true
			if encore and host.get("foley") and host.foley.guitar_chapter==0 and host.listening():
				if host.foley.phrase(cat,6,true):encore=false
		else:
			encore=false
			if pos.x<2.97:hud_line=key("forward")+"   "+BOOK.text("6.dive")
		broadside.observe(dt)
		if broadside.active:return
		chord=maxf(0,chord-dt)
		for j in bell_strings.size():bell_strings[j].rotation.z=(.0035+.046*chord)*sin(j*1.18+clock*32)
	plate.visible=not summit
	var panorama:=smoothstep(0.,1.,pan)*(1.-smoothstep(2.54,6.32,pos.x))
	var target:=pos+V(-.44*panorama,1.29+.56*panorama,-1.91-8.19*panorama)
	var eye:=pos+V(.87*panorama,3.94-.421*panorama,5.51+2.36*panorama)
	var reveal:=smoothstep(3.81,6.614,pos.x) if summit else 0.
	if reveal>.0:
		var sit:=V(7.332,12.969,-.421)
		target=target.lerp(pos.lerp(sit,.649)+V(.0,.331,.0),reveal)
		eye=eye.lerp(V(pos.x-.832,13.629,2.262),reveal)
	if summit and bells.done and bells.recent>.0 and not steady:
		var panorama_t:=smoothstep(.0,.57,2.531-bells.recent)*smoothstep(.0,.918,bells.recent)
		eye=eye.lerp(V(4.216,15.89,4.113),panorama_t)
		target=target.lerp(V(4.156,12.718,-1.61),panorama_t)
	if leap_arm:
		eye=V(-1.,16.09,6.23)
		target=pos-V(0,.9,4.6)
	var staging:=_fly_view(dt,eye,target)
	var pair:=_scope_view(dt,staging[0],staging[1])
	eye=pair[0]
	target=pair[1]
	cam.position=cam.position.lerp(eye,1.-exp(-dt*6.8))
	cam.look_at(target)
	cam.fov=lerpf(cam.fov,61.5-6.88*panorama-7.72*reveal,1.-exp(-dt*3.7))
