extends "res://episodes/wheat/relay.gd"

var deck:Node3D
var station_pos:=Vector3.ZERO
var station_map:Array=[-1,-1,-1]
var station_index:=-1
var stamped_mask:=0
var transit:=0.
var idle_seconds:=0.
var station_walk:=0.
var departure:=-1
var engaged:=false
var coast_auto:=true

func _shadow_for(person:Node3D,_id:String):
	if person is Marker3D or person.get_child_count()==0:return
	soft(person,V(.0,.016,.0),Vector2(.77,.539))

