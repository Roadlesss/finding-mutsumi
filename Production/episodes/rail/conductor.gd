extends RefCounted
# Throw animation and the battle's shared screen-space anchors. All timing
# values use seconds on the encounter clock, never frame counters or OS time.
const TONES=["ff5748","63ead5","ffcb68"]
const EDGE="fff4ce"
const TIMING=8./60.
const NEXT_CARD=13./60.
const STOP=.040
const REVIEW=preload("res://set/review.gd")
var lock=preload("res://episodes/rail/ci_target.gd").new()
var shards:=[]
var hit_count:=0
var echoes:=[]

var contacts=preload("res://episodes/rail/contact.gd").new()
var ribbons:=[]
var steady:=false
var game
var punch:=0.
var grip:=.0
var post:Node3D
var hour:=0.
var awake:=.0
var partner:=.0
var tilt:=.0
var stage:=0
var cast_count:=0
var play_count:=0
var passing:=0.
var active:=false
var stand:Node3D
var shock:OmniLight3D

func start(g):
	game=g
	active=true
	ribbons.clear()
	stage=g.d.bot
	hour=0.
	punch=0.
	awake=0.
	partner=0.
	cast_count=0
	play_count=0
	passing=0.
	grip=.0
	tilt=0.
	post=g.group(g.base_robot)
	steady=g.host.get("controls")!=null and g.host.controls.prefs.get("reduced",false)
	shards.clear()
	echoes.clear()
	hit_count=0


	lock.mount(g)
	stand=g.group(post)
	# Directional kickers turn glancing armour and paper edges into
	# deliberate warm/cold accents against the train upholstery.
	shock=g.lamp(stand,Vector3(.06,1.02,.194),EDGE,1.857,.0)
	g.lamp(stand,Vector3(-1.23,1.834,.873),"fbcfab",1.751,.574)
	g.lamp(stand,Vector3(1.04,1.397,.628),"93d7ee",1.834,.718)
	# There are no floor poles or floating status emblems in the aisle.

func aim(i:int):
	lock.aim(i)

func foe_box(i:int)->Rect2:
	return lock.box(i)

func foe_top(i:int)->Vector2:
	var rect:=foe_box(i)
	return Vector2(rect.get_center().x,rect.position.y)

func foe_center(i:int)->Vector2:
	return foe_box(i).get_center()

func post_at(i:int)->Vector3:
	if i<0 or i>=game.robots.size():return Vector3.ZERO
	return game.robots[i].optics.global_position

func prep(id:String,_who:Node3D,idx:int,part:Node3D,damage:int,guard:int,others:int)->Dictionary:
	var cue=game.fx
	var at:Vector2=cue.from
	var point:Vector3=contacts.start(game,at)
	var target:Vector3=contacts.destination(game,cue.targeted,idx)
	var send:bool=cue.critical
	var strong:bool=cue.breached or send
	part.global_position=point
	part.hide()
	if send:passing=.56
	if cue.breached:awake=.87
	cast_count+=1
	return {"part":part,"start":point,"at":at,"end":target,"targeted":cue.targeted,"age":.0,"i":idx,
		"prop":id,"damage":damage,"guard":guard,"kind":cue.kind,"scrape":cue.scraped,
		"broke":cue.breached,"send":send,"streak":{},"accent":strong,"others":others}

func move_projectile(f:Dictionary,_dt:float)->bool:
	if not is_instance_valid(f.part):return true
	var t:float=game.fx.age-game.fx.cut_time
	f.age=t
	if game.fx.downbeat or t<-.00001:return false
	if f.streak.is_empty():
		# Create the ribbon when the throw actually begins. A dormant ribbon
		# must not expire while its cue or portrait is still on screen.
		f.streak=trail(TONES[f.kind],.158 if f.accent else .116)
		f.start=contacts.start(game,f.at)
		trace(f.streak,f.start)
		if f.accent:game.fx.sample("swoop",-5.4,1.,"prop-air")
		REVIEW.mark("rail.launch",[f.prop,f.i if f.targeted else -1,f.at])
	var progress:=clampf(t/TIMING,.0,1.)
	f.end=contacts.destination(game,f.targeted,f.i)
	contacts.send(game,f,progress)
	trace(f.streak,f.part.global_position)
	if not steady and progress<.85:ghost(f,progress)
	if t<TIMING-.00001:return false
	echoes.append([f.part,.082,.082,true,f.part.scale])
	impact(f)
	return true

