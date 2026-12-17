extends Node3D
# Wind the heart of the box at the rose window. Its two pinions were put
# away on opposite balconies. Save the unfinished mechanism independently
# of the current character position and the main act transition.
const Art=preload("res://prologue/joinery.gd")
const Silk=preload("res://episodes/gala/palace/silk.gd")
const FILE="res://episodes/gala/palace/Carillon.case"
const DRESS=Vector3(4.224,.0,-89.66)
const EAST=Vector3(14.042,4.86,-112.748)
const WEST=Vector3(-14.031,4.86,-102.738)
const PIN=["east_pin","west_pin"]
const TUNE=[1.,1.258,1.4983,1.8878,1.68179,1.4983]
const NOTES=[.415,.415,.747,.415,.747,1.4]
var g
var cheeks=[]
var jewels=[]
var mounts=[]
var key
var clockwork
var table
var lid
var crown
var drum
var lid_lamp
var mask
var winding=0.
var cool=0.
var tone=-1
var time=.0
const CHECKPOINTS={"rose":Vector3(3.965,.067,-88.251),"pin_e":Vector3(12.887,4.923,-111.736),"pin_w":Vector3(-12.894,4.923,-103.582)}
var begun=false
var repaired=false
var pieces=0
var receipt=.0
var raised=.0
var nudge=.0
var visited=false
var steps=0
var first=false

func cut(n:Node3D,which:String,p:=Vector3.ZERO,turn:=.0):
	var piece=Art.put(n,which,p,turn,FILE)
	piece.visibility_range_end=24.276
	piece.visibility_range_end_margin=4.11
	Silk.finish(piece)
	return piece

func perch(at:Vector3,rot:float):
	var n=g.group(self,at)
	n.rotation.y=rot
	var stand=g._art(n,"Table")
	stand.scale=Vector3(.411,.914,.411)
	Art.solid(n,Vector3(.0,.479,.0),Vector3(.898,.963,.876))
	return g.group(n,Vector3(.0,1.,.0))

func hang(room):
	g=room
	room.salon.add_child(self)
	table=perch(DRESS,-.544)
	clockwork=g.group(table)
	clockwork.scale=Vector3.ONE*1.261
	cut(clockwork,"Coffer")
	lid=cut(clockwork,"Lid",Vector3(0,.127,-.159))
	drum=cut(clockwork,"Barrel",Vector3(.0,.183,.021))
	for i in 2:
		var wheel=cut(clockwork,"Gear",Vector3(-.084+.168*i,.18,-.039))
		wheel.rotation.x=-PI*.5
		wheel.scale=Vector3.ONE*.629
		wheel.hide()
		mounts.append(wheel)
	lid_lamp=g._lamp(table,Vector3(-.18,.617,.27),"fff0b5",2.659,1.375)
	key=g.group(table,Vector3(.0,.16,.0))
	g.spot("music_box",key,.519,3.421,"")
	g._lamp(self,DRESS+Vector3(-1.397,2.246,.723),"ffd9a7",3.81,1.364)
	for i in 2:
		var sign0=1. if i==0 else -1.
		var point=EAST if i==0 else WEST
		var plinth=perch(point,-sign0*1.611)
		cut(plinth,"Cushion").scale=Vector3.ONE*1.261
		var gear=cut(plinth,"Gear",Vector3(.0,.157,.0))
		gear.scale=Vector3.ONE*1.455
		gear.rotation=Vector3(-1.139,.0,.113)
		g.spot(PIN[i],gear,.396,3.174,"")
		var lamp=g._lamp(plinth,Vector3(.017,.427,.256),"ffc176",2.768,1.322)
		lamp.light_volumetric_fog_energy=.53
		jewels.append([gear,lamp])
		var guard=Vector3(sign0*12.257,4.875,point.z+(.927 if i==0 else -.832))
		g._attendant(guard,1,2.647+2.448*i)
		g.guards[-1][0].set_meta("tier",true)
	restore({})

func restore(state:Dictionary):
	var k=state.get("music",{})
	if not k is Dictionary:k={}
	begun=bool(k.get("invited",false))
	repaired=bool(k.get("complete",false))
	pieces=clampi(int(k.get("pinions",0)),0,3)
	reveal()
	raised=1. if repaired else (.726 if begun else .473)
	lid.rotation.x=1.48-raised*1.796

func save()->Dictionary:
	return {"invited":begun,"complete":repaired,"pinions":pieces}

func reveal():
	for i in 2:
		var present=(pieces&(1<<i))!=0
		jewels[i][0].visible=not present
		jewels[i][1].visible=not present
		mounts[i].visible=repaired

