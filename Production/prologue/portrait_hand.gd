extends RefCounted
# The 24 mm rim grip was fitted to the original phalanges in Blender.
const HAND=preload("res://prologue/holding.gd")
const SKIN=preload("res://actors/hands.gd")
const UNIT:=.93376331
const BASE:=1.128

static func attach(who,board:Node3D):
	var insert=SKIN.load_fit("bounce")
	if not insert:return
	var fresh:=insert.find_child("Body",true,false) as MeshInstance3D
	var actor:=who.figure.find_child("Body",true,false) as MeshInstance3D
	if actor and fresh and fresh.skin and actor.skin and fresh.skin.get_bind_count()==actor.skin.get_bind_count():
		var finish:=actor.get_active_material(0)
		who.set_meta("custom_fingers",true)
		actor.mesh=fresh.mesh
		actor.set_surface_override_material(0,finish)
	var reflector:=insert.find_child("Reflector",true,false) as MeshInstance3D
	if reflector:
		var cloth=preload("res://set/surface.gd")
		for i in reflector.mesh.get_surface_count():
			var finish:=reflector.mesh.surface_get_material(i) as StandardMaterial3D
			var stock:="metal" if finish.resource_name in ["Chromed","Stud"] else "linen" if finish.resource_name in ["Linen","Lacing"] else "hide"
			reflector.set_surface_override_material(i,cloth.pigment(stock,finish.albedo_color))
		reflector.owner=null
		reflector.get_parent().remove_child(reflector)
		board.add_child(reflector)
	insert.free()

static func _orient(who,side:String,target:Basis):
	var sk:Skeleton3D=who.sk
	var joint:int=who.ids["Hand."+side]
	var pose:=sk.get_bone_global_pose(joint)
	var sign_x:=1. if side=="R" else -1.
	var x:=Vector3(cos(BASE),sign_x*sin(BASE),-.168*sign_x).normalized()
	var z:=Vector3(-sign_x*sin(BASE),cos(BASE),0.)
	var rest:=Basis(x,z.cross(x),z)
	pose.basis=(sk.global_basis.inverse()*target*rest.transposed()).orthonormalized()
	sk.set_bone_global_pose(joint,pose)

static func cradle(who,grip:Node3D):
	var outward:=grip.global_basis.x.normalized()
	var thumb:=grip.global_basis.y.normalized()
	var across:=grip.global_basis.z.normalized()
	var reach:=(across+.62*outward).normalized()
	var inside:=thumb.cross(reach)
	var wrist:=grip.global_position-UNIT*(reach*.067+inside*.016)
	HAND.reach(who,"R",wrist,who.global_basis*Vector3(-1.1,-1.,-.5))
	_orient(who,"R",Basis(-reach,-thumb,-inside))

static func sunset(who,rest:Node3D):
	HAND.reach(who,"L",rest.global_position,who.global_basis*Vector3(.161,-.951,.052))
	var forward:=Vector3(.854,.26,.451).normalized()
	var up:=(Vector3.UP-forward*forward.y).normalized()
	_orient(who,"L",who.global_basis*Basis(forward,forward.cross(up),-up))

