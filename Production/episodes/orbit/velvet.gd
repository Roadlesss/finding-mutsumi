extends "res://episodes/orbit/kit.gd"

# Six continuous spans per wall. A saved stitch is always on a rigid ledge.
const STONE=preload("vestige.gd")
const ROUTES=[
	["scc.scc","bbaaabc",0],["sksmcms","abbcbbb",1],["ccssmsm","bacbbac",2],
	["rmsksmr","acbbabc",2],["sbksrsc","bbacbbb",3],["mbccksm","cbbbaab",3],
	["smcmbrs","bbcacab",1],["skkmmcs","aacbbac",3],["rssbkrs","bbcabbb",2],
	["mbmrmbs","cbbacbc",4],["rkkmrbc","bbabbcc",3],["mrmsmkr","baacbbb",4],
	["cmkscrb","cabbbab",2],["mbrkrms","baaabac",4],["cbsmrkb","cabacbb",3],
	["smrbbrs","aacbbbc",4],["mkrcbkm","bbaacbb",5],["brcmrks","babaabb",5]]
const WIDTH:=44.
const TURN:=6*WIDTH
var cloth:Node3D
var roll:=0
var face:=-1.
var seam:=0
var clasp_open:=false
var held_board:=false
var ledges:Array=[]
var shears:Array=[]
var projectors:Array=[]
var specks:Array=[]
var knots:Array=[]
var pings:Array=[]
var pinned:={}
var edge_t:=0.
var dash_t:=0.
var dash_wait:=0.
var step_dash:=true
var invul:=0.
var dive:=false
var pogo_t:=0.
var spun:=0.
var counter:Node3D
var bridge:Node3D
var hatch:Node3D
var pocket:Node3D
var hook_pos:=Vector3.ZERO
var tweed:Node3D
var projector_screen:Node3D
var replay_t:=0.
var melody:=0
var pull_time:=0.
var follow_y:=0.
var follow_x:=0.
var lost_time:=0.
var belt:Node3D
var letter_left:Node3D
var static_rows:Array[Node3D]=[]
var stem_layer:=0.
var echo_guard:=0.
var wings=preload("res://episodes/orbit/loft_weave.gd").new()
var crossings=preload("res://episodes/orbit/loom_crossings.gd").new()
var extra_jump:=false
var second_dash:=false

func _at(x:float,y:float,z:=0.)->Vector3:
	return V((x-(TURN if roll==2 else 0.))*face,stem_layer+y,z)
func _u()->float:
	return pos.x*face+(TURN if roll==2 else 0.)


func _ledge(p:Vector3,w:float,t:String,n:Node3D,style:=0)->Dictionary:
	var hue:=3 if style==1 else 0
	if t in ["c","k"]:hue=5
	if t=="r":hue=1
	if t in ["m","lift","gondola"]:hue=4
	if t=="b":hue=2
	var k:=STONE.ledge(n,p,w,hue,t)
	if t=="r":
		for j in 3:filament(k,V(-.63+j*.511,-.144,.944),V(-.43+j*.511,.044,.944),.031,HOT,1.63)
	if t=="k":
		for side in [-1.,1.]:filament(k,V(side*w*.34,-.334,-.711),V(side*w*.34,11.,-.711),.023,RIM,.581)

	var dat:={"p":p,"w":w*.5,"node":k,"t":t,"cool":-1.,"phase":p.x*.71,"open":t!="k","gy":p.y}
	ledges.append(dat)
	return dat
func _anchor(at:Vector3,n:Node3D):
	STONE.gem(n,at+V(-face*1.826,1.165,-.633),2)
func _link(n:Node3D,p:Vector3,dat:Dictionary):
	var knot:=group(n,p)
	cable(knot,V(0,0,-.162),dat.p-p+V(0,4.1,-.162),.581,.124,"d38048")
	FLEET.make(knot,"Charge")

	dat.node.position.y+=4.1
	var id:=str(roll)+"m"+str(dat.p.x)
	knots.append([knot,dat,id])
	if pinned.has(id):
		dat.node.position.y-=4.1
		knot.hide()
		dat.open=true
func _sickle(n:Node3D,p:Vector3,delay:float):
	var pin:=group(n,p)
	filament(pin,V(0,0,0),V(0,-3.813,0),.052,STEEL,.31)
	FLEET.make(pin,"Charge",Vector3.ZERO,Vector3.ONE*.618)
	var end:=FLEET.make(pin,"Wave",V(0,-3.93,0))

	shears.append([pin,end,delay])
func _lamp(n:Node3D,p:Vector3,delay:float):
	var fixed:=group(n,p)
	FLEET.make(fixed,"Laser")
	fixed.rotation.y=-PI*.5*face
	var dot:=ring(fixed,V(0,0,.57),.69,.067,HOT,1.32)
	dot.rotation.x=PI*.5
	var warning:=filament(fixed,V(0,0,.569),V(0,0,11.919),.018,"ff564dab",.3)
	projectors.append({"n":fixed,"rim":dot,"trace":warning,"t":delay,"rest":0.})
