extends RefCounted
# One instance per independent prompt group. A stable id describes the
# encounter, never the current text, direction, enemy move or health count.
# Timers advance only while the owning scene is active. A rebind changes
# the displayed key without starting a fresh lesson.
var subject:=""
var alpha:=0.
var memory:={}
var attention:=0.
var idle:=0.
var next_help:=0.
var _record:Dictionary
var _last_near:=false
var _last_retry:=false
var _last_ok:=false
var _held:={}
var _latch:=.0
# Keep the original placement for the entire appearance (including fade).
# Do not move a label from the centre to a corner on the first correct frame.
var central:=false
func waiting()->bool:
	return central and not subject.is_empty() and int(_record.uses)==0

func reset(clear_history:=false):
	subject=""
	central=false
	attention=0.
	alpha=0.
	_last_near=false
	_last_retry=false
	_last_ok=false
	idle=0.
	next_help=0.
	_latch=.0
	_held.clear()
	if clear_history:memory.clear()

func _switch(id:String):
	reset()
	subject=id
	if not memory.has(id):memory[id]={"seen":false,"uses":0,"pulses":0}
	_record=memory[id]
	if not _record.seen:
		attention=4.27
		_record.seen=true
	next_help=11.6

func confirm():
	if subject.is_empty():return
	_record.uses=mini(int(_record.uses)+1,2)
	attention=minf(attention,.29)
	idle=0.
	_latch=.24

func tick(dt:float,context:String,actions:Array,observed:=false,retry:=false,near:=false,require_success:=false)->float:
	var step:=clampf(dt,.0,.12)
	if context!=subject:
		_switch(context)
		central=require_success and not subject.is_empty() and int(_record.uses)==0
	if step<=.0:return alpha
	idle+=step
	next_help=maxf(.0,next_help-step)
	attention=maxf(.0,attention-step)
	_latch=maxf(.0,_latch-step)
	if context.is_empty():
		alpha=maxf(.0,alpha-step*5.3)
		return smoothstep(.0,1.,alpha)
	var pushed:=false
	for action in actions:
		if not InputMap.has_action(action):continue
		var down:=Input.is_action_pressed(action)
		pushed=pushed or (down and not bool(_held.get(action,false)))
		if down:idle=.0
		_held[action]=down
	if near and not _last_near and _latch<=.0:attention=maxf(attention,2.63)
	if retry and not _last_retry:
		attention=3.89
		idle=.0
		next_help=12.6
		_record.pulses=0
	if next_help<=.0 and idle>=9.4 and int(_record.uses)<2:
		attention=2.93
		next_help=28.
		idle=0.
	if observed and not _last_ok:
		confirm()
	elif pushed and _latch<=.0:
		_record.pulses=int(_record.pulses)+1
		_latch=.21
		if int(_record.pulses)>=2:
			attention=minf(attention,.29)
			# A press is not evidence of success. After a miss we still
			# leave a chance to learn the input.
			next_help=12.6
			_record.pulses=0
	_last_retry=retry
	_last_ok=observed
	_last_near=near
	var show:=attention>.0 or waiting()
	alpha=move_toward(alpha,1. if show else 0.,step*(6.31 if show else 3.75))
	return smoothstep(.0,1.,alpha)
