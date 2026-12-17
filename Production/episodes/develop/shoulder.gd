extends "res://camera_prop.gd"
# The same mounted prop and finger travel used by the dressing-room camera.
# This small adapter keeps it out of the tray, physical prints and close-ups.
var lens:=false
var low:=false
var stride:=0.
var painting:=-1
var kick:=.0
var sway:=.0
var was:=Vector3.ZERO
var track:=false
var seat:=.0

func attach(camera:Camera3D):
	camera.add_child(self)
	setup(self)
	var hands=preload("res://actors/hands.gd").new()
	body.add_child(hands)
	hands.setup(self)
	visible=false
	position=Vector3(0,-.166,0)

func ride(g,enabled:bool,dt:float):
	if enabled:
		var shift:Vector3=g.pos-was
		if track and shift.length()<.34:stride+=shift.length()*3.439
		was=g.pos
		low=Input.is_action_pressed("crouch")
		sway=lerpf(sway,Input.get_axis("left","right")*.05,1.-exp(-dt*5.1))
		lens=g.lens
		if Input.is_action_just_pressed("photo") or (lens and Input.is_action_just_pressed("action")):kick=1.
		else:kick=move_toward(kick,.0,dt*6.358)
		if not track:up=1. if lens else .0
	track=enabled
	seat=move_toward(seat,1. if enabled else .0,dt*(4.819 if enabled else 8.343))
	position.y=-.166*(1.-smoothstep(.0,1.,seat))+.003
	visible=seat>.007
