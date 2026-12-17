extends Node3D

# Three short, playable calls through the bell. Nothing under glass is
# addressable by the big hand until the last latch turns from the inside.
const STOCK:=preload("res://set/reel_stock.gd")
const REVIEW:=preload("res://set/review.gd")
const PLAYER_PATH:="res://episodes/moss/spool/carillon.cast"
const FULL:="ch4_break_free"
const CALLS:=[[0],[0,2],[0,1,3]]
const REPLY:=4.
const PERIOD:=8.
const SHELF:=Vector3(-.704,.0,.0)
var table
var sound
var needle:AudioStreamPlayer
var horn:MeshInstance3D
var record:MeshInstance3D
var lamp:OmniLight3D
var clasp:Node3D
var shell:ShaderMaterial
var little
var hint:Vector3
var phrase:=0
var answers:=0
var played:=0
var origin:=.0
var now:=.0
var last_head:=.0
var duration:=7.56
var beat:=.4725
var waiting:=1.75
var paused:=false
var ready_to_open:=false
var open_time:=.0
var chorus:=.0
var touch:=.0
var retries:=0
var explained:=false
var mounted:=false
var full_take:=false
var original:Transform3D
var start_at:=.0

func setup(room,checkpoint:Dictionary):
	table=room
	little=table.little
	sound=table.host.host.get("foley")
	phrase=clampi(int(checkpoint.get("echo",0)),0,3)
	full_take=FileAccess.file_exists("res://score/library/"+FULL+".ogg")
	var cached:Dictionary=table.host.party_assets
	var props:Node3D=cached[PLAYER_PATH].instantiate() if cached.has(PLAYER_PATH) else STOCK.model(PLAYER_PATH)
	if props:
		for k:MeshInstance3D in props.find_children("*","MeshInstance3D",true,false):
			var id:=String(k.name)
			if not id in ["Brass","Record"]:continue
			var n:=MeshInstance3D.new()
			add_child(n)
			n.mesh=k.mesh
			n.name=id
			n.position=table.CENTER+SHELF
			if id=="Brass":
				horn=n
				horn.scale=Vector3.ONE*.604
				horn.rotation.y=.36
				horn.position.y+=.001
				for i in n.mesh.get_surface_count():
					if table.dyes.has("gilded"):n.set_surface_override_material(i,table.dyes["gilded" if i>0 else "brass"])
			else:
				record=n
				record.scale=Vector3.ONE*.419
				record.position+=Vector3(.045,.016,.194)
		props.free()
	hint=table.CENTER+SHELF+Vector3(.0,.183,.0)
	lamp=table.lamp(hint+Vector3(.0,.014,.074),.02,.304,"ffb758")
	clasp=table.make("Windup",table.SEAT+Vector3(0.,.024,.178),.0,.472,self)
	clasp.rotation.z=PI*.5
	var cover:MeshInstance3D=table.glass
	original=cover.transform
	for i in cover.mesh.get_surface_count():
		var mat:=cover.get_active_material(i)
		if mat is ShaderMaterial and mat.shader==preload("dome.gdshader"):
			shell=mat.duplicate()
			cover.set_surface_override_material(i,shell)
			break
	if phrase>=3:
		waiting=.0
		ready_to_open=true
		open_time=1.48
		_open(.0)
	paint()

func _start():
	mounted=true
	if is_instance_valid(sound):
		needle=sound.room_track(FULL if full_take else "riff4",true,true)
	if needle:
		duration=maxf(1.,needle.stream.get_length())
	# The local instrumental has sixteen pulses. A delivered master can
	# declare its own grid and pickup without silently reusing the DJ tempo.
	beat=duration/16. if not full_take else 60./108.
	if full_take and FileAccess.file_exists("res://score/library/"+FULL+".json"):
		var side=JSON.parse_string(FileAccess.get_file_as_string("res://score/library/"+FULL+".json"))
		if side is Dictionary:
			beat=60./clampf(float(side.get("bpm",108.)),55.,182.)
			start_at=clampf(float(side.get("first",.0)),.0,duration-1.)
	origin=start_at
	REVIEW.mark("moss.echo.start",[phrase,beat,full_take])

func _exit_tree():
	if is_instance_valid(sound) and is_instance_valid(needle) and sound.room_take==needle:sound.close_room()

func _sample(dt:float):
	if is_instance_valid(needle) and needle.playing:
		var head:=needle.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
		if head<last_head-duration*.5:
			origin-=duration
			now-=duration
		last_head=head
		now=maxf(now,head)
	else:
		# The silent / unavailable audio driver must not deadlock the story.
		now+=dt

func _sound(node:Node3D,key:String,level:float,inside:=false):
	if is_instance_valid(sound):sound.point(node,key,level,1.,4.9,false,"glass",inside)

func toggle():
	if not mounted:
		waiting=.0
		_start()
	else:
		paused=not paused
		if is_instance_valid(needle):needle.stream_paused=paused
	_sound(horn if horn else self,"tape_eject_click" if paused else "tape_rewind_click",-15.)
	if paused and is_instance_valid(sound):sound.room_mix(-21.,1500.,1.)
	REVIEW.mark("moss.echo.pause",[paused,now])

