extends "res://episodes/moss/forest.gd"

const HAND:=preload("res://actors/hands.gd")
const SIGN:=preload("res://actors/trail.gd")

const KEYBOARDS:=[
	Vector3(.0,.0,.0),Vector3(-.29,.187,-3.54),Vector3(.48,.273,-7.21),Vector3(-.34,.414,-10.82),
	Vector3(.37,.492,-14.35),Vector3(.07,.221,-17.91),Vector3(-.21,.27,-21.54)]
const DECK:=Vector3(.24,.186,-24.57)
const MOOR:=DECK+Vector3(.0,.0,-.99)
const RIBBON:=DECK+Vector3(.23,.164,-.331)
const CAT:=Vector3(-3.19,.719,-12.42)
const SHIFT:=.227
# Millimetres in the actual Gentle and Settle index pads of tailor_reach.
# Other fingers clear the adjacent white keys at the full 0.119 rad stop.
const INDEX_UP:=Vector3(6.612,-59.468,-1.952)
const INDEX_DOWN:=Vector3(8.581,-45.371,-1.880)
const HAND_SCALE:=.00238
const GRAVITY:=4.78
const SPRING:=2.076
const JUMP:=1.47
var little
var giant
var pet
var shadow_pad:MeshInstance3D
var large:=false
var patches:=[]
var keyboards:=[]
var landing:=[]
var keys:=[]
var button:Node3D
var key_shadow:MeshInstance3D
var fingertip:MeshInstance3D
var boat:Node3D
var ribbon:Node3D
var knot:Node3D
var pennant:Node3D
var clicker:=.0
var hover_key:=4.
var master_key:=0
var charge:=.0
var charging:=false
var door_angles:=[]
var ck:=0
var last:=0
var foot:=0
var key_at:=-1
const SMALL_PITCH:=-.076
const SWITCH_SPAN:=.42
var pitch:=SMALL_PITCH
var switch_time:=SWITCH_SPAN
var switch_from:=Transform3D.IDENTITY
var switch_lens:=64.
var yaw:=.0
var position_on_top:=Vector3.ZERO
var velocity:=Vector3.ZERO
var facing:=PI
var drift:=.0
var chained:=false
var grounded:=true
var early:=.0
var loose:=.0
var fall:=.0
var air_time:=.0
var cue_time:=.0
var grade:=.0
var peeking:=.0
var known:=false
var dell=preload("dell.gd").new()
var depart:=-1.
var soft:=false
var push:=.0
var focus_y:=.0
var queued:=.0
var yellow:OmniLight3D
var drop_actor:Vector3
var falls:=0
var press_side:=4.
# The stream is a piano-sized trough. Nyamu has a dry aisle all the way
# to the pier. No plant, chair or table may occupy the following lane.
const BANK_X:=1.815
const AISLE_X:=2.486
const PARQUET:=-1.082
var walking_beside:=false

func enter(_owner,data:Dictionary):
	soft=host.controls.prefs.reduced
	weather(false,true)
	walls(2.4,-30.6,-1.078,true)
	var water:=PlaneMesh.new()
	water.size=Vector2(4.65+BANK_X,33.6)
	water.subdivide_width=44
	water.subdivide_depth=244
	water.material=stream()
	var n:=MeshInstance3D.new()
	n.mesh=water
	add_child(n)
	n.position=Vector3((BANK_X-4.65)*.5,-.406,-14.4)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for j in KEYBOARDS.size():_keyboard(j)
	# A continuous route and two quite different ways across the high bend.
	_island(Vector3(-.08,.143,-1.375),.669,true)
	_pad(Vector3(-.27,.189,-2.411),.553)
	_island(Vector3(.02,.279,-4.846),.617)
	_door(Vector3(.02,.279,-4.859),.96)
	_pad(Vector3(.37,.233,-5.995),.572)
	_island(Vector3(-.45,.297,-6.024),.355)
	_island(Vector3(-.139,.62,-8.624),.544,true)
	_pad(Vector3(.75,.244,-8.477),.553)
	_pad(Vector3(.152,.389,-9.717),.525)
	_island(Vector3(-.823,.534,-9.875),.478)
	_pad(Vector3(.04,.55,-12.15),.578)
	_island(Vector3(.589,.531,-13.177),.647,true)
	_island(Vector3(-.24,.617,-15.657),.523)
	_pad(Vector3(-.511,.476,-16.686),.531)
	_pad(Vector3(.437,.453,-16.427),.501)
	_island(Vector3(-.016,.346,-19.219),.661,true)
	_door(Vector3(.0,.346,-19.27),1.07)
	_pad(Vector3(-.571,.285,-20.362),.531)
	_pad(Vector3(.368,.22,-20.476),.413)
	_island(Vector3(.335,.453,-22.867),.614,true)
	_pad(Vector3(.199,.388,-23.893),.498)
	_island(DECK,.665)
	_harbour()
	_cat_bend()
	_surroundings()
	little=host.host.actor("plush")
	add_child(little)
	if little.has_method("set_gel"):little.set_gel(Color("f9ffdf"),1.062,.36)
	giant=host.host.actor("nyamu")
	add_child(giant)
	giant.position=Vector3(AISLE_X,PARQUET,-1.821)
	giant.rotation.y=-1.06
	giant.scale=Vector3.ONE*1.32
	host.host.perform(giant,"wave",1.914,KEYBOARDS[0])
	button=branch()
	key_shadow=shadow(self,Vector3.ZERO,Vector2(.24,.149),.74)
	key_shadow.visible=false
	fingertip=HAND.install(button,"reach",HAND_SCALE,1.1)
	button.visible=false
	shadow_pad=shadow(self,Vector3.ZERO,Vector2(.273,.194),.98)
	yellow=lamp(Vector3(.0,.0,.0),.33,.55,"fff5bb")
	ck=clampi(int(data.get("anchor",0)),0,KEYBOARDS.size()-1)
	known=host.host.has_mark("raana:04")
	season(15.)
	_spawn()
	host.book.callout("4.key",["jump","alt_action"],3)
	_camera(.0,true)
	host.book.burst(host.book.size*.5,21,true)
	dell.install(self)

