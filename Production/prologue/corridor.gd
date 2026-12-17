extends Node3D
## Gantry bells, the crossed-out noticeboard and the clerk's sash are practical effects.
const INK:="0d2940"
const TEAL:="08736c"
const RED:="c33540"
const GOLD:="f4aa45"
const WHITE:="fff4d3"
const H:=1.8
var s
var g
var ticker:=0.
var hitbox:Node3D
var flash:Node3D
var hint:Node3D
var notice:Node3D
var reading:=-1.
var latches:Array[Node3D]=[]
var counter:Array[Node3D]=[]
var pressed:=[false,false]
var trailing:Array[Node3D]=[]
var pendulum:Node3D
var sheets:Array[Node3D]=[]
var eye:Node3D
var pressure:=0.
var weights:Array[Node3D]=[]
var crease:Array[Node3D]=[]
var gliders:Array[Node3D]=[]
var book_score:Node3D
var warning:Node3D
var cutouts:Array[Node3D]=[]
var signal_lamps:Array[Node3D]=[]
var lamp_time:=0.
var pulling:Array[Tween]=[]
var high:OmniLight3D
func joint(parent:Node3D,p:Vector3)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n

func box(parent:Node3D,p:Vector3,dim:Vector3,tint:String,e:=0.0):
	return g.box(parent,p,dim,tint,false,e)

func ring(parent:Node3D,p:Vector3,r:float,w:float,c:String,e:=0.0)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	var m:=TorusMesh.new()
	m.inner_radius=r-w
	m.outer_radius=r+w
	m.rings=36
	m.ring_segments=6
	n.mesh=m
	n.material_override=g.trim_stock(c,e)
	parent.add_child(n)
	n.position=p
	return n

func disk(parent:Node3D,p:Vector3,r:float,h:float,c:String,e:=0.0,axis:=false)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	var m:=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=h
	m.radial_segments=36
	n.mesh=m
	n.material_override=g.trim_stock(c,e)
	parent.add_child(n)
	n.position=p
	if axis:n.rotation.x=PI*.5
	return n

func _clock(at:Vector3,side:int):
	var n:=joint(self,at)
	n.rotation.y=side*PI*.622
	disk(n,Vector3.ZERO,1.82,.44,INK,0.,true)
	disk(n,Vector3(0,0,.24),1.69,.078,WHITE,.31,true)
	ring(n,Vector3(0,0,.31),1.646,.055,GOLD,.21).rotation.x=PI*.5
	for i in 12:
		var t:=float(i)*TAU/12.
		box(n,Vector3(sin(t)*1.42,cos(t)*1.42,.315),Vector3(.091,.27 if i%3 else .355,.052),INK).rotation.z=-t
	pendulum=joint(n,Vector3(0,0,.418))
	box(pendulum,Vector3(0,.62,0),Vector3(.09,1.43,.065),RED)
	box(n,Vector3(.23,-.388,.389),Vector3(.123,1.16,.05),INK).rotation.z=.56
	disk(n,Vector3(0,0,.477),.12,.13,RED,.22,true)

