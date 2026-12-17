extends "res://episodes/rail/atelier.gd"
const BOOK=preload("res://wording.gd")
const FLEET=preload("res://episodes/orbit/fleet.gd")
const FX=preload("res://episodes/orbit/comet.gd")
const VOID="080f2a"
const NIGHT_BLUE="19254a"
const STEEL="344765"
const CHERRY="a03350"
const BRONZE="a0583a"
const SAND="d99153"
const TEAL="236982"
const AZURE="5ed5de"
const GLOW="ffce72"
const HOT="ff594c"
const BLUSH="ff879b"
const VELVET="332353"
const RIM="b3dcff"
const INK_DARK="101830"
var section:=1
var mem:Dictionary={}
var nyamu:Node3D
var plush:Node3D
var doll:Node3D
var plate:Node3D
var hinge:Node3D
var last_act:=""
var lock:=0.
var heal_delay:=0.
var stage_age:=0.
var oncees:={}
var steady:=false
var banner:Control
var font:SystemFont
var hud_line:=""
var fade:=0.
var go_to:=0
var loaded:={}
var floor_mark:Node3D
var hint_fade:=0.
var readout:=""
var stamina_wait:=0.
var stamina_level:=1.
var health_limit:=4

var glow_pulse:=0.
var hp:=4
var hud_note:=""
var ions=FX.new()
var perch=preload("res://episodes/orbit/perch.gd").new()
var hand_shape=preload("res://episodes/orbit/gauntlets.gd").new()
var dusk_material:ShaderMaterial
var sword_light:OmniLight3D
var glide_t:=0.
var shields:=1.
var hp_trail:=4.
var hull_now:=0.
var hull_max:=0.
var hull_trail:=0.
var incoming:=.0
var block_window:=.0
var burst_time:=.0
var combo_count:=0
var tracks_done:=0
var sky_active:=false
var safe:=false
var active_pad:=-1
var grounded:=false
var direction:=1.
var air:=0.
var jump_hold:=0.
var action_cd:=0.
var block_cd:=0.
var stride_v:=Vector3.ZERO

var sweep=preload("res://episodes/orbit/afterlight.gd").new()
const SONG_BEATS:=[&"dance/comet",&"dance/return",&"dance/meteor"]
const HINGES:=[.34043,.346154,.55]
const FIRST_SOUND:=[.145,.235,.032]
var flourish:=0
var flourish_t:=0.
var flourish_len:=.0
var flourish_contact:=.0
var tower_mark:=-1.
var tower_freeze:=.0
var buffered_cut:=.0

func stop_dance():
	flourish=0
	flourish_t=.0
	flourish_len=.0
	tower_mark=-1.
	tower_freeze=0.
	buffered_cut=0.
	sweep.clear()

func play_step(beat:int,seconds:float):
	flourish=clampi(beat,1,3)
	flourish_len=seconds
	flourish_t=seconds+.39
	action_cd=seconds
	flourish_contact=seconds*HINGES[flourish-1]
	perch.accent(flourish)
	sweep.start()
	act("swing",seconds,true)
	# Skip recorded lead-in only. Preserve the transient and natural decay.
	host.foley.play_cue("sword_slash_"+str(flourish),-1.7,1.,false,"metal",FIRST_SOUND[flourish-1])

func ring_contact(counter:bool):
	host.foley.play_cue("sword_clash_2" if counter else "sword_clash_1",-.9 if counter else -2.1,1.,false,"metal",.02 if counter else .149)

func _light_path(delta:float):
	var frozen:=tower_freeze>0. or (section==3 and float(get("hit_pause"))>.0)
	var live:=flourish_len>.0 and flourish>=1 and action_cd>.0 and last_act=="swing"
	var span:float=HINGES[maxi(0,flourish-1)]
	var x:=clampf(1.-action_cd/maxf(.01,flourish_len),0.,1.) if live else 1.
	sweep.step(self,0. if frozen else delta,span,x)