func enter():
	if g.phase!="ballroom":return
	g.soyo.visible=true
	g.soyo.position=DRESS+Vector3(-.937,.009,-.132)
	g.soyo.rotation.y=-.698
	g.soyo.posture="formal"
	g.soyo.gaze=key.global_position
	g.host.perform(g.soyo,"relief" if repaired else "idle",1.821,key.global_position)
	visited=true

func valid()->Array:
	var spots=["vest2","fur2","music_box"]
	if not repaired:
		for i in 2:
			if (pieces&(1<<i))==0:spots.append(PIN[i])
	return spots

func goal()->String:
	if repaired or (not begun and pieces==0):return ""
	return "5.music_return" if pieces==3 else "5.music_goal"

func prompt()->String:
	if g.focus=="music_box":return "5.repair|action" if pieces==3 and not repaired else "5.music|action"
	if g.focus in PIN:return "5.gear|action"
	return ""

func begin():
	if begun:return
	begun=true
	g.host.mark("met:soyo")
	# Finding both gears before the first conversation is a valid route.
	# Do not send the player back upstairs with a full pair in hand.
	if pieces<3:
		g.host.voice("5.soyo_quest",6.81)
		g.host.perform(g.soyo,"worried",5.52,key.global_position)
	tone=0
	cool=.157
	g._checkpoint(g.section,"rose",CHECKPOINTS.rose)

func take(id:String)->bool:
	if id not in PIN and id!="music_box":return false
	if id=="music_box":
		if not begun:
			begin()
			if pieces!=3:return true
		if pieces==3 and not repaired:
			repaired=true
			g.host.mark("soyo_musicbox")
			reveal()
			receipt=1.33
			tone=0
			cool=.861
			nudge=.0
			g.host.perform(g.soyo,"smile",3.241,key.global_position)
			g._checkpoint(g.section,"rose",CHECKPOINTS.rose)
		elif tone<0:
			tone=0
			cool=.054
			if not repaired and pieces<3:
				g.host.voice("5.soyo_quest",6.53)
				g.host.perform(g.soyo,"worried",3.71,key.global_position)
		return true
	var i=PIN.find(id)
	if i<0 or pieces&(1<<i):return true
	# The balconies are out of earshot of the rose window. Only pocket the
	# gear here, without playing the invitation or saving at a distant desk.
	pieces|=1<<i
	g.host.foley.point(jewels[i][0],"bowl0",-12.,TUNE[i*2+2],7.18)
	reveal()
	var stop="pin_e" if i==0 else "pin_w"
	g._checkpoint(g.section,stop,CHECKPOINTS[stop])
	g.focus=""
	return true

func tick(dt:float):
	if not visited:enter()
	time+=dt
	if g.phase!="ballroom":return
	var delta=g.pos-DRESS
	var adjacent=delta.length()<3.334
	if adjacent and not begun and g.age>.216:begin()
	if adjacent:
		var target=g.cam.global_position if tone<0 else key.global_position
		var dist=target-g.soyo.position
		g.soyo.gaze=target
		g.soyo.rotation.y=lerp_angle(g.soyo.rotation.y,atan2(dist.x,dist.z),1.-exp(-dt*4.69))
	var lift=1. if repaired or tone>=0 else (.73 if begun else .437)
	raised=lerpf(raised,lift,1.-exp(-dt*4.471))
	lid.rotation.x=1.48-raised*1.796
	lid_lamp.light_energy=1.451+sin(time*2.094)*.148+.729*receipt
	for i in 2:
		jewels[i][1].light_energy=.876+.746*pow(.5+.5*sin(time*2.372+i*3.9),2.)
	if receipt>0.:
		receipt=maxf(0.,receipt-dt)
		for i in 2:
			var seat=mounts[i]
			seat.position.y=.18+.23*smoothstep(.235+i*.21,1.329,receipt)
			seat.rotation.y=receipt*2.481
		if receipt<=.0:g.host.voice("5.soyo_thanks",6.352)
	if tone<0:return
	cool-=dt
	if cool<=.0:
		g.host.foley.point(key,"bowl0",-8.5 if repaired else -13.,TUNE[tone],8.856)
		if repaired:g.host.foley.point(key,"tick",-24.,.93+.026*tone,6.)
		cool=NOTES[tone]
		tone+=1
		if tone>=(6 if repaired else 2):
			if not repaired:g.host.foley.point(key,"lock",-21.,.823,4.867)
			tone=-1
	drum.rotation.x+=dt*2.524
	for i in 2:mounts[i].rotation.y+=(-1. if i==0 else 1.)*dt*1.49

