extends RefCounted
# Closed-form solution of the underdamped second-order oscillator.
# The lens and the much softer sleeve carry independent momentum.
var at:=Vector3.ZERO
var velocity:=Vector3.ZERO
var omega:float
var damping:float

func _init(frequency:float,damp:float):
	omega=TAU*frequency
	damping=clampf(damp,.05,.99)

func stop():
	at=Vector3.ZERO
	velocity=Vector3.ZERO

func push(k:Vector3):
	velocity+=k

func advance(dt:float)->Vector3:
	if at.length_squared()+velocity.length_squared()<.0000000001:
		stop()
		return at
	var fall:=omega*damping
	var spin:=omega*sqrt(1.-damping*damping)
	var cosine:=cos(spin*dt)
	var sine:=sin(spin*dt)/spin
	var scale0:=exp(-fall*dt)
	var first:=at
	at=scale0*((cosine+fall*sine)*first+sine*velocity)
	velocity=scale0*((cosine-fall*sine)*velocity-omega*omega*sine*first)
	return at