func _surface(point:Vector3,radius:Vector2,kind:String,index:=-1,shape:Node3D=null)->int:
	patches.append({"at":point,"half":radius,"type":kind,"id":index,"shape":shape})
	return patches.size()-1

func _keyboard(j:int):
	var pos:Vector3=KEYBOARDS[j]
	var n:=branch(pos)
	# The seven cabinets share one carved shell. Set their feet on the
	# parquet while leaving the hinge height and the key motion unchanged.
	var body:=make("Keyboard",Vector3.ZERO,.0,1.,n)
	body.scale.y=(pos.y-PARQUET)/1.19
	make("KeysRail",Vector3(0.,.0,-.503),.0,1.,n)
	var row:=[]
	for k in 9:
		var x:=(k-4)*SHIFT
		var white:=make("Key",Vector3(x,.0,-.467),.0,1.,n)
		var accidental:Node3D
		if k in [0,1,3,4,5,7]:accidental=make("Black",Vector3(x+SHIFT*.5,.0,-.467),.0,1.,n)
		row.append([white,accidental,.0,.0])
	keys.append(row)
	keyboards.append(n)
	landing.append(_surface(pos,Vector2(1.016,.505),"keys",j))
	for s in [-1.,1.]:
		var a:=pos+Vector3(s*1.083,.0,.0)
		# Keep the caps on the raised rail behind the reach of both end
		# keys. The player's thumb can travel across all nine keys.
		var cap_size:=.833+.143*sin(2.487*j+2.775*s)
		var plinth:=a+Vector3(.013*s,.005,-.21+.087*cos(.76*s+1.74*j))
		instance("Toadstool",plinth+Vector3.UP*.011,cap_size,.71*j+s,.051*s,.148*s)
		instance("Cushion",plinth,.818,s)
		instance("Frond",a+Vector3(.0,.012,.043),.841,.74*j)
		instance("Fern",a+Vector3(.0,.0,-.19),1.71)
		instance("Clover",a+Vector3(.0,.04,.04),.93)
		bloom(FLOWERS[(j+1)%4],a+Vector3(.023*s,.185,-.064),.618,.0,.74,.209)
	if j in [1,4,6]:
		arch(pos+Vector3(0,.0,-.364),0.,1.077)
	if j==0:
		# A small lyre rests on the left end block. The open right edge
		# keeps Nyamu's eyeline clear all the way to the first landing.
		var bracket:=make("KeysRail",pos+Vector3(-1.218,-.012,.0),-PI*.5)
		bracket.scale=Vector3(.431,1.,2.72)
		make("Harp",pos+Vector3(-1.302,.027,.0),-PI*.5,.451)

func _pad(point:Vector3,radius:float):
	var n:=make("RaftLeaf",point,.0,radius/.431)
	bobbing.append([n,point.y,rng.randf()*TAU])
	_surface(point,Vector2(radius,radius*.96),"pad",-1,n)
	wing(point+Vector3.UP*.29,.45)

func _island(point:Vector3,radius:float,has_arch:=false):
	var n:=make("Island",point,rng.randf()*TAU,radius/.426)
	_surface(point,Vector2.ONE*radius,"moss",-1,n)
	if has_arch:arch(point+Vector3(.0,.0,-.13),.0,radius*1.294)
	for i in 17:
		var a:=i*TAU/17.
		var outer:=Vector3(cos(a),.0,sin(a))*radius
		var edge:=point+outer*.927
		if absf(outer.x)<.194:continue
		var s:=rng.randf_range(.511,1.178)
		if i%3!=0:instance("Fern" if i%2==0 else "Clover",edge-Vector3.UP*.017,s,a)
		instance("Sprig",edge,s*1.24,a)
		instance("Frond",edge-Vector3.UP*.031,s*.92,a)
		instance("Cushion",edge-outer*.21,s*.76,a)
		if i%3==0:bloom(FLOWERS[(i+2)%4],edge+Vector3.UP*(.083+s*.132),s*.51,a,.688,.141+s*.132)
		if i%4==0:instance("Acorn",edge,s*.45,a,.24)
	for i in 26:
		var t:=2.39996*i
		var r:=sqrt(float(i)/26.)*radius
		instance("Sprig",point+Vector3(cos(t)*r,-.002,sin(t)*r),rng.randf_range(.22,.42),t)
		instance("Cushion",point+Vector3(cos(t)*r,-.001,sin(t)*r),.43+.31*minf(.9,r),t)

func _door(where:Vector3,s:float):
	make("DoorArch",where,.0,s)
	for side0:float in [-1.,1.]:
		pillar(where+Vector3.RIGHT*.249*side0*s,.035*s,.496*s)
	var frame:=make("Door",where+Vector3(-.208*s,.0,.006),.0,s)
	door_angles.append([frame,where,.0,false])

