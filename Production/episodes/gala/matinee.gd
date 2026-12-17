extends RefCounted
# The transport and the original two performers belong to one stage. The
# cue sheet is measured from those two delivered recordings at 50 Hz.
const Conduct=preload("res://episodes/gala/conduct.gd")
const Stock=preload("res://set/reel_stock.gd")
const Vowels=preload("res://actors/vowels.gd")
const TIMING="res://episodes/gala/palace/Imprisoned.stage"
const INSTRUMENT="res://episodes/gala/palace/Aureole.case"
const TAKE_END=187.10576
const Act=Vector3(1.034,1.31465,-141.86)
var sung=Vowels.new()
var partner=preload("res://episodes/gala/aureole.gd").new()
var g
var notes:PackedByteArray
var guitar:Node3D
var wire:Node3D
var strings:Array[MeshInstance3D]=[]
var plectrum:MeshInstance3D
var pickup:Marker3D
var mouth:Marker3D
var keys:Node3D
var seat:Node3D
var elapsed:=.0
var pose_time:=.0
var start_at:=.0
var began:=false
var silent:=false
var done:=false
var active:=false
var preview:=false
var strong:=.0
var rms:=.0
var air:=.0
var opening:=.0
var tone:=.0
var accent:=.0
var finger:=.5
var stroke:=.0
var quiet:=false
var chord:=.0
var look:=.0
var rest_pose:=Transform3D.IDENTITY

func mount(stage):
	g=stage
	partner.mount(g.soyo)
	keys=g.grand
	# Local to the keybed. The four feet are on the rug, not inside the stage.
	seat=Stock.model("res://episodes/gala/palace/Coda.case")
	if seat:
		var fabric=preload("res://episodes/gala/palace/silk.gd")
		for part in seat.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var m=part.mesh.surface_get_material(i)
				if m is StandardMaterial3D:
					var cloth="metal" if m.metallic>.26 else ("velvet" if m.roughness>.6 else "oak")
					part.set_surface_override_material(i,fabric.dyed(cloth,m.albedo_color))
		seat.name="NocturneSeat"
		keys.add_child(seat)
		seat.position=Vector3(.0,.022,1.259)
		g.Art.solid(seat,Vector3(.0,.219,.0),Vector3(.66,.44,.347))
	notes=FileAccess.get_file_as_bytes(TIMING)
	quiet=bool(g.host.controls.prefs.reduced)
	guitar=Stock.model(INSTRUMENT)
	if not guitar:return
	g.uika.add_child(guitar)
	guitar.name="Séléné"
	rest_pose=Transform3D(Basis(Vector3.BACK,.352)*Basis(Vector3.RIGHT,-.062),Vector3(.052,1.046,.168))
	guitar.transform=rest_pose
	strings.clear()
	plectrum=null
	for part in guitar.find_children("*","MeshInstance3D",true,false):
		if part.name.begins_with("Plectrum"):plectrum=part
		if part.name.begins_with("Etoile"):
			strings.append(part)
			if not wire:wire=part
		if part.name.begins_with("Tortue"):
			var guard:=StandardMaterial3D.new()
			guard.albedo_color=Color("f0e6cc")
			guard.roughness=.24
			guard.clearcoat_enabled=true
			guard.clearcoat=.62
			part.material_override=guard
			continue
		for j in part.mesh.get_surface_count():
			var mat=part.mesh.surface_get_material(j)
			if not mat is StandardMaterial3D:continue
			var finish=mat.duplicate() as StandardMaterial3D
			part.set_surface_override_material(j,finish)
			if mat.resource_name=="ivory":
				finish.albedo_color=Color("192340")
				finish.roughness=.16
				finish.clearcoat_enabled=true
				finish.clearcoat=.85
				finish.clearcoat_roughness=.12
			elif mat.resource_name in ["gold","brass"]:
				finish.albedo_color=Color("f5cb6e")
	pickup=Marker3D.new()
	guitar.add_child(pickup)
	pickup.position=Vector3(-.127,.0,.032)
	mouth=Marker3D.new()
	g.uika.add_child(mouth)
	mouth.position=Vector3(.0,1.422,.103)
	g.uika.set_meta("contact_wrists",true)
	g.uika.position=Act
	g.uika.rotation.y=-.14
	g.uika.posture="rest_day"
	_strap()
	g.host.perform(g.uika,"idle",360.,g.cam.position)
	g.uika.posture="rest_day"

