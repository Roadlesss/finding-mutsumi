extends RefCounted
# Physical contact was keyed on the production armature at 120 Hz. The same
# take animates the costume, both wraps, the full body, and an independent
# prop socket. A hit stop freezes them together on the authored contact frame.
const STEPS:AnimationLibrary=preload("res://episodes/orbit/Stardance.res")
const TAKES:AnimationLibrary=preload("res://episodes/orbit/Nocturne.res")
const WRAP="res://episodes/orbit/contact.bin"
var actor
var skin:MeshInstance3D
var original:Mesh
var fitted:ArrayMesh
var player:AnimationPlayer
var socket:Node3D
var active:StringName=&""
var sample_at:=0.
var moving_t:=.0
var drift_t:=.0
var land_t:=1.
var airborne:=.0
var last_guard:=-3.
var last_attack:=.0
var last_block:=.0
var duration:=.1
var heavy:=false
var distance:=[0.,0.]
var readied:=false
func fit(a,_prop:Node3D):
	actor=a
	if not a or not a.get("sk") or not a.get("figure"):return
	var gesture=a.motions.articulation
	if not gesture.assigned:gesture._init_pose(a)
	var sk:Skeleton3D=a.sk
	skin=a.figure.find_child("Body",true,false) as MeshInstance3D
	if not skin or not skin.get_meta("articulated",false):return
	var src:=FileAccess.open_compressed(WRAP,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
	if not src:return
	var arrays:Array=src.get_var(false)
	src.close()
	original=skin.mesh
	if original.surface_get_array_len(0)!=arrays[Mesh.ARRAY_VERTEX].size():
		push_error("Costume changed; rebake the wrap in 10_Orbit.")
		return
	fitted=ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	fitted.surface_set_material(0,original.surface_get_material(0))
	socket=Node3D.new()
	socket.name="Socket"
	sk.add_child(socket)
	player=AnimationPlayer.new()
	player.name="Take"
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.root_node=NodePath("..")
	sk.add_child(player)
	player.add_animation_library(&"",TAKES)
	player.add_animation_library(&"dance",STEPS)

func relax():
	if not readied:return
	skin.mesh=original
	readied=false
	active=&""
	last_guard=-3.
	last_attack=.0
	last_block=.0
	airborne=.0

func frame(clip:StringName,t:float):
	if not player:return
	if not readied:
		skin.mesh=fitted
		readied=true
	if active!=clip:
		player.play(clip,0.)
		active=clip
	sample_at=clampf(t,.0,player.get_animation(clip).length)
	player.seek(sample_at,true)
	
func advance(stage,dt:float,slide:float):
	if not player:return
	if stage.section==3 and stage.clash_live:
		var c=stage.clash
		if c.won and c.exit_age>.041:
			frame(&"flash",minf(.322,c.exit_age-.041))
		else:
			frame(&"ward",c.pose_frame()/120.)
		stage.plate.global_transform=socket.global_transform
		return
	var t:float=stage.clock
	var cd:float=stage.action_cd
	var guard:float=stage.block_cd
	if cd>last_attack+.025:
		# Duel hit three (.475s) has a longer follow-through but is still
		# the short cut. The tower's .436s cut is a different action.
		heavy=cd>(.56 if stage.section==3 else .407)
		duration=cd
	if guard>last_block+.029 or (stage.last_act=="guard" and stage.lock>.30 and t-last_guard>.282):
		last_guard=t
	if stage.ions.decay>.182 and t-last_guard>.251:last_guard=t-.0917
	last_block=guard
	last_attack=cd
	var delay:=t-last_guard
	var speed:=Vector2(stage.stride_v.x,stage.stride_v.z).length()
	moving_t=fposmod(moving_t+dt*clampf(speed*.22,.51,1.56),56./120.)
	if not stage.grounded:airborne+=dt
	elif airborne>.0:
		land_t=.0
		airborne=.0
	else:land_t+=dt
	if slide>.0:
		frame(&"dash",.45-slide)
	elif (delay<.375 or guard>.0 or stage.ions.decay>.182) and cd<=.18:
		var beat:=delay*120.
		if stage.ions.decay>.185:beat=11.5
		elif guard>.0:beat=minf(beat,31.)
		frame(&"ward",beat/120.)
	elif cd>.0 and stage.last_act=="swing" and stage.flourish>0 and stage.flourish_len>0.:
		var passage:StringName=stage.SONG_BEATS[stage.flourish-1]
		var x:float=clampf(1.-cd/stage.flourish_len,0.,1.)
		if stage.tower_freeze>.0 or (stage.section==3 and stage.hit_pause>.0):
			x=stage.HINGES[stage.flourish-1]
		frame(passage,player.get_animation(passage).length*x)
	elif cd>.0:
		var x:=1.-clampf(cd/maxf(.01,duration),.0,1.)
		var end:=88. if heavy else 39.
		var sample:=x*end
		if stage.section==3 and (not heavy or duration>.68):
			# The physical hit and the keyed contact are a single beat,
			# independent of the length of the recovery.
			var contact:=42. if heavy else 10.
			var when:=.351 if heavy else .091
			var age:=maxf(.0,duration-cd)
			if stage.hit_pause>0.:
				sample=contact
			elif age<when:
				sample=contact*age/when
			else:
				sample=lerpf(contact,end,clampf((age-when)/maxf(.01,duration-when),0.,1.))
		frame(&"strike" if heavy else &"flash",sample/120.)
	elif airborne>.0:
		var height:=minf(.191,airborne)
		frame(&"leap",height)
	elif land_t<.098 and speed>.51:
		frame(&"leap",.32+land_t*1.78)
	elif speed>.28:
		frame(&"pace",moving_t)
	else:
		frame(&"stand",fposmod(t,241./120.))
	stage.plate.global_transform=socket.global_transform

func cockpit(wing:Node3D):
	if not player or not TAKES.has_animation(&"sail"):
		relax()
		return
	drift_t=fposmod(drift_t+.0083,1.)
	frame(&"sail",drift_t)