func _hazards():
	hint=joint(self,Vector3(.62,.1,-3.))
	for i in 17:
		var z:float=i*.738
		for side in [-1,1]:
			box(hint,Vector3(side*.93,z*.15,z),Vector3(.072,.029,.37),"f2c567",.49).rotation.x=-.149
	_clock(Vector3(6.17,1.2,5.7),-1)
	# A ruled takeoff mark and two folded paper gliders demonstrate the arc.
	# The down-facing symbols several metres beyond belong to the next obstacle.
	book_score=joint(self,Vector3.ZERO)
	for x in [-1.57,1.57]:
		var guide:=preload("res://prologue/workshop.gd").take("Whistle")
		book_score.add_child(guide)
		gliders.append(guide)
		guide.hide()
		for k in 3:
			for side in [-1.,1.]:
				box(book_score,Vector3(x+side*.142,.028,-26.94+k*.318),Vector3(.356,.015,.108),"167773").rotation.y=side*.58
				box(book_score,Vector3(x+side*.135,.041,-26.94+k*.318),Vector3(.317,.017,.064),WHITE,.64).rotation.y=side*.58
	box(book_score,Vector3(0,.025,-26.07),Vector3(6.5,.032,.119),"c28335")
	box(book_score,Vector3(0,.047,-26.07),Vector3(6.5,.011,.052),"ffe07c",.92)
	for j in 9:
		var x:float=-3.2+j*.8
		var fold:=joint(book_score,Vector3(x,.036,-24.354))
		crease.append(fold)
		box(fold,Vector3(0,.275,.508),Vector3(.059,.568,.078),"532342").rotation.x=-.412
		box(fold,Vector3(0,.275,.446),Vector3(.062,.567,.068),"b03f40").rotation.x=.414
		disk(fold,Vector3(0,.275,.462),.057,.12,GOLD,.21,true).rotation.y=PI*.5
		box(book_score,Vector3(x,.022,-23.77),Vector3(.518,.021,.055),"2b827a",.49)
	hitbox=joint(self,Vector3(0,.045,-10.8))
	for side in [-1,1]:
		var n:=ring(hitbox,Vector3.ZERO,.78 if side<0 else .68,.026,RED if side<0 else GOLD,.6)
		n.scale.z=.66
	for j in 4:
		for side in [-1,1]:
			box(s.bar,Vector3(side*(3.588-.086*(j%2)),.31+.32*j,-.172),Vector3(.332,.115,.048),GOLD,.34).rotation.z=side*.62
	# Only the three moving hazards need warning lamps. The bridge cue is
	# drawn directly on its slate, with no loose box at the old board site.
	for z in [-25.12,-17.7,-10.74,19.12,24.2,28.01,36.38]:
		var y:=H if z>0 else 0.
		for side in [-1.,1.]:
			var bracket:=joint(self,Vector3(side*3.51,y+1.21,z))
			bracket.rotation.y=-side*.27
			if z<0.:
				disk(bracket,Vector3(0.,-.706,.0),.035,.986,INK)
				disk(bracket,Vector3(0.,-1.173,.0),.083,.074,GOLD)
			box(bracket,Vector3.ZERO,Vector3(.32,.44,.21),INK)
			disk(bracket,Vector3(0,.023,-.112),.12,.041,WHITE,.54,true)
			var n:=disk(bracket,Vector3(0,.023,-.144),.094,.021,RED,1.24,true)
			signal_lamps.append(n)
	# The broken ruler's path is a physical shadow with a bright cutting edge.
	warning=joint(self,Vector3.ZERO)
	ring(warning,Vector3.ZERO,1.55,.052,"e34231",.93)
	ring(warning,Vector3.ZERO,1.33,.025,"ffbe58",.56)
	for side in [-1,1]:
		for j in 4:
			box(warning,Vector3(side*.07,0,.27+j*.23),Vector3(.25,.022,.049),RED,.94).rotation.y=side*.46
	flash=joint(self,Vector3.ZERO)
	for i in 3:
		ring(flash,Vector3(0,.085*i,0),.71-.093*i,.023,"fff8bc",1.05)

func _story():
	# Both sides of the same open score are legible when it comes up to the lens.
	var music=preload("res://prologue/campus/scores/folio.gd")
	notice=joint(g.cam,Vector3(0,-.11,-.46))
	notice.visible=false
	notice.scale=Vector3.ONE*.84
	for side in [-1.,1.]:
		var p=music.put(notice,6 if side<.0 else 7,Vector3(.105*side,.0,.001),.211,.297)
		p.rotation.y=-.091*side
		p.set_instance_shader_parameter("bounce",.241)
	for n in notice.get_children():
		if n is GeometryInstance3D:
			n.layers=1<<19
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in 11:
		var n:=joint(self,Vector3.ZERO)
		music.put(n,j+1,Vector3.ZERO,.18,.255)
		sheets.append(n)
		n.hide()
	high=OmniLight3D.new()
	high.light_color=Color("d24932")
	high.omni_range=9.
	add_child(high)