func _foil(parent:Node3D,p:Vector3)->Node3D:
	return FLEET.make(parent,"Particle",p)

var mills:Array[Node3D]=[]
var ribbons:Array=[]
var skips:Array=[]
var train_panels:Array=[]
var saw_heads:Array=[]

func _build_range(index:int):
	var n=group(cloth)
	static_rows.append(n)
	var a:=index*WIDTH
	if index==3 and roll>0:
		crossings.build(n)
		var bank:=_at(a+WIDTH,0.)
		_ledge(bank,5.57,"s",n)
		_anchor(bank,n)
		batch(n)
		return
	var data=ROUTES[index+6*roll]
	var row:String=data[0]
	var levels:String=data[1]
	var degree:int=data[2]
	var prev:=Vector3.ZERO
	for j in 7:
		var f:=a+5.56*(j+1)
		var y:float="abc".find(levels[j])*.964-.964
		var p:=_at(f,y)
		var t:=row[j]
		if t==".":
			var sig=group(n,_at(f,-.81))
			STONE.gem(sig,Vector3.ZERO,2)

			pings.append([sig,-1])
			_ledge(_at(f,-1.72),2.3,"c",n)
		else:
			var w:=3.05 if j==0 or j==6 else (3.75 if degree<=1 else 2.99)
			if t=="b":w=2.31
			var dat:=_ledge(p,w,t,n)
			if t=="k":
				_link(n,prev+V(face*1.28,1.16,.085),dat)
			if degree>=2 and (j==4 or (j==2 and degree>=4)):
				_sickle(n,p+V(face*.866,4.744,.28),j+index)
			if degree>0 and (j==5 or (j==2 and degree>2)):_lamp(n,p+V(face*.94,1.16,-.31),1.34)
			if t=="b":
				var sig=group(n,p+V(0,.216,.18))
				STONE.gem(sig,Vector3.ZERO,2)

				pings.append([sig,-1])
			if t=="s" or t=="b":
				# Secondary low trail to recover from a short jump.
				_ledge(_at(f-2.14,y-2.18),2.77,"s",n,1)
		prev=p
	if degree>=2:
		for j in 4:
			var p:=_at(a+14.2+j*4.59,3.76+sin(j*1.67)*.591)
			_ledge(p,2.1,"m" if j%2 else "r",n,1)
	_weave(n,a,index)
	var loc:=_at(a+WIDTH,0)
	_ledge(loc,5.57,"s",n)
	_anchor(loc,n)
	if index==5 and roll<2:
		var rim:=STONE.stamp(n,"dial",loc+V(0,.143,-1.11),Vector2.ONE*5.997,4)
		mills.append(rim)
		var up:=1. if roll==0 else -1.
		var frames:=[]
		for j in 15:frames.append(Transform3D(Basis(Vector3.BACK,PI*.5),loc+V(face*2.683,(-.67+j*.971)*up,-.04)))
		FLEET.linked(n,"Coupler",frames,0)

func _home():
	tweed=group(cloth,V(0,0,-.45))
	var platform:=STONE.gate(tweed,V(-1.983,0,-.941),3)
	platform.rotation.y=.0
	var stand:=group(tweed,V(-1.32,1.172,.367))
	FLEET.make(stand,"Grip")
	FLEET.make(stand,"Edge")
	stand.rotation.z=-.715
	lamp(stand,V(0,.582,.072),"54dcff",2.37,1.294)
	stand.visible=not held_board
	belt=stand
	hook_pos=stand.global_position
	if roll==2:_ledge(V(0,0,0),7.9,"s",cloth)
	var n:=group(cloth,V(3.99,0,0))
	bridge=n
	var frames:=[]
	for i in 12:frames.append(Transform3D(Basis.IDENTITY,V(i+.5,0,0)))
	FLEET.linked(n,"Coupler",frames,2)
	FLEET.make(n,"Deckline",Vector3.ZERO,V(12.,1.,1.),0)
	bridge.rotation.z=0. if clasp_open else PI*.452
	_ledge(V(18.97,0,0),6.01,"s",cloth)
	hatch=group(cloth,V(19.86,0,-.547))
	for j in 2:FLEET.make(hatch,"Bulkhead",V(j*1.11-.555,0,0))
	if roll!=2:return
	FLEET.make(hatch,"LensFrame",V(0,1.634,-.17),Vector3.ONE*2.497,4).rotation.z=.783
	pocket=FLEET.make(cloth,"Receiver",V(1.64,stem_layer,-.713))
	counter=FLEET.make(cloth,"Lock",V(4.53,stem_layer+2.,0.))
	filament(counter,V(0.,0.,-.032),V(0.,10.,-.032),.036,GLOW,.517)
	counter.visible=not clasp_open
	for i in 5:
		var p:=V(5.+i*4.21,stem_layer+1.39+sin(i*.88)*.823,0)
		var q:=FLEET.make(cloth,"Beacon",p,Vector3.ONE*1.217,2)
		pings.append([q,i])
	projector_screen=group(cloth,V(14.,stem_layer+3.,-8.1))
	letter_left=FLEET.make(projector_screen,"Lance",Vector3.ZERO,Vector3.ONE*2.131,2)
	for i in 5:
		var v:=FLEET.make(projector_screen,"Corvette",V(-6.+3.172*i,2.079*cos(i*1.94),-3.),Vector3.ONE,2)
		v.rotation=V(.29,1.497,.34)
	projector_screen.hide()