func _harbour():
	boat=branch(MOOR)
	make("Paper",Vector3.ZERO,.0,.95,boat)
	pennant=make("Pennant",Vector3(.0,.371,-.169),.0,.95,boat)
	knot=make("Pin",DECK+Vector3(.238,.0,-.419),.0,.87)
	ribbon=make("Bow",RIBBON,.18,.96)
	wing(RIBBON+Vector3.UP*.263,.46)
	arch(MOOR+Vector3(0.,-.206,-.82),.0,1.351)
	make("Pot",MOOR+Vector3(-1.43,-.106,-1.28),.26,3.28).rotation.z=-.52
	for side in [-1.,1.]:
		flora(MOOR+Vector3(.81*side,-.106,.02),.98,true)
		lamp(MOOR+Vector3(.88*side,.537,-.62),.64,1.611,"ffc175")
		make("Candle",MOOR+Vector3(.79*side,.0,-.61),.0,.754)
	var lake:=PlaneMesh.new()
	lake.material=stream()
	lake.size=Vector2(2.29,3.63)
	lake.subdivide_depth=41
	lake.subdivide_width=27
	var pool:=MeshInstance3D.new()
	pool.mesh=lake
	add_child(pool)
	pool.position=MOOR+Vector3(.0,-.027,-1.041)
	for side in [-1.,1.]:
		for i in range(7):
			# Behind the bow the bank narrows against the right-hand aisle.
			var starboard:bool=side>.0
			var radius:=.973 if starboard else 1.126
			var pt:=MOOR+Vector3(side*(radius+.037*cos(2.16*i)),-.071 if starboard else -.122,.761-.573*i)
			var size:=.747+.089*cos(i*4.35) if starboard else 1.28+.25*cos(i*4.35)
			flora(pt,size)
			if i==0:flora(pt-Vector3(side*.44,.011,.091),1.05,true)
			if i%2==1:instance("Toadstool",pt+Vector3(.0,.047,.0),1.375-i*.037)
	var veil:=MeshInstance3D.new()
	var sheet:=PlaneMesh.new()
	sheet.material=stream(true)
	sheet.size=Vector2(2.284,.693)
	sheet.subdivide_depth=12
	sheet.subdivide_width=23
	veil.mesh=sheet
	add_child(veil)
	veil.position=MOOR+Vector3(.0,-.382,.768)
	veil.rotation.x=PI*.5

func _cat_bend():
	# A side passage, always optional. The pendant and pet share the same
	# discovery point used by the host's spatial guitar and album.
	var hint:=SIGN.new()
	add_child(hint)
	hint.dress(4,Vector3(-.574,.309,-5.99),.52)
	hint.scale=Vector3.ONE*.76
	_island(Vector3(-1.582,.478,-11.27),.491)
	_pad(Vector3(-2.232,.555,-11.757),.487)
	_island(CAT,.783)
	arch(CAT+Vector3(-.144,.012,-.417),.71,.726)
	for j in 4:wing(CAT+Vector3(-.152+.119*j,.34+.16*cos(1.731*j),-.273),.617)
	arch(Vector3(-1.787,.505,-11.34),.96,.762)
	for i in 6:
		wing(Vector3(-.72-i*.31,.86+.04*sin(i*1.1),-10.99-.195*i),.49+i*.041)
	pet=host.host.actor("raana")
	add_child(pet)
	pet.position=CAT+Vector3(-.21,.0,-.13)
	pet.rotation.y=1.824
	if pet.has_method("place"):pet.place(4)
	pet.scale=Vector3.ONE*.68
	host.host.cat_song(4,pet)
	host.host.perform(pet,"sit",240.)
	for side in [-1.,1.]:
		var p:Vector3=pet.position+Vector3(-.21,.03,side*.446)
		instance("Toadstool",p,1.43,side)
		flora(p+Vector3(-.06,-.091,.0),.48,true,false)
	lamp(CAT+Vector3(.32,.532,.28),.484,1.12,"ffe095")

func _stack(at:Vector3,i:int,count:int,scale0:float)->Vector3:
	# Book bounds are [-.165, .003] m around the top cover.
	for k in count:
		var book:=make(BOOKS[(i+k)%3],at+Vector3.UP*.165*scale0,.164*sin(k*1.23+i),scale0)
		book.visibility_range_end=12.
		at.y+=.168*scale0
	return at

func _aisle(i:int,z:float):
	# Match the carved rails on the piano, three courses per wall bay.
	var top:=-.314
	var rise:=(top-PARQUET)/3.
	for course in 3:
		var strip:=make("KeysRail",Vector3(BANK_X,top-course*rise-.002*rise/.166,z),PI*.5)
		strip.scale=Vector3(2.4/2.342,rise/.166,1. if course==1 else 1.13)
		strip.visibility_range_end=14.
	# Floor-to-ceiling cabinets occupy their own bays. No furniture shares
	# the free strip x=1.90..3.08 beside the music box and paper boat.
	var foot:=Vector3(3.747,PARQUET,z)
	match i%6:
		0,3:
			make("Library",Vector3(4.441,PARQUET,z),-PI*.5,1.078).visibility_range_end=13.
		1:
			var top0:=_stack(foot,i,3,1.68)
			make("Lamp",top0,.0,2.05)
			lamp(top0+Vector3.UP*.968,.64,1.88)
		2:
			make("Chair",foot,-.387,1.013)
		4:
			var top0:=_stack(foot,i,4,1.74)
			make("Pot",top0,PI,1.903)
		5:
			var top0:=_stack(foot,i,3,1.775)
			# The foot of the cup meets the center of the glazed saucer.
			make("Saucer",top0+Vector3.UP*.05,.0,2.327)
			make("Cup",top0+Vector3.UP*.061,.338,2.327)
	# Plantings grow into the basin on the wet side of the rail.
	for k in 3:
		var pos:=Vector3(1.446,-.317,z-.723+.684*k)
		if i==0 or i>=10 or absf(z+.684*k-.723+7.21)<.83:continue
		flora(pos,.573+.066*sin(i+k),k==1)
	if i%2==1:
		var pendant:=make("Lantern",Vector3(2.991,1.474,z),.0,1.315)
		pendant.visibility_range_end=14.
		sway.append(pendant)

