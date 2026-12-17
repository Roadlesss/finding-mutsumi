extends RefCounted
const COPYBOOK=preload("res://wording.gd")

const DEFAULTS={
	"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,
	"sprint":KEY_SHIFT,"crouch":KEY_ALT,"jump":KEY_SPACE,
	"action":-MOUSE_BUTTON_LEFT,"lens":-MOUSE_BUTTON_RIGHT,
	"photo":KEY_F,"extra":KEY_E,"alt_action":KEY_Q,"retry":KEY_R,
	"objective":KEY_TAB,"pause":KEY_ESCAPE}
var LABELS={
	"forward":COPYBOOK.text("ud681c6e294"),"back":COPYBOOK.text("u2d1d8c1e38"),"left":COPYBOOK.text("u233b5e712d"),"right":COPYBOOK.text("u09ea06dc6b"),
	"sprint":COPYBOOK.text("u63f941021d"),"crouch":COPYBOOK.text("u60a14297fa"),"jump":COPYBOOK.text("u92a089f619"),
	"action":COPYBOOK.text("u54cba1ab8b"),"lens":COPYBOOK.text("ubcea628300"),"photo":COPYBOOK.text("u6e3a10ade7"),
	"extra":COPYBOOK.text("ue30834880b"),"alt_action":COPYBOOK.text("ufe7c944388"),"retry":COPYBOOK.text("ub8784c8dd5"),
	"objective":"bind.objective","pause":COPYBOOK.text("u8d12fc0d4e")}
static var SHORT={KEY_ALT:"Alt",KEY_CTRL:"Ctrl",KEY_SHIFT:"Shift",KEY_SPACE:COPYBOOK.text("ubfa4a6e0fe"),KEY_ESCAPE:"Esc",KEY_TAB:"Tab",KEY_ENTER:COPYBOOK.text("ufa6686e964"),-MOUSE_BUTTON_LEFT:COPYBOOK.text("u5718442eaf"),-MOUSE_BUTTON_RIGHT:COPYBOOK.text("u3ca47485ae"),-MOUSE_BUTTON_MIDDLE:COPYBOOK.text("u8eb022a5f0"),-MOUSE_BUTTON_XBUTTON1:COPYBOOK.text("ue4ef14cc8a"),-MOUSE_BUTTON_XBUTTON2:COPYBOOK.text("u66edb5107b")}
var keys:Dictionary={}
var prefs:Dictionary={"speed":1.0,"assist":false,"music":.73,"fx":.88,"bob":.65,"reduced":false,"subtitle":1.0,"quality":2,"fullscreen":false}
var persist:=true
const FILE:="user://controls.cfg"

# v1 kept the hotkey under assist. Difficulty itself remains a saved preference.
static func config_key(data:Dictionary,key:String)->Variant:
	if key=="objective" and not data.has(key) and data.has("assist"):
		return data["assist"]
	return data.get(key,DEFAULTS[key])

# The previous release persisted a complete layout even if only volume
# changed. Migrate only a pristine legacy map. A custom binding always wins.
static func migrate_defaults(data:Dictionary,version:int):
	if version>=2 or data.get("crouch",0)!=KEY_CTRL:return
	for name in DEFAULTS:
		if name!="crouch" and data.get(name,0)!=DEFAULTS[name]:return
	data.crouch=KEY_ALT

func setup(disk:bool):
	persist=disk
	keys=DEFAULTS.duplicate()
	var config:=ConfigFile.new()
	if disk and config.load(FILE)==OK:
		for p in prefs:
			var v=config.get_value("player",p,prefs[p])
			if typeof(v)==typeof(prefs[p]):prefs[p]=v
		for a in keys:
			var value=config.get_value("layout","assist" if a=="objective" and not config.has_section_key("layout",a) else a,keys[a])
			if typeof(value)==TYPE_INT and value!=0:keys[a]=value
		migrate_defaults(keys,int(config.get_value("player","layout_version",1)))
		# A corrupted map cannot leave an action unreachable.
		for k in keys.values():
			if keys.values().count(k)!=1:keys=DEFAULTS.duplicate();break
	apply_all()
func save():
	if not persist:return
	var config:=ConfigFile.new()
	config.set_value("player","layout_version",2)
	for a in keys:config.set_value("layout",a,keys[a])
	for p in prefs:config.set_value("player",p,prefs[p])
	if config.save(FILE)!=OK:push_warning(COPYBOOK.text("u5612c093af"))
func bind(a:String,k:int):
	var key=StringName(a)
	if not InputMap.has_action(key):InputMap.add_action(key)
	InputMap.action_erase_events(key)
	if k<0:
		var ev:=InputEventMouseButton.new()
		ev.button_index=-k
		InputMap.action_add_event(key,ev)
	else:
		var ev:=InputEventKey.new()
		ev.physical_keycode=k
		InputMap.action_add_event(key,ev)
func apply_all():
	for a in keys:bind(a,int(keys[a]))
func reset():
	keys=DEFAULTS.duplicate()
	apply_all()
	save()
func reassign(action:String,new_key:int)->String:
	if not keys.has(action) or action=="pause" or new_key==KEY_ESCAPE or new_key==KEY_F11 or new_key==0:return ""
	var prev=int(keys[action])
	var other:=""
	for a in keys:
		if a!=action and keys[a]==new_key:
			other=a
			keys[a]=prev
			bind(a,prev)
			break
	keys[action]=new_key
	bind(action,new_key)
	save()
	return other
func label(a:String)->String:
	var key:int=int(keys.get(a,DEFAULTS.get(a,0)))
	if key in SHORT:return SHORT[key]
	if key==0:return a
	var locale=key if DisplayServer.get_name()=="headless" else DisplayServer.keyboard_get_keycode_from_physical(key)
	return OS.get_keycode_string(locale if locale else key)
