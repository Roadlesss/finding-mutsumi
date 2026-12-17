extends RefCounted

# Packed in Blender from the evaluated action, not a retargeting rig.
# Tin is relative to the chest. The other eight tracks are relative
# to the tin, so the soft palm contact survives movement of the chest.
const FILE="res://prologue/campus/Hug.bin"
const TRACKS=["Tin","Clavicle.L","Arm.L","Forearm.L","Hand.L","Clavicle.R","Arm.R","Forearm.R","Hand.R"]
const ROWS=10
const COLS=16
static var poses:Array[Transform3D]=[]

static func _load():
	if not poses.is_empty():return
	var packed:=FileAccess.get_file_as_bytes(FILE).to_float32_array()
	if packed.size()!=ROWS*COLS*TRACKS.size()*12:
		push_error("Missing pose set "+FILE)
		return
	for i in range(0,packed.size(),12):
		var x:=Vector3(packed[i],packed[i+1],packed[i+2])
		var y:=Vector3(packed[i+3],packed[i+4],packed[i+5])
		var z:=Vector3(packed[i+6],packed[i+7],packed[i+8])
		poses.append(Transform3D(Basis(x,y,z).orthonormalized(),Vector3(packed[i+9],packed[i+10],packed[i+11])))

static func play(person,tin:Node3D,posture:float,offer:float):
	_load()
	if poses.is_empty():return
	var sk:Skeleton3D=person.sk
	var row:=clampf(posture,.0,1.)*(ROWS-1)
	var col:=clampf(offer,.0,1.)*(COLS-1)
	var y:=mini(floori(row),ROWS-2)
	var x:=mini(floori(col),COLS-2)
	var base:=(y*COLS+x)*TRACKS.size()
	var prop:=sk.get_bone_global_pose(person.ids.Chest)
	for i in TRACKS.size():
		var a:=base+i
		var b:=a+COLS*TRACKS.size()
		var start:=poses[a].interpolate_with(poses[a+TRACKS.size()],col-x)
		var end:=poses[b].interpolate_with(poses[b+TRACKS.size()],col-x)
		var key:=start.interpolate_with(end,row-y)
		if i==0:
			prop=prop*key
			tin.global_transform=sk.global_transform*prop
		else:
			sk.set_bone_global_pose(person.ids[TRACKS[i]],prop*key)

