extends "res://episodes/wheat/art.gd"

# Positions along the coast, in metres. Preserve old chapter and activity
# checkpoints even though a run no longer contains lanes or timing puzzles.
const PINS=[0.,58.,134.,206.,245.,256.,269.,284.]
const END_D:=306.
var relay=preload("roadshow.gd").new()
var reel_checkpoint:=-1
var sprinting:=false
var penalty:=0.
var pin:=0
var stage_wheel:=0
var timed_heat:=false
var final_cut:=1
var frozen:=0.
var raise_t:=0.
var bend_t:=0.
var guard_t:=0.
var guard_lock:=0.
var shift_t:=0.
var sprint_boost:=0.
var pace:=0.
var players:={}
var camera_prop:Node3D
var hand_clap:Node3D
var clicker:Node3D

func _score():
	relay.mount(self)

func _keep_road():
	var id:=floori((run_d+6.)/12.)
	if id==visible_tile:return
	visible_tile=id
	for i in pool.size():
		var j:=id-2+i
		var index:=posmod(j,pool.size())
		var n:=pool[index]
		n.position.z=-j*12.
		var d:=float(j)*12.
		# Wet boardwalk and open water break up the inland banks.
		wings[index][0].visible=d<274.
		wings[index][1].visible=d<48. or (d>=136. and d<208.)
		n.visible=d<END_D+6.
		for k in 2:
			var side:float=1. if k else -1.
			wings[index][k].position.x=-side*(1.58+.41*sin(.071*d))
	for i in gardens.size():
		var j:=id-1+i
		var pair:Array=gardens[posmod(j,gardens.size())]
		for k in 2:
			pair[k].position.z=-j*12.
			var side:float=1. if k else -1.
			pair[k].position.x=-side*(2.42+.71*sin(.067*float(j)*12.))
			var entrance:=absf(j*12.-62.)<12. or absf(j*12.-138.)<12. or absf(j*12.-259.)<12.
			pair[k].visible=not entrance and wings[posmod(j,pool.size())][k].visible and j*12.<END_D+6.
