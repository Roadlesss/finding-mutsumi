extends RefCounted
# Blender's stool was exported as a single mesh. The swivel fork and the
# 88 mm rubber wheel now get independent axes, using that same surface set.
const STOCK=preload("res://set/reel_stock.gd")
const R:=.044
const PAD:=.35
const FOOTPRINT:=Rect2(-4.33,1.155,4.57,2.310)
const SPREAD:=.293
const MATERIALS=[[0,1,2,3,4,6],[3],[1,2,5]]
var seat:Node3D
var pivots:Array[Node3D]=[]
var moving:=false
var velocity:=Vector2.ZERO
var twist:=0.
var travelled:=.0
var cooldown:=.0
var pieces:Array[Mesh]=[]

func assemble(mount:Node3D,source:Mesh):
	seat=mount
	seat.position.y=-.00007444
	var model:=STOCK.model("res://set/salon_castors.case")
	for title in ["SwivelSeat","SwivelFork","SwivelTire"]:
		var part:MeshInstance3D=model.find_child(title,true,false)
		var mesh:Mesh=part.mesh
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i,source.surface_get_material(MATERIALS[pieces.size()][i]))
		pieces.append(mesh)
	model.free()
	_add(seat,0)
	for i in 5:
		var yaw:=float(i)*TAU/5.
		var fork:=_add(seat,1)
		fork.position=Vector3(SPREAD*cos(yaw),R,-SPREAD*sin(yaw))
		fork.rotation.y=yaw
		_add(fork,2)
		pivots.append(fork)

func _add(base:Node3D,part:int)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.mesh=pieces[part]
	obj.name=["TurnedSeat","Swivel","Wheel"][part]
	base.add_child(obj,true)
	return obj

func push(player:Node3D,view:Camera3D)->bool:
	if cooldown>0.:return false
	var n:=Vector2(seat.global_position.x-player.global_position.x,seat.global_position.z-player.global_position.z)
	var v:=Vector2(-view.global_basis.z.x,-view.global_basis.z.z).normalized()
	if n.length_squared()<.01:n=v
	if n.length_squared()<.001:return false
	if v.dot(n)<.0:v=n.normalized()
	var force:=n.normalized().lerp(v,.32).normalized()
	# A glancing push makes the seat turn; a centered push mainly translates.
	var lever:=clampf(n.normalized().cross(v),-.6,.6)
	twist=(lever*1.47-.24)*1.28
	velocity=force*1.78
	cooldown=.48
	moving=true
	return true

func advance(dt:float,other:Node3D):
	cooldown=maxf(.0,cooldown-dt)
	if not moving:return
	# Substeps also keep the wheels on their tracks following a hitch.
	var time:=minf(dt,.20)
	while time>.00001:
		var step:=minf(time,1./90.)
		_travel(step,other)
		time-=step
	moving=velocity.length_squared()>.000002 or absf(twist)>.001

func _travel(dt:float,other:Node3D):
	var begin:=Vector2(seat.position.x,seat.position.z)
	var speed:=velocity.length()
	var delta:=velocity.rotated(-twist*dt*.39)
	velocity=delta.move_toward(Vector2.ZERO,dt*(1.28+.52*speed))
	var finish:=begin+(velocity+delta)*(.5*dt)
	# Slide along the vanity instead of rolling through its desk or mirror.
	var safe:=finish.clamp(FOOTPRINT.position,FOOTPRINT.end)
	if safe.x!=finish.x:velocity.x=.0
	if safe.y!=finish.y:velocity.y=.0
	if is_instance_valid(other) and other.visible:
		var center:=Vector2(other.position.x,other.position.z)
		var rel:=safe-center
		if rel.length_squared()<.74*.74:
			var normal:=rel.normalized()
			safe=center+normal*.74
			if velocity.dot(normal)<0.:velocity=velocity.slide(normal)
			safe=safe.clamp(FOOTPRINT.position,FOOTPRINT.end)
	var turn:=twist*dt
	twist=move_toward(twist,.0,dt*(.53+absf(twist)*1.2))
	var initial:=seat.rotation.y
	seat.position.x=safe.x
	seat.position.z=safe.y
	seat.rotation.y=initial+turn
	travelled+=begin.distance_to(safe)
	for fork in pivots:
		var spoke:=Vector2(fork.position.x,fork.position.z)
		var path:=safe-begin+spoke.rotated(-seat.rotation.y)-spoke.rotated(-initial)
		if path.length_squared()<.00000000001:continue
		var target:=-path.angle()-seat.rotation.y
		var reverse:=cos(target-fork.rotation.y)<.0
		if reverse:target+=PI
		fork.rotation.y=lerp_angle(fork.rotation.y,target,1.-exp(-dt*29.))
		var tire:=fork.get_child(0) as Node3D
		tire.rotation.z+=path.length()/R*(1. if reverse else -1.)
