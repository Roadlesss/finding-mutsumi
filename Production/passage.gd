extends Node3D
# The hatch and split scenic flat remain separate practical pieces.
var g
var floor_y:=3.79
var panels:Array[Node3D]=[]
var hatches:Array[Node3D]=[]
var spill:OmniLight3D
var flakes:Array[MeshInstance3D]=[]
var open:=false
var burst:=false
var carriage
var buildings:Array[Node3D]=[]
var last_time:=0.
var rng:=RandomNumberGenerator.new()
const INK:="0d2035"
const RED:="c35447"
const GOLD:="e1b675"
const JADE:="286361"
const PAPER:="f7e7c3"
func group(parent:Node3D,p:Vector3)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n
func panel(n:Node3D,p:Vector3,d:Vector3,c:String,e:=0.,solid:=false)->MeshInstance3D:
	return g.box(n,p,d,c,solid,e)
func setup(context):
	g=context
	rng.seed=42079
	var world:=group(self,Vector3(0,floor_y,0))
	# Inverted green flats. Staggered seams let the lit splinters read on both sides.
	for s in [-1,1]:
		var arm:=group(world,Vector3(s*1.72,0,44.08))
		panels.append(arm)
		for j in 16:
			var zig:=.062*sin(j*1.23)+.095*cos(j*1.57)
			var w:float=2.18-s*zig
			var y:=.102+j*.204
			panel(arm,Vector3(s*(-1.718+w*.5)+zig,y,0),Vector3(w,.209,.19),"275250" if j%3 else "23524e")
			panel(arm,Vector3(-s*1.728+zig,y,-.11),Vector3(.056,.22,.055),GOLD,.19).rotation.z=.34*sin(j*1.4)
		panel(arm,Vector3(-s*.54,1.62,.1),Vector3(2.23,3.24,.15),INK,0.,true)
		for y in [.3,2.87]:
			panel(arm,Vector3(-s*.74,y,-.132),Vector3(1.94,.057,.05),GOLD,.21)
		for x in [-1.48,-.32]:
			panel(arm,Vector3(s*x,1.57,-.13),Vector3(.035,2.54,.05),"99c192")
		var wing:=group(world,Vector3(s*1.34,0,43.31))
		hatches.append(wing)
		for y in [.22,2.84]:
			panel(wing,Vector3(-s*.625,y,-.155),Vector3(1.2,.077,.077),GOLD,.3)
	for i in 24:
		var scrap:=panel(world,Vector3.ZERO,Vector3(.06+rng.randf()*.086,.018,.048+rng.randf()*.075),GOLD if i%3 else PAPER,.29)
		scrap.hide()
		flakes.append(scrap)
	# The real, batched chapter-three train with the rear door open. The shell is
	# already present behind the cracked flat before its first screen appearance.
	var coach=load("res://episodes/rail/scenery.gd").new()
	carriage=coach
	world.add_child(coach)
	coach.position=Vector3(0,-.019,51.24)
	coach.rotation.y=PI
	coach.train_preview()
	var floor_in=panel(world,Vector3(0,-.145,51.26),Vector3(4.62,.27,10.82),INK,.0,true)
	floor_in.hide()
	# A pair of brass lips outline the actual final jump. The narrow footboard on the right is walkable.
	for z in [44.274,45.888]:
		panel(world,Vector3(.0,.007,z),Vector3(3.112,.029,.077),GOLD,.72)
	for x in [-1.293,-.654]:
		panel(world,Vector3(x,-.029,45.082),Vector3(.062,.085,1.639),GOLD,.33)
	panel(world,Vector3(-.974,-.034,45.085),Vector3(.662,.078,1.645),"7b4333",.0,true)
	for j in 6:panel(world,Vector3(-.974,.008,44.41+j*.276),Vector3(.577,.021,.106),"af7546",.17)
	for side in [-1.,1.]:
		var curb=panel(world,Vector3(2.34*side,1.34,51.26),Vector3(.22,3.33,10.7),INK,0.,true)
		curb.hide()
	for side in [-1,1]:
		# The first 60 cm of the old set remain behind the moving cardboard city.
		panel(world,Vector3(side*3.58,1.31,50.),Vector3(.12,5.21,13.4),"192041",.12)
		for j in 17:
			var flat:=group(world,Vector3(side*3.17,.01,44.+j*.75))
			buildings.append(flat)
			var h:=rng.randf_range(.42,2.62)
			var glow:String=["d95578","389fd2","ff9943"][j%3]
			panel(flat,Vector3(0,h*.5,0),Vector3(.12,h,.72),"222348")
			panel(flat,Vector3(-side*.085,h,0),Vector3(.063,.04,.72),glow,1.32)
			for k in 3:panel(flat,Vector3(-side*.081,h-.29*k-.14,0),Vector3(.057,.067,.21),glow,.91)
	spill=OmniLight3D.new()
	world.add_child(spill)
	spill.position=Vector3(0,1.79,45.55)
	spill.add_to_group("task_light")
	spill.light_color=Color("f3b78b")
	spill.omni_range=7.5
	spill.light_energy=1.638
	for j in 4:
		var dome=OmniLight3D.new()
		world.add_child(dome)
		dome.position=Vector3(.23 if j%2==1 else -.23,2.156,46.11+2.621*j)
		dome.light_color=Color("ffca87")
		dome.light_energy=2.476
		dome.omni_range=5.428
		dome.add_to_group("task_light")
	for sign0 in [-1.,1.]:
		var rail0=group(world,Vector3(sign0*1.636,.0,45.793))
		for k in 4:
			panel(rail0,Vector3(.003,1.443+k*.042,.0),Vector3(1.22,.031,.012),"855f34" if k%2 else "d39949",.43)
		panel(rail0,Vector3(-.851*sign0,1.377,.007),Vector3(.059,2.72,.065),GOLD,.39)
		panel(rail0,Vector3(-.709*sign0,1.377,.007),Vector3(.021,2.72,.065),GOLD,.58)
		panel(rail0,Vector3(.0,1.911,-.043),Vector3(.318,.524,.092),INK,.132)
		panel(rail0,Vector3(0,1.911,-.092),Vector3(.23,.391,.071),GOLD,1.875)
		for k in [-1.,1.]:
			panel(rail0,Vector3(.0,1.911+.196*k,-.117),Vector3(.289,.046,.091),GOLD,.365)
		panel(rail0,Vector3(.0,1.912,-.14),Vector3(.029,.421,.056),GOLD,.227)
	panel(world,Vector3(0,2.87,45.784),Vector3(4.39,.039,.081),GOLD,.48)
	reset()
