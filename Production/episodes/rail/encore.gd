extends RefCounted

# Only the third card or a successful phase-break cue opens the two
# portrait blades. Every throw, including a finisher, lives in the same aisle.
const REVIEW=preload("res://set/review.gd")
var g
var fingers=preload("res://episodes/rail/digits.gd").new()
var shutter=preload("res://episodes/rail/digits.gd").new()
func arm_actor(a):
	shutter=preload("res://episodes/rail/digits.gd").new()
	shutter.fit(a)
var act=preload("res://episodes/rail/tableau.gd").new()
var bloom=preload("res://episodes/rail/bloom.gd").new()
var projected:={}
var targeted:=true
var lead:=.0
var atlas:SubViewport
var tex:Texture2D
var portraits:={}
var sheet:={}
var stamp_order:=[]
var age:=100.
var role:=0
var freeze:=0.
var cut_time:=0.
var target:=0
var player:Node3D
var prop:=""
var kind:=0
var is_final:=false
var is_close:=false
var is_picking:=false
var from:=Vector2.ZERO
var launch:=Vector2.ZERO
var plate_goal:=Vector2(800.,341.)
var at:=Vector2.ZERO
var delta:=Vector2.ZERO
var pivot:=Transform3D.IDENTITY
var pickup:=Transform3D.IDENTITY
var slash:Node3D
var flash:OmniLight3D
var wave:=[]
var frags:=[]
var red:=Color("ff713d")
var blue:=Color("68e5cb")
var purple:=Color("e493ff")
var color:=Color.WHITE
var reset_after:=false
var pose_prev:Dictionary={}
var shot:Node3D
var ready_frames:=0
var duet:=false
var guard:=0
var critical:=false
var breached:=false
var scraped:=false
var assault:=false
var launched:=false
var plate=preload("ci_insert.gd").new()
# A single call in the conductor's phase break, never on ordinary chains.
# This clock belongs to combat, so pause/retry and remapped controls work.
const PICKUP:=.70
const ACCENT:=1.35
const END_BEAT:=2.00
var downbeat:=false
var pulse_at:=.0
var bravo:=false
var beat_level:=.0
var count_sound:=false

func v(x:float,y:float,z:float)->Vector3:
	return Vector3(x,y,z)

func prepare(game):
	g=game
	if not is_instance_valid(g.bass):return
	fingers.fit(g.umi)
	# Keep the instrument face and inlays outside the red halftone pass.
	for panel in g.bass.find_children("*","GeometryInstance3D",true,false):
		var surface=panel.material_override
		if surface is ShaderMaterial and not "stencil_mode" in surface.shader.code:
			panel.material_override=preload("ci_troupe.gd").negative(surface)
	g.bass.scale=Vector3.ONE*.84
	pivot=g.bass.transform
	pickup=Transform3D(Basis.from_euler(v(.0,-.185,-1.147)).scaled(Vector3.ONE*.84),v(-.156,.943,.157))
	if DisplayServer.get_name()!="headless":
		contact_sheet()
		for unit in ["nyamu","umiri"]:
			var path:String="res://art/cutin_"+unit+".png"
			var source:=Image.new()
			if FileAccess.file_exists(path) and source.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
				portraits[unit]=ImageTexture.create_from_image(source)
			elif ResourceLoader.exists(path,"Texture2D"):
				portraits[unit]=load(path)