func ghost(f:Dictionary,progress:float):
	if f.prop in contacts.DEVICE or progress<f.get("after",.211):return
	f.after=progress+.29
	var shade:Node3D=game.group(post)
	shade.global_transform=f.part.global_transform
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color(TONES[f.kind],.26)
	paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	for p in f.part.find_children("*","MeshInstance3D",true,false):
		if not p.mesh:continue
		var m:=MeshInstance3D.new()
		m.mesh=p.mesh
		m.material_override=paint
		m.cast_shadow=0
		m.gi_mode=0
		shade.add_child(m)
		m.global_transform=p.global_transform
	echoes.append([shade,.088,.088,false,paint])

func trail(color:String,width:float)->Dictionary:
	var geo:=ImmediateMesh.new()
	var draw:=MeshInstance3D.new()
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.mesh=geo
	post.add_child(draw)
	draw.top_level=true
	draw.global_transform=Transform3D.IDENTITY
	var style:=StandardMaterial3D.new()
	style.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	style.cull_mode=BaseMaterial3D.CULL_DISABLED
	style.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	style.vertex_color_use_as_albedo=true
	style.albedo_color=Color(color)
	var stroke:={"pen":draw,"geo":geo,"trail":[],"size":width,"mat":style}
	ribbons.append(stroke)
	return stroke

func trace(stroke:Dictionary,p:Vector3):
	stroke.trail.append([p,.132])
	if stroke.trail.size()>10:stroke.trail.pop_front()

func ink(dt:float):
	for j in range(ribbons.size()-1,-1,-1):
		var r:Dictionary=ribbons[j]
		var line:Array=r.trail
		for k in range(line.size()-1,-1,-1):
			line[k][1]-=dt
			if line[k][1]<=0.:line.remove_at(k)
		if line.is_empty():
			r.pen.queue_free()
			ribbons.remove_at(j)
			continue
		var geo:ImmediateMesh=r.geo
		geo.clear_surfaces()
		if line.size()<2 or steady:continue
		geo.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,r.mat)
		for k in line.size():
			var point:Vector3=line[k][0]
			var travel:Vector3=line[mini(k+1,line.size()-1)][0]-line[maxi(0,k-1)][0]
			var normal:Vector3=travel.cross(game.cam.global_basis.z).normalized()
			var opacity:float=smoothstep(.0,.132,line[k][1])
			var width:float=opacity*r.size
			geo.surface_set_color(Color(1.2,1.12,.997,.876*opacity))
			geo.surface_add_vertex(point+normal*width)
			geo.surface_add_vertex(point-normal*width)
		geo.surface_end()

func impact(f:Dictionary):
	play_count+=1
	var hit:bool=f.targeted
	if hit:
		hit_count+=1
		lock.contact(f.i,game.fx.is_close)
		recoil(f.i,game.fx.is_close)
		for idx in game.fx.projected:
			if idx!=f.i and idx>=0 and idx<game.robots.size() and game.fx.projected[idx]>game.d.enemies[idx].hp:
				recoil(idx,false)
		game.burst(f.i,false)
	punch=.193 if f.send or f.broke else .133
	shock.light_color=Color(TONES[f.kind])
	shock.global_position=f.end+Vector3(.0,.204,.356)
	game.tag_t=.68
	game.tag_amount=game.d.fracture if f.scrape else f.damage if f.damage>0 else f.get("force",f.damage)
	game.tag_at=game.hud.local_pt(game.cam.unproject_position(f.end))
	game.fx.impact(f)
	REVIEW.mark("rail.contact",[f.prop,f.i if hit else -1,f.damage,f.guard,f.broke,game.fx.freeze])
	if f.prop=="powder":game.fx.sample("snap",1.2,1.1,"shutter")
	if hit:
		if f.broke or f.scrape:game.fx.sample("card_impact",1.8,1.,"case-on-brass")
		elif f.prop in ["heavy","bash","hook"]:game.fx.sample("boom",.0,.914,"case-slam")
		elif f.prop in ["cloth","glass","wedge"]:game.fx.sample("glass",-.4,1.05,"glass")
		else:game.fx.sample("card_impact",1.,1.,"case-on-brass")
	elif f.guard>0:game.fx.sample("guard",.3,.931,"steel-guard")
	else:game.fx.sample("lock",-.9,1.19,"brass-latch")
	if hit:splinters(f)

