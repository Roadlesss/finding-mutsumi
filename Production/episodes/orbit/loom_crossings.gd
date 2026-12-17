extends RefCounted
const BOOK=preload("res://wording.gd")
# Two hand-set crossings replace the recurring procession of ledges.
# Coordinates are expressed along the unfolded curtain, never screen x.
const START=132.
const FINISH=176.
const LANES=[1,-1,0,1,0,-1]
const HEIGHT=2.81
var g
var ride:=false
var cart:Node3D
var track:=0
var step:=0
var distance:=0.
var gates:=[]
var bulbs:=[]
var axle:=[]
var angle:=0.
var brake:=false
var lamps:=[]
var flash:=0.
var failed:=0.
var forward:=true

func v(x:float,y:float,z:=0.)->Vector3:return Vector3(x,y,z)
func setup(game):
	g=game
	gates.clear()
	bulbs.clear()
	axle.clear()
	lamps.clear()
	ride=false
	brake=false
	angle=0.
	cart=null

func build(n:Node3D):
	if g.roll==1:_star_bridge(n)
	else:_gears(n)

func _star_bridge(n:Node3D):
	# Pure Hollow-Knight star-pogo + double-jump/dash viaduct (replaces old 3-lane barrier race).
	g.cable(n,g._at(START,3.4,-1.85),g._at(FINISH,3.4,-1.85),1.6,.075,g.AZURE)
	g.cable(n,g._at(START,1.1,-2.25),g._at(FINISH,1.1,-2.25),.95,.055,g.GLOW)
	var star_u:Array[float]=[138.2,144.6,151.0,157.4,163.8,170.0]
	var star_y:Array[float]=[.75,1.85,2.55,2.55,1.85,.95]
	for i in star_u.size():
		var p:Vector3=g._at(star_u[i],star_y[i],.0)
		var sig:Node3D=g.group(n,p)
		g.STONE.gem(sig,Vector3.ZERO,2 if i%2==0 else 0)
		g.ring(sig,Vector3.ZERO,.72,.042,g.GLOW if i%2==0 else g.AZURE,1.45).rotation.x=PI*.5
		g.filament(n,p+v(0,.65,-.35),p+v(0,8.2,-.35),.024,g.RIM,.48)
		g.pings.append([sig,-1])
	# Mid-height recovery stones so a missed pogo still has a thrilling save window.
	g._ledge(g._at(141.4,-.78,.0),2.65,"r",n,1)
	g._ledge(g._at(154.2,-.35,.0),3.1,"s",n,0)
	g._ledge(g._at(166.9,-.78,.0),2.65,"r",n,1)

func _gears(n:Node3D):
	for i in 3:
		var p:Vector3=g._at(START+8.+14.*i,2.41+(i%2)*3.,-1.341)
		var hub:Node3D=g.group(n,p)
		var color:String=g.GLOW if i==1 else g.AZURE
		g.STONE.stamp(hub,"dial",Vector3.ZERO,Vector2.ONE*9.477,2 if i==1 else 0)
		var lamp:MeshInstance3D=g.oval(hub,v(0,0,.301),v(.936,.936,.471),color,.93)
		lamps.append(lamp)

		var feet:=[]
		for j in 4:
			var d:Dictionary=g._ledge(p+v(0.,0.,1.341),2.96,"gondola",n,1)
			feet.append(d)
			g.ring(d.node,v(0,-.381,-.642),.353,.062,color,.646).rotation.x=PI*.5
		axle.append([hub,feet,1. if i%2==0 else -1.])
		g.batch(hub)
	move(0.)

func reset():
	ride=false
	failed=0.
	track=0
	distance=0.
	step=0
	flash=0.
	if is_instance_valid(cart):
		cart.position=g._at(START,0.)
		for n in bulbs:n.show()
	if not axle.is_empty():
		angle=0.
		brake=false
		move(0.)