func _surroundings():
	for i in 14:
		var z:=1.2-float(i)*2.4
		_aisle(i,z)
		if absf(z+11.89)<2.38:continue
		var p:=Vector3(-2.77+.147*sin(i*1.62),-.392,z)
		if i%3==0:
			make("Library",Vector3(-4.412,PARQUET,z),PI*.5,1.068).visibility_range_end=11.
		match i%6:
			0:
				make("Pot",p,.0,3.388)
			1:
				make("Saucer",p+Vector3.UP*.031,.0,3.703)
				make("Cup",p+Vector3.UP*.048,-.42,3.703)
			2:
				make("Chair",Vector3(p.x,PARQUET,p.z),.536,1.426)
			3:
				make("Lamp",p,.0,2.815)
				lamp(p+Vector3.UP*1.31,.64,1.88)
			4,5:
				var top0:=_stack(p-Vector3.UP*.143,i,4,2.036)
				make("Cup",top0,.31,2.65)
		for k in 3:
			flora(p+Vector3(.973,-.016,-.781+k*.748),.841+rng.randf()*.19,k==1)
		if i%2==0:
			var n:=make("Lantern",p+Vector3(.924,1.866,.0),.0,1.315)
			n.visibility_range_end=14.
			sway.append(n)
			wing(Vector3(.67*sin(i*.46),.92,z),.61)

func _spawn():
	position_on_top=KEYBOARDS[ck]+Vector3(.0,.002,.286)
	# Return together, including restores on the last keys.
	giant.position=Vector3(AISLE_X,PARQUET,position_on_top.z-1.41)
	giant.rotation.y=atan2(position_on_top.x-AISLE_X,1.41)
	walking_beside=false
	if "mode" in giant and giant.mode=="walk":host.host.perform(giant,"idle",.71,position_on_top)
	focus_y=position_on_top.y
	velocity=Vector3.ZERO
	grounded=true
	foot=landing[ck]
	key_at=-1
	push=.0
	grade=.0
	yaw=.0
	pitch=SMALL_PITCH
	switch_time=SWITCH_SPAN
	facing=PI
	large=false
	charging=false
	charge=.0
	fall=.0
	early=.0
	chained=false
	queued=.0
	air_time=.0
	button.visible=false
	key_shadow.visible=false
	giant.visible=true
	loose=.12
	host.book.energy=-1.
	host.book.marker=Vector2.INF
	host.book.target=Vector2.INF
	host.book.vanishing=false
	_draw_little(.0)

func look(delta:Vector2):
	if dell.live:
		dell.point(delta)
		return
	if depart>=.0:return
	if large:
		hover_key=clampf(hover_key+delta.x*5.41,.0,8.)
		return
	yaw=wrapf(yaw-delta.x,-PI,PI)
	pitch=clampf(pitch+delta.y,-.284,1.014)

func _surface_y(patch:Dictionary,at:Vector3)->float:
	var y:float=patch.at.y
	if patch.type=="pad":return patch.shape.position.y-.009
	if patch.type!="keys":return y
	var x:float=(at.x-patch.at.x)/SHIFT+4.
	var j:=clampi(roundi(x),0,8)
	var k:=floori(x)
	var h:float=clampf((at.z-patch.at.z+.467)/.938,.0,1.)
	if at.z<patch.at.z+.045 and k in [0,1,3,4,5,7] and absf(x-(k+.5))<.274:y+=.068
	return y-sin(keys[patch.id][j][2])*.948*h

func _floor_at(p:Vector3,highest:float)->int:
	var result:=-1
	var floor_y:=-9.
	var margin:=.061 if host.host.assist() else .024
	for j in patches.size():
		var q:Dictionary=patches[j]
		var dz:float=p.z-q.at.z
		if absf(dz)>q.half.y+margin:continue
		var dx:float=p.x-q.at.x
		if absf(dx)>q.half.x+margin:continue
		if q.type!="keys" and Vector2(dx/(q.half.x+margin),dz/(q.half.y+margin)).length_squared()>1.:continue
		var y:=_surface_y(q,p)
		if y>highest or y<=floor_y:continue
		floor_y=y
		result=j
	return result

func _ring(j:int,k:int,impact:=.087):
	if j<0 or k<0:return
	var key:Array=keys[j][k]
	key[3]=minf(1.98,key[3]+impact*12.1)
	host.note(clampi(k,0,8),-4.4)
	var pt:Vector3=KEYBOARDS[j]+Vector3((k-4)*SHIFT,.012,.15)
	puff(pt,15,.459)
	if not host.cam.is_position_behind(pt):host.book.burst(host.cam.unproject_position(pt),8,true)

