extends "res://prologue/atelier.gd"
# Two independent loops off the east and west corridors. Weathering stays in
# school space so an open doorway is a real hole in the wall and in the mesh.
const H=1.8
const J=preload("res://prologue/joinery.gd")
const C=preload("res://prologue/campus/pigment.gd")
const F=preload("res://prologue/campus/scores/folio.gd")
const W="res://prologue/campus/Wish.case"
const LOST=Vector3(8.286,H+.838,20.163)
# Between plaster at -7.4035 and the window, keep a clear metre next
# to the desk. Its previous 455 mm slot could trap the player's capsule.
const NOTE=Vector3(-9.108,H+.893,26.107)
const LANTERN=Vector3(2.497,H+.837,33.726)
var first
var lyric
var projector
var screen
var shot:StandardMaterial3D
var ray:SpotLight3D
var warmth:=[]
var shimmer:=.0
var unreel:=.0
var projection:=false
var cooldown:=.0
var lantern
var holder
var props
var school
var paper
var index:=0

func dress(c):
	props=c
	g=c.game
	school=props.get_parent()
	room(1.,16.737,24.766)
	room(-1.,20.278,32.46)
	school._furniture(self,LOST-Vector3.UP*.838,true)
	first=group(self,LOST)
	J.put(first,"Memory",Vector3.ZERO,-.71,W).scale=Vector3.ONE*1.74
	first.rotation.y=.25
	g.hot(first,Vector3(0,.088,0),.388,props.collect_strip,3.05)
	school._furniture(self,NOTE-Vector3.UP*.893,true)
	lyric=group(self,NOTE)
	paper=F.put(lyric,3,Vector3.ZERO,.381,.522)
	paper.rotation=Vector3(-PI*.5,PI+.183,.014)
	paper.material_override=paper.material_override.duplicate()
	var handwriting=Image.new()
	if handwriting.load_png_from_buffer(FileAccess.get_file_as_bytes("res://prologue/campus/scores/letter.png"))==OK:
		handwriting.generate_mipmaps()
		paper.name="Letter"
		paper.material_override.set_shader_parameter("score",ImageTexture.create_from_image(handwriting))
		paper.material_override.set_shader_parameter("creased",true)
	paper.material_override.set_shader_parameter("curl",.062)
	g.hot(lyric,Vector3(.0,.09,.0),.493,props.collect_lyric,3.05)
	school._furniture(self,LANTERN-Vector3.UP*.837,true)
	projector=group(self,LANTERN)
	lantern=J.put(projector,"Lantern",Vector3.ZERO,PI,W)
	lantern.scale=Vector3.ONE*1.46
	g.hot(projector,Vector3(0,.355,-.11),.348,props.collect_photo,3.26)
	var display=group(self,Vector3(3.693,H+2.141,32.696))
	display.rotation.y=-PI*.5
	bezel(display,Vector3.ZERO,Vector3(2.625,1.632,.108),.061,"oak/5f4338")
	bezel(display,Vector3(0,0,.059),Vector3(2.532,1.547,.037),.022,"linen/baac92")
	shot=StandardMaterial3D.new()
	shot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shot.set_meta("practical",true)
	var surface=QuadMesh.new()
	surface.size=Vector2(2.466,1.387)
	screen=mesh(display,surface,Vector3(0,0,.081),"ecd7bc")
	screen.material_override=shot
	var film=Image.new()
	if film.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://episodes/develop/argent/Band.jpg"))==OK:
		film.generate_mipmaps()
		shot.albedo_texture=ImageTexture.create_from_image(film)
	screen.hide()
	ray=SpotLight3D.new()
	projector.add_child(ray)
	ray.position=Vector3(.067,.196,-.275)
	ray.spot_angle=38.
	ray.spot_range=3.246
	ray.light_color=Color("ffdaa1")
	ray.light_volumetric_fog_energy=2.411
	ray.add_to_group("task_light")
	ray.hide()
	for n in [first,lyric,projector]:dust(n)
	for n in warmth:n[1].hide()
	first.hide()
	lyric.hide()
	projector.hide()

