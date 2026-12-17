extends Node3D
# One small still life on the sill. The folded card swings from its eyelet.
const FIBRE=preload("res://set/surface.gd")
const FINISH=preload("res://prologue/millwork.gd")
const STOCK="res://set/WindowParcel.case"
var stage
var letter:Node3D
var sway:Tween
var tag_time:=.0

func reading()->bool:
	if tag_time>0.:return true
	if not stage.host or not "signs" in stage.host or not stage.host.signs:return false
	var cue:Array=stage.host.signs.current
	return cue.size()>4 and cue[4]=="1.cucumber_note"

func _process(dt:float):
	tag_time=maxf(0.,tag_time-dt)

func place(g):
	stage=g
	name="WindowParcel"
	position=Vector3(1.847,.63959,4.027)
	rotation.y=-.064
	var still:=preload("res://set/reel_stock.gd").model(STOCK)
	if not still:return
	add_child(still)
	letter=still.find_child("Letter",true,false)
	for m:MeshInstance3D in still.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var source:=m.mesh.surface_get_material(i) as StandardMaterial3D
			if not source:continue
			var dye:=String(source.resource_name).get_slice(".",0)
			var finish:Material
			match dye:
				"Rind","Dew":
					var gel:=ShaderMaterial.new()
					gel.shader=preload("res://prologue/garden_skin.gdshader")
					gel.set_shader_parameter("water",dye=="Dew")
					gel.set_shader_parameter("ripple",FIBRE.sample("hide","normal"))
					gel.set_shader_parameter("tooth",FIBRE.sample("hide","rough"))
					finish=gel
				"Paper","Pulp","Cream","Binding","Cherry":
					finish=FIBRE.pigment("linen",source.albedo_color)
				"Gilt":finish=FIBRE.pigment("metal",source.albedo_color)
				_:finish=FINISH.prop(source)
			m.set_surface_override_material(i,finish)
	var bounce:=OmniLight3D.new()
	add_child(bounce)
	bounce.position=Vector3(-.146,.317,-.343)
	bounce.omni_range=.623
	bounce.light_color=Color("fff3dc")
	bounce.light_energy=.289
	bounce.light_size=.123
	bounce.light_specular=.078
	stage.hot(self,Vector3(0,.132,.0),.172,_read,2.12)

func _read():
	if not stage.host or not is_instance_valid(letter) or reading():return
	tag_time=5.4
	stage.sfx("paper")
	stage.host.voice("1.cucumber_note",5.28)
	stage.record("window_parcel")
	if is_instance_valid(sway):sway.kill()
	sway=create_tween()
	sway.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(letter,"rotation:x",.18 if stage.controls.prefs.get("reduced",false) else .624,.37)
	sway.tween_property(letter,"rotation:x",.045,.613)
	sway.tween_property(letter,"rotation:x",.133,.247)
	sway.tween_property(letter,"rotation:x",.0,.42)