func _strap():
	# A dark woven shoulder strap follows a rounded path behind the nape.
	var path:=Curve3D.new()
	var route:=[guitar.transform*Vector3(.119,.095,-.0045),Vector3(.096,1.238,.116),Vector3(.091,1.304,.022),Vector3(.105,1.275,-.085),Vector3(-.128,1.092,-.135),Vector3(-.202,.978,-.026),guitar.transform*Vector3(-.293,.004,-.007)]
	for k in route.size():
		var dir:Vector3=(route[mini(k+1,route.size()-1)]-route[maxi(0,k-1)])*.16
		path.add_point(route[k],-dir,dir)
	path.bake_interval=.011
	var pts:=path.get_baked_points()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last:=Vector3.RIGHT
	for k in pts.size()-1:
		var d:=pts[k].direction_to(pts[k+1])
		var across:=last.slide(d).normalized()
		for a in [0,1,2,2,1,3]:
			st.add_vertex(pts[k+(a>>1)]+across*(.015 if a&1 else -.015))
		last=across
	st.generate_normals()
	var belt:=MeshInstance3D.new()
	belt.mesh=st.commit()
	belt.name="ShoulderSling"
	var finish:=StandardMaterial3D.new()
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.albedo_color=Color("52291b")
	finish.roughness=.52
	belt.material_override=finish
	g.uika.add_child(belt)

func _downbeat():
	partner.stage(true)
	g.host.perform(g.soyo,"idle",360.,g.uika.global_position+Vector3.UP*1.437)
	g.soyo.posture="rest_day"

func gallery(dt:float):
	# Distant silent action reads the same sheet as the live performance, but
	# never claims a player, advances a checkpoint or spends a second of the song.
	if active or not is_instance_valid(guitar) or g.has_cover:return
	g.spectacle.gallery()
	var place:Vector3=g.pos
	var away:bool=place.z< -103.7 or (place.y>2.2 and place.z< -96.55)
	if not preview and away:
		if not g.cam.is_position_in_frustum(g.soyo.global_position+Vector3.UP) or place.z< -107.:
			preview=true
			_downbeat()
	elif preview:
		if place.z> -94.74 or g.soyo.position.z> -116.:
			preview=false
			partner.stage(false)
			g.carillon.enter()
	if not preview:return
	pose_time=fposmod(21.813+g.clock,TAKE_END)
	_motion(dt)

func rewind(at:float=.0):
	preview=false
	if began:end()
	start_at=clampf(at,.0,TAKE_END)
	elapsed=start_at
	pose_time=start_at
	began=false
	done=start_at>TAKE_END-.15
	active=true
	g.uika.position=Act
	g.uika.rotation.y=-.14
	g.host.perform(g.uika,"idle",360.,g.cam.position)
	g.uika.posture="rest_day"
	if not g.has_cover:_downbeat()
	else:partner.stage(true,true)
	g.watch_turn=1
	g.beam_follow=Act
	_sample(.0)

func end():
	preview=false
	if not active:return
	active=false
	sung.reset()
	if is_instance_valid(g.uika):g.uika.sing_vowels(PackedFloat32Array())
	if not is_instance_valid(g.host) or not is_instance_valid(g.host.foley):return
	var s=g.host.foley
	if is_instance_valid(s.hall_voice) and s.hall_voice.get_parent()==mouth:s.end_ballroom(.47)

