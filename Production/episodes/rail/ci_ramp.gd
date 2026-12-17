extends RefCounted
# Carbon-arc spotlights. Each cut runs on the same clock as the physical prop.
const AIR=preload("ci_air.gdshader")
const STEAM=preload("ci_vapour.gdshader")
const RED=Color("fc6430")
const IVORY=Color("ffde94")
const ICE=Color("b9c4ff")
const BRASS=Color("ffae41")
var g
var racks:=[]
var actors:=[]
var walls:=[]
var scene:=0


func v(a:float,b:float,c:float)->Vector3:return Vector3(a,b,c)

func fixture(at:Vector3,radius:float,side:float,colour:Color,player:=false)->Dictionary:
	var p:Node3D=g.group(g.base_robot,at)
	var c:=CylinderMesh.new()
	c.top_radius=.041
	c.bottom_radius=radius
	c.height=1.
	c.radial_segments=52
	c.rings=3
	c.cap_bottom=false
	c.cap_top=false
	var beam:=MeshInstance3D.new()
	beam.mesh=c
	beam.cast_shadow=0
	beam.gi_mode=0
	var cloth:=ShaderMaterial.new()
	cloth.shader=AIR
	cloth.set_shader_parameter("tint",colour)
	beam.material_override=cloth
	p.add_child(beam)
	var key:=SpotLight3D.new()
	p.add_child(key)
	key.light_color=colour
	key.spot_attenuation=.44
	key.spot_angle_attenuation=.597
	key.spot_range=5.91
	key.light_energy=1.16
	key.light_specular=.493
	key.light_indirect_energy=.0
	key.light_volumetric_fog_energy=.0
	key.shadow_enabled=false
	key.spot_angle=21.37 if player else 17.79
	return {"mount":p,"air":beam,"gel":cloth,"key":key,"source":at,"side":side,"power":.0,"shade":colour,"intensity":.0}

func point(rack:Dictionary,dest:Vector3,energy:float,opacity:float,light:Color):
	var key:SpotLight3D=rack.key
	var holder:Node3D=rack.mount
	var ray:Node3D=rack.air
	if energy<=.005:
		holder.hide()
		return
	holder.show()
	var n:Vector3=(dest-holder.position).normalized()
	var length:float=dest.distance_to(holder.position)
	key.basis=Basis.looking_at(n,Vector3.UP if absf(n.y)<.99 else Vector3.RIGHT)
	key.light_color=light
	key.light_energy=energy
	ray.position=n*length*.5
	ray.basis=Basis(Quaternion(Vector3.UP,-n)).scaled_local(v(1.,length,1.))
	rack.gel.set_shader_parameter("hour",g.clock)
	rack.gel.set_shader_parameter("opacity",opacity)
	rack.gel.set_shader_parameter("tint",light)

func setup(game,stage:int):
	g=game
	scene=stage
	racks.clear()
	actors.clear()
	walls.clear()
	projection()
	for side in [-1.,1.]:
		if scene!=3:
			var warm:=fixture(v(2.062*side,2.284,-2.389),.722,side,BRASS)
			warm.key.spot_angle=29.15
			walls.append(warm)

func add(_rig:Node3D,side:float,index:int,name:String,home:Vector3):
	var angle:=side if side!=0 else -1.
	var fixture_here:=fixture(v(home.x-angle*1.404,3.371 if scene==3 else 3.031,home.z+.917),.971,angle,IVORY)
	fixture_here["index"]=index
	fixture_here["role"]=name
	fixture_here["cue"]=0.
	fixture_here["high"]=false
	var rear:OmniLight3D=g.lamp(g.base_robot,home+v(.47*angle,1.286,-.391),"9c98ff",1.57,.767)
	rear.light_specular=.518
	fixture_here["rim"]=rear
	racks.append(fixture_here)

func steam(parent:Node3D,at:Vector3)->MeshInstance3D:
	var plane:=QuadMesh.new()
	plane.size=Vector2(.32,.529)
	var fog:=MeshInstance3D.new()
	fog.mesh=plane
	fog.cast_shadow=0
	fog.gi_mode=0
	parent.add_child(fog)
	fog.position=at+Vector3.UP*.25
	var mat:=ShaderMaterial.new()
	mat.shader=STEAM
	mat.set_shader_parameter("drift",at.x*7.373)
	fog.material_override=mat
	fog.set_meta("without_ink",true)
	return fog