func _stitch():
	host.checkpoint(1,{"seam":seam,"roll":roll,"got":held_board,"open":clasp_open,"cut":pinned,"wings":wings.save()})
func enter_velvet():
	section=1
	roll=clampi(int(mem.get("roll",0)),0,2)
	seam=clampi(int(mem.get("seam",0)),0,6)
	held_board=bool(mem.get("got",false)) or seam>0 or roll>0
	clasp_open=mem.get("open",false)
	pinned=mem.get("cut",{})
	wings.bind(self,mem)
	await _prepare_cloth(true)
	_stitch()
func _prepare_cloth(building:=false):
	midnight(roll)
	face=1. if roll==2 else -1.
	stem_layer=6.1 if roll==2 else 0.
	if is_instance_valid(cloth):
		cloth.hide()
		cloth.queue_free()
	for a in [ledges,shears,projectors,specks,pings,knots,static_rows,mills,ribbons,skips,train_panels,saw_heads]:a.clear()
	cloth=group(root)
	crossings.setup(self)
	for i in 6:
		if building:await preload("res://set/reel_stock.gd").next_frame(.31+i*.088)
		_build_range(i)
	if building:await preload("res://set/reel_stock.gd").next_frame(.86)
	_ledge(_at(0.,0.),7.998,"s",cloth)
	if roll!=1:_home()
	_reset_cloth()
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=41.
	follow_y=pos.y
	follow_x=pos.x
	cam.position=V(pos.x,pos.y+1.16,14.61)
	cam.rotation=Vector3.ZERO
	wings.install()
	for i in [0,2,4,6]:
		var centre:=_at(i*WIDTH,1.973)
		preload("res://set/lighting.gd").zone(cloth,centre,V(42.8,10.211,12.31),false,.532,V(.382,.959,.914))
func _reset_cloth():
	stop_dance()
	if wings.inside and is_instance_valid(wings.deck):
		wings.reset()
		return
	extra_jump=wings.has(wings.SPRING)
	second_dash=wings.has(wings.SILK)
	pos=_at(float(seam)*WIDTH,0.)
	crossings.reset()
	if clasp_open:pos=V(1.57,0,0)
	nyamu.position=pos
	nyamu.rotation.y=face*1.44
	direction=face
	floor_mark.hide()
	plate.visible=held_board
	stride_v=Vector3.ZERO
	air=0.
	dive=false
	pogo_t=0.
	grounded=true
	lost_time=0.
	step_dash=true
	hp=4
	invul=.86
	edge_t=.115
	active_pad=-1
	dash_t=0.
	jump_hold=0.
	block_cd=0.
	action_cd=0.
	melody=0
	for d in ledges:
		if d.t=="r":
			d.node.show()
			d.cool=-1.
	for sh in specks:sh.n.queue_free()
	specks.clear()


func _cut(k:Array):
	k[1].open=true
	pinned[k[2]]=true
	k[0].hide()
	spark(k[0].global_position,MILK,12)
	sfx("paper")

func _racket():
	if action_cd>.0:
		if action_cd<.152:buffered_cut=.17
		return
	var next: int=flourish%3+1 if flourish_t>0. else 1
	play_step(next,[.335,.365,.573][next-1])
	tower_mark=flourish_contact

func _knot_near(k:Array,pad:=0.)->bool:
	if k[1].open:return false
	var a_pt:Vector3=k[0].global_position
	var b_pt:Vector3=k[1].node.global_position
	var mid_pt:Vector3=(a_pt+b_pt)*.5-Vector3.UP*.581
	var hit_c:Vector3=pos+Vector3.UP*1.05
	var offset:Vector3=a_pt-hit_c
	if absf(offset.x)<3.35+pad and absf(offset.y)<2.65+pad:return true
	for pair in [[a_pt,mid_pt],[mid_pt,b_pt],[a_pt,b_pt]]:
		var p0:=Vector2(pair[0].x,pair[0].y)
		var p1:=Vector2(pair[1].x,pair[1].y)
		var seg:=p1-p0
		var t_seg:float=clampf((Vector2(hit_c.x,hit_c.y)-p0).dot(seg)/maxf(.001,seg.length_squared()),0.,1.)
		if Vector2(hit_c.x,hit_c.y).distance_to(p0+seg*t_seg)<2.55+pad:return true
	return false