func facing_horn()->bool:
	var cam:Camera3D=table.host.cam
	if cam.position.distance_to(hint)>2.74:return false
	var ray:=-cam.global_basis.z
	var at:=hint-cam.position
	var dist:=ray.dot(at)
	if dist<=.0:return false
	var plane:Vector3=record.position if record else hint
	return (at-ray*dist).length()<.218 or (plane-cam.position).cross(ray).length()<.108

func time_in_bar()->float:
	return (now-origin)/beat

func _window()->float:
	var assisted:bool=table.host.host.assist()
	return minf(.475,((.210 if assisted else .145)+minf(.066,.018*retries))/beat)

func strike()->bool:
	if paused or not mounted or phrase>=3:return false
	var pos:=time_in_bar()
	var expected:float=REPLY+float(CALLS[phrase][answers])
	touch=.15
	_sound(clasp,"booth_glass",-11. if absf(pos-expected)<=_window() else -17.)
	if absf(pos-expected)>_window():
		if not explained and table.host.host.signs.current.is_empty():
			explained=table.host.host.aside("4.listen_again",3.67)
		return false
	answers+=1
	REVIEW.mark("moss.echo.reply",[phrase,answers,snappedf((pos-expected)*beat,.001)])
	if answers==CALLS[phrase].size():
		phrase+=1
		answers=0
		played=0
		retries=0
		table.host.save({"echo":phrase})
		table.host.host.perform(little,"reach" if phrase==3 else "nod",.59,clasp.global_position)
		table.puff(clasp.global_position,7,.19)
		if phrase<3:
			origin+=PERIOD*beat
		else:
			_open(.0)
		paint()
	return true

func _open(dt:float):
	# A lid hinged at the back rolls away from both the dolly and the hand.
	open_time+=dt
	var release:=smoothstep(.12,.57,open_time)
	clasp.rotation.z=PI*.5*(1.-release)
	var pivot:=original.origin+Vector3(.0,.0,-.185)
	var lid:=Basis(Vector3.RIGHT,-1.67*smoothstep(.53,1.38,open_time))
	table.glass.transform=Transform3D(lid*original.basis,pivot+lid*(original.origin-pivot))
	if open_time<.54:
		little.position=table.SEAT+Vector3(.0,.007,.055)*release
	elif not ready_to_open:
		if open_time-dt<.54:
			_sound(clasp,"smallbell",-13.)
			table.host.host.perform(little,"wave",1.21,table.host.cam.position)
			REVIEW.mark("moss.echo.latch",phrase)
		little.position=table.SEAT+Vector3(.0,.007,.055)*(1.-smoothstep(.58,1.12,open_time))
		if open_time>=1.38:
			ready_to_open=true
			table.host.book.pop()

func tick(dt:float):
	chorus=maxf(.0,chorus-dt)
	touch=maxf(.0,touch-dt)
	if phrase>=3:_open(dt)
	if waiting>.0:
		waiting-=dt
		if waiting<=.0 and phrase<3:_start()
		return
	if paused or not mounted:
		lamp.light_energy=.0
		paint()
		return
	_sample(dt)
	if is_instance_valid(sound) and is_instance_valid(needle):
		var dist:float=table.host.cam.position.distance_to(hint)
		var strength:=1.-smoothstep(1.47,3.72,dist)
		var lifted:=smoothstep(.18,1.32,open_time)
		sound.room_mix(lerpf(-20.,-10.,strength)-lifted*2.,lerpf(1310.,10500.,lifted),lerpf(1.,.23,strength*(1.-.74*lifted)))
	if record:record.rotation.y-=dt*3.491
	if horn:horn.scale=Vector3.ONE*(.604+.007*exp(-7.*fposmod(time_in_bar(),1.)))
	lamp.light_energy=.19+.24*exp(-4.*fposmod(time_in_bar(),1.))
	if phrase<3:
		var pos:=time_in_bar()
		if pos>=PERIOD:
			origin+=PERIOD*beat
			played=0
			answers=0
			retries+=1
			pos=time_in_bar()
		if pos>=.0 and played<CALLS[phrase].size() and pos>=float(CALLS[phrase][played]):
			played+=1
			_sound(little,"booth_knock",-8.,true)
			chorus=.235
			table.host.host.perform(little,"reach",.245,clasp.global_position)
			REVIEW.mark("moss.echo.call",[phrase,played])
		var lean:=sin(PI*clampf(chorus/.235,.0,1.))
		little.position=table.SEAT+Vector3(.0,.007,.041)*lean
		clasp.rotation.z=PI*.5+.073*lean
	paint()

func paint():
	if not shell:return
	shell.set_shader_parameter("locks",float(phrase))
	var pos:=time_in_bar()
	var cue:=.0
	if mounted and not paused and phrase<3:
		var expect:float=REPLY+float(CALLS[phrase][answers])
		cue=clampf((pos-expect+1.35)/1.35,.0,1.)
		if pos>expect+_window():cue=.0
	shell.set_shader_parameter("cue",Vector3(cue,chorus/.235,touch/.15))