func reset():
	open=false
	burst=false
	for i in 2:
		panels[i].position.x=(2*i-1)*1.72
		panels[i].rotation.z=0.
		hatches[i].rotation.y=0.
	for n in flakes:n.hide()
func tick(t:float):
	for i in 2:
		var s:=2*i-1
		hatches[i].rotation.y=s*1.58*smoothstep(.39,1.07,t)
		var a:=smoothstep(.66,1.22,t)
		panels[i].position.x=s*(1.72+1.72*a+.066*sin(t*26.0)*a)
		panels[i].rotation.z=s*a*-.065
	if t>.67 and not burst:
		burst=true
		g.kick=.9
		g.sfx("split")
	if not burst:return
	carriage.preview_tick(clampf(t-last_time,0.,.042))
	last_time=t
	for j in buildings.size():buildings[j].position.z=44.+fposmod((j%17)*.75-t*6.,12.75)
	spill.light_energy=1.516+.113*sin(t*7.)
	var f:=t-.67
	for i in flakes.size():
		var part:=flakes[i]
		part.visible=f<1.36
		if part.visible:
			part.position=Vector3(sin(i*73.)*(f*2+.13),.18+i*.13+.52*f-3.54*f*f,43.76-f*(1.66+sin(i*1.9)))
			part.rotation=Vector3(i+5*f,11*f-i,3*f)
	open=t>1.15
