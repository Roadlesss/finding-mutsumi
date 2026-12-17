extends RefCounted
# Anti owns both dictionaries. A source-key digest decouples copy changes and
# section reordering from game rules. Identifiers never contain display text.
const BOOK=preload("res://wording.gd")
const VISUAL="res://lines/Anti_UI\u4e0e\u724c\u9762\u4eba\u8bdd\u91cd\u5199\u8868.json"
const SPOKEN="res://lines/Anti_\u5168\u7bc7.json"
const SUBTITLE={
	"3768a37428": "warn",
	"63d4f08685": "reward",
	"82355898ff": "hello",
	"d95d96e186": "assist",
	"4fb2e09039": "jump",
	"9c4ff3a8a1": "after"
}
const TICKET={
	"2c61b1b954": "health",
	"7db3993bf2": "shield",
	"253fb75906": "power",
	"f269f5e2c8": "combo",
	"1c6025e418": "attack",
	"af9599ab71": "defense",
	"c344355f25": "threat",
	"df51c25e76": "stun",
	"f606506816": "finish",
	"ab177628c2": "swap",
	"dd11fdc2f5": "vitals",
	"48b39d099b": "charge",
	"79b2c72903": "pile",
	"9e365da943": "next_turn",
	"5f16981af9": "pass",
	"dd51981810": "replace",
	"52c2e4dddc": "stack",
	"8d1eadcc71": "target",
	"2d151a09b6": "heal",
	"cbcc876fb6": "empty",
	"2863b387ca": "deal",
	"a8e4401d8b": "armour",
	"0c01c9e31b": "add_shield",
	"9db118c9d6": "add_ap",
	"5d47e1f919": "draw",
	"acf1a02f5b": "bonus_hit",
	"83b1e3aca9": "bonus_guard",
	"163482fc38": "bonus_ap",
	"463bbcb845": "stool",
	"3a3c6c7421": "stool.effect",
	"c207b9d567": "stool.note",
	"ebe851dd33": "table",
	"6375b440ea": "table.effect",
	"cb559cecad": "table.note",
	"7ba213775d": "cloth",
	"ffe88afef6": "cloth.effect",
	"61c8fb9daa": "cloth.note",
	"737b638900": "fuse",
	"bbedd9c180": "fuse.effect",
	"4537bc045b": "fuse.note",
	"0e34d9e2e7": "heavy",
	"b84c3420be": "heavy.effect",
	"073586e25e": "heavy.note",
	"21ad3729a0": "wedge",
	"87882c359b": "wedge.effect",
	"7932f2a402": "wedge.note",
	"cca97ed2b0": "powder",
	"2cec54f28e": "powder.effect",
	"753a533d2b": "powder.note",
	"caf3455704": "glass",
	"72dd65f08b": "glass.effect",
	"5c400ba365": "glass.note",
	"ecc119ba4f": "cover",
	"011318c5c7": "cover.effect",
	"3ce5600d20": "cover.note",
	"a4fd6e0dd9": "pad",
	"8606c4d426": "pad.effect",
	"6efad6b4b8": "pad.note",
	"fd0af69f60": "bash",
	"7fe5f6a962": "bash.effect",
	"aea823ad36": "bash.note",
	"a68b904c00": "rivet",
	"6d0e61ed3b": "rivet.effect",
	"f70e686461": "rivet.note",
	"c3fd96f6cb": "wind",
	"923897ade3": "wind.effect",
	"d0ddbbf7f5": "wind.note",
	"b26c715695": "spring",
	"1bea953880": "spring.effect",
	"0ad9639c13": "spring.note",
	"620098babd": "shuttle",
	"b038584541": "shuttle.effect",
	"8fca3aa651": "shuttle.note",
	"95e229d500": "hook",
	"436bc09496": "hook.effect",
	"9f9624bada": "hook.note",
	"fc03500835": "saddle",
	"bfe1eec289": "saddle.effect",
	"c0b7f01910": "saddle.note",
	"ba7b7bf9fd": "jam",
	"97a92ea54a": "quilt",
	"e2a391a1ec": "quilt.effect",
	"6e275fdab1": "quilt.note",
	"314ce1273f": "solo",
	"58fdc04090": "spooler",
	"a43b02866c": "twin_a",
	"c98357fcb7": "twin_b",
	"f1d99835d3": "beast",
	"3f187f625b": "tutorial"
}
static var words:={}
static var keys:={}
static var loaded:=false

static func collect(group:Dictionary):
	for key in group:
		var member=group[key]
		if member is Dictionary:
			collect(member)
			continue
		var id:String=TICKET.get(str(key).sha256_text().left(10),"")
		if id!="":words[id]=member

static func init():
	if loaded:return
	loaded=true
	var form=JSON.parse_string(FileAccess.get_file_as_string(VISUAL))
	if form is Dictionary:collect(form)
	var lines=JSON.parse_string(FileAccess.get_file_as_string(SPOKEN))
	if lines is Dictionary:
		for line in lines:
			var id:String=SUBTITLE.get(str(line).sha256_text().left(10),"")
			if id!="":keys[id]=line

static func t(id:String)->String:
	init()
	if words.has(id):return str(words[id])
	return BOOK.text(id)

static func option(id:String,backup:String)->String:
	BOOK.ready()
	return str(BOOK._bank.get(id,backup))

static func step(n:int)->String:
	init()
	return words.tutorial[n]

static func line_key(id:String)->String:
	init()
	return keys.get(id,"")

static func format_text(id:String,args:Array)->String:
	var text:=t(id)
	if text.count("%")!=args.size():return text
	return text%args