func contact_sheet():
	atlas=SubViewport.new()
	atlas.size=Vector2i(1792,1152)
	atlas.transparent_bg=true
	atlas.own_world_3d=true
	atlas.msaa_3d=Viewport.MSAA_4X
	atlas.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	g.add_child(atlas)
	var studio:=Node3D.new()
	atlas.add_child(studio)
	var camera:=Camera3D.new()
	studio.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.size=5.6
	camera.position=v(0,0,3.19)
	camera.current=true
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe3dd")
	env.ambient_light_energy=.487
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("221123")
	camera.environment=env
	for side in [-1.,1.]:
		var sun:=DirectionalLight3D.new()
		studio.add_child(sun)
		sun.light_color=Color("ffe1b2" if side<0 else "a9deff")
		sun.light_energy=2.16 if side<0 else 1.24
		sun.rotation=v(-.63 if side<0 else .214,side*.866,0.)
	var rim:=DirectionalLight3D.new()
	studio.add_child(rim)
	rim.light_color=Color("ffc077")
	rim.light_energy=2.464
	rim.rotation=v(-.35,2.219,0.)
	for id in g.d.DATA:
		if id in ["jab","brace"]:continue
		var i:=sheet.size()
		var col:=i%4
		var row:=int(i/4.)
		sheet[id]=Rect2(col*448.,row*230.,448.,230.)
		var o:Node3D=g.model(studio,id)
		o.position=v((col-1.5)*1.4,.72*(2.-row),0.)
		o.rotation=v(.314,-.492,.224)
		match id:
			"stool","table":o.rotation=v(-.27,-.374,.14 if id=="stool" else -.132)
			"cloth":o.rotation=v(-.136,-.27,.64)
			"fuse":o.rotation=v(.45,-.32,.168)
			"cover","pad":o.rotation=v(.163,.47,.621 if id=="cover" else -.631)
			"heavy","wedge","glass","bash":o.rotation=v(-.137,-.442,-1.152 if id=="heavy" else 1.11)
			"powder":o.rotation=v(-.163,-.524,-.263)
			"shuttle","hook":o.rotation=v(.077,-.482,.77)
			"wind","rivet":o.rotation=v(.214,-.49,.533)
			"spring":o.rotation=v(.526,.251,-.759)
			"saddle":o.rotation=v(.0,.35,.01)
		var zoom:float={"cloth":1.452,"wedge":1.423,"glass":1.381,"bash":1.41,"fuse":1.251,"powder":1.37,"heavy":1.07,"pad":.857,"cover":.883,"saddle":1.054,"table":1.174,"stool":1.257,"spring":1.192}.get(id,1.115)
		o.scale=Vector3.ONE*zoom

func armed():
	if not is_instance_valid(g.base_robot):return
	reset_actor()
	age=100.
	lead=0.
	cut_time=0.
	is_close=false
	frags.clear()
	wave.clear()
	plate.hits.clear()
	slash=g.group(g.base_robot)
	flash=g.lamp(slash,v(0.,.0,.068),"ffde82",2.367,.0)
	for j in 3:
		var pulse:Node3D=g.ring(slash,Vector3.ZERO,.39,.012,g.WARM if j%2 else "ffa755",1.84)
		pulse.rotation.x=PI*.5
		wave.append(pulse)
	for j in 19:
		var chip:Node3D=g.group(slash)
		g.b(chip,Vector3.ZERO,v(.092,.14,.014),"342331")
		g.b(chip,v(.0,.0,.009),v(.071,.098,.01),["822531","276052","d39643"][j%3],.41)
		for s in [-1,1]:
			for k in 3:g.b(chip,v(.03*(k-1),s*.062,.009),v(.016,.013,.013),g.MILK,.452)
		g.batch(chip)
		frags.append(chip)
	slash.visible=false
	act.mount(g)
	bloom.install(g)
	projected.clear()

# Leave the card's paper edge and natural tail intact. Deck recordings
# contain 68–142ms of leader before their first audible contact.
const LEADER={"card_draw":.112,"card_play":.098,"card_hover":.043,"card_shuffle":.1}
func sample(key:String,gain:float,pitch:float,surface:String):
	if not is_instance_valid(g) or not is_instance_valid(g.host):return
	var score=g.host.get("foley")
	if is_instance_valid(score):score.play_cue(key,gain,pitch,false,surface,float(LEADER.get(key,.0)))