func tick(dt:float):
	if not active or not is_instance_valid(guitar):return
	var s=g.host.foley
	if not began and not done and dt>.0 and not g.host.changing:
		silent=s.dry or s._muted
		if silent or s.begin_ballroom(mouth,pickup,start_at):began=true
	if began and not done:
		if silent:elapsed=minf(TAKE_END,elapsed+dt)
		elif is_instance_valid(s.hall_voice) and s.hall_voice.get_parent()==mouth:
			elapsed=s.hall_clock
			s.hall_behind=smoothstep(149.991,150.84,-g.cam.global_position.z)
			g.uika.sing_vowels(sung.advance(s.mouth_bands(true),dt,s.hall_voice.volume_db))
		else:done=true
		if elapsed>=TAKE_END-.018:done=true
		if done:
			sung.reset()
			g.uika.sing_vowels(PackedFloat32Array())
	pose_time=elapsed
	_motion(dt)

func _motion(dt:float):
	_sample(dt)
	var beat:=pose_time*.74
	var breathing:=sin(beat*2.83)
	var shoulder:=sin(beat*1.127)
	quiet=bool(g.host.controls.prefs.reduced)
	var mobility:=.34 if quiet else 1.
	var lift:=.0028*breathing+.0055*strong+.0048*air
	var roll:=.014*shoulder+.019*strong-.013*opening
	var turn:=.034*shoulder+.022*air
	guitar.transform=Transform3D(Basis(Vector3.UP,turn*mobility)*Basis(Vector3.BACK,roll*mobility)*rest_pose.basis,rest_pose.origin+Vector3(.0022*shoulder,lift,.0028*breathing)*mobility)
	for j in strings.size():
		strings[j].position.y=.00045*strong*sin(pose_time*float(124+j*37))
	var glance:=smoothstep(.27,.87,sin(pose_time*.848+.73))*(1.-opening)
	look=lerpf(look,glance,1.-exp(-dt*3.7))
	var audience:Vector3=g.cam.global_position
	var spot:Vector3=guitar.to_global(Vector3(.188,.018,.034))
	if audience.z<Act.z+.5:audience=Act+Vector3(-1.02,1.36,3.45)
	g.uika.gaze=audience.lerp(spot,look)
	var dy:Vector3=audience-Act
	var turn_to:=clampf(atan2(dy.x,dy.z),-.43,.18)
	g.uika.rotation.y=lerp_angle(g.uika.rotation.y,turn_to+.028*shoulder,1.-exp(-dt*2.48))
	if not g.has_cover:
		partner.pulse(self,dt)
		if g.musical_time>5.:g.anon.gaze=g.uika.global_position+Vector3.UP*(1.34+.054*air)

func _sample(dt:float):
	if notes.size()<16:return
	var f:=clampf(pose_time*50.,.0,float(notes.size()>>3)-1.001)
	var i:=floori(f)*8
	var frac:=f-floorf(f)
	var v:=PackedFloat32Array()
	v.resize(8)
	for j in 8:v[j]=lerpf(notes[i+j],notes[i+j+8],frac)/255.
	strong=v[4]
	rms=v[3]
	tone=v[1]
	air=v[2]
	opening=v[0]
	stroke=(v[6]-.5)*2.
	accent=v[7]
	if done:
		stroke=.0
		strong=.0
		rms=.0
		opening=.0
		tone=.0
		air=.0
	chord=1.-(roundf(clampf(v[5]*1.19,.0,1.)*6.)/6.)
	finger=lerpf(finger,chord,1.-exp(-dt*14.31))

static func _basis(direction:Vector3,side:Vector3)->Basis:
	var x:=direction.normalized()
	var y:=side.slide(x).normalized()
	return Basis(x,y,x.cross(y))

