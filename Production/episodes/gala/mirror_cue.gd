extends RefCounted
# The stage follows the player's eye. Soyo has time to cross to the cord
# even when a player catches the light on the very first pass.
const SOURCE:=Vector3(0.,7.858,-145.145)
const TURN:=3.05
const HELD:=.42
const SPARK:=["ffdf99","fbe4ff","a6ceff","ffe0a5","9efff1","e3c2ff"]
var g
var shafts:Array[MeshInstance3D]=[]
var crown:OmniLight3D
var core:MeshInstance3D
var gleam:OmniLight3D
var cue:OmniLight3D
var caught:=false
var addressed:=false
var manual:=false
var advice:=.0
var fatigue:=.0
var flare:=.0
var aligned:=.0
var quiet:=false

func hang(episode):
	g=episode
	var at:Vector3=g.disco.global_position
	crown=g._lamp(g.scene,at-Vector3.UP*.738,"ffedce",12.44,.0)
	crown.light_size=.49
	gleam=g._lamp(g.scene,g.bronze.global_position+Vector3.UP*1.452,"c1e8ff",3.32,.0)
	gleam.light_size=.13
	cue=g._lamp(g.scene,g.cord.to_global(Vector3(.0,1.743,.337)),"ff7962",2.811,1.12)
	cue.light_size=.113
	for j in SPARK.size():
		var lamp=g.spectacle._beam(g.scene,.066,1.431,SPARK[j],.0)
		lamp.hide()
		shafts.append(lamp)
	core=g.spectacle._beam(g.scene,.115,.029,"fff6dd",.0)
	core.hide()

func reset():
	caught=bool(g.curtain_open)
	addressed=bool(g.has_cover)
	manual=addressed
	advice=.0
	fatigue=.0
	flare=.0
	aligned=.0
	quiet=bool(g.host.controls.prefs.reduced)
	extinguish()

func extinguish():
	crown.light_energy=.0
	gleam.light_energy=.0
	cue.light_energy=.0
	core.hide()
	g.reflection.hide()
	for light in shafts:light.hide()

func guide(dt:float):
	quiet=bool(g.host.controls.prefs.reduced)
	if not addressed and not g.host.changing and dt>.0:
		addressed=true
		g._voice("5.soyo_beckon",g.soyo,5.627)
		g.host.perform(g.anon,"nod",1.432,g.soyo.global_position+Vector3.UP)
	var t:float=g.stage_elapsed
	if g.has_cover:manual=true
	if t>TURN or quiet:return
	# First-person glance, never a forced change to the player's yaw.
	advice=move_toward(advice,.0 if manual else 1.,dt*(5.8 if manual else 3.6))
	if advice<.001:return
	var ball:Vector3=g.disco.global_position
	var cord:Vector3=g.cord.to_global(Vector3(.0,1.428,.0))
	var mark:=ball.lerp(cord,smoothstep(.927,2.04,t))
	var ray:Vector3=g.cam.global_position.direction_to(mark)
	var envelope:=advice*smoothstep(.0,.63,t)*(1.-smoothstep(2.39,TURN,t))
	if ray.dot(-g.cam.global_basis.z)<.57:return
	var target:=Basis.looking_at(ray,Vector3.UP)
	g.cam.basis=g.cam.basis.slerp(target,.89*envelope)