func _spring(dt:float):
	for i in keys.size():
		if absf(position_on_top.z-KEYBOARDS[i].z)>4.:continue
		var row:Array=keys[i]
		for j in row.size():
			var key:Array=row[j]
			var goal:=.0
			if i==master_key and j==roundi(hover_key) and large:goal=.012+.087*charge
			if grounded and foot==landing[i] and j==key_at:goal=maxf(.031,goal)
			var amount:float=key[2]
			var speed:float=key[3]
			speed+=((goal-amount)*357.-speed*16.34)*dt
			key[2]=clampf(amount+speed*dt,-.052,.119)
			key[3]=speed
			key[0].rotation.x=key[2]
			if key[1]:key[1].rotation.x=key[2]*.37

func _contact(idx:int):
	var patch:Dictionary=patches[idx]
	var hit:=not grounded
	foot=idx
	grounded=true
	loose=.149
	air_time=.0
	if patch.type=="keys":
		var slot:=clampi(roundi((position_on_top.x-patch.at.x)/SHIFT)+4,0,8)
		if slot!=key_at or hit:
			_ring(patch.id,slot,.081 if hit else .057)
			key_at=slot
		if patch.id>ck:
			ck=patch.id
			host.save({"anchor":ck})
			host.book.pop()
			puff(position_on_top,31,.79)
	else:
		key_at=-1
		if hit:
			host.host.sfx("drop" if patch.type=="pad" else "paper")
			puff(position_on_top,17,.44,false,Color("d0ea89"))
			if patch.type=="pad":patch.shape.rotation.x=.109
	last=idx
	chained=false
	velocity.y=.0
	if hit:grade=.087

func _jump(speed:float,extra:=true,warm:=false):
	if warm:
		puff(position_on_top,21,.57)
	else:host.host.sfx("dash")
	if host.press("jump"):host.book.used()
	velocity.y=speed
	grounded=false
	foot=-1
	key_at=-1
	loose=.0
	early=.0
	air_time=.0
	chained=extra
	grade=.119
	host.host.perform(little,"wave" if warm else "reach",.41,position_on_top+Vector3(.0,.24,-.8))

func _walk(dt:float,axis:Vector2):
	early=maxf(.0,early-dt)
	loose=maxf(.0,loose-dt)
	if host.press("jump"):early=.164
	var prior:=position_on_top
	var wish:=Vector3(axis.x,.0,axis.y).rotated(Vector3.UP,yaw)
	var sprint:=Input.is_action_pressed("sprint")
	var speed:=1.252 if sprint else 1.054
	if host.host.assist():speed*=1.09
	var direction:=wish*speed
	var speedup:=dt*(7.38 if grounded else 4.14)
	if push>.0:
		push=maxf(.0,push-dt)
		speedup*=.146
	velocity.x=move_toward(velocity.x,direction.x,speedup)
	velocity.z=move_toward(velocity.z,direction.z,speedup)
	if axis.length_squared()>.001 or push>.0:
		var toward:=atan2(velocity.x,velocity.z)
		facing=lerp_angle(facing,toward,1.-exp(-dt*18.))
	# The far lip of a key launches automatically. Press earlier to take
	# control of the arc, press once again in flight to recover or go high.
	if grounded and foot>=0 and patches[foot].type=="keys":
		var long_enough:bool=position_on_top.z<patches[foot].at.z-.303
		if velocity.z<-.34 and long_enough:early=.154
	if early>.0:
		if grounded or loose>.0:
			var piano:bool=last>=0 and patches[last].type=="keys"
			if piano:_ring(patches[last].id,maxi(0,key_at),.106)
			_jump(SPRING if piano else JUMP,true,piano)
		elif chained and air_time>.092:_jump(JUMP*1.03,false,true)
	air_time+=dt
	var intended:=prior+velocity*dt
	position_on_top=stop_at_posts(intended,prior,.048,.188)
	if intended!=position_on_top:
		var normal:=(position_on_top-intended).normalized()
		if normal.dot(velocity)<0.:velocity=velocity.slide(normal)
	velocity.y=maxf(-3.815,velocity.y-GRAVITY*dt)
	var limit:=maxf(prior.y,position_on_top.y)+(.083 if grounded else .018)
	var hit:=_floor_at(position_on_top,limit)
	if hit>=0 and velocity.y<=.0:
		var y:=_surface_y(patches[hit],position_on_top)
		if position_on_top.y<=y+(.074 if grounded else .012):
			position_on_top.y=y
			_contact(hit)
		else:
			foot=-1
			grounded=false
	else:
		foot=-1
		grounded=false
	if not grounded and position_on_top.y<-.34:
		fall=.586
		host.book.failed=true
		falls+=1
		host.host.sfx("drop")
		host.host.perform(little,"shock",.54)
		puff(position_on_top,48,1.31,true,Color("badfe1"))
		host.book.burst(host.book.size*.5,24)
		host.book.vanishing=true

func _toggle():
	host.book.used()
	if large:
		large=false
		charging=false
		charge=.0
		button.visible=false
		key_shadow.visible=false
		giant.visible=true
		host.book.energy=-1.
	else:
		large=true
		giant.visible=false
		button.visible=true
		key_shadow.visible=true
		master_key=ck
		if grounded and patches[foot].type=="keys":master_key=patches[foot].id
		hover_key=clampf((position_on_top.x-KEYBOARDS[master_key].x)/SHIFT+4.,.0,8.)
		press_side=hover_key
		charge=.0
		charging=false
		queued=.0
		clicker=.0
	host.host.sfx("paper")
	host.book.pop()
	# Take the last displayed transform even on a fast double press.
	# Sampling a previous target here would produce a one-frame jump.
	var from_eye:Camera3D=host.cam
	switch_from=from_eye.transform
	switch_lens=from_eye.fov
	switch_time=.0

