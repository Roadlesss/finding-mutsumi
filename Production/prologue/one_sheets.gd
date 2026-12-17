extends RefCounted
const KEYS:=["ue1337e15ca","u7f85855b96","u7ffb93529a"]
const DIR:="res://prologue/lido/props/"
var prints:Dictionary={}
func texture(i:int)->Texture2D:
	if not prints.has(i):
		prints[i]=preload("res://set/reel_stock.gd").texture(DIR+"no%d.png"%(i+1))
	return prints[i]