func cast(card:String,source:Node3D,idx:int,anchor:Vector2,final_blow:bool,call_for_beat:=false):
	bravo=false
	downbeat=false
	g.tag_t=.0
	player=source
	targeted=g.d.aims(card)
	prop=g.d.visual(card)
	kind=g.d.category(card)
	is_final=final_blow
	critical=g.d.last_chain>=0
	breached=targeted and (g.d.last_break>=0 or (g.d.fracture>0 and g.d.dome==0 and g.d.enemies[idx].plate==0))
	scraped=targeted and g.d.fracture>0 and not breached
	duet=g.d.chain==3 and not call_for_beat
	is_close=duet
	assault=targeted
	launched=true
	role=int(source==g.umi)
	is_picking=false
	target=idx
	age=.0
	lead=.0
	pose_prev={}
	tex=portraits.get("umiri" if role else "nyamu")
	cut_time=.511 if duet and tex!=null else .0
	color=[red,blue,purple][kind]
	from=anchor
	launch=anchor
	plate_goal=g.hud.local_pt(g.cam.unproject_position(g.robots[idx].optics.global_position)) if targeted else Vector2(819.,368.)
	reset_after=false
	act.begin()
	g.conductor.aim(-1)
	if call_for_beat:
		downbeat=true
		pulse_at=.0
		beat_level=.0
		count_sound=false
		g.cooldown=END_BEAT
		# Recorded brass sports bell. The smaller bell marks the open window.
		sample("bell",2.,.945,"brass-bell")
		REVIEW.mark("rail.encore.warning",[g.key("jump"),PICKUP,ACCENT,END_BEAT])
		return
	_perform()

func strike_beat():
	if not downbeat:return
	if pulse_at<PICKUP or pulse_at>END_BEAT:
		REVIEW.mark("rail.encore.early",pulse_at)
		return
	beat_level=1.-smoothstep(.053,.607,absf(pulse_at-ACCENT))
	_answer(true)

func _answer(success:bool):
	downbeat=false
	bravo=success
	duet=success
	is_close=success
	breached=true
	assault=true
	cut_time=.62+.091*beat_level if success and tex!=null else .0
	REVIEW.mark("rail.encore.hit" if success else "rail.encore.miss",pulse_at)
	_perform()

func _perform():
	if is_close:
		if cut_time>.0:
			sample("dash",-1.,1.26,"silk-curtain")
			REVIEW.mark("rail.duet",[g.d.chain,bravo,cut_time])
	g.cooldown=cut_time+g.conductor.NEXT_CARD

func shield_active()->bool:
	return launched and reset_after and guard>0

func impact(f:Dictionary):
	if not is_instance_valid(slash):return
	guard=f.guard
	act.kick()
	if f.broke and not g.reduced:g.folio.impact(g,f)
	freeze=g.conductor.STOP
	for p in bloom.elements:
		if is_instance_valid(p):p.speed_scale=.0
	projected.clear()
	reset_after=true
	slash.visible=true
	slash.global_position=f.end
	assault=assault or f.damage>0 or f.broke
	if f.damage>0 or f.broke:slash.global_position=f.end+Vector3.UP*.026
	slash.global_basis=g.cam.global_basis
	at=g.hud.local_pt(g.cam.unproject_position(slash.global_position))
	flash.light_color=color
	if f.guard>0 or prop in ["cloth","cover","table","spring","pad","saddle"]:act.shield(1.29)
	if role:
		color=Color("7ae7ff")
	elif prop=="powder":color=Color("d3ffff")
	elif kind==1:color=Color("9ff9d3")
	flash.light_color=color
	for k in wave.size():
		wave[k].material_override=g.mat(("b77cff" if k%2 else "75efff") if role else ("ffcf78" if kind==1 else color.to_html(false)),2.674)
	var mode:="chord" if role else "flash" if prop in ["powder","rivet"] else "block" if kind==1 else "burst" if prop in ["heavy","bash","hook"] or is_final else "reel" if kind==0 else "shock"
	if not targeted and f.guard>0:mode="block"
	elif scraped:mode="block"
	elif prop=="cloth":mode="smoke"
	elif prop in ["wind","fuse"]:mode="charge"
	elif prop=="wedge":mode="ice"
	bloom.play(slash.global_position,mode,is_final,.834 if is_close else .682)
	animate_strike(.045)
	if prop=="powder":act.shutter_at(f.end)
	plate.record(self)

