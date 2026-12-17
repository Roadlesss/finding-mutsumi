extends Node3D
## Optional collectible only. The actor transform remains at the original music
## and discovery anchor. The mesh and transport case have per-set dimensions.
const FABRIC=preload("res://actors/plush.gd")
const COAT=preload("res://actors/coda.gdshader")
const FINISH={"Silver":1,"Nickel":1,"Brass":1,"Platinum":1,"Cloth":2,
	"Shagreen":3,"Scarlet":4,"Mark":5,"Tape":5}
# eye height from stage origin, doll height, amplifier scale, yaw correction
const SITE=[
	Vector4(1.535,.545,1.159,.45),
	Vector4(1.52,.61,1.21,-.12),
	Vector4(.96,.465,.96,-.11),
	Vector4(.49,.305,.737,-.835),
	Vector4(.69,.455,1.006,.032),
	Vector4(.96,.46,.99,.794),
	Vector4(1.285,.508,1.,.545),
	Vector4(1.005,.583,1.08,.063)
]
static var source:PackedScene
var role:="raana"
var site:=0
var figure:Node3D
var face:Marker3D
var socket_l:Marker3D
var socket_r:Marker3D
var cabinet:Node3D
var meter:Node3D
var lamp:ShaderMaterial
var performer:Node3D
var mood:="sit"
var age:=0.
var left:=0.
var clock:=0.
var pulse:=0.
var known:=false
var downbeat:=-1
var host:Node
var fabrics:Array[ShaderMaterial]=[]
var _aim:=Vector3.INF
var _scale:=1.
var _height:=.0

func _amplifier()->Node3D:
	if source:return source.instantiate()
	var rig:=preload("res://set/reel_stock.gd").model("res://actors/coda.cast")
	if not rig:return null
	var palette:={}
	for part in rig.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var mat:=part.mesh.surface_get_material(i) as StandardMaterial3D
			if not mat:continue
			var label:=mat.resource_name
			if not palette.has(label):
				var coat:=ShaderMaterial.new()
				coat.shader=COAT
				coat.set_shader_parameter("pigment",mat.albedo_color)
				coat.set_shader_parameter("finish",FINISH.get(label,0))
				palette[label]=coat
			part.mesh.surface_set_material(i,palette[label])
	var cache:=PackedScene.new()
	if cache.pack(rig)==OK:source=cache
	return rig

func prepare(id:String,model:Node3D):
	# Keep the original cotton-doll file intact. Woven albedo is shared with
	# the 20 cm companion, with no role-specific face drawing or human rig.
	name="TourCat"
	role=id
	set_meta("tour_collectible",true)
	performer=Node3D.new()
	add_child(performer)
	figure=model
	performer.add_child(figure)
	if not FABRIC._fabric:
		FABRIC._fabric=Shader.new()
		FABRIC._fabric.code=FABRIC.WEAVE
	for m in model.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var base:=m.mesh.surface_get_material(i) as StandardMaterial3D
			if not base:continue
			var fabric:=ShaderMaterial.new()
			fabric.shader=FABRIC._fabric
			fabric.set_shader_parameter("embroidery",base.albedo_texture)
			m.set_surface_override_material(i,fabric)
			fabrics.append(fabric)
	face=_marker("Sight",Vector3(0,.117,.042))
	socket_l=_marker("Hand_L",Vector3(.071,.037,.018))
	socket_r=_marker("Hand_R",Vector3(-.071,.037,.018))
	cabinet=_amplifier()
	if cabinet:
		add_child(cabinet)
		cabinet.rotation.y=PI
		meter=cabinet.find_child("Needle*",true,false)
		var light:=cabinet.find_child("Glow",true,false) as MeshInstance3D
		if light:
			lamp=light.mesh.surface_get_material(0).duplicate()
			light.set_surface_override_material(0,lamp)

func _marker(id:String,where:Vector3)->Marker3D:
	var mark:=Marker3D.new()
	mark.name=id
	figure.add_child(mark)
	mark.position=where
	return mark

