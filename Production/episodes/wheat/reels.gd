extends RefCounted
# Story cues are independent of track length. Each of the four inserts now has
# one purpose, one landmark and an exit. No rerolling or looping on a crossing.
const SPLICES = [264,648,948,1308]
const LENGTH := 144
const LEG := LENGTH

# Use the real clock in metres, including at 30 Hz. The 24m runway after each
# spring leaves time to move two lanes before the ring. Keep the last 60m of
# the film run entirely clear above the obstacles for the optional express.
const CUTS = [
	[20,44,76,104],
	[24,48,76,104,124],
	[16,40,68,92,120],
	[16,40,64,88,112],
]
static func beat(id:int,step:int)->int:
	return CUTS[id][step]

# Door labels are inherited from the film cans. Alternate scores are selected
# by the physical exit from each previous shunting table, never by chance.
const REELS = [
	["ub1fd230874","sky","XJX #H# XXJ H##"],
	["u4f32cf1c32","yard",[
		"BM. D.X .MX XM. BM.",
		"MAM .M. XLX M.X .MX",
		"XMP .MX MX. .MG X.P"]],
	["uba30144535","dark",[
		"IWW DXX WIW .V. WWI",
		"WIW XLX WWI XAX IWW",
		"WWI XXP IWW B.X WIW"]],
	["uf1290bbc35","film",[
		"+.X .-X ?VG BXX DXP",
		".+X .-X D?P XLX XAX",
		"X.+ X.- DV? XXP X.G"]],
]

static func at(cue:float)->float:
	var d:=cue
	for start in SPLICES:
		if cue>start:d+=LEG
	return d

static func anchor(leg:int)->int:
	return SPLICES[leg]+leg*LEG

static func cue_at(d:float)->float:
	var cue:=d
	for leg in SPLICES.size():
		cue-=clampf(d-anchor(leg),0.,LEG)
	return cue

static func reel(d:float)->int:
	for leg in SPLICES.size():
		var offset:=d-anchor(leg)
		if offset>=0. and offset<LEG:return leg
	return -1

static func checkpoint(leg:int,d:float)->int:
	if leg<0 or leg>=SPLICES.size():return -1
	var offset:=d-anchor(leg)
	if offset<0.:return -1
	return anchor(leg)+(LEG if offset>=LEG else 0)

static func score(id:int,exit:int)->PackedStringArray:
	var track=REELS[id][2]
	return (track[clampi(exit,0,2)] if track is Array else track).split(" ")

# Pre-cut saves pointed at any of five 432m rolls per chapter stop. Retain the
# reached checkpoint, selected line and mistakes. Never grant a station skip.
static func restore(leg:int,prior:int,current:bool)->int:
	if prior<0 or leg<0 or leg>=SPLICES.size():return -1
	if current:return prior if checkpoint(leg,prior)==prior else -1
	var offset:int=prior-SPLICES[leg]-leg*2160
	if offset<0 or offset>2160 or offset%432!=0:return -1
	return anchor(leg)+(LEG if offset==2160 else 0)
