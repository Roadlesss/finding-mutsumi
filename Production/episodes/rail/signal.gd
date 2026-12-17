extends RefCounted
# Signal wheel, relay and enamel inserts. The shape is always redundant with colour.
# These numbers also index the stamps drawn on hand cards, machine lamps and sockets.
enum { HIT, GUARD, FEED }
const FIT=["rivet","wind","spring","shuttle","hook","saddle"]

static func group(kind:String)->int:
	return HIT if kind=="hit" else GUARD if kind=="guard" else FEED

static func demand(bot:int,idx:int,turn:int,cracked:bool)->int:
	return posmod(turn-1+bot+idx+(1 if cracked else 0),3)

static func pressure(bot:int,cracked:bool)->int:
	return [0,1,1,2 if cracked else 1][bot]

static func valid(item:int)->bool:
	return item>=10 and item<=32 and item%10<=2

static func value(item:int)->int:
	if not valid(item):return 0
	var level:=int(item/10.)
	return level+2 if item%10==HIT else level+1 if item%10==GUARD else 1

static func draw_charge(item:int)->int:
	if not valid(item) or item%10!=FEED:return 0
	return 1 if item>=30 else 0

static func buffer_charge(item:int)->int:
	if not valid(item) or item%10!=FEED:return 0
	return 1 if item>=20 else 0

static func pulse(kind:int)->int:
	return 4 if kind==HIT else 3 if kind==GUARD else 1
