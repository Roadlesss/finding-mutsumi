extends RefCounted
# Deck-local ballistic returns. Distances and hit checks are in metres.
const CAPACITY:=224
const OPENING:=1.8
const HEIGHT:=.965
const COMET:=.131
const FIELD:=10.85
const BEATS:=[
	[.0,0],[.68,0],[1.36,0],[2.04,0],
	[2.92,1],[3.14,1],[3.36,1],[3.58,1],[3.8,1],[4.02,1],[4.24,1],
	[4.46,1],[4.68,1],[4.90,1],[5.12,1],[5.34,1],[5.56,1],
	[6.43,2],[7.12,2],[7.81,2],[8.5,2],[9.19,2],
]
class Fleck:
	var centre:Vector2
	var velocity:Vector2
	var flew_by:=false
	var returned:=false
	var large:=false
	var arc:=0.
	var trail:=1.

var props:Node3D
var center:MultiMeshInstance3D
var guide:Node3D
var glint:Node3D
var slit:Array[MeshInstance3D]=[]
var darts:Array[Fleck]=[]
var time:=0.
var speed:=1.
var next:=0
var paid:=0
var grazed:=0
var sparks:=0
var pivot:=0.
var focus:=false
var countered:=0
var previous:=Vector2.ZERO
var plate_from:=Vector3.ZERO
var crossing:=false
var aim:=Vector2.ZERO
var limit:=0.
var tracked:=0
var scattered:=0
var escaped:=0
var cached:={}
func _tri(stream:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,colour:Color):
	stream.set_color(colour)
	for v in [a,b,c]:stream.add_vertex(v)
func _gem(s:SurfaceTool,r:float,h:float,c:Color):
	var a:=Vector3(0,h,-r*1.43)
	var b:=Vector3(r,h,-r*.27)
	var d:=Vector3(0,h,r)
	var e:=Vector3(-r,h,-r*.27)
	_tri(s,a,b,d,c)
	_tri(s,d,e,a,c)
func _geometry()->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fading ion wake with a bright leading edge.
	var trail:=Color(.417,.286,.372)
	_tri(s,Vector3(-.125,0,-.052),Vector3(-.045,0,-.93),Vector3(0,0,0),trail)
	_tri(s,Vector3(.126,0,-.047),Vector3(.014,0,-.73),Vector3(.022,0,.032),trail)
	_gem(s,.186,.016,Color(.144,.102,.241))
	_gem(s,.151,.022,Color(.983,.719,.624))
	_gem(s,.103,.024,Color(1.,1.,1.))
	var foil:=StandardMaterial3D.new()
	foil.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	foil.vertex_color_use_as_albedo=true
	foil.cull_mode=BaseMaterial3D.CULL_DISABLED
	s.set_material(foil)
	return s.commit()
func rig(game):
	props=game.group(game.arena)
	center=MultiMeshInstance3D.new()
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.mesh=_geometry()
	m.instance_count=CAPACITY
	m.visible_instance_count=0
	m.custom_aabb=AABB(Vector3(-12.,0,-12.),Vector3(24.,3.,24.))
	center.multimesh=m
	center.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.add_child(center)
	glint=game.group(props)
	# A single pinpoint over the actor's sternum shows the focus hitbox.
	for info in [[.213,.0,"131531",.0],[.166,.011,game.MINT,1.12],[.102,.024,game.MILK,1.9]]:
		var pin:MeshInstance3D=game.drum(glint,Vector3(0,info[1],0),info[0],.01,info[2],info[3],1.,36)
		var coating=pin.material_override.duplicate()
		coating.no_depth_test=true
		coating.render_priority=clampi(roundi(info[1]*100.),0,5)+1
		coating.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		pin.material_override=coating
		pin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guide=game.group(props)
	for j in 11:
		var iris:MeshInstance3D=game.filament(guide,Vector3(0,.112,1.632+j*.711),Vector3(0,.112,1.99+j*.711),.029,game.GLOW,1.1)
		slit.append(iris)
	clear()