func _giant(dt:float,axis:Vector2):
	# Nyamu can catch a falling companion in the air and send her forward
	# from the last octave. Left/right sets both note and landing line.
	hover_key=clampf(hover_key+axis.x*dt*6.79,.0,8.)
	var j:=roundi(hover_key)
	press_side=lerpf(press_side,float(j) if charging else hover_key,1.-exp(-dt*(37. if charging else 12.)))
	if host.press("action") or host.press("jump"):
		charging=true
		clicker=1.
		_ring(master_key,j,.049)
	if charging:
		charge=minf(1.,charge+dt*1.17)
		if not Input.is_action_pressed("action") and not Input.is_action_pressed("jump"):
			_fling()
			return
	clicker=maxf(.0,clicker-dt*4.15)
	var origin:Vector3=KEYBOARDS[master_key]
	var at:=origin+Vector3((press_side-4.)*SHIFT,.0,.272)
	var gap:=.072+.009*sin(time*3.1)
	var dip:float=keys[master_key][j][2]
	if charging:gap=lerpf(.124,.0,1.-smoothstep(.14,.574,absf(press_side-j)))
	key_shadow.position=at+Vector3(.024,.003-.741*sin(dip),.017)
	key_shadow.rotation.x=dip
	key_shadow.mesh.material.set_shader_parameter("weight",.36+.54*charge)
	var pad:=smoothstep(.0,.88,maxf(clicker,charge))
	var press_basis:=Basis(Vector3.RIGHT,dip)
	var hand_basis:=press_basis*Basis.from_euler(Vector3(-.62,-.40,1.39))
	var surface:=at+Vector3.FORWARD*.739+press_basis*Vector3(.0,.00066+gap,.739)
	button.transform=Transform3D(hand_basis,surface-hand_basis*INDEX_UP.lerp(INDEX_DOWN,pad)*HAND_SCALE)
	if fingertip:
		for shape in ["Gentle","Settle"]:
			var slot:=fingertip.find_blend_shape_by_name(shape)
			if slot>=0:fingertip.set_blend_shape_value(slot,pad if shape=="Settle" else 1.-pad)
	yellow.position=at+Vector3.UP*.121
	host.book.energy=maxf(.049,charge)
	host.point(at+Vector3.UP*.072)
	var base:Vector3=origin+Vector3((press_side-4.)*SHIFT,.0,.132)
	if grounded and foot==landing[master_key]:
		base.y=_surface_y(patches[foot],base)
		position_on_top=position_on_top.lerp(base,1.-exp(-dt*12.))
		focus_y=position_on_top.y
		facing=lerp_angle(facing,.14,1.-exp(-dt*8.6))
	else:
		# Return through a visible arc, preserving the current anchor.
		queued=clampf(queued+dt*1.9,.0,1.)
		position_on_top=position_on_top.lerp(base,1.-exp(-dt*9.))
		position_on_top.y+=sin(queued*PI)*dt*.91
		if queued>=.985:
			position_on_top=base
			_contact(landing[master_key])

func _fling():
	var key:=roundi(hover_key)
	var power:=maxf(.37,charge)
	var base:Vector3=KEYBOARDS[master_key]
	var x:float=base.x+(key-4.)*SHIFT
	_ring(master_key,key,.13)
	position_on_top=Vector3(x,base.y,.118+base.z)
	velocity.x=clampf((key-4)*.049,-.245,.245)
	velocity.z=-(1.237+.48*power)
	push=.598+.24*power
	yaw=.0
	pitch=SMALL_PITCH
	_toggle()
	_jump(2.04+power*.55,true,true)
	host.book.burst(host.book.size*.5,27,true)
	puff(position_on_top,31,.91)


func _draw_little(dt:float):
	grade=maxf(.0,grade-dt)
	var p:=position_on_top
	var planar:=Vector2(velocity.x,velocity.z).length()
	if grounded:drift+=planar*dt*12.
	var d:=sin(drift)
	var stride:=smoothstep(.12,.77,planar) if grounded else .0
	var hop:=.034*absf(d)*stride
	var compress:=sin(grade/.119*PI)
	if depart<.0:
		little.position=p+Vector3(.0,.003+hop,.0)
		little.rotation=Vector3(-.054*stride+.08*clampf(velocity.y,-1.,1.),facing,d*.081*stride)
		little.scale=Vector3(1.+compress*.059,1.-compress*.094,1.+compress*.039)
		if "gaze" in little:
			little.gaze=host.cam.position if large else p+Vector3(sin(facing),.146,cos(facing))
			if little.life<.12 or little.mode in ["run","idle","walk","crawl"]:
				host.host.perform(little,"run" if stride>.15 else "idle",.62,little.gaze)
	if not large:yellow.position=p+Vector3(.13,.291,-.022)
	var id:=_floor_at(p,p.y+.088)
	shadow_pad.visible=id>=0
	if id>=0:
		var height:=_surface_y(patches[id],p)
		shadow_pad.position=Vector3(p.x,height+.0048,p.z)
		shadow_pad.scale=Vector3.ONE*clampf(1.03+(p.y-height)*.93,.86,1.6)
		shadow_pad.mesh.material.set_shader_parameter("weight",.96-.76*smoothstep(.0,.56,p.y-height))