func _sweep_contact():
	var contacted:bool=false
	if wings.inside:
		contacted=wings.hit_stop()
	else:
		for k in knots:
			if _knot_near(k,.2):
				_cut(k)
				contacted=true
		if roll==2 and not clasp_open and pull_time<=0. and is_instance_valid(counter) and counter.visible:
			if absf(pos.x-4.53)<3.4 and pos.y>stem_layer-.8:
				pull_time=.001
				sfx("rail")
				act("reach",.79,true)
				stride_v=Vector3.ZERO
				contacted=true
		for s in specks:
			if s.dir!=face and s.n.position.distance_to(pos+Vector3.UP*.95)<2.15:
				s.dir=face
				s.n.rotation.y=PI
				ions.pulse(true)
				contacted=true
		if clasp_open and pos.distance_to(V(19.7,0,0))<2.5:
			spark(V(19.6,1.22,0),MILK,18)
			sfx("paper")
			go_to=2
			contacted=true
	if contacted:
		tower_freeze=.039 if flourish!=3 else .069
		ring_contact(false)
		spark(plate.global_position+plate.global_basis.y*.83,MILK,13)
func _stagger():
	if invul>0. or dash_t>0. or lost_time>0. or pull_time>0.:return
	sfx("hit")
	hp-=1
	act("hit",.29,true)
	invul=1.58
	glow_pulse=.867
	spark(pos+Vector3.UP,HOT,11)
	if hp<=0:lost_time=.57
	else:hint("◆".repeat(hp)+"◇".repeat(4-hp),.88)
func _bounce(d:Array):
	var p:Vector3=d[0].global_position
	air=12.25
	step_dash=true
	extra_jump=wings.has(wings.SPRING)
	second_dash=wings.has(wings.SILK)
	grounded=false
	edge_t=0.
	pos.y=maxf(pos.y,p.y+.629)
	dive=false
	pogo_t=0.
	action_cd=.11
	act("jump",.42,true)
	ring_contact(true)
	sfx("chime")
	ribbon_cut(p+Vector3.UP*1.619,Vector3.BACK,1.62,PI+.457,2.228,AZURE)
	burst(p,GLOW,1.95,true)
	spark(p,GLOW,16)
	if d[1]==-1:return
	if melody==d[1]:melody+=1
	elif d[1]==0:melody=1
	else:melody=0
	if melody==5:
		host.mark("ACH_GAG_04")
		sfx("chime")
		host.foley.play_cue("timpani",-3.,1.05)
		replay_t=10.78
		melody=0
func _down_held()->bool:
	return Input.is_action_pressed("back") or Input.is_action_pressed("crouch") or Input.is_physical_key_pressed(KEY_DOWN)
func _down_slash():
	dive=true
	pogo_t=.32
	air=minf(air,1.8)
	play_step(3,.24)
	tower_mark=.065
	ribbon_cut(pos+Vector3.UP*.48,Vector3.BACK,1.58,PI+.28,2.55,AZURE,.25)
	spark(pos+Vector3.UP*.2,AZURE,8)