func begin(game):
	clear()
	previous=Vector2(game.pos.x,game.pos.z)
	props.show()
	plate_from=game.rig.position
	pivot=previous.angle()
	speed=.792 if game.safe else 1.
	limit=OPENING+12.32/speed
	game._windup("constellation",limit)
	game.block_cd=0.
	game.queued_t=0.
	game.invul=maxf(game.invul,1.334)
	game.axe_time=0.
	game.sfx("motor")
	game.motion(game.plush,"reach",2.011,game.rig.global_position+Vector3.UP*1.6)
func _brush(game):
	if game.host.has_method("voice") and not game.oncees.has("focus"):
		game.host.voice("6.focus",2.49)
		game.oncees["focus"]=true
func clear():
	darts.clear()
	props.hide()
	guide.hide()
	glint.hide()
	center.multimesh.visible_instance_count=0
	time=0.
	next=0
	paid=0
	countered=0
	grazed=0
	escaped=0
	scattered=0
	sparks=0
	tracked=0
	crossing=false
	focus=false
func _add(theta:float,velocity:float,curve:float,beacon:=false):
	if darts.size()>=CAPACITY:return
	var p:=Fleck.new()
	p.velocity=Vector2.from_angle(theta)*velocity*speed
	p.centre=Vector2.from_angle(theta)*1.13
	p.arc=curve*speed
	p.large=beacon
	darts.append(p)
func _emit(game,index:int):
	var kind:int=BEATS[index][1]
	if kind==0:
		# The opening repeats once before rotating the gap across the deck.
		var a:=pivot+.38*maxi(index-1,0)
		for j in range(2,15):
			if game.safe and j%4==1:continue
			_add(a+j*TAU/16.,3.97,.027*index)
		if index%2==0:_add(a,4.327,0.,true)
	elif kind==1:
		var spoke:=float(index-4)
		for v in (5 if game.safe else 7):
			var arms:=5 if game.safe else 7
			_add(pivot+v*TAU/arms+spoke*.212,3.81+.291*cos(spoke*.67),-.332)
	else:
		var axis:=aim.angle()
		_add(axis,5.767,0.,true)
		for j in [-1.,1.]:
			for k in (4 if game.safe else 6):
				if k==3 and index%2==1:continue
				_add(axis+j*(.811+.357*k),4.114,.266*j)
		guide.hide()
		tracked+=1
	if kind!=1 or not index%5:
		game.sfx("electric" if kind==2 else "ch5_metal_chain_shell")
		game.spark(Vector3.UP*HEIGHT,game.HOT,6)
func _space(dt:float):
	var field:=center.multimesh
	field.visible_instance_count=darts.size()
	for i in darts.size():
		var p:=darts[i]
		var direction:=atan2(p.velocity.x,p.velocity.y)
		var size:=1.33 if p.large else 1.
		var axis:=Basis(Vector3.UP,direction).scaled_local(Vector3(size,1.,size*(1.321 if p.returned else 1.)))
		var place:=Vector3(p.centre.x,HEIGHT,p.centre.y)
		field.set_instance_transform(i,Transform3D(axis,place))
		field.set_instance_color(i,Color(.31,1.286,1.624) if p.returned else (Color(1.76,.974,.22) if p.large else Color(1.731,.103,.165)))