func _camera(dt:float,snap:=false):
	var c:Camera3D=host.cam
	var at:=position_on_top
	var eye:=Vector3.ZERO
	var goal:=Vector3.ZERO
	var lens:=64.
	if depart>=.0:
		var mix:=smoothstep(.016,.89,depart)
		var dest:=boat.global_position+Vector3(.0,.146,.0)
		eye=RIBBON.lerp(dest,mix)+Vector3(.51,.395,.614)
		goal=RIBBON.lerp(dest,mix)
		lens=55.
	elif large:
		var pos:Vector3=KEYBOARDS[master_key]
		# Keep the lens beside the pressing index, including a return from
		# the far-left moss island. A fixed centre ray enters the cuff.
		var along:float=(press_side-4.)*SHIFT
		eye=pos+Vector3(along-.195,.984,1.171)
		goal=pos+Vector3(along-.038,.045,-.107)
		lens=44.
		if Input.is_action_pressed("lens"):
			eye=pos+Vector3(along-.183,.611,.825)
			goal=pos+Vector3(along,.09,.104)
			lens=39.
	else:
		var rise:=1.-exp(-dt*(13.4 if grounded else 4.63))
		focus_y=at.y if snap else lerpf(focus_y,at.y,rise)
		var aim:=Vector3(sin(yaw),.0,cos(yaw))
		var boom:=.432 if Input.is_action_pressed("lens") else .548
		var chase:=Vector3(at.x,focus_y+.147,at.z)
		eye=chase+aim*(boom*cos(pitch))+Vector3.UP*maxf(-.078,boom*sin(pitch))
		goal=chase-aim*.197
		for frame in door_angles:
			if eye.distance_squared_to(frame[1]+Vector3.UP*.39)<.184:
				eye=eye.lerp(chase,.34)
		if host.host.assist():lens+=2.3
		if Input.is_action_pressed("lens"):lens-=11.
		# Let the camera follow the jump with its normal spring. At the
		# extremes of the arc, tilt only as far as needed to keep both
		# ends of the seated doll in frame through the close-up lens.
		var aim_range:=Vector2(eye.x-goal.x,eye.z-goal.z).length()
		var seat:=eye-(at+Vector3.UP*.102)
		var aim_drop:=atan2(eye.y-goal.y,aim_range)
		var doll_drop:=atan2(seat.y,Vector2(seat.x,seat.z).length())
		var half_fov:=deg_to_rad(minf(lens,c.fov)*.5)
		var lead:=maxf(.009,atan(tan(half_fov)*.881)-atan2(.117,seat.length()))
		if absf(aim_drop-doll_drop)>lead:
			var down:=clampf(aim_drop,doll_drop-lead,doll_drop+lead)
			goal.y=eye.y-aim_range*tan(clampf(down,-1.536,1.536))
		if absf(yaw)>.19 and not Input.is_action_pressed("lens") and velocity.length()>.14 and absf(velocity.z)>absf(velocity.x)*3.2:
			yaw=lerp_angle(yaw,.0,1.-exp(-dt*.47))
	if fall>.0:eye.y=maxf(eye.y,.14)
	var weight:=1. if snap else 1.-exp(-dt*(15. if not large else 12.))
	if snap:switch_time=SWITCH_SPAN
	switch_time=minf(SWITCH_SPAN,switch_time+dt)
	var target_pose:=Transform3D(Basis.looking_at(goal-eye,Vector3.UP),eye)
	if switch_time<SWITCH_SPAN:
		var q:=switch_time/SWITCH_SPAN
		var sweep:=smoothstep(.0,1.,q) if soft else (4.*q*q*q if q<.5 else 1.-4.*pow(1.-q,3.))
		var sweep_pose:=switch_from.interpolate_with(target_pose,sweep)
		if not soft:sweep_pose.origin+=Vector3(-.064,.123,.0)*sin(sweep*PI)
		c.transform=sweep_pose
		c.fov=lerpf(switch_lens,lens,sweep)
	else:
		c.transform=c.transform.interpolate_with(target_pose,weight) if (depart>=.0 or large) else target_pose
		if not soft:c.rotation.z=clampf(-velocity.x*.012,-.032,.032)
		c.fov=lerpf(c.fov,lens,weight)

func _friends(dt:float):
	var offset:float=position_on_top.z-1.41-giant.position.z
	# Keep one stride active over small pauses between the little hops.
	# Walkers face the direction of travel, then turn back to their partner.
	walking_beside=absf(offset)>(.062 if walking_beside else .436)
	var facing0:=atan2(position_on_top.x-giant.position.x,position_on_top.z-giant.position.z)
	if walking_beside:
		var speed:=clampf(1.338+.58*absf(offset),1.41,2.864)
		giant.position.z=move_toward(giant.position.z,position_on_top.z-1.41,dt*speed)
		facing0=atan2(-.184,signf(offset))
		if "mode" in giant and giant.mode!="walk":host.host.perform(giant,"walk",1.29,position_on_top)
	elif "mode" in giant and giant.mode=="walk":
		host.host.perform(giant,"idle",.71,position_on_top)
	giant.rotation.y=rotate_toward(giant.rotation.y,facing0,dt*6.91)
	if "gaze" in giant:giant.gaze=position_on_top+Vector3.UP*.131
	giant.visible=not large
	for frame in door_angles:
		var n:Node3D=frame[0]
		var d:float=position_on_top.distance_to(frame[1])
		var open:bool=d<.924
		if open and not frame[3]:
			frame[3]=true
			host.host.sfx("click")
			host.book.pop()
			puff(frame[1]+Vector3.UP*.27,17,.45)
		frame[2]=move_toward(frame[2],1. if d<1.38 and frame[3] else .0,dt*3.7)
		n.rotation.y=smoothstep(.0,1.,frame[2])*1.894
	for pad in bobbing:pad[0].rotation.x=move_toward(pad[0].rotation.x,.0,dt*.26)
	if known or large or fall>.0:return
	var seen:Vector3=pet.global_position+Vector3.UP*.323
	if "face" in pet and pet.face:seen=pet.face.global_position
	var in_range:=position_on_top.distance_to(seen)<1.06
	if in_range and host.facing(seen,.768) and host.cam.is_position_in_frustum(seen):
		peeking+=dt
		if peeking>.41 or host.press("action"):
			host.book.used()
			known=true
			host.host.mark("raana:04")
			host.host.perform(pet,"wave",1.91,position_on_top)
			host.host.sfx("cat")
			host.book.burst(host.cam.unproject_position(seen),31,true)
			puff(seen,38,.72)
	else:peeking=.0

