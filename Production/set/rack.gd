extends Node
## One focus puller per live world. Optical effects apply to the 3D lens,
## never to a subtitle, card face, menu or a recording SubViewport.
var g
var unit:Camera3D
var host
var glass:=CameraAttributesPractical.new()
var original:CameraAttributes
var scene:=0
var cue:=""
var strength:=.0
var elapsed:=.0
var span:=.32
var wanted:=""
var band:=Vector4.ZERO
var previous:=Vector4.ZERO
var amount:=.0
var opening:=.0

func mount(world:Node,camera_host:Node,reel:int):
	name="FocusPull"
	g=world
	unit=g.cam
	host=camera_host
	scene=reel
	process_priority=96
	world.add_child(self)

func _exit_tree():
	_release()

func _release():
	if is_instance_valid(unit) and unit.attributes==glass:unit.attributes=original
	original=null
	cue=""
	strength=.0
	amount=.0
	glass.dof_blur_far_enabled=false
	glass.dof_blur_near_enabled=false

func _sharp():
	wanted="cut"
	amount=.0

# Lens is fully clear in [front,back]. Distances are optical depth in metres.
func take(id:String,power:float,front:float,back:float,falloff:float,close_fall:=.25,seconds:=.33):
	wanted=id
	band=Vector4(maxf(.0,front),maxf(.02,close_fall),maxf(.0,back),maxf(.06,falloff))
	amount=clampf(power,.0,.14)
	span=clampf(seconds,.25,.45)

func depth(p:Vector3)->float:
	return (unit.global_position-p).dot(unit.global_basis.z)

func portrait(point:Vector3,reach:=7.,power:=.092,room:=.55)->bool:
	var z=depth(point)
	if z<.19 or z>reach or z<unit.global_position.distance_to(point)*.729:return false
	take("portrait",power,maxf(.06,z*.264),z+room,clampf(z*1.13,.87,6.1),maxf(z*.286,.16),.377)
	return true

func _finder(z:=5.6):
	# Keep the prop, shoulders, viewfinder and the entire central subject
	# simultaneously legible. Only the extreme foreground and infinity fall off.
	take("finder",.077,.235,maxf(1.35,z+.764),maxf(3.1,z*1.32),.216,.342)

func _studio():
	var p=g.port
	if not p or g.painting>=0 or p.midway.active or g.sliding>.035:
		_sharp()
		return
	if p.act==1 and p.flash_focus+p.silver_focus>.004:
		var flash:float=p.flash_focus
		take("silver",clampf(.079*p.silver_focus+.101*flash,.0,.114),.0,lerpf(3.43,.859,flash),1.89)
		return
	if g.lens:
		if p.act==1 and p.with_sun:_finder(9.7)
		elif p.act==1 and is_instance_valid(p.mutsumi):_finder(clampf(depth(p.mutsumi.global_position),1.9,7.6))
		else:_finder()
		return
	if g.player.velocity.length()>1.36:return
	if p.talent and p.talent.gesture!="" and p.talent.gesture!="wrist" and p.talent.prop_t<p.talent.prop_sec:
		take("pick",.097,.0,1.182,2.816,.2,.261)
	elif p.act==1 and p.parting>=.0 and is_instance_valid(p.sakiko) and p.sakiko.visible:
		portrait(p.sakiko.global_position+Vector3.UP*1.448,5.84,.087)
	elif p.act==1 and p.shooting and is_instance_valid(p.mutsumi):
		portrait(p.mutsumi.global_position+Vector3.UP*1.43,3.723,.086)

func _school():
	var s=g.school
	var light=g.school_lights
	if not s or not light:return
	var stalk=s.pursuit
	if s.chase>0 or light.caught>=.0 or light.duck_cut.live or g.sliding>.03 or light.locker_active:
		_sharp()
		return
	if stalk and light.blackout and (stalk.state in [stalk.Mode.CHASE,stalk.Mode.SPRINT] or stalk.alert>.531):
		_sharp()
		return
	if g.lens and not light.blackout:_finder(6.8);return
	if light.blackout and is_instance_valid(light.ghost) and light.ghost.is_visible_in_tree() and g.player.velocity.length()<.597:
		portrait(light.ghost.global_position+Vector3.UP*1.483,11.85,.089,.49)

