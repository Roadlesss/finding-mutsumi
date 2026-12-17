extends RefCounted
# Compact 30 Hz in-place clip bank. Pose times are continuous and rotations are shortest-path SLERPs.
static var banks:Dictionary={}
var tracks:Dictionary={}
var stream:PackedFloat32Array
var bones:PackedInt32Array
var stride:int
var root:int
var base:Vector3
var height:=1.
var sk:Skeleton3D
var at:=""
var channel:=""
var time:=0.
var length:=1.
var fade:=0.
var delay:=0.
var saved:Array[Quaternion]=[]
var origin:=Vector3.ZERO
var clock:=0.
var articulation=preload("res://actors/gesture.gd").new()

# Last pass, after clip interpolation and the chapter's own contact IK.
func finish(actor,mood:String,dt:float):
	var state:String=mood if mood in ["point","wave","pull","grab","chin","fear","worried","shock"] else at
	articulation.apply(actor,state,dt)

func setup(rig:Skeleton3D,profile:String,standing:float):
	sk=rig
	var path:="res://actors/"+profile+".motions"
	if not banks.has(path):
		var f:=FileAccess.open(path,FileAccess.READ)
		if not f:return
		var l=f.get_32()
		var header=JSON.parse_string(f.get_buffer(l).get_string_from_utf8())
		banks[path]=[header,f.get_buffer(f.get_length()-f.get_position()).to_float32_array()]
		f.close()
	var source=banks[path]
	stream=source[1]
	var names:Array=source[0].joints
	for name in names:bones.append(sk.find_bone(name))
	tracks=source[0].clips
	root=sk.find_bone("Pelvis")
	if root<0:tracks={};return
	base=sk.get_bone_rest(root).origin
	height=standing
	stride=names.size()*4+3
func _v3(i:int)->Vector3:
	return Vector3(stream[i],stream[i+1],stream[i+2])
func _q(i:int)->Quaternion:
	return Quaternion(stream[i],stream[i+1],stream[i+2],stream[i+3])
func snapshot(seconds:float):
	saved.clear()
	for bone in bones:
		saved.append(sk.get_bone_pose_rotation(bone) if bone>=0 else Quaternion.IDENTITY)
	origin=sk.get_bone_pose_position(root)
	fade=seconds
	delay=seconds
func apply(clip:String,seconds:float,dt:float,loop:bool,transition:=.18,free_standing:=false):
	# Preserve authored contact choreography. Use the planted breathing
	# cycle only when neither a prop nor a scene owns the standing pose.
	var take:="rest_day" if free_standing and clip=="idle" and tracks.has("rest_day") else clip
	if not tracks.has(take):return
	var tr:Array=tracks[take]
	if channel!=take:
		channel=take
		snapshot(.0 if at=="" else transition)
		at=clip
		length=tr[1]
	time=fposmod(seconds,length) if loop else clampf(seconds,0.,length)
	var ratio:=time/length*(int(tr[2])-1)
	var i0:=floori(ratio)
	var i1:=mini(i0+1,int(tr[2])-1)
	var a:=int(tr[0])+stride*i0
	var b:=int(tr[0])+stride*i1
	var weight:=ratio-i0
	fade=maxf(0.,fade-dt)
	var mixin:=smoothstep(0.,delay,delay-fade) if delay>0. else 1.
	var p:=base+_v3(a).lerp(_v3(b),weight)*height
	sk.set_bone_pose_position(root,origin.lerp(p,mixin) if mixin<1. else p)
	for j in bones.size():
		var i:=bones[j]
		if i<0:continue
		var t:=4*j+3
		var q:=_q(a+t).slerp(_q(b+t),weight)
		if mixin<.999:q=saved[j].slerp(q,mixin)
		sk.set_bone_pose_rotation(i,q)