func room(d:float,from:float,to:float):
	var far=10.367*d
	var mid=(from+to)*.5
	var depth=to-from
	var room=group(self,Vector3(0,H,0))
	var base=box(room,Vector3(d*7.174,-.136,mid),Vector3(6.361,.272,depth),BLUE,true)
	base.material_override=C.varnish("tiles")
	box(room,Vector3(d*7.174,4.23,mid),Vector3(6.361,.18,depth),BLUE,true).material_override=C.varnish("peel")
	for end in [from,to]:
		box(room,Vector3(d*7.174,2.1,end),Vector3(6.354,4.2,.176),BLUE,true).material_override=C.varnish("peel")
		for j in 6:
			J.put(room,"Panelling",Vector3((4.605+j*1.025)*d,0,end+(.11 if end==from else -.11)),.0 if end==from else PI).scale.x=1.031
			if j==0 or j==4:continue
			var leaf=J.put(room,"Fanlight",Vector3((4.605+j*1.025)*d,2.368,end+(.12 if end==from else -.12)),.0 if end==from else PI)
			leaf.scale=Vector3(.966,.888,.744)
	for dz in [from+1.715,to-1.733]:
		var spot=Vector3(6.83*d,3.679,dz)
		J.put(room,"Fluorescent",spot)
		J.put(room,"Tube",spot)
		var lamp=light(room,spot-Vector3.UP*.37,"67b6a8",.717,5.723)
		lamp.add_to_group("task_light")
	for z in ([17.851,19.699,21.719,23.919] if d>0. else [21.112,23.568,29.334,31.793]):
		# A continuous return covers the cut edge including plaster, rail and
		# panelling. There are no coplanar coloured caps facing each other.
		bezel(room,Vector3(d*3.922,1.872,z),Vector3(.568,3.753,.101),.014,"oak/8c6b53")
		bezel(room,Vector3(d*3.628,1.893,z),Vector3(.077,3.786,.13),.008,"metal/456c64")
		for dz in [-.08,.08]:
			bezel(room,Vector3(d*3.593,1.824,z+dz),Vector3(.051,3.648,.038),.012,"metal/c3955d")
	for z in ([18.775,22.819] if d>0. else [22.34,30.564]):
		bezel(room,Vector3(d*3.911,3.642,z),Vector3(.483,.254,2.492),.029,"oak/896240")
		var lamp=light(room,Vector3(d*4.573,2.196,z),"fcc883",.913,3.673)
		lamp.add_to_group("task_light")
		for i in range(3):bezel(room,Vector3(d*(3.904+.068*i),.013,z),Vector3(.043,.018,1.818),.006,"metal/b59d62")

func dust(n):
	var shaft=light(n,Vector3(.04,.673,-.165),"ff9839",.0,4.68)
	shaft.light_size=.114
	shaft.omni_attenuation=.981
	shaft.light_volumetric_fog_energy=1.162
	shaft.add_to_group("task_light")
	var cloud=group(n)
	var paints:=[]
	for tiny in [false,true]:
		var mesh0=QuadMesh.new()
		mesh0.size=Vector2(.032,.039) if tiny else Vector2(1.135,2.29)
		var part
		if tiny:
			var m:=MultiMesh.new()
			m.transform_format=MultiMesh.TRANSFORM_3D
			m.use_custom_data=true
			m.mesh=mesh0
			m.instance_count=97
			m.custom_aabb=AABB(Vector3(-.57,-.03,-.57),Vector3(1.14,3.,1.14))
			for j in m.instance_count:
				m.set_instance_transform(j,Transform3D.IDENTITY)
				m.set_instance_custom_data(j,Color(fposmod(j*.618,1.),fposmod(j*.217,1.),fposmod(j*.739,1.),fposmod(j*.353,1.)))
			part=MultiMeshInstance3D.new()
			part.multimesh=m
		else:
			part=MeshInstance3D.new()
			part.mesh=mesh0
			part.custom_aabb=AABB(Vector3(-.584,-.03,-.584),Vector3(1.17,3.,1.17))
		cloud.add_child(part)
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint=ShaderMaterial.new()
		paint.shader=preload("res://prologue/campus/memory_light.gdshader")
		paint.set_shader_parameter("motes",tiny)
		paint.set_shader_parameter("foot",.269 if n==projector else .046)
		part.material_override=paint
		paints.append(paint)
	warmth.append([shaft,cloud,paints])

func glare()->float:
	var brightest:=.0
	for i in 3:
		if not props.offered(i):continue
		var p:Vector3=[LOST,NOTE,LANTERN][i]
		var d:Vector3=p+Vector3.UP*(.23 if i==2 else .059)-g.cam.global_position
		var spot:=smoothstep(.872,.986,-g.cam.global_basis.z.dot(d.normalized()))
		brightest=maxf(brightest,spot*(1.-smoothstep(1.34,2.84,d.length())))
	return brightest

func tick(dt:float):
	shimmer+=dt
	var p:Vector3=g.player.position
	for i in warmth.size():
		var n=warmth[i]
		var who=[first,lyric,projector][i]
		who.visible=not g.flags.has(["tin_pebble","tin_lyrics","film_return_prop"][i])
		if i==2:who.visible=true
		var enabled:bool=props.offered(i)
		n[1].visible=enabled
		n[0].light_energy=(.932+.132*sin(shimmer*2.175)) if enabled else .0
		if not enabled:continue
		for paint in n[2]:paint.set_shader_parameter("age",shimmer)
	paper.rotation.z=.051*sin(shimmer*2.104)
	paper.position.y=.016+.013*sin(shimmer*4.271)
	if not projection:return
	screen.show()
	ray.show()
	unreel+=dt
	var t=smoothstep(.0,.742,unreel)
	shot.albedo_color=Color(.274,.191,.13).lerp(Color("fff1d7"),t)
	lantern.rotation.y=lerpf(PI,2.255,t)
	ray.global_position=lantern.to_global(Vector3(-.029,.134,.225))
	ray.look_at(screen.global_position)
	ray.light_energy=t*3.464