func recoil(i:int,hard:bool):
	var unit:Dictionary=game.robots[i]
	unit["bump"]=.0
	unit["kick"]=(1.263 if hard else .931)*(.44 if game.reduced else 1.)
	unit["side"]=1. if unit.rig.position.x>=.0 else -1.
	if not unit.has("parked"):unit["parked"]=unit.rig.position

func splinters(f:Dictionary):
	# The three-dimensional spools match the machine they came from.
	var n:int=3 if steady else (11 if game.fx.is_close else 7)
	for j in n:
		var cog:Node3D=game.group(post)
		var unit:Dictionary=game.robots[f.i]
		for src in unit.spools[0].get_children():
			if not src is MeshInstance3D:continue
			var mesh:=MeshInstance3D.new()
			mesh.mesh=src.mesh
			mesh.material_override=src.material_override
			mesh.cast_shadow=0
			mesh.gi_mode=0
			cog.add_child(mesh)
			mesh.transform=src.transform
		var a:float=PI*.151+TAU*(float(j)/n)
		var lateral:Vector3=game.cam.global_basis.x*cos(a)*(.73+fmod(j*3.379,.86))
		var velocity:Vector3=(lateral+Vector3.UP*(.611+1.213*sin(a))+game.cam.global_basis.z*(.425+.552*cos(2.11*j)))*2.3
		cog.global_position=f.end+velocity*.051
		cog.scale=Vector3.ONE*(.103+.098*fmod(j*.733,1.))
		cog.rotation=Vector3(j*.446,j*.143,a)
		shards.append([cog,.0,velocity,cog.scale])

func landing(idx:int,deflected:bool,out:int):
	if not active or idx>=game.robots.size():return
	if out>0:
		recoil(idx,false)
		lock.contact(idx,false)
	if deflected:game.host.perform(game.umi,"block",.496,game.robots[idx].rig.global_position+Vector3.UP)
	else:game.host.perform(game.umi,"stagger",.495,game.robots[idx].rig.global_position+Vector3.UP)
	if not steady:tilt=.022*(2.*idx-1.)

func frame(dt:float):
	if not active:return
	hour+=dt
	awake=maxf(.0,awake-dt)
	passing=maxf(.0,passing-dt)
	punch=maxf(.0,punch-dt)
	shock.light_energy=(.344 if steady else .827)*punch*5.37
	tilt*=exp(-dt*13.)
	for i in range(shards.size()-1,-1,-1):
		var shard:Array=shards[i]
		var cog:Node3D=shard[0]
		shard[1]+=dt
		var t:float=shard[1]
		if t>.461:
			cog.queue_free()
			shards.remove_at(i)
			continue
		cog.global_position+=shard[2]*dt
		shard[2].y-=18.*dt
		if cog.position.y<.064:
			cog.position.y=.064
			shard[2].y=absf(shard[2].y)*.294
		cog.rotation+=Vector3(9.31,8.61,15.11)*dt
		cog.scale=shard[3]*maxf(.001,1.-smoothstep(.19,.461,t))
	for i in range(echoes.size()-1,-1,-1):
		var e:Array=echoes[i]
		e[1]-=dt
		if e[1]<=.0 or not is_instance_valid(e[0]):
			if is_instance_valid(e[0]):e[0].queue_free()
			echoes.remove_at(i)
		elif e[3]:
			e[0].scale=e[4]*maxf(.031,smoothstep(.0,.73,e[1]/e[2]))
			e[0].rotation.y+=dt*8.25
		else:
			e[4].albedo_color.a=.24*e[1]/e[2]
	ink(dt)
