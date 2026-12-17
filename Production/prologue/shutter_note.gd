extends RefCounted

# The first portrait is the only lesson. Looking through the finder or
# taking a free snapshot of another subject cannot complete it.
const WORDS=preload("res://wording.gd")
var first:=true
var finished:=false
var raised:=false
var framed:=false
var age:=.0
var opacity:=.0

func tick(g,dt:float)->float:
	var q=g.port
	if first:
		first=false
		finished=g.flags.has("sun_pose") or g.flags.has("portrait")
	if q.frame_time>=.0 or q.parting>=.0:finished=true
	if finished:
		opacity=move_toward(opacity,.0,dt*6.)
		return smoothstep(.0,1.,opacity)
	if not g.host or g.host.changing:return .0
	raised=g.lens
	framed=q.in_frame()
	age+=dt
	opacity=move_toward(opacity,1.,dt*5.4)
	return smoothstep(.0,1.,opacity)
