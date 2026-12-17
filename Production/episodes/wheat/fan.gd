extends RefCounted

# Daylight conversations and the final print use the cast's own 30 restored
# finger joints. Never copy Body here: the current cast includes the fitted
# neckline, arm seams, nail islands and outfit-specific visibility cuts.
const FOLD={
	"taki":["press","open"],
	"nyamu":["wave","press"],
	"mutsumi":["press","rest"],
	"anon":["wave","press"],
	"uika":["press","wave"],
	"soyo":["press","v"],
	"umiri":["v","open"],
	"sakiko":["rest","press"],
	"tomori":["rest","rest"],
	"raana_bay":["cup","cup"]
}
const PROFILE={"v":"peace","press":"hold_prop","open":"flat_support","wave":"wave_cheer","cup":"clasp_shy","rest":"relaxed"}
const WAIT={
	"taki":["press","rest"],"nyamu":["rest","open"],
	"mutsumi":["press","rest"],"anon":["wave","open"],
	"uika":["rest","open"],"soyo":["rest","rest"],
	"umiri":["rest","press"],"sakiko":["rest","press"],
	"tomori":["rest","rest"],"raana_bay":["cup","cup"]
}
static func build(person)->MeshInstance3D:
	if not person.get("sk") or not person.get("figure") or not FOLD.has(person.role):return null
	if not person.has_method("gesture") or not person.motions:return null
	var rig=person.motions.articulation
	if not rig:return null
	if not rig.assigned:rig._init_pose(person)
	var mesh:=person.figure.find_child("Body",true,false) as MeshInstance3D
	if not mesh or not mesh.get_meta("articulated",false):return null
	person.set_meta("contact_wrists",false)
	return mesh

static func apply(person,body:MeshInstance3D,talk:float,photo:float):
	if not is_instance_valid(body):return
	for i in 2:
		var side:=".L" if i else ".R"
		var idle:String=WAIT[person.role][i]
		var pose:String=FOLD[person.role][i]
		if idle==pose:person.gesture(side,PROFILE[pose],maxf(photo,talk))
		elif photo>.397:person.gesture(side,PROFILE[pose],smoothstep(.371,.871,photo))
		else:person.gesture(side,PROFILE[idle],talk)