func _timers(dt:float):
	invul=maxf(invul-dt,0.)
	dash_t=maxf(dash_t-dt,0.)
	dash_wait=maxf(dash_wait-dt,0.)
	echo_guard=maxf(echo_guard-dt,0.)
	for j in ledges.size():
		var d=ledges[j]
		var n:Node3D=d.node
		if absf(n.position.x-pos.x)>18.:continue
		var pp:=n.position
		var crossed:bool=absf(pp.x-pos.x)<d.w+.581 and pp.y>pos.y+.12 and pp.y<pos.y+2.194
		n.position.z=move_toward(pp.z,-1.31 if crossed else 0.,dt*13.)
		if d.t=="r" and d.cool>=0.:
			d.cool+=dt
			var until:=.956 if safe else .618
			n.visible=d.cool<until
			n.position.x=d.p.x+.055*sin(d.cool*61.)
			if d.cool>until+1.45:
				d.cool=-1.
				n.position.x=d.p.x
				n.show()
		if d.t=="k" and d.open:
			n.position.y=move_toward(n.position.y,d.gy,dt*7.)
		if d.t=="m":
			n.position.y=d.p.y+.815*sin(clock*2.+d.phase)
			n.position.x=d.p.x+.396*cos(clock*1.93+d.phase)
		if grounded and j==active_pad:pos+=V(n.position.x-pp.x,n.position.y-pp.y,0)
	for s in shears:
		if absf(s[0].position.x-pos.x)>15.:continue
		s[0].rotation.z=sin(clock*(1.54 if safe else 2.31)+s[2])*.725
		s[1].rotation.z=clock*3.2
		if pos.distance_to(s[1].global_position-Vector3.UP*.785)<.961:_stagger()
	for l in projectors:
		var node:Node3D=l.n
		var dist:float=face*(node.position.x-pos.x)
		if dist<1.35 or dist>11.1 or absf(pos.y+1.-node.position.y)>3.7:
			l.rim.hide()
			l.trace.hide()
			continue
		l.rest=maxf(0.,l.rest-dt)
		if l.rest<=0.:l.t-=dt
		l.rim.visible=l.t<.679 and l.rest<=0.
		l.trace.visible=l.t<.539 and l.rest<=0.
		l.rim.scale=Vector3.ONE*(.44+clampf(l.t,0.,.69))
		if l.t<=0.:
			var n:=_foil(cloth,node.position+V(-face*.35,0,.29))
			specks.append({"n":n,"dir":-face,"source":l,"age":0.})
			sfx("click")
			l.t=2.19 if safe else 1.716
	for j in range(specks.size()-1,-1,-1):
		var s=specks[j]
		var n:Node3D=s.n
		var kill:=false
		n.position.x+=s.dir*dt*(12. if s.dir==face else (5.86 if safe else 7.91))
		n.rotation.x+=dt*7.5
		s.age+=dt
		if s.dir==face:
			for k in knots:
				if not k[1].open and k[0].position.distance_to(n.position)<2.:_cut(k)
			if n.position.distance_to(s.source.n.position)<.8:
				s.source.rest=9.
				spark(n.position,AZURE,14)
				sfx("electric")
				kill=true
		elif n.position.distance_to(pos+Vector3.UP*.897)<(.749 if block_cd<=0. else 1.324):
			if block_cd>0.:
				s.dir=face
				n.rotation.y=PI
				ions.pulse(true)
				ring_contact(true)
				spark(n.position,MINT,14)
				hp=mini(4,hp+1)
				echo_guard=0.
			else:
				_stagger()
				kill=true
		if kill or s.age>3.:
			n.queue_free()
			specks.remove_at(j)
func swing_velvet(event:InputEvent):
	if lost_time>0. or spun>0. or pull_time>0. or wings.lift_move>0.:return
	if wings.inside:
		wings.use(event)
		return
	if crossings.input(event):return
	if wings.port_input(event):return
	if event.is_action_pressed("extra") and not held_board and pos.distance_to(V(-1.32,0.,0))<2.74:
		held_board=true
		plate.show()
		belt.hide()
		sfx("pickup")
		act("reach",.47,true)
		_stitch()
	if not held_board:return
	if event.is_action_pressed("extra"):
		for k in knots:
			if _knot_near(k,.35):
				_racket()
				_cut(k)
				ring_contact(false)
				return
	if event.is_action_pressed("sprint") and dash_wait<=0. and (step_dash or second_dash):
		var is_second:bool=not step_dash
		if is_second:second_dash=false
		dash_wait=.22 if wings.has(wings.SILK) else .44
		dash_t=.168
		step_dash=grounded
		dive=false
		air=maxf(air,0.)
		act("dash",.181,true)
		sfx("dash")
		if is_second:
			sfx("electric")
			burst(pos+Vector3.UP*.85,BLUSH,1.65,true)
			spark(pos+Vector3.UP*.85,GLOW,20)
		else:
			burst(pos+Vector3.UP*.85,AZURE,1.25,true)
			spark(pos+Vector3.UP*.85,AZURE,14)
	if event.is_action_pressed("action"):
		if action_cd>0.:
			buffered_cut=.22
			return
		if (not grounded or jump_hold>0.) and _down_held():
			_down_slash()
		else:_racket()
	if event.is_action_pressed("lens") and echo_guard<=0.:
		echo_guard=.436
		block_cd=.31 if safe else .178
		act("guard",.31,true)
		ions.pulse()
		sfx("click")
	if event.is_action_pressed("extra") and roll==2 and not clasp_open and pos.distance_to(V(1.4,stem_layer,0))<2.61:
		pull_time=.001
		sfx("rail")
		act("reach",.79,true)
		stride_v=Vector3.ZERO
	if event.is_action_pressed("extra") and clasp_open and pos.y<.58 and grounded:
		if pos.x>=16.8:_racket()
		elif absf(pos.x)<3.68:
			air=18.927
			grounded=false
			sfx("rail")
			act("jump",.75,true)
			burst(pos,GLOW,1.8,true)
