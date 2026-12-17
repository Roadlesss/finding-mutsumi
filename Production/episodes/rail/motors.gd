extends "res://episodes/rail/spycraft.gd"
var robots=[]
var base_robot:Node3D
var impacts:=[]
var scatter:=0.0
var strike_id:=0
var attacking:=false
const CONTACT=preload("res://episodes/rail/shadow.gdshader")
var contact_paint:ShaderMaterial
func _contact(parent:Node3D,origin:Vector3,span:Vector2,angle:=0.):
	if not contact_paint:
		contact_paint=ShaderMaterial.new()
		contact_paint.shader=CONTACT
	var impression:=PlaneMesh.new()
	impression.size=span
	var contact:=MeshInstance3D.new()
	parent.add_child(contact)
	contact.mesh=impression
	contact.position=origin
	contact.rotation.y=angle
	contact.cast_shadow=0
	contact.material_override=contact_paint
	contact.gi_mode=0

var conductor=preload("res://episodes/rail/conductor.gd").new()

var troupe=preload("ci_troupe.gd").new()

func bots(which:int):
	if is_instance_valid(base_robot):
		base_robot.hide()
		base_robot.queue_free()
	flung.clear()
	conductor.lock.clear()
	base_robot=group(carriage)
	robots.clear()
	scatter=.0
	strike_id=0
	impacts.clear()
	troupe.stage(self,which)
	for j in 19:
		var chip:=oval(base_robot,Vector3.ZERO,V(.023,.031,.161),MILK if j%2 else SUN,1.94)
		chip.visible=false
		impacts.append(chip)

func burst(i:int,defend:=false):
	strike_id=i
	scatter=.32
	shake=.13
	for j in impacts.size():
		impacts[j].visible=true
		impacts[j].material_override=mat(MINT if defend else (SUN if j%2 else MILK),1.64)

func bots_tick(dt:float,d,attack_progress:float):
	scatter=maxf(.0,scatter-dt)
	troupe.advance(dt,d,attack_progress)

	for j in impacts.size():
		var n=impacts[j]
		n.visible=scatter>0 and not troupe.volley.started
		if not n.visible:continue
		var a:=j*2.399
		var k:float=(.32-scatter)*4.72
		n.position=base_robot.to_local(robots[strike_id].optics.global_position)+V(cos(a)*k,sin(a)*k-k*k*.21,.205+.42*k)
		n.rotation=V(a,a*.729,a*.883)


# Damped return about each puppet’s waist and shoulder pivots.
func metal_reaction(r:Dictionary,dt:float,broken:bool):
	var t:float=r.bump
	var spring:=.61+.39*smoothstep(.0,.049,t)
	var attack:float=spring*(1.-smoothstep(.066,.353,t))
	var follow:float=sin(PI*clampf((t-.133)/.263,.0,1.))
	var kick:float=r.kick*(attack-.13*follow)
	var side:float=r.side
	var seat:Node3D=r.rig
	var cab:Node3D=r.body
	cab.position+=V(.076*side,.078,-.184)*kick
	cab.rotation.x-=.488*kick
	cab.rotation.z+=.173*side*kick
	cab.rotation.y+=.237*side*kick
	r.optics.position.z-=.17*kick
	r.eye.light_energy+=2.8*absf(kick)
	for j in 2:
		r.arms[j].rotation.z+=(2.*j-1.)*(.411*kick+.081*follow)
		r.arms[j].rotation.x-=.554*kick
		r.spools[j].rotation.z+=(2.*j-1.)*dt*13.8*kick
	if not broken or t<=.147:
		seat.position=r.parked+V(side*.063,.063,-.252)*kick
		seat.rotation.x=-.139*kick
	elif broken:seat.rotation.x=-.132*(1.-smoothstep(.117,.28,t))
	r.bump+=dt
	if r.bump>=.403:
		if not broken:seat.position=r.parked
		seat.rotation.x=.0
		r.erase("bump")

var flung=[]
const Encore=preload("res://episodes/rail/encore.gd")
var fx=Encore.new()
func show_item(id:String,src:Node3D,i:int,damage:int,guard:int,other:int):
	var o:=model(base_robot,id)
	EXPRESS.dress_prop(self,o)
	var f:=conductor.prep(id,src,i,o,damage,guard,other)
	f.age=-fx.cut_time-fx.lead
	f.prop=id
	flung.append(f)

func prop_tick(dt:float):
	for j in range(flung.size()-1,-1,-1):
		if conductor.move_projectile(flung[j],dt):flung.remove_at(j)
	conductor.frame(dt)
