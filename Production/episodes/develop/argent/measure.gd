extends RefCounted
static var _cut={}
static func dress(person,id:String):
	if not person or not person.sk:return
	var body=person.figure.find_child("Body",true,false) as MeshInstance3D
	if not body:return
	if not _cut.has(id):
		var path="res://episodes/develop/argent/"+id+"Gestures.case"
		var suit:=preload("res://set/reel_stock.gd").model(path)
		if not suit:return
		var match_body=suit.find_child("Body",true,false) as MeshInstance3D
		if match_body and body.skin and match_body.skin and body.skin.get_bind_count()==match_body.skin.get_bind_count():
			_cut[id]=match_body.mesh
		suit.free()
	if not _cut.has(id):return
	person.set_meta("custom_fingers",true)
	person.set_meta("contact_wrists",true)
	var material=body.get_active_material(0)
	body.mesh=_cut[id]
	body.set_surface_override_material(0,material)
	if material is ShaderMaterial:material.set_shader_parameter("fitted_palm",true)
	person.set_meta("stage_hands",body)

static func fingers(person,shape:float):
	if not person.has_meta("stage_hands"):return
	var body=person.get_meta("stage_hands")
	var t=clampf(shape,.0,1.)*2.
	body.set_blend_shape_value(0,1.-absf(t-1.))
	body.set_blend_shape_value(1,maxf(.0,t-1.))


static func rest(side:float)->Basis:
	return Basis(Vector3(.426964,-.900386*side,.083705*side),Vector3(.035865*side,-.075632,-.996491),Vector3(.903557*side,.428468,.0)).orthonormalized()