func reset_actor():
	downbeat=false
	bravo=false
	launched=false
	act.wide()
	if game_ready():
		g.conductor.lock.retire()
		g.troupe.lights.retire()
	for p in bloom.elements:
		if is_instance_valid(p):p.speed_scale=1.
	fingers.relax()
	shutter.relax()
	freeze=.0
	pose_prev={}
	plate.hits.clear()
	if is_instance_valid(g.bass):g.bass.transform=pivot
	if is_instance_valid(shot):shot.hide()
	if is_instance_valid(slash):slash.hide()

func game_ready()->bool:
	return is_instance_valid(g) and is_instance_valid(g.base_robot)

func compose(dt:float):
	if not game_ready():return
	act.compose()
	g.troupe.lights.shade()
	g.conductor.lock.update(dt)

func draw_insert(hud)->bool:
	if launched or not plate.hits.is_empty():plate.paint(self,hud)
	return true

func counting(dt:float)->bool:
	if not downbeat:return false
	pulse_at=minf(END_BEAT,pulse_at+dt)
	if not count_sound and pulse_at+.000001>=PICKUP:
		count_sound=true
		sample("smallbell",3.,1.15,"brass-bell")
		REVIEW.mark("rail.encore.open",pulse_at)
	act.count_in(pulse_at)
	if pulse_at+.000001>=END_BEAT:_answer(false)
	return true

func motion(dt:float)->float:
	if freeze<=.0:return dt
	# Consume the exact contact hold, including the fractional final tick.
	# Input, hover and the next-card window use the unmodified clock.
	var held:=minf(dt,freeze)
	freeze-=held
	if freeze<=.000001:
		freeze=.0
		for p in bloom.elements:
			if is_instance_valid(p):p.speed_scale=1.
		REVIEW.mark("rail.resume",[g.conductor.STOP,dt-held])
	return dt-held

func step(dt:float):
	age+=dt
	plate.tick(dt)
	act.perform_fx(dt)
	bloom.step(dt)
	var t:=age-cut_time
	if reset_after and t>g.conductor.TIMING:animate_strike(t-g.conductor.TIMING+.045)
	if t>.582 and reset_after:
		slash.hide()
		launched=false
		reset_after=false
		bravo=false

func animate_strike(t:float):
	if not is_instance_valid(slash):return
	var a:=clampf(t/.612,0.,1.)
	var energy:=1.-a
	var factor:float=1.29 if is_final else (1.1 if is_close else .86)
	if g.reduced:factor*=.57
	flash.light_energy=energy*energy*(1.797 if not g.reduced else .457)
	for j in wave.size():
		var pop:=clampf((t-.039*j)*3.72,.0,1.)
		var scale:float=(.117+1.77*pop)*factor
		wave[j].scale=v(scale,scale,.47)
		wave[j].position.z=.107*j+.2*a
		wave[j].visible=pop>0. and pop<1. and (j==0 or role or kind==1)
	for j in frags.size():
		var chip:Node3D=frags[j]
		chip.visible=is_close or j%3==0
		var q:=TAU*j/19.
		chip.position=v(cos(q),sin(q),.33*sin(6.49*j))*(.076+pow(a,.617)*(1.03+fmod(j*.931,.81))*factor)+v(.0,-.941*a*a,.0)
		chip.rotation=v(t*7.+j,t*12.+4.*j,q+t*6.)
		chip.scale=Vector3.ONE*maxf(.01,energy)*factor

func final_pose():
	if ready_frames<5:
		ready_frames+=1
		if ready_frames==5 and is_instance_valid(atlas):atlas.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if freeze>0.:return
	fingers.relax()
	shutter.relax()