func _embark(dt:float):
	depart+=dt
	var lean:=smoothstep(.0,.41,depart)
	var hop:=smoothstep(.35,.91,depart)
	var pull:=smoothstep(.13,.57,depart)
	var dest:=boat.to_global(Vector3(.0,.081,.079))
	little.position=drop_actor.lerp(RIBBON+Vector3(-.141,-.16,.056),lean).lerp(dest,hop)+Vector3.UP*(sin(hop*PI)*.288)
	little.rotation.y=lerp_angle(1.62,PI,hop)
	ribbon.rotation.z=pull*.89
	ribbon.position=RIBBON+Vector3(-.127*pull,.304*sin(pull*PI),.17*pull)
	ribbon.scale=Vector3.ONE*(.963-.961*pull)
	ribbon.visible=pull<.996
	boat.position.z=MOOR.z-.96*smoothstep(.826,1.56,depart)
	if depart>=1.225:host.next()

func _context(dt:float):
	var hud=host.book
	hud.vanishing=fall>.0 or depart>=.0
	hud.now=clampf(-position_on_top.z/25.,.0,1.)
	if large:
		hud.callout("4.press",["left","right","action","alt_action"],4)
		return
	# Keep the knot prompt and the grab reach in lockstep. A moving leaf
	# can bring the doll in reach just before the last landing.
	var reach:=position_on_top.distance_to(RIBBON)
	if reach<1.09:
		hud.callout("4.bow",["action"],5)
		host.point(RIBBON+Vector3.UP*.126)
		if host.press("action") or host.press("extra"):
			hud.used()
			drop_actor=position_on_top
			depart=.0
			hud.vanishing=true
			hud.burst(host.cam.unproject_position(RIBBON),26,true)
			host.host.sfx("paper")
			host.host.perform(little,"pull",.532,RIBBON)
			puff(RIBBON,39,.69)
			host.point(Vector3.INF)
		return
	if reach<1.4:
		hud.callout("4.key",["jump"],3)
		host.point(RIBBON+Vector3.UP*.126)
		return
	if grounded and position_on_top.distance_to(CAT)<.883:
		hud.callout("4.into",["action"],6)
		hud.nearby=true
		host.point(CAT+Vector3(-.041,.302,-.26))
		if host.press("action") or host.press("extra"):
			hud.used()
			if not known:
				known=true
				host.host.mark("raana:04")
			dell.enter()
		return
	# Finding the musician and completing the flower cave are independent.
	# A glance in her direction should not send a newcomer back to the keys.
	if not dell.opened and position_on_top.z< -10.07 and position_on_top.z> -11.86 and position_on_top.x> -1.33:
		hud.callout("4.branch",["jump"],6)
		host.point(Vector3(-1.592,.813,-11.251))
		return
	host.point(Vector3.INF)
	if position_on_top.x< -1.33 and absf(position_on_top.z+11.85)<1.36:
		if dell.opened:
			hud.callout("4.view",["alt_action"],4)
			host.point(KEYBOARDS[3]+Vector3.UP*.23)
		else:
			hud.callout("4.branch",["jump"],6)
			host.point(CAT+Vector3.UP*.49)
		return
	cue_time+=dt
	if (cue_time>3.69 and cue_time<7.4) or (not grounded and air_time>.61 and position_on_top.y<.19):
		hud.callout("4.view",["alt_action"],4)
	else:hud.callout("4.key",["jump","alt_action"],3)

func tick(dt:float,axis:Vector2):
	if dell.live:
		dell._frame(dt,axis)
		return
	boat.position.y=MOOR.y+.018*sin(time*2.99)
	boat.rotation.z=.043*sin(time*2.63)
	pennant.rotation.y=.31*sin(time*5.11)
	_spring(dt)
	if depart>=.0:
		_embark(dt)
		_camera(dt)
		return
	if fall>.0:
		fall-=dt
		if fall<=.0:
			_spawn()
			_camera(.0,true)
		return
	if host.press("retry"):
		_spawn()
		_camera(.0,true)
	if host.press("alt_action"):_toggle()
	if large:_giant(dt,axis)
	else:_walk(dt,axis)
	_draw_little(dt)
	_camera(dt)
	_friends(dt)
	_context(dt)


func _exit_tree():
	# Unregister this particular singer before freeing her on the river cut.
	if not is_instance_valid(host) or not is_instance_valid(host.host):return
	var game=host.host
	if not "cat_positions" in game:return
	for k in range(game.cat_positions.size()-1,-1,-1):
		var item:Array=game.cat_positions[k]
		if is_instance_valid(item[0]) and item[0]==pet:game.cat_positions.remove_at(k)