func setup(school):
	s=school
	g=s.game
	_hazards()
	_story()
	reset()

func read_note():
	notice.show()
	reading=0.

func begin(kind:int):
	lamp_time=1.54
	if kind==2:
		for i in sheets.size():
			sheets[i].position=Vector3(sin(i*4.35)*1.68,H+2.85+sin(i),32.65+cos(i*1.443))
			sheets[i].show()

func reset():
	for tw in pulling:
		if tw.is_valid():tw.kill()
	pulling.clear()
	lamp_time=0.
	pressure=0.
	warning.hide()
	flash.hide()
	for n in sheets:n.hide()
	notice.hide()
	reading=-1.

func tick(dt:float,p:Vector3):
	ticker+=dt
	pendulum.rotation.z=-floorf(ticker)*TAU/60.
	hint.visible=not g.lens
	hitbox.position.x=s.desk.position.x
	for n in crease:
		n.scale.y=maxf(.02,-sin(s.paper.rotation.x)*1.47)
		n.scale.z=maxf(.02,cos(s.paper.rotation.x)*1.45)
	var performing:bool=p.z< -24.95 and p.z> -32. and s.first_trigger>=0. and s.next_paper<=0.
	for j in gliders.size():
		var t:=fposmod(s.first_trigger,1.73)/(.852 if g.easy else .683)
		var n:=gliders[j]
		n.visible=performing and t<1.
		if not n.visible:continue
		var side:float=-1. if j==0 else 1.
		n.position=Vector3(side*(1.31+.42*t),.19+1.27*4.*t*(1.-t),-26.76+4.57*t)
		n.rotation=Vector3(-atan(1.32*(1.-2.*t)),side*.134,side*.833*sin(t*PI))
		n.scale=Vector3.ONE*.0012*(.08+.92*smoothstep(.0,.099,t)*(1.-smoothstep(.87,1.,t)))
	for i in signal_lamps.size():
		var n:=signal_lamps[i]
		var close:bool=absf(p.z-n.get_parent().position.z)<6.
		n.visible=close and p.z<9.
	if reading>=0:
		reading+=dt
		var a:=smoothstep(0.,.29,reading)-smoothstep(1.89,2.19,reading)
		notice.position.y=lerpf(-.48,-.084,a)
		notice.position.x=-.081*a
		notice.rotation.z=-.16+.056*a
		if reading>=2.2 or g.painting>=0 or s.checkpoint>=4:
			reading=-1.
			notice.hide()
	if s.chase==0:
		for n in latches:n.hide()
	high.position=Vector3(0,H+2.64,clampf(p.z+1.27,11.,103.))
	var k:=1. if s.chase>0 else 0.
	pressure=move_toward(pressure,k,dt*3.6)
	if lamp_time>0.:lamp_time-=dt
	high.light_energy=pressure*(.21+.077*sin(ticker*4.2)+.539*maxf(lamp_time,0.))
	warning.visible=s.windup>0. and not s.is_dazed()
	warning.position=Vector3(s.shadow.position.x,H+.04,s.shadow.position.z)
	warning.scale=Vector3.ONE*(.74+s.windup*.27)
	flash.visible=s.strike>.03
	flash.position=warning.position
	flash.scale=Vector3.ONE*(.34+(1.-s.strike)*2.59)
	if s.chase==2:
		for i in sheets.size():
			var n:=sheets[i]
			if not n.visible:continue
			n.position.y-=dt*(1.1+sin(i)*.43)
			n.position.z+=dt*(1.3+sin(i*.52)+(4.94 if s.asked else 0.))
			n.position.x+=dt*cos(ticker+i*1.37)
			n.rotation=Vector3(ticker*6.+i,ticker*1.82+i,ticker*4.2)
			if n.position.y<H+.24 or n.position.z>40.:n.hide()