func _hits(game,dt:float):
	var centre:=Vector2(game.pos.x,game.pos.z)
	var radius:float=(.108 if focus else .229) * (.74 if game.safe else 1.)
	var airborne:bool=game.pos.y>.633
	var closest:=-1
	var distance:=20.
	# Swept relative motion, including the player. A fast dodge can't
	# skip a one-frame hit and a long frame doesn't erase a parry.
	if game.block_cd>0. and game.invul<=0.:
		for i in darts.size():
			var test:=darts[i]
			if test.returned:continue
			var past:=test.centre-previous
			var v:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,past,test.centre+test.velocity*dt-centre)
			var gap:=v.length()
			if gap<distance and gap<(.935 if game.safe else .765):
				closest=i
				distance=gap
		if closest>=0:
			var to_return:=darts[closest]
			if game._player_hurt(Vector3(to_return.velocity.x,0,to_return.velocity.y)):
				to_return.returned=true
				to_return.velocity=-to_return.centre.normalized()*12.
				to_return.arc=0.
				countered+=1
				_brush(game)
				game.burst(Vector3(centre.x,HEIGHT,centre.y),game.MINT,1.85)
				# A good parry clears the immediate cluster near the player.
				for p in darts:
					if not p.returned and p.centre.distance_to(centre)<1.389:
						p.trail=0.
						scattered+=1
	for i in range(darts.size()-1,-1,-1):
		var p:=darts[i]
		var last:=p.centre
		p.velocity=p.velocity.rotated(p.arc*dt)
		p.centre+=p.velocity*dt
		if p.centre.length()>FIELD or p.trail<=0.:
			darts.remove_at(i)
			escaped+=1
			continue
		if p.returned:
			if p.centre.length()<.623:
				paid+=1
				game.wounds+=9.5 if p.large else 6.5
				game.spark(Vector3.UP*1.9,game.MINT,8,1.31)
				game.sfx("lock")
				darts.remove_at(i)
			continue
		var gap:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,last-previous,p.centre-centre).length()
		var clip_radius:=radius+COMET*(1.33 if p.large else 1.)
		if gap<clip_radius and not airborne and game.invul<=0.:
			game._player_hurt(Vector3(p.velocity.x,0,p.velocity.y),false)
			darts.remove_at(i)
			continue
		if not p.flew_by and gap>=clip_radius and gap<clip_radius+.338 and not airborne and game.invul<=0.:
			p.flew_by=true
			grazed+=1
			_brush(game)
			game.reserve=minf(1.,game.reserve+.071)
			game.stamina_wait=.562
			game.spark(Vector3(centre.x,HEIGHT,centre.y),game.AZURE,2,.671)
			sparks+=1
			if sparks>=6:
				sparks=0
				game.burst(game.pos+Vector3.UP*.389,game.GLOW,1.27)
				game.sfx("chime")
				game.parry_cd=0.
				game.reserve=1.
	previous=centre

func tick(game,dt:float):
	time=game.attack_age
	var rise:=smoothstep(.0,1.266,time)
	var launch:float=(time-OPENING)*speed
	game.rig.position=plate_from.lerp(Vector3.ZERO,rise)
	game.rig.position.y=sin(rise*PI)*1.41
	focus=Input.is_action_pressed("crouch")
	if time<OPENING:
		pivot=Vector2(game.pos.x,game.pos.z).angle()
		previous=Vector2(game.pos.x,game.pos.z)
		game.hud_line=game.key("crouch")+"    ·    "+game.key("lens")
		return
	if next<BEATS.size() and BEATS[next][1]==2 and launch>=float(BEATS[next][0])-.512:
		if not guide.visible:
			aim=Vector2(game.pos.x,game.pos.z).normalized()
			guide.rotation.y=atan2(aim.x,aim.y)
			guide.show()
		for mark in slit:mark.scale.x=.064+.082*smoothstep(.52,.0,float(BEATS[next][0])-launch)
	while next<BEATS.size() and launch>=float(BEATS[next][0]):
		_emit(game,next)
		next+=1
	glint.show()
	glint.position=game.pos+Vector3.UP*HEIGHT
	glint.scale=Vector3.ONE*(.703 if focus else 1.22)
	_hits(game,dt)
	_space(dt)
	if game.duration<=0. or paid>=3 or (next>=BEATS.size() and darts.is_empty()):
		var broken:=paid>=3
		game.spark(Vector3.UP*1.639,game.MINT if broken else game.BRASS,18,1.93)
		var feedback:=paid
		clear()
		game.invul=maxf(.811,game.invul)
		game._windup("down" if broken else "slam",3.641 if broken else 1.61)
		if broken:game.poise=0.
		game.barrage_returns=feedback