func add_crew(g):
	init_world(g,62098,true)
	host.capture(true)
	mem=host.resume_state().duplicate(true)
	safe=host.assist()
	var e:=cam.environment
	e.ambient_light_color=Color("bddeff")
	e.ambient_light_energy=.604
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	e.tonemap_exposure=1.28
	e.glow_hdr_threshold=1.27
	e.glow_intensity=.507
	e.adjustment_contrast=1.091
	e.adjustment_saturation=1.173
	e.ssao_radius=.63
	e.ssao_intensity=2.74
	e.ssao_sharpness=.869
	e.ssao_light_affect=.62
	e.fog_light_color=Color("293972")
	e.fog_density=.0114
	e.fog_sky_affect=.066
	e.fog_light_energy=.217
	e.background_mode=Environment.BG_SKY
	e.sky=Sky.new()
	dusk_material=ShaderMaterial.new()
	dusk_material.shader=preload("res://episodes/orbit/lagoon.gdshader")
	e.sky.sky_material=dusk_material
	e.sky.radiance_size=Sky.RADIANCE_SIZE_128
	e.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	ions.install(self)

	cam.far=380
	cam.near=.075
	for k in get_children():
		if k is DirectionalLight3D:sun=k
	sun.rotation=V(-.84,.42,-.27)
	sun.light_color=Color("ffe3cd")
	sun.light_energy=1.119
	sun.light_specular=.147
	sun.light_angular_distance=.517
	sun.shadow_blur=1.51
	sun.directional_shadow_max_distance=31.
	var rim:=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation=V(-.241,3.51,.23)
	rim.light_color=Color("429de4")
	rim.light_energy=1.353
	rim.light_specular=.124
	nyamu=actor(self,"nyamu",Vector3.ZERO)
	doll=group(nyamu,V(-.215,1.365,.013))
	plush=actor(doll,"plush",Vector3.ZERO)
	perch.bind(nyamu,doll,plush)
	sweep.bind(self)
	floor_mark=group(self)
	soft(floor_mark,V(0,.026,0),Vector2(.92,.69))
	_board()
	hand_shape.fit(nyamu,plate)
	process_priority=21
	_set_hud()

func soft(parent:Node3D,center:Vector3,size:Vector2):
	var plane:=PlaneMesh.new()
	plane.size=size
	var s:MeshInstance3D=mesh(parent,plane,center,Vector3.ONE,VOID)
	var material:=ShaderMaterial.new()
	material.shader=preload("floor_shadow.gdshader")
	s.material_override=material
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func motion(n:Node3D,verb:String,secs:=.9,to:=Vector3.INF):
	if is_instance_valid(n):host.perform(n,verb,secs,to)
func act(verb:String,sec:float,force_it:=false):
	if lock>0. and not force_it:return
	lock=sec
	last_act=verb
	motion(nyamu,verb,sec)
func speak(id:String,person:String,words:String,dur:=2.1):
	if oncees.has(id):return
	oncees[id]=true
	host.say(person,words,dur)

func _board():
	plate=group(nyamu,V(-.31,.942,.214))
	# Radial fit of the sculpted prop in the new palm bake, with no change to the carrier or effect anchors.
	FLEET.make(plate,"Grip",Vector3.ZERO,V(.819,1.,.819))
	hinge=FLEET.make(plate,"Edge")
	sword_light=lamp(plate,V(0,.68,.0),"41ddff",2.14,.495)

func midnight(chapter:int):
	var regions=[V(.198,.226,-1.),V(-.311,.161,-1.),V(.179,.023,-1.),V(.307,.109,-1.),V(.392,.09,-1.),V(-.411,.145,-1.),V(-.511,.125,-1.)]
	dusk_material.set_shader_parameter("giant",regions[chapter])
	dusk_material.set_shader_parameter("radius",[.197,.175,.245,.138,.22,.275,.228][chapter])
	dusk_material.set_shader_parameter("tint",[0.,.61,.067,.105,.03,.42,.15][chapter])

