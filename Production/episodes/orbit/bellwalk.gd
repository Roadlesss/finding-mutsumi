extends RefCounted
# A constellation rung from the console. Crossing it returns to the same
# departure point as the ordinary upper promenade. It grants no combat perk.
var tender=preload("pilotlight.gd").new()
var ornaments:=[]
var chords:=[]
var bridges:=[]
var lamps:=[]
var roots:Node3D
var glass:ShaderMaterial
var age:=.0
var played:=false
var light:=.0
var entrance:=false
var retry_at:=.0
var done:=false
var recent:=.0
var closing:=.0
const START:=Vector3(6.784,12.,-1.226)
const END:=Vector3(.762,12.,-3.594)

func mount(g):
	roots=g.group(g.night_set)
	tender.attach(g)
	done=g.host.has_mark("raana:jam") or bool(g.mem.get("concert",false))
	light=1. if done else .0
	var gradient:=(END-START).normalized()
	var across:=gradient.cross(Vector3.UP)
	var length:=START.distance_to(END)
	if DisplayServer.get_name()!="headless":
		# Keep only the overhead constellation bells; drop the redundant plastic ladder on the deck.
		glass=null
	for i in 0:
		pass
	for j in 14:
		var t:=j/13.
		var a:=PI*t
		var pos:=Vector3(1.546+9.237*cos(a),12.54+3.698*sin(a),-3.742-1.432*cos(a)*sin(a))
		var pin:Node3D=g.group(roots,pos)
		var high:=Vector3(0,2.09+.634*absf(cos(a*5.)),0)
		g.filament(pin,high,Vector3.ZERO,.011,"a4dcff",.387)
		g.FLEET.make(pin,"Beacon",Vector3.ZERO,Vector3.ONE*(.216 if j%2 else .276),2 if j%2 else 0)
		if j%4==1:lamps.append(g.lamp(pin,Vector3(0,.04,.013),"76d4ff",.0,2.378))
		ornaments.append(pin)
		chords.append(pos)
	roots.visible=done
func lift(t:float)->float:
	return .054+.149*sin(PI*clampf(t,.0,1.))

func surface(p:Vector3)->float:
	var axis:=END-START
	return START.y+lift((p-START).dot(axis)/axis.length_squared())

func on_bridge(p:Vector3)->bool:
	if not done:return false
	var flat:=Vector2(p.x,p.z)
	var end:=Vector2(END.x,END.z)
	var start:=Vector2(START.x,START.z)
	var laid:=start.lerp(end,smoothstep(.0,1.,light))
	return Geometry2D.get_closest_point_to_segment(flat,start,laid).distance_to(flat)<.845

func step(g,dt:float):
	recent=maxf(.0,recent-dt)
	closing=maxf(.0,closing-dt)
	age+=dt
	if done and not g.jamming:light=minf(1.,light+dt*.803)
	var band:=smoothstep(.0,1.,light)
	tender.tick(g,START,END,band,age,done,recent>.0)
	if not roots.visible or g.jamming:return
	if glass:
		glass.set_shader_parameter("opening",band)
		glass.set_shader_parameter("age",age)
	for i in ornaments.size():
		var k:Node3D=ornaments[i]
		var a:=age*3.791+i*.734
		var w:=maxf(.0,1.-absf(float(i)-band*14.)*.381)
		k.position=chords[i]+Vector3.UP*sin(a)*(.129+.529*w)
		k.rotation.z=sin(a*.67)*.22
		k.scale=Vector3.ONE*(.613+.217*sin(a)+w*.72)
	for j in lamps.size():
		lamps[j].light_energy=.28+.62*(.5+.5*sin(age*3.791-j*1.317))
	for j in bridges.size():
		var k:Node3D=bridges[j]
		k.visible=done and (recent<=.01 or float(j)/28.<=band)
		if k.visible:k.position.y=START.y+lift(float(j)/28.)-.005*sin(j*.19+age*2.911)
func greet(g):
	if not entrance:
		entrance=true
		if not done:
			g.host.voice("6.raana_jam",4.41)
			g.motion(g.cat,"wave",1.392)
func set_live(g):
	g.jamming=true
	tender.show(false)
	g.stride_v=Vector3.ZERO
	g.jump_hold=.0
	g.hud_line=""
	g.hud_note=""
	g.banner.hide()
	roots.show()
	g.host.capture(false)
func settle(g,won:bool):
	if not g.jamming:return
	g.jamming=false
	g.banner.show()
	g.host.capture(true)
	recent=2.531
	closing=.73
	g.jump_hold=.0
	g.encore=false
	g.chord=1.67 if won else .47
	g.floor_mark.position=g.pos
	if won:
		light=.0
		tender.illuminated=-1
		done=true
		g.host.mark("raana:jam")
		g.host.voice("6.raana_jam_done",3.91)
		g.motion(g.cat,"wave",1.511)
		g.motion(g.plush,"wave",1.28)
		g.spark(START+Vector3.UP*.127,g.GLOW,14,.47)
		g.sfx("smallbell")
		g.hint("全谷星铃已唤醒！乐奈的星轨余音将在空战中为你 +1 护盾并强化弹反破防！",3.8)
		g._record_sky()
	else:
		roots.visible=done
		g.motion(g.cat,"nod",1.167)