func charge(dt:float):
	if not g.has_cover or g.curtain_open:return
	var look:Vector3=-g.cam.global_basis.z
	var eye:Vector3=g.cam.global_position
	var mark:Vector3=g.disco.global_position
	var source_dot:=look.dot(eye.direction_to(SOURCE))
	var mark_dot:=look.dot(eye.direction_to(mark))
	# Crossing the lit rug offers the forgiving path. Looking up at either
	# end of the reflected beam catches it earlier, from further away.
	var in_reach:bool=g.pos.z< -136.26 and absf(g.pos.x)<7.22
	var steady:bool=g.spotlight_on and in_reach
	var under:bool=steady and absf(g.pos.x)<4.8 and g.pos.z< -141.82
	fatigue=move_toward(fatigue,2.1 if under else .0,dt)
	var direct:=maxf(source_dot,mark_dot)
	var lit_boost:bool=bool(g.colour)
	var centred:bool=steady and (direct>(.55 if g.assist else .62) or fatigue>(.22 if g.assist else .55) or lit_boost)
	aligned=move_toward(aligned,1. if centred or caught else .0,dt*5.5)
	if not caught:
		var charge_rate:float=(1.8 if lit_boost else 1.15) if centred else .42
		g.covered_secs=move_toward(g.covered_secs,HELD if centred else .0,dt*charge_rate)
		if g.covered_secs>=HELD-.0001:
			caught=true
			g.host.foley.point(g.disco,"chime",-4.2,1.08,22.)
	if g.soyo_arrived and caught:g._release()

func burst():
	g.host.foley.play_cue("electric",-3.2,1.08)
	g.host.foley.point(g.disco,"ch5_chandelier_shards",-3.5,1.05,32.)
	g.host.foley.point(g.disco,"chime",-3.8,1.16,28.)
	for row in g.guards:
		var servant:Node3D=row[0]
		if servant.visible:
			servant.set_meta("held",servant.position)
			servant.set_meta("blind",true)
	g.flare=.95 if not quiet else .24
	g.shiver=.55 if not quiet else .0
	if g.host.automated:print("BALLROOM MIRROR ",g.covered_secs," light ",g.spotlight_on," ally ",g.soyo_arrived)

func light(dt:float):
	quiet=bool(g.host.controls.prefs.reduced)
	var t:float=g.pull_elapsed if g.curtain_open else 9.
	# One flash, a long prismatic afterglow, no rapid full-frame alternation.
	var tail:=1.-smoothstep(.83,3.02,t)
	flare=tail*(.524+.476*(1.-smoothstep(.0,.326,t)))
	var disco_boost:float=g.disco_burst*(10. if quiet else 30.)
	crown.light_energy=(.19+aligned*2.8)*(1.-smoothstep(.0,.5,t) if g.curtain_open else 1.)+flare*(8.5 if quiet else 46.)+disco_boost
	cue.light_energy=(.597+1.327*smoothstep(1.,1.8,float(g.stage_elapsed)))*(1.-smoothstep(.52,1.33,t) if g.curtain_open else 1.)
	gleam.light_energy=.0 if g.has_cover else 1.28+.233*cos(g.stage_elapsed*3.11)
	var speed:float=.24 if quiet else 1.
	g.disco.rotation.y+=dt*flare*8.34*speed
	for i in shafts.size():
		var node:=shafts[i]
		node.visible=tail>.004
		if not node.visible:continue
		var angle:=float(i)*TAU/6.+t*speed*(2.46+.213*i)+.693
		var edge:=Vector3(8.23*cos(angle),-.14,8.267*sin(angle))
		var point:Vector3=g.disco.position+edge-Vector3.UP*4.98
		var start:Vector3=g.disco.position+edge.normalized()*.597
		g.spectacle._span(node,start,point)
		node.material_override.set_shader_parameter("gain",tail*(.223 if quiet else .679))
		g._beam_to(g.stage_beams[i],start,point,false,SPARK[i])
		g.stage_beams[i].show()
		g.stage_beams[i].get_node("Follow").light_energy=tail*(9. if quiet else 34.)

func link(visible:bool):
	var strength:=aligned if not g.curtain_open else 1.-smoothstep(.417,1.078,float(g.pull_elapsed))
	core.visible=visible and strength>.002
	g.reflection.visible=core.visible
	if not core.visible:return
	var start:Vector3=g.held.to_global(Vector3(.0,.141,.0))
	var stop:Vector3=g.disco.global_position
	g.spectacle._span(core,stop,start)
	g.spectacle._span(g.reflection,stop,start)
	core.material_override.set_shader_parameter("gain",strength*(1.22 if quiet else 2.537))
	g.reflection.material_override.set_shader_parameter("gain",strength*(1.831 if quiet else 3.639))
	g.reflection.material_override.set_shader_parameter("time",g.clock)