func armada(parent:Node3D,at:Vector3,spans:int,stride:float,zone:int):
	for i in spans:
		var p:=at+V(i*stride,8.2*sin(i*3.4631+3.666*zone),-27.-21.23*(i%3))
		var size:=.74+.42*sin(i*.463+1.17*zone)
		var tower:=FLEET.make(parent,"Tower",p,Vector3.ONE*(size+.22),[0,3,6,2][i%4])
		tower.rotation=V(-.236,1.42*i,(-.317+.069*i) if zone!=1 else .328+.116*i)
		if i%3==0:
			var halo:=FLEET.make(parent,"Drydock",p+V(-14.,-9.,-21.),Vector3.ONE*(.863+size*.861),[0,3,6,2][i%4])
			halo.rotation=V(.184,.864,-.246)
		var convoy:=[]
		for k in 4:
			var point:=p+V(-13.36-k*4.86,9.-1.85*k,-17.61+3.14*k)
			convoy.append(Transform3D(Basis.from_euler(V(.23,-1.861+.079*k,.157*k)).scaled(Vector3.ONE*(.59+.11*k)),point))
		FLEET.linked(parent,"Corvette",convoy,0)

func filament(parent:Node3D,a:Vector3,b:Vector3,r:float,col:String,power:=0.)->Node3D:
	var m:=CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=maxf(.002,a.distance_to(b))
	m.radial_segments=12
	m.rings=1
	var rod:=mesh(parent,m,(a+b)*.5,Vector3.ONE,col,power)
	if a.distance_squared_to(b)>.00001:rod.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
	return rod

func _set_hud():
	hud=CanvasLayer.new()
	hud.layer=12
	add_child(hud)
	banner=Control.new()
	hud.add_child(banner)
	banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=SystemFont.new()
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	banner.draw.connect(_draw_hud)

func _text(t:String,p:Vector2,fs:int,c:Color):
	if t=="":return
	var h:=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	var pt:=p-Vector2(h.x*.5,-fs*.35)
	banner.draw_string_outline(font,pt,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,6,Color(.025,.042,.116,c.a*.9))
	banner.draw_string(font,pt,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)
var cockpit=preload("res://episodes/orbit/flight_hud.gd").new()
func _draw_hud():
	var r:=banner.size
	if cue_t>0:
		_text(cue,r*Vector2(.5,.155),23,Color(GLOW,clampf(cue_t*3.,0,1)))
	cockpit.draw(self,r)

	if fade>.01:
		var w:=r.x*fade
		for i in 2:
			var x:=0. if not i else r.x
			var v:=1. if not i else -1.
			banner.draw_colored_polygon([Vector2(x,0),Vector2(x+v*w*.56,0),Vector2(x+v*w*.69,r.y),Vector2(x,r.y)],Color(VOID))
	if glow_pulse>.01:banner.draw_rect(Rect2(Vector2.ZERO,r),Color(1.,.8,.51,glow_pulse*.24))

func spark(p:Vector3,c:=GLOW,n:=10,scale:=1.):
	ions.particles(p,c,n,scale)

func burst(p:Vector3,c:=MILK,size:=1.,vertical:=false):
	ions.nova(p,c,size,vertical)

func _decay_hint(dt:float):
	hint_fade=move_toward(hint_fade,0. if hud_line.is_empty() else 1.,dt*5.)
func fx_step(dt:float):
	safe=host.assist()
	_decay_hint(dt)
	stamina_wait=maxf(0.,stamina_wait-dt)
	banner.queue_redraw()
	cue_t=maxf(0.,cue_t-dt)
	clock+=dt
	stage_age+=dt
	lock=maxf(0.,lock-dt)
	if section!=3 or float(get("hit_pause"))<=0.:
		flourish_t=maxf(0.,flourish_t-dt)
		action_cd=maxf(0.,action_cd-dt)
	block_cd=maxf(0.,block_cd-dt)
	heal_delay=maxf(0.,heal_delay-dt)
	glow_pulse=maxf(0.,glow_pulse-5.2*dt)
	jump_hold=maxf(0.,jump_hold-dt)
	steady=bool(host.get("controls") and host.controls.prefs.get("reduced",false))
	hp_trail=maxf(float(hp),hp_trail-dt*2.89)
	hull_trail=maxf(hull_now,hull_trail-dt*maxf(.4,hull_max*.55))
	burst_time=maxf(0.,burst_time-dt)

	ions.tick(dt)
	if not nyamu.visible:return
	var length:=.744+.018*sin(clock*4.31)
	if action_cd>.0:
		var t:=1.-clampf(action_cd/(flourish_len if flourish_len>0. and last_act=="swing" else .364),0.,1.)
		length=.921+.227*sin(PI*t)
	elif block_cd>.0:length=1.029

	hinge.scale.y=lerpf(hinge.scale.y,length,1.-exp(-dt*29.))
	sword_light.light_energy=(.416+.71*float(action_cd>0. or block_cd>0.))*.75

	if nyamu.has_method("replace_part"):nyamu.velocity=Vector2(stride_v.x,stride_v.z).length() if grounded else 0.
	if grounded and lock<=0.:
		var run:bool=Vector2(stride_v.x,stride_v.z).length()>.32
		act(("run" if stride_v.length()>3.15 else "walk") if run else "idle",.315 if run else .44)
	

