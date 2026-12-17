extends RefCounted
# A line is a beat in an exchange, or a response to a new action. A new
# action invalidates earlier responses in that thread, never its own reply.
enum {ASIDE, STEP, STORY}
const INCIDENTAL=[
	"dry_ice_pedal","dolphin_cart_hair","opening_window_shut",
	"ducks_reverse_knock","ducks_bell_hit","sail_launch_high","airbag_call_out",
	"2.chime_easter","2.tomori_hint","2.chase_shortcut","2.chase_flash","2.hush",
	"2.charge","1.cabinet_near","1.cucumber_note","3.ride_one","3.ride_two","3.ride_three"
]
const GROUPS={
	"1.anon_":["1.anon_quest","1.anon_step2","1.anon_wind","1.anon_thanks"],
	"tin":["2.tomori_lost","2.reel_found_1","2.reel_found_2","2.reel_found","2.tomori_thanks"],
	"trial":["3.umiri_quest","3.umiri_trial","3.umiri_thanks"],
	"tea":["4.raana_quest","4.raana_thanks"],
	"dance":["5.soyo_quest","5.soyo_thanks"],
	"jam":["6.raana_jam","6.raana_jam_done"],
	"radio":["6.uika_side","6.uika_side_done"],
	"print":["7.taki_quest","7.taki_thanks"],
	"exit":["2.chase_sprint_1","2.chase_sprint_2"],
	"sun":["opening_board_tease","opening_sun_aha","sun_photo_vanished","sun_photo_room_empty"],
	"crt":["monitor_mutsumi_call","monitor_nyamu_hand","monitor_nyamu_grab","airbag_wake"]
}
static func topic(id:String)->String:
	for key in GROUPS:
		if id in GROUPS[key]:return key
	if id.begins_with("8.greet."):return id.trim_suffix(".reply")
	if id.begins_with("3.umiri_badges_"):return "badges"
	if id.begins_with("anon_cold_joke"):return "booth"
	if id.begins_with("6.saki_radio_"):return "radio"
	if id=="monitor_nyamu_reply":return "crt"
	if id=="4.mutsumi_parfait":return "tea"
	if id.begins_with("3.umiri_") or id=="3.raana_quest":return "rail"
	if id in ["8.saki_side","chapter1_raana_found","chapter1_raana_nyamu"]:return "detour"
	return ""

# Only spent when playback really starts, not when an interruptible line is requested.
static func once(id:String)->bool:
	if id=="":return false
	if id in INCIDENTAL or id.begins_with("snap.react.") or id.begins_with("1.near_") or id.begins_with("8.greet."):return true
	if id in ["2.tomori_window","2.window_whisper","2.lens_road","2.mutsumi_echo","3.raana_quest","chapter1_raana_found","chapter1_raana_nyamu"]:return true
	if id.begins_with("3.umiri_badges_"):return true
	return id in ["3.umiri_turn1","3.umiri_shield","3.umiri_boss_p2","3.umiri_break","3.umiri_combo","3.umiri_win"]

static func priority(id:String)->int:
	if id in INCIDENTAL or id.begins_with("snap.react.") or id.begins_with("1.near_"):return ASIDE
	if topic(id) in ["","exit","sun","crt"]:return STORY
	return STEP

static func replaces(id:String,old:String)->bool:
	var subject:=topic(id)
	if id=="2.black" and old=="2.hello":return true
	if subject=="":return false
	if subject=="sun" and old.begins_with("opening_"):return true
	if subject=="crt" and old=="anon_booth_call":return true
	if subject=="1.anon_" and old.begins_with("anon_cold_joke"):return true
	if subject.begins_with("8.greet."):return old.begins_with("8.greet.") and subject!=topic(old)
	return subject==topic(old) and GROUPS.has(subject) and id in GROUPS[subject]

static func duration(script:String,hint:float)->float:
	# Signed durations are lower bounds for unvoiced readings. Allow pauses
	# before/after a breath and between long clauses, incl. irregular ellipses.
	var duration:=1.07
	for c in script:
		if c in "。！？!?\n":duration+=.36
		elif c in "，、：；,—…":duration+=.22
		elif c not in "“”‘’ \t":duration+=.186
	return maxf(maxf(4.65,duration),hint)