func _turn_wall(dt:float):
	spun=minf(1.,spun+dt*1.12)
	var t:=smoothstep(0.,.74,spun)
	var rot:=-PI*.5*t
	cam.rotation.z=rot
	nyamu.rotation.z=rot
	var target:=V(-TURN-2.491,0,0.)
	pos=pos.lerp(target,smoothstep(.22,.82,t))
	nyamu.position=pos
	cam.position=pos+V(-sin(rot),cos(rot),14.31)
	fade=smoothstep(.46,.88,spun)
	if spun>=1.:
		fade=1.
		spun=0.
		roll+=1
		seam=0
		sfx("lock")
		nyamu.rotation.z=0.
		_prepare_cloth()
		_stitch()
		glow_pulse=.22

func _unspool(dt:float):
	pull_time+=dt
	perch.release()
	var origin:Vector3=perch.home()
	var opening:=pocket.global_position+V(.34,1.034,.372)
	var bag:=V(4.42,stem_layer+2.3,.149)
	var h:=smoothstep(0.,.59,pull_time)
	var u:=smoothstep(.64,1.28,pull_time)
	var dst:Vector3=opening.lerp(bag,u)
	dst.y+=sin(u*PI)*.765
	var c:=smoothstep(1.31,1.89,pull_time)
	counter.position.y=stem_layer+2.-c*8.23
	bridge.rotation.z=.452*PI*(1.-smoothstep(1.49,2.31,pull_time))
	doll.position=origin.lerp(nyamu.to_local(dst),h*(1.-smoothstep(1.45,2.12,pull_time)))
	if c>.25 and not counter.has_meta("dropped"):
		counter.set_meta("dropped",true)
		sfx("drop")
		spark(counter.position,GLOW,17)
	if pull_time>2.324:
		counter.hide()
		pull_time=0.
		doll.position=origin
		clasp_open=true
		sfx("chime")
		host.foley.play_cue("timpani",-3.,1.)
		_stitch()