func move(dt:float):
	if axle.is_empty():return
	if not brake:angle+=dt*(.359 if g.safe else .612)
	for i in axle.size():
		var row:Array=axle[i]
		var k:Node3D=row[0]
		k.rotation.z=angle*row[2]
		lamps[i].material_override=g.mat(g.MINT,1.42) if brake else g.mat(g.GLOW if i==1 else g.AZURE,.94)
		for j in 4:
			var n:Node3D=row[1][j].node
			var old:=n.position
			var a:=k.rotation.z+j*PI*.5
			n.position=k.position+v(cos(a)*4.34,sin(a)*4.34,1.341)
			if g.grounded and g.active_pad>=0 and g.active_pad<g.ledges.size() and g.ledges[g.active_pad].node==n:
				g.pos+=n.position-old

func near_start()->bool:
	return is_instance_valid(cart) and absf(g._u()-START)<2.53 and absf(g.pos.y-g.stem_layer)<.4 and g.grounded

func prompt():
	if g.roll==1 and g._u()>=START-3.5 and g._u()<START+5.5:
		g.hud_line="空中 "+g.key("back")+"+"+g.key("action")+" 下劈星晶连跳 · 配二段跳/"+g.key("sprint")+"冲刺飞跃断桥"
	elif g.roll==2 and g._u()>=START-2.5 and g._u()<FINISH-1.36:
		g.hud_line=g.key("alt_action")+(BOOK.text("u6423ea3a68") if brake else BOOK.text("u8a0855b02b"))

func input(e:InputEvent)->bool:
	if ride:
		if e.is_action_pressed("forward") or e.is_action_pressed("back"):
			track=clampi(track+(1 if e.is_action_pressed("forward") else -1),-1,1)
			g.sfx("click")
		return true
	if near_start() and e.is_action_pressed("extra"):
		reset()
		ride=true
		g.sfx("motor")
		g.stride_v=Vector3.ZERO
		g.jump_hold=0.
		g.dash_t=0.
		g.grounded=true
		g.act("crouch",.43,true)
		return true
	if not axle.is_empty() and g._u()>=START-3 and g._u()<FINISH and e.is_action_pressed("alt_action"):
		brake=not brake
		g.sfx("guard" if brake else "rail")
		g.burst(g.pos+Vector3.UP,g.MINT,1.2,true)
		return true
	return false

func run(dt:float):
	if failed>0.:
		failed-=dt
		if failed<=0.:
			g._reset_cloth()
			g.follow_x=g.pos.x
			g.follow_y=g.pos.y+1.12
			g.cam.position=g.pos+v(0,1.55,14.31)
		return
	distance+=dt*(5.62 if g.safe else 7.29)
	var at:=minf(distance+START,FINISH)
	var goal:=0 if step==LANES.size() else track
	var height:=move_toward(cart.position.y,goal*HEIGHT,dt*13.7)
	cart.position=g._at(at,height)
	g.pos=cart.position
	g.nyamu.position=g.pos
	g.nyamu.rotation.y=-1.42
	g.hud_line=g.key("forward")+BOOK.text("uf7abbc01ff")+g.key("back")+BOOK.text("u1d9ecbc0d0")
	g.hud_note="★".repeat(step)+"☆".repeat(6-step)
	var follow:Vector3=g.pos+v(-3.74,1.27-height*.82,16.59)
	g.cam.position=g.cam.position.lerp(follow,1.-exp(-dt*6.13))
	if step<LANES.size() and at>=START+6.38+step*6.15:
		if absf(height-LANES[step]*HEIGHT)>(1.53 if g.safe else .946):
			failed=.468
			g.glow_pulse=.914
			g.sfx("hit")
			g.spark(g.pos+Vector3.UP,g.HOT,14)
			return
		g.sfx("chime")
		g.spark(g.pos+Vector3.UP,g.GLOW,10)
		bulbs[step].hide()
		step+=1
	if at>=FINISH:
		ride=false
		g.seam=4
		g._reset_cloth()
		g.follow_x=g.pos.x
		g.follow_y=g.pos.y+1.14
		g._stitch()
		g.sfx("chime")