func _ready():
	var n:=get_parent()
	while n:
		if n.has_method("cat_song") and "chapter" in n:
			host=n
			break
		n=n.get_parent()
	place(int(host.chapter) if host else 1)

func place(which:int):
	site=clampi(which,1,8)
	var dims:Vector4=SITE[site-1]
	var setting:=dims.z
	_height=dims.x-dims.y*.585
	var foot:=maxf(0.,_height-.412*setting)
	if foot<.045:
		foot=0.
		setting=_height/.412
	_scale=dims.y/.2
	figure.scale=Vector3.ONE*_scale
	performer.position=Vector3(0,_height,0)
	performer.rotation.y=dims.w
	if site==4:performer.position.z=-.082
	if site==7:performer.position.z=-.075
	if cabinet:
		cabinet.rotation.y=PI+dims.w
		cabinet.position.z=performer.position.z
		for m in cabinet.find_children("*","MeshInstance3D",true,false):
			if m.name=="Chest":
				m.visible=foot>0.
				m.scale=Vector3(setting,.001 if foot<=0. else foot/.483,setting)*.001
			else:
				m.scale=Vector3.ONE*setting*.001
				m.position=Vector3(-.073*setting,foot+.35*setting,-.16163*setting) if m==meter else Vector3.UP*foot
	known=host and host.has_method("has_mark") and host.has_mark("raana:%02d"%site)

func in_shot(camera:Camera3D)->bool:
	return is_visible_in_tree() and camera.is_position_in_frustum(face.global_position)

func socket(id:String)->Node3D:
	return socket_l if id=="Hand.L" else socket_r

func set_gel(color:Color,energy:float,_wind:=.1):
	for mat in fabrics:
		mat.set_shader_parameter("gel",color)
		mat.set_shader_parameter("exposure",energy)

func layers(mask:int):
	for item in find_children("*","VisualInstance3D",true,false):item.layers=mask

func play(verb:String,duration:=1.8,target:=Vector3.INF):
	mood=verb
	age=0.
	left=duration
	_aim=target
	if verb in ["nod","wave","reach","smile","relief"]:pulse=1.

func _process(dt:float):
	if not is_visible_in_tree() or site==0:return
	clock+=dt
	left-=dt
	age+=dt
	pulse=maxf(0.,pulse-dt*3.28)
	if host and not known:
		if host.has_mark("raana:%02d"%site):
			known=true
			play("nod",.95)
	if host and "foley" in host and is_instance_valid(host.foley) and is_instance_valid(host.foley.guitar) and host.foley.guitar.get_parent()==self and not host.foley.guitar.stream_paused:
		var seconds:float=host.foley.guitar.get_playback_position()
		var beat:=floori(seconds*[182.,126.,138.,109.,74.,82.,171.,129.][clampi(site-1,0,7)]/60.)
		if beat!=downbeat:
			downbeat=beat
			pulse=1.
	# Soft movement at the seam, without moving the floor/achievement anchor.
	var weight:=1.-exp(-dt*13.)
	var envelope:=smoothstep(0.,.11,age)*smoothstep(0.,.18,left)
	var nod:=sin(age*8.5)*envelope if mood in ["nod","wave","smile","reach"] else 0.
	var yaw:=.098*sin(clock*1.17)
	if _aim.is_finite() and envelope>0.:
		var d:=performer.to_local(_aim)
		yaw+=clampf(atan2(d.x,d.z),-.39,.39)*envelope
	figure.rotation.y=lerpf(figure.rotation.y,yaw,weight)
	figure.rotation.x=lerpf(figure.rotation.x,.104*nod+.062*pulse-.03,weight)
	figure.rotation.z=lerpf(figure.rotation.z,.042*sin(clock*2.41)-.064*nod,weight)
	figure.position.y=.0026*_scale*maxf(0.,nod)
	if lamp:lamp.set_shader_parameter("pulse",pulse)
	if meter:meter.rotation.z=lerpf(meter.rotation.z,.42-pulse*.87,weight)
