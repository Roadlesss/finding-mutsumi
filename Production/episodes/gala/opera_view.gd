extends RefCounted
# First-person props live with the moving camera. The performer's cuff
# and nails use the same calibrated Saki costume as the photo sequence.
const Hands=preload("res://actors/hands.gd")
const Deck=preload("res://episodes/gala/loge.gd")
var rig:Node3D
var view_layer:Node3D
var grip:MeshInstance3D
var device:Node3D
var flash:OmniLight3D
var muzzle:Node3D
var duet=preload("res://episodes/gala/duet.gd").new()
var blink:=0.
var present:=.0
var sway:=Vector2.ZERO
var panic:=[]
var palms:=[]
var hand_age:=0.

func fit(g):
	view_layer=g.group(g.cam)
	rig=g.group(view_layer)
	rig.name="Loggia"
	rig.hide()
	grip=Hands.install(rig,"opera",.001,.92)
	duet.bind(grip)
	device=g.loge.prop.instantiate()
	rig.add_child(device)
	device.scale*=.774
	for n:MeshInstance3D in device.find_children("*","MeshInstance3D",true,false):
		n.layers=Hands.VIEW
		n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash=g._lamp(rig,Vector3(.0,.046,-.194),"ffb05a",2.689,.0)
	flash.light_cull_mask=Hands.VIEW | 1
	muzzle=g.group(rig,Vector3(.0,.047,-.261))
	var sparkle=g.spectacle._beam(muzzle,.0007,.016,"ffbd61",.69)
	sparkle.rotation.x=PI*.5
	sparkle.scale.y=.102
	sparkle.position.z=-.049
	muzzle.hide()
	for d in [-1.,1.]:
		var lift=g.group(g.cam)
		var master=g.group(lift)
		master.scale.x=d
		var palm=Hands.install(master,"reach",.001,.884)
		panic.append(lift)
		palms.append(palm)
		lift.hide()
	if g.host.automated:
		print("OPERA fit ",device.find_children("*","MeshInstance3D",true,false).size()," meshes, costume ",is_instance_valid(grip)," wrist ",duet.left," thumb ",duet.spread," clips ",duet.CUES.get_animation_list())

func reset():
	rig.hide()
	duet.reset()
	flash.light_energy=.0
	muzzle.hide()
	for n in panic:n.hide()
	sway=Vector2.ZERO
	present=.0
	blink=.0
	hand_age=.0

func move(delta:Vector2):
	sway=(sway-delta*.000057).limit_length(.016)

# A local depth remap expresses a constant 54 degree portrait lens in
# the main camera without a second viewport or an extra frame of latency.
func frame(fov:float):
	view_layer.scale.z=tan(deg_to_rad(27.))/tan(deg_to_rad(fov*.5))

func play(g,dt:float,aim:float,_kick:float,loading:float,leave:=.0):
	frame(g.cam.fov)
	rig.show()
	hand_age+=dt
	present=smoothstep(.059,.731,hand_age)*(1.-leave)
	var calm:bool=g.host.controls.prefs.reduced
	var drift=1.-aim
	var bounce=Vector3(.009*cos(g.stride*.5),.006*sin(g.stride),.003*cos(g.stride))*g.stride_fade*drift
	sway=sway.lerp(Vector2.ZERO,1.-exp(-dt*12.613))
	var resp=Vector3(sway.x,-sway.y+.0014*sin(g.clock*2.16),.0)*drift
	var hand=Vector3(.122,-.136,-.561).lerp(Vector3(.0,-.06394,-.491),aim)
	var act:Transform3D=duet.pose(g.cam,dt,hand_age,loading,calm)
	hand+=Vector3(.092,-.314,.077)*leave
	var moving=(.0 if calm else 1.)*(resp+bounce)
	var rest=Basis.from_euler(Vector3(-.049*drift-.318*leave,.051*drift,-.028*drift-.618*leave))
	rig.transform=Transform3D(rest,hand+moving)*act
	blink=maxf(.0,blink-dt)
	muzzle.visible=blink>.001
	flash.light_energy=blink*74.*(.25 if calm else 1.)

func snapshot()->Array:
	return [rig.transform,duet.hand,duet.fingers]

func reverse(t:Array):
	rig.show()
	rig.transform=t[0]
	duet.set_hand(t[1],t[2])
	muzzle.hide()
	flash.light_energy=.0

func startle(u:float,calm:bool):
	rig.hide()
	flash.light_energy=.0
	var raise=smoothstep(-.087,.271,u)*(1.-smoothstep(4.714,6.649,u))
	var tremor=(.009+.027*exp(-u*.753))*(0.23 if calm else 1.)
	for j in 2:
		var d=float(j)*2.-1.
		var palm:MeshInstance3D=palms[j]
		var n:Node3D=panic[j]
		n.visible=raise>.0
		var local_time=u+.318*j
		var struggle=tremor*sin(local_time*21.)
		n.position=Vector3(d*(.115+.068*raise+struggle),-.289+.318*raise+tremor*cos(local_time*18.),-.261+.042*raise)
		n.rotation=Vector3(.401+.862*raise,-d*(.38+struggle),d*(.714-.679*raise+struggle))
		if palm:palm.set_blend_shape_value(3,(.64+.248*cos(local_time*8.3))*raise)