var edge_frame:=Transform3D.IDENTITY
var carrier_grip:Node3D
var weight_shift:=0.
var last_screen_clock:=-.016

func _process(_dt:float):
	if not is_instance_valid(nyamu) or not nyamu.get("sk") or not is_instance_valid(plate):return
	var elapsed:=clampf(clock-last_screen_clock,0.,.096)
	last_screen_clock=clock
	var seated:bool=not ((section==1 and (get("wings").doll_placed or get("pull_time")>0.)) or (section==4 and get("epilogue")==2))
	if not plate.visible:
		if is_instance_valid(carrier_grip) and carrier_grip.is_visible_in_tree():
			hand_shape.cockpit(carrier_grip)
		else:
			hand_shape.relax()
		if sweep.node.visible and Engine.get_process_frames()>=int(sweep.node.get_meta("prepared",0)):sweep.clear()
		perch.update(elapsed,seated)
		return
	var roll:float=float(get("dash_t")) if section!=4 else .0
	hand_shape.advance(self,elapsed,roll)
	perch.update(elapsed,seated)
	_light_path(elapsed)
	edge_frame=plate.global_transform
	ions.track()

func star(parent:Node3D,p:Vector3,r:float,c:String,e:=.32,depth:=.16,points:=5)->Node3D:
	var n:=group(parent,p)
	var path:=PackedVector2Array()
	for j in points*2:
		var a:=PI*.5+j*PI/points
		path.append(Vector2(cos(a),sin(a))*r*(.49 if j%2 else 1.))
	prism(n,path,depth,c,e)
	return n
func prism(parent:Node3D,outline:PackedVector2Array,depth:float,c:String,e:=.0)->MeshInstance3D:
	var ids:=Geometry2D.triangulate_polygon(outline)
	var m:=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		for i in range(0,ids.size(),3):
			for j in [0,1,2] if side<0. else [0,2,1]:
				var p:=outline[ids[i+j]]
				m.add_vertex(V(p.x,p.y,side*depth*.5))
	var f:=Vector3.BACK*depth*.5
	for i in outline.size():
		var a:=V(outline[i].x,outline[i].y,0)
		var v:=outline[(i+1)%outline.size()]
		var k:=V(v.x,v.y,0)
		for p in [a+f,k+f,k-f,a+f,k-f,a-f]:m.add_vertex(p)
	m.generate_normals()
	var shape=mesh(parent,m.commit(),Vector3.ZERO,Vector3.ONE,c,e)
	var skin=shape.material_override.duplicate()
	skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	shape.material_override=skin
	return shape

func ribbon_cut(center:Vector3,normal:Vector3,radius:float,start:float,sweep:float,c:String,seconds:=.239):
	ions.cut(center,normal,radius,start,sweep,c,seconds)

func truss(parent:Node3D,start:Vector3,end:Vector3,w:float,c:=STEEL):
	var span:=start.distance_to(end)
	var r:=FLEET.make(parent,"Deckline",start,V(span,w,w))
	r.quaternion=Quaternion(Vector3.RIGHT,start.direction_to(end))
	return r

func cable(parent:Node3D,a:Vector3,z:Vector3,sag:float,r:float,c:=INK):
	var w:=group(parent)
	var prev:=a
	for k in range(1,13):
		var q:=k/12.
		var p:=a.lerp(z,q)-Vector3.UP*4.*q*(1.-q)*sag
		filament(w,prev,p,r*.513,c,.192)
		prev=p
	return w

func machine_lamp(n:Node3D,p:Vector3,r:float,c:=GLOW):
	return FLEET.make(n,"Laser",p,Vector3.ONE*r*1.76)