func cloth_tick(dt:float):
	if tower_mark>.0:
		tower_mark-=dt
		if tower_mark<=.0 and lost_time<=.0:
			_sweep_contact()
	if buffered_cut>.0:
		buffered_cut-=dt
		if action_cd<=0. and lost_time<=0. and dash_t<=0. and pull_time<=0. and not crossings.ride:
			buffered_cut=.0
			if not grounded and _down_held():
				_down_slash()
			else:_racket()
	if wings.inside:
		wings.tick(dt)
		return
	if wings.lift_move>0.:
		wings.shuttle(dt)
		return
	if crossings.ride:
		crossings.run(dt)
		return
	if spun>0.:
		_turn_wall(dt)
		return
	if lost_time>0.:
		lost_time-=dt
		if lost_time<=0.:
			_reset_cloth()
			follow_x=pos.x
			follow_y=pos.y+1.18
			cam.position=pos+V(0,1.541,14.31)
		return
	if pull_time>0.:_unspool(dt)
	_timers(dt)
	_advance_loom(dt)
	crossings.move(dt)
	var x:=Input.get_axis("left","right") if pull_time<=0. else 0.
	if absf(x)>.04:direction=signf(x)
	if grounded:
		edge_t=.119
		step_dash=true
		extra_jump=wings.has(wings.SPRING)
		second_dash=wings.has(wings.SILK)
	else:edge_t=maxf(0.,edge_t-dt)
	if jump_hold>0. and (edge_t>0. or extra_jump) and pull_time<=0.:
		var is_double:bool=edge_t<=0.
		if is_double:extra_jump=false
		jump_hold=0.
		edge_t=0.
		grounded=false
		dive=false
		pogo_t=0.
		air=11.55 if is_double else 11.174
		if is_double:
			sfx("chime")
			host.foley.play_cue("sword_slash_1",-6.5,1.42)
			burst(pos+Vector3.UP*.14,AZURE,1.48,false)
			spark(pos+Vector3.UP*.16,GLOW,16)
			ribbon_cut(pos+Vector3.UP*.15,Vector3.UP,1.18,0.,TAU*.88,AZURE,.28)
		else:
			sfx("paper")
		if action_cd<=0.:act("jump",.442,true)
	var before:=pos.y
	stride_v.x=move_toward(stride_v.x,5.76*x,(58. if grounded else 32.)*dt)
	if dash_t>0.:stride_v.x=direction*12.15
	var from_x:=pos.x
	pos.x+=stride_v.x*dt
	wings.gate_clamp()
	if not held_board:pos.x=clampf(pos.x,-3.688,3.89)
	if roll==1:pos.x=minf(2.56,pos.x)
	if roll==2:pos.x=maxf(-TURN-2.51,pos.x)
	if roll<2:pos.x=maxf(-TURN-1.84,pos.x)
	# Only an actual crossing of the raised drawbridge is blocked. Missing a
	# star above the far pit must never sweep the player back across the void.
	if not clasp_open and roll!=1 and pos.y<4.93:
		if from_x<=3.64 and pos.x>3.64:
			pos.x=3.64
			stride_v.x=0.
		elif from_x>=4.48 and pos.x<4.48:
			pos.x=4.48
			stride_v.x=0.
	if roll in [0,2]:
		pos.x=minf(24.6,pos.x)
		if pos.y<4.7 and from_x<=21.19:pos.x=minf(21.19,pos.x)
	air-=(23.8 if dive else 22.19)*dt
	if dash_t<=0.:pos.y+=air*dt
	pogo_t=maxf(0.,pogo_t-dt)
	if not grounded and _down_held() and Input.is_action_pressed("action") and pogo_t<=0. and action_cd<=0.:
		_down_slash()
	if (dive or pogo_t>0.) and not grounded:
		var bounced:=false
		for d in pings:
			var at:Vector3=d[0].global_position
			if absf(at.x-pos.x)<1.85 and pos.y-at.y<2.35 and pos.y-at.y>-1.25:
				_bounce(d)
				bounced=true
				break
		if not bounced and pogo_t>0.:
			for sh in shears:
				var blade_p:Vector3=sh[1].global_position-Vector3.UP*.785
				if absf(blade_p.x-pos.x)<1.62 and pos.y-blade_p.y<1.85 and pos.y-blade_p.y>-.65:
					air=12.05
					step_dash=true
					extra_jump=wings.has(wings.SPRING)
					second_dash=wings.has(wings.SILK)
					dive=false
					pogo_t=0.
					action_cd=.11
					invul=maxf(invul,.32)
					ring_contact(true)
					burst(blade_p,AZURE,1.45,true)
					spark(blade_p,GLOW,16)
					break
	var id:=-1
	var h:=-100.
	for i in ledges.size():
		var d=ledges[i]
		if not d.node.visible or not d.open:continue
		var p:Vector3=d.node.position
		if absf(pos.x-p.x)>d.w+(.238 if safe else .119):continue
		if p.y>before+.158 or p.y<h:continue
		id=i
		h=p.y
	if clasp_open and pos.x>3.8 and pos.x<16.26 and before>=-.2 and h<0.:
		h=0.
		id=-2
	if h> -99. and air<=0. and h>=pos.y-.058:
		if not grounded and action_cd<=0.:act("land",.123,true)
		melody=0
		grounded=true
		dive=false
		pogo_t=0.
		active_pad=id
		pos.y=h
		air=0.
		if id>=0 and ledges[id].t=="r" and ledges[id].cool<0.:
			ledges[id].cool=.0
			sfx("click")
	else:grounded=false
	nyamu.rotation.y=rotate_toward(nyamu.rotation.y,direction*1.436,dt*22.)
	nyamu.position=pos
	if pos.y< -5.86 or (roll==2 and pos.x< -4.2 and pos.y<.528):
		lost_time=.516
		sfx("paper")
	var travel:=_u()
	if grounded and absf(pos.y-stem_layer)<.19 and travel>seam*WIDTH+WIDTH-1.68 and seam<6:
		seam+=1
		hp=4
		sfx("chime")
		spark(pos+Vector3.UP,MINT,7)
		_stitch()
	if roll<2 and travel>TURN-1.12 and grounded:
		sfx("rail")
		spun=.001
		return
	if roll==2:
		replay_t=maxf(replay_t-dt,0.)
		projector_screen.visible=replay_t>.0
		if replay_t>0.:
			projector_screen.position.x=clampf(pos.x,2.,23.)
			projector_screen.position.y=follow_y
			projector_screen.rotation.z=.0095*sin(roundf(clock*9.))
			letter_left.position.x=sin(clock*1.6)*5.6
			letter_left.rotation=V(.18,-.912,.221*sin(clock*1.418))
		if not clasp_open and pos.distance_to(V(1.4,stem_layer,0.))<2.61 and pull_time<=0.:
			hud_line=key("extra")+"   "+BOOK.text("u5dac2ba3aa")
		elif pos.x>2.21 and pos.y>4.:
			hud_line=key("back")+" + "+key("action")+BOOK.text("ud372d68805")+"★".repeat(melody)+"☆".repeat(5-melody)
		if not clasp_open and pos.y<1. and grounded:
			lost_time=.395
			sfx("paper")
	if not held_board:hud_line=(key("extra")+"   "+BOOK.text("6.blade")) if absf(-1.32-pos.x)<2.74 else (key("left")+"   "+BOOK.text("6.approach"))
	elif clasp_open and pos.x>16.86 and pos.y<1.118:hud_line=key("action")+"   "+BOOK.text("6.portal")
	elif clasp_open and absf(pos.x)<3.9 and pos.y<.58: hud_line=key("right")+BOOK.text("uc429d8f8e0")+key("extra")+"   "+BOOK.text("6.shaft")
	elif roll==0:
		if travel<3.88:hud_line=key("left")+"   "+key("jump")+BOOK.text("u1f7ae4d8c1")
		elif travel<13.:hud_line=key("sprint")+BOOK.text("u3e48402852")
		elif travel<27.:hud_line=key("back")+" + "+key("action")+BOOK.text("u446fd0ad95")
		elif travel>56. and travel<68.:hud_line=key("lens")+"   "+BOOK.text("6.deflect_now")
	for k in knots:
		if _knot_near(k,.25):
			hud_line=key("action")+" / "+key("extra")+"   "+BOOK.text("6.cable")
			break
	wings.prompt()
	crossings.prompt()
	follow_x=lerpf(follow_x,pos.x+direction*2.183,1.-exp(-dt*5.4))
	follow_y=lerpf(follow_y,(pos.y if grounded else clampf(pos.y-1.3,stem_layer-2.,stem_layer+4.))+1.12,1.-exp(-dt*3.92))
	if pull_time>0.:follow_y=lerpf(follow_y,stem_layer-1.,.28)
	cam.position=V(follow_x,follow_y+.341,12.9+(1.59 if pull_time>0. else 0.))
	cam.rotation=Vector3.ZERO