func follow(r:Dictionary,e:Dictionary,i:int,dt:float,beat:float,hit:float,open:float):
	var lamp:Dictionary=racks[i]
	var blocked:bool=e.hp<=0 and r.has("fallen") and r.fallen>.43
	if blocked:
		lamp.mount.hide()
		lamp.rim.hide()
		return
	var strike:float=sin(beat*PI)
	var selected:bool=g.conductor.lock.picked==i and g.phase=="fight"
	var extent:float=1. if selected else .0
	var value:float=.0 if g.reduced else sin(g.clock*2.68+i*1.03)
	var waiting:bool=e.intent[0] in ["prepare","final","heavy"] or (r.role=="chime" and e.timer==1)
	var high:bool=e.echo or e.plate>0 or e.shorted or waiting
	if lamp.high!=high:
		lamp.high=high
		lamp.cue=.37
	lamp.cue=maxf(.0,lamp.cue-dt)
	var swing:float=.211*value
	var wash:Color=ICE if e.echo or e.shorted else RED if waiting or e.stopped else BRASS if e.plate>0 else IVORY
	if r.role=="maestro":wash=IVORY.lerp(RED,open*.31)
	lamp.shade=lamp.shade.lerp(wash,1.-exp(-dt*6.7))
	lamp.power=move_toward(lamp.power,extent,dt*6.3)
	var burst:float=(lamp.cue*1.81+hit+strike)*(.36 if g.reduced else 1.)*(.396 if g.phase=="strike" else 1.)
	var rim:OmniLight3D=lamp.rim
	rim.show()
	rim.light_energy=.673+.123*value+burst*.81+.474*open
	lamp.mount.position=lamp.source+v(swing,.0,.13*value)
	var dest:Vector3=r.rig.position+v(.479*lamp.side,-.37,-.397)
	var z:float=1.423+.18*value+1.359*lamp.power+burst*2.337
	var weight:float=.077+.011*value+.074*lamp.power+burst*.195
	if high:
		z+=.749
		weight+=.024
	point(lamp,dest,z,.0 if g.phase=="fight" and g.fx.launched and g.fx.age>=g.fx.cut_time and g.fx.age<g.fx.cut_time+g.fx.lead else weight,lamp.shade)

func players(_dt:float):
	for fixture_wall in walls:
		var s:float=fixture_wall.side
		point(fixture_wall,v(s*1.016,.036,-1.048),.767,.166,BRASS)

var softbox:ColorRect
var stage:CanvasLayer
var diffusion:ShaderMaterial
const TRACK=preload("ci_houselight.gdshader")
func projection():
	if is_instance_valid(stage):stage.queue_free()
	if DisplayServer.get_name()=="headless":return
	stage=CanvasLayer.new()
	stage.layer=4
	g.base_robot.add_child(stage)
	softbox=ColorRect.new()
	softbox.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(softbox)
	softbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	softbox.hide()
	diffusion=ShaderMaterial.new()
	diffusion.shader=TRACK
	softbox.material=diffusion

func shade():
	if not is_instance_valid(softbox):return
	softbox.visible=g.phase in ["wind","fight","strike","victory"]
	if not softbox.visible:return
	var marks:=PackedVector4Array()
	var lamps:=PackedVector4Array()
	var cam:Camera3D=g.cam
	var hold:bool=g.fx.act.closeup and g.fx.age>=g.fx.cut_time
	var charge:bool=hold and g.phase=="fight" and g.fx.age<g.fx.cut_time+g.fx.lead
	var dims:Vector2=g.get_viewport().get_visible_rect().size
	var width:=dims.x/dims.y
	var picked:int=g.conductor.lock.picked
	var strength:=.491 if picked<0 else .648
	for j in racks.size():
		var r:Dictionary=g.robots[j]
		if not r.rig.is_visible_in_tree():continue
		if cam.is_position_behind(r.rig.global_position):continue
		var cue:Dictionary=racks[j]
		var source:Vector3=cue.mount.global_position
		var foot:Vector3=r.rig.global_position
		var shoe:Vector2=cam.unproject_position(foot)/dims.y
		var crown:Vector2=cam.unproject_position(r.pin.global_position)/dims.y
		var gap:=absf(shoe.y-crown.y)
		var lip:Vector2=cam.unproject_position(source)/dims.y
		var parent_x:float=clampf(lip.x,shoe.x-.895,shoe.x+.895)
		var parent_y:float=clampf(lip.y,-.624,-.122)
		var size:=gap*(.45 if j==0 else .439)
		var light:float=(1.17 if picked==j else .59)+cue.cue
		if hold:light*=.296 if g.phase=="strike" else .48
		var tint:float=1. if cue.shade.b>.807 else (-1. if cue.shade.g<.586 else .0)
		marks.append(Vector4(shoe.x,shoe.y,size,light))
		lamps.append(Vector4(parent_x,parent_y,tint,j*13.46))
	if charge:
		var side:float=-1. if g.fx.role==1 else 1.
		marks.append(Vector4(width*.531,1.01,.524,.913))
		lamps.append(Vector4(width*.5+side*.749,-.237,1. if g.fx.role else .0,9.77))
		strength=.96
	elif hold and marks.is_empty():
		softbox.hide()
		return
	var n:=mini(3,marks.size())
	marks.resize(3)
	lamps.resize(3)
	var boost:=clampf(g.conductor.punch*5.07,.0,1.)
	var level:float=smoothstep(.173,.841,g.age) if g.phase=="wind" else 1.
	diffusion.set_shader_parameter("marks",marks)
	diffusion.set_shader_parameter("lights",lamps)
	diffusion.set_shader_parameter("count",n)
	diffusion.set_shader_parameter("wide",width)
	diffusion.set_shader_parameter("shade",strength*level)
	diffusion.set_shader_parameter("burn",boost)
	diffusion.set_shader_parameter("frame",1. if charge else .0)
	diffusion.set_shader_parameter("clock",g.clock if not g.reduced else .0)
	diffusion.set_shader_parameter("ease",1. if not g.reduced else .0)


func retire():
	if is_instance_valid(softbox):softbox.hide()