# Two-bone analytic reach in skeleton space. The grip's X/Y/Z correspond
# to the fitted palm's knuckle axis, thumb fan and back-of-hand normal.
static func _reach(person,side:String,hit:Vector3,grip:Basis,tip:Vector3):
	var sk:Skeleton3D=person.sk
	var frame:Dictionary=person.motions.articulation.frame
	if not frame.has(side):return
	var rest:Basis=frame[side]
	var sign0:=1. if side==".L" else -1.
	var arm:int=person.ids["Arm"+side]
	var lower:int=person.ids["Forearm"+side]
	var hand:int=person.ids["Hand"+side]
	var a:=sk.get_bone_global_pose(arm)
	var b:=sk.get_bone_global_pose(lower)
	var c:=sk.get_bone_global_pose(hand)
	var aligned:Basis=(sk.global_basis.inverse()*grip).orthonormalized()
	var wrist:=sk.to_local(hit)-aligned*tip
	var u:=a.origin.distance_to(b.origin)
	var v:=b.origin.distance_to(c.origin)
	var t:=clampf(a.origin.distance_to(wrist),absf(u-v)+.003,u+v-.002)
	var ray:=a.origin.direction_to(wrist)
	var x:=(t*t+u*u-v*v)/(2.*t)
	var axis:=aligned.x*sign0
	var guide:=Vector3(.61*sign0,-.84,-.058)
	var pole:=(guide*.274-axis).slide(ray).normalized()
	if person.role in ["soyo","uika"] and side==".R":
		var forward:=Vector3(-1.77,-.561,.807) if person.role=="soyo" else Vector3(-1.457,-.282,1.308)
		pole=forward.slide(ray).normalized()
	var joint:=x*ray+pole*sqrt(maxf(.0,u*u-x*x))
	var ra:=Basis(Quaternion(a.origin.direction_to(b.origin),joint.normalized()))*a.basis
	var rb:=Basis(Quaternion(b.origin.direction_to(c.origin),(ray*t-joint).normalized()))*b.basis
	a.basis=ra.orthonormalized()
	sk.set_bone_global_pose(arm,a)
	b=sk.get_bone_global_pose(lower)
	b.basis=rb.orthonormalized()
	sk.set_bone_global_pose(lower,b)
	c=sk.get_bone_global_pose(hand)
	c.basis=aligned*rest.transposed()
	sk.set_bone_global_pose(hand,c)
	person.set_meta("target"+side[1],hit)
	person.set_meta("seat"+side[1],sk.to_global(c.origin+aligned*tip))

func play(person):
	if (not active and not preview) or not is_instance_valid(guitar):return
	var driver:=.35 if quiet else 1.
	var breath:=sin(pose_time*2.097)
	var pulse:=sin(pose_time*4.372)
	person.joint("Chest",Vector3(.028+.031*strong-.052*air,.036*sin(pose_time*.637),.027*breath)*driver)
	person.joint("Head",Vector3(.088*look-.13*opening+.027*strong,.055*look,-.059*air+.021*pulse)*driver)
	person.gesture(".L","fret",.91+.09*strong)
	person.gesture(".R","strum",.937+.063*strong)
	var board:=guitar.global_basis.orthonormalized()
	var press:=guitar.to_global(Vector3(.14+.127*finger,.004*(roundf(2.*accent)-1.),.0366))
	var palm:=_basis(Vector3(.5015,.5733,.6479),Vector3(-.8206,.0778,.5662))
	_reach(person,".L",press,board*palm,Vector3(.0661,-.01525,-.03523))
	var course:=Vector3(-.127+.005*sin(pose_time*3.23),.031*stroke+.002*pulse,.0368+.001*(1.-strong))
	var pick:=guitar.to_global(course)
	if plectrum:
		plectrum.basis=Basis(Vector3.UP,1.506)*Basis(Vector3.BACK,.142*stroke)*Basis(Vector3.RIGHT,.952)
		plectrum.position=course+Vector3(-.001,.003,.0136)
	var sweep:=_basis(Vector3(-.4281,.8365,-.3419),Vector3(-.9037,-.3938,.1679))
	_reach(person,".R",pick,board*sweep,Vector3(-.06395,-.02661,-.05266))