func _rail():
	if g.hearing.active or g.phase not in ["intro","walk","safe","roof"]:
		_sharp()
		return
	if g.lens:_finder(4.36);return
	if host.signs.gal.active:
		take("dialogue",.089,.0,2.783,3.417,.2,.36)
	elif g.focus=="chat" and is_instance_valid(g.umi):
		portrait(g.umi.global_position+Vector3.UP*1.382,4.1,.07)

func _gala():
	if g.phase=="terrazza":
		var b=g.breakout
		var k:float=b.view.view_layer.scale.z
		if b.loading>=.0 and b.loading<.846 and not b.finale:
			take("reload",.096,.0,.923*k,2.538,.24,.294)
		elif b.aim>.05 and not b.finale:
			take("glass",.126,.605*k,.0,3.3,.224*k,.262)
		return
	if g.phase=="balance":
		var s=g.sudden
		if s.age<1.536 or s.result<0:
			take("supper",.139,.26,clampf(depth(s.focus)+.371,2.49,2.98),3.058,.23,.275)
	elif g.phase=="stage" and g.recital.active:
		var left:float=depth(g.soyo.global_position+Vector3.UP*1.421)
		var right:float=depth(g.uika.global_position+Vector3.UP*1.481)
		var back=maxf(left,right)
		if back>.0 and back<15.:
			take("duet",.099,.131,maxf(1.67,back+.914),maxf(3.46,back*.738),.103,.415)
	elif g.phase=="foyer" and g.focus in ["fur","vest","vest2","fur2"]:
		take("door",.091,.0,2.87,3.48)
	elif g.lens and g.phase=="ballroom":_finder(4.91)

func _orbit():
	if g.section!=3 or not g.clash_live:
		_sharp()
		return
	take("duel",.099,.25,clampf(depth(g.nyamu.global_position)+1.36,2.7,6.38),5.13,.187,.257)

func _silver():
	if g.phase in ["lift","return","leave"]:
		if is_instance_valid(g.mutsumi) and portrait(g.mutsumi.global_position+Vector3.UP*1.385,6.1,.094):return
		take("hand",.082,.0,2.316,3.122)
	elif g.phase=="print":take("print",.107,.0,1.463,3.152)
	elif g.stage>=4:_sharp()
	elif g.phase=="walk" and g.lens:_finder(4.488)
	elif g.phase=="walk" and g.contact and g.contact.detail>.0:take("negative",.093,.0,1.682,2.321)

func _dawn():
	if g.assembled:
		if g.scene_step in [1,2,4,5,6,7] or g.framing:
			var z=clampf(depth(g.sea_focus),.487,11.)
			take("closing",.083,.178,maxf(z+1.56,2.36),5.67,.17,.421)
		return
	if g.lens and not g.sprinting and not g.winter.active:_finder(7.6)
	else:_sharp()

func _process(dt:float):
	if not is_instance_valid(unit) or host.changing:return
	# The pixel world meters its two shared lenses in forest._focus.
	if scene==4:return
	wanted=""
	amount=.0
	if host.controls.prefs.quality>0 and unit.is_current():
		match scene:
			1:_studio()
			2:_school()
			3:_rail()
			5:_gala()
			6:_orbit()
			7:_silver()
			8:_dawn()
	else:_sharp()
	if wanted=="cut":
		if cue!="" or strength>.0:_release()
		return
	if amount==.0 and strength<=.00001:
		if unit.attributes==glass:_release()
		return
	if unit.attributes!=glass:
		original=unit.attributes
		unit.attributes=glass
		previous=band
		strength=.0
	if cue!=wanted:
		cue=wanted
		elapsed=.0
		opening=strength
		if cue=="":span=.283
	elapsed+=dt
	var f=smoothstep(.0,span,elapsed)
	strength=lerpf(opening,amount,f)
	# Pull through an aperture transition without moving the sharp plane
	# through a face. The old plane turns off if its new value is disabled.
	if wanted!="":
		for k in 4:
			if k%2==0 and (band[k]<=.0 or previous[k]<=.0):previous[k]=band[k]
			else:previous[k]=lerpf(previous[k],band[k],1.-exp(-dt*14.2))
	glass.dof_blur_near_enabled=previous.x>.0 and strength>.0001
	glass.dof_blur_near_distance=maxf(.021,previous.x)
	glass.dof_blur_near_transition=previous.y
	glass.dof_blur_far_enabled=previous.z>.0 and strength>.0001
	glass.dof_blur_far_distance=maxf(.24,previous.z)
	glass.dof_blur_far_transition=previous.w
	glass.dof_blur_amount=strength
	if cue=="" and strength<=.00001:_release()
