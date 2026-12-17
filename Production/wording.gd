extends RefCounted

# Index source-authored lines and labels without baking translations into scripts.
static var _bank:Dictionary={}
static var _people:Dictionary={}
static var _body:Dictionary={}
static var _ids:Dictionary={}
static var _loaded:=false
static var _reported:={}
static var _rules:Dictionary={}

static func _read(file:String)->Dictionary:
	var p:="res://lines/"+file+".json"
	if not FileAccess.file_exists(p):return {}
	var v=JSON.parse_string(FileAccess.get_file_as_string(p))
	if v is Dictionary:return v
	push_error("Bad text source "+p)
	return {}

# A few author-supplied lines use an inline speaker delimiter. Decode only
# those IDs. Literal UI labels and legacy dialogue keep their original layout.
static func _cast_row(id:String,v:String)->bool:
	var greeting:=id.begins_with("8.greet.")
	if not (greeting or id.begins_with("snap.react.") or id.begins_with("3.umiri_badges_") or id in ["1.cucumber_note","2.chime_easter"]):return false
	var separator:=v.find("：")
	if separator<1:return false
	var joint:=-1
	if greeting:
		var reply:=v.find("：",separator+1)
		if reply>separator:
			for j in range(reply-1,separator,-1):
				if v[j] in ["！","。","？","…"]:
					joint=j+1
					break
			if joint>separator and joint<reply:
				_spoken(id+".reply",v.substr(joint,reply-joint),v.substr(reply+1))
				v=v.left(joint)
	_spoken(id,v.left(separator),v.substr(separator+1))
	return true

static func _spoken(id:String,speaker:String,body:String):
	_bank[id]=body
	_people[id]=speaker
	_body[id]={"speaker":speaker,"text":body}

static func _index(rows:Dictionary):
	for id in rows:
		if id in ["_meta","_note"]:continue
		var v=rows[id]
		if v is Dictionary and v.has("text"):
			_bank[id]=str(v.text)
			_people[id]=str(v.get("speaker",""))
			_body[id]=v
		elif v is String:
			if not _cast_row(str(id),v):
				_bank[id]=v
				if _body.has(id):
					var copy:Dictionary=_body[id].duplicate()
					copy["text"]=v
					_body[id]=copy
		elif v is Dictionary:
			_index(v)

static func ready():
	if _loaded:return
	_loaded=true
	_index(_read("Anti_01"))
	_index(_read("Anti_增补"))
	_index(_read("Anti_15"))
	# Directorial copy from CI-R10. The numbered dialogue bank takes precedence.
	_index(_read("CI_\u5bfc\u6f14\u6838\u5b9a"))
	_index(_read("Anti_界面核定"))
	var card_words:={}
	# Later signed revisions override individual event IDs without editing the originals.
	for i in range(16,80):
		var patch="Anti_"+str(i)
		if i==18:
			var approved:=_read("Anti_18_Phase0白话与灵魂补丁")
			approved.erase("_meta")
			_index(approved)
		elif i==19:
			var sheets:=_read("Anti_19_真实章节词表补齐")
			card_words=sheets.get("ch3_retro_card_renames",{})
			sheets.erase("ch3_retro_card_renames")
			_index(sheets)
		elif i==20:
			var revision:=_read("Anti_20_补齐Ch2Ch6Ch7与拟音来源")
			# Attribution belongs in score/sources.json, never in subtitle or action keys.
			revision.erase("foley_batch2_provenance")
			_index(revision)
		if FileAccess.file_exists("res://lines/"+patch+".json"):_index(_read(patch))
	_rules=_read("Anti_UI与牌面人话重写表")
	for group in _rules.values():
		if group is Dictionary:
			for key in group:
				if group[key] is String:
					if card_words.has(group[key]):group[key]=card_words[group[key]]
					_ids[key.sha256_text().left(10)]=group[key]
	for original in _read("Anti_全篇"):
		_ids["d"+original.sha256_text().left(12)]=original

static func add_to(data:Dictionary):
	ready()
	for id in _body:data[id]=_body[id]
	for id in _bank:
		if not data.has(id):data[id]={"speaker":_people.get(id,""),"text":_bank[id]}

static func text(id:String)->String:
	ready()
	if _bank.has(id):return str(_bank[id])
	if _ids.has(id):return str(_ids[id])
	if not _reported.has(id):
		_reported[id]=true
		push_warning("MISSING_UI "+id)
	return ""