func _weave(n:Node3D,a:float,index:int):
	var stop:=_at(a+16.68,0.,-9.63)
	if index==0:
		for i in 3:
			var loc:=_at(a+5.+i*14.331,-14.17+sin(i*2.)*2.613,-23.46)
			var launch:=FLEET.make(n,"Tower",loc,Vector3.ONE*(.672-.057*i),[0,2,3][i])
			launch.rotation=V(.21,.187,-.299*face-.107*i)
		return
	if index==1 or index==5:
		var px:=_at(a+22.38,0.,0.)
		var needle:=group(n,px)
		var bob:=FLEET.make(needle,"Pylon")
		var beam:=filament(needle,V(0,-3.14,-.214),V(0,5.53,-.214),.057,"ff3556a5",.751)
		saw_heads.append([needle,bob,beam,roll*.73+index*.353])
	if index==2 or index==4:
		for j in 3:
			var ring_node:=FLEET.make(n,"Corvette",stop+V((j-1)*9.17,1.379+sin(j)*2.61,.0),Vector3.ONE*(.887+j*.193),roll*2)
			ring_node.rotation.y=1.098-.234*j
			mills.append(ring_node)
		var p:=_at(a+9.64,1.07)
		var d:=_ledge(p,2.431,"lift",n,1)
		FLEET.make(d.node,"Cradle",Vector3.ZERO,V(.883,.9,1.),4)
		cable(n,p+V(0,2.46,-.74),p+V(face*22.58,5.29,-.74),-.83,.097,TEAL)
		skips.append([d,-1.])
	if index==3:
		for i in 4:
			var coach:=FLEET.make(n,"Corvette",_at(a+19.-i*5.08,3.31+sin(i*2.),-13.-3.*i),Vector3.ONE,0)
			coach.rotation=V(-.051,face*1.416,-.131)
			train_panels.append([coach,a,i])
	if index==5:
		var portal:=FLEET.make(n,"LensFrame",_at(a+37.,.133,-8.84),Vector3.ONE*5.631,0)
		mills.append(portal)

func _advance_loom(dt:float):
	for m in mills:m.rotation.z=.151*sin(clock*.864+m.position.x*.196)
	for k in skips:
		var d:Dictionary=k[0]
		var start:Vector3=d.p
		var n:Node3D=d.node
		var riding:bool=active_pad>=0 and active_pad<ledges.size() and ledges[active_pad].node==n and grounded
		if riding and k[1]<0.:
			k[1]=0.
			sfx("rail")
		if k[1]<0.:continue
		var prev:=n.position
		k[1]+=dt
		var step:=smoothstep(.327,3.661,k[1])*(1.-smoothstep(4.931,6.558,k[1]))
		n.position.x=start.x+face*22.58*step
		n.position.y=start.y+2.83*step+sin(step*PI)*.841
		if riding:pos+=n.position-prev
		if k[1]>6.58:k[1]=-1.
	for k in train_panels:
		var at:float=k[1]+fposmod(clock*(2.83+roll*.91)-k[2]*5.08,53.3)-4.71
		k[0].position.x=_at(at,0.).x
	for k in saw_heads:
		if absf(k[0].position.x-pos.x)>19.:continue
		var beat:=fposmod(clock+k[3],3.997 if safe else 3.061)
		var press:=smoothstep(1.586,1.85,beat)*(1.-smoothstep(2.137,2.772,beat))
		k[2].visible=beat>1. and beat<1.878
		k[1].position.y=4.13-5.88*press
		if press>.14 and absf(pos.x-k[0].position.x)<.582 and pos.y+1.529>k[1].position.y and pos.y<k[1].position.y+4.68:
			_stagger()
