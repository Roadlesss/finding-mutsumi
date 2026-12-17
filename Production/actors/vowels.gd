extends RefCounted
# One instance per playing source, never per mesh. A I U E O are *weights*
# inferred from a short window of voiced audio, not linguistic alignment.
# An empty array releases control. Five zeros are an explicit closed mouth.
const REST:=[0.,0.,0.,0.,0.]
const VOWELS:=["あ","い","う","え","お"]
const KEYS:={"あ":0,"mouth_a":0,"JawOpen":0,"い":1,"mouth_i":1,
	"う":2,"mouth_u":2,"Round":2,"え":3,"mouth_e":3,"src_mouth_e":3,
	"src_mouth_e_small_open":3,"Spread":3,"お":4,"mouth_o":4,"src_mouth_o":4}
var weights:=PackedFloat32Array(REST)
var reference:=.042
var energy:=0.
var quiet:=.0

func reset():
	weights=PackedFloat32Array(REST)
	reference=.042
	energy=.0
	quiet=.0

func advance(bands:Vector4,dt:float,source_db:=.0)->PackedFloat32Array:
	var t:=clampf(dt,.0,.10)
	var p:=bands*db_to_linear(clampf(-source_db,-18.,54.))
	if not p.is_finite() or source_db<=-70.:p=Vector4.ZERO
	# Slow peak decay keeps a breath from turning into an open vowel.
	var level:=maxf(maxf(p.x,p.y),maxf(p.z,p.w))
	reference=maxf(maxf(.0035,reference*exp(-t*1.33)),level)
	var floor0:=maxf(.00017,.023*reference)
	if level<=floor0:
		quiet+=t
		if quiet>=.046 or level<=.000004:
			weights.fill(.0)
			energy=.0
			return weights
	else:quiet=.0
	var env:=smoothstep(floor0,reference*.68,level)
	# The formant band and frication are generally much lower than F0.
	# Normalize locally, keeping the consonant transient small and spread.
	var round0:=p.x
	var open0:=p.y*2.10
	var spread:=p.z*3.42
	var teeth:=p.w*3.8
	var total:=maxf(.000001,round0+open0+spread+teeth)
	var hiss:=smoothstep(.22,.75,teeth/total)
	var bright:=smoothstep(.045,.68,spread/total)
	var broad:=smoothstep(.035,.49,open0/total)
	var o:=round0*(.21+.655*broad)
	var e:=spread*(.12+.82*broad)
	var a:=open0*(1.-.37*bright)
	var i:=spread-e+teeth*.65+open0*.37*bright
	var u:=round0-o
	var scale0:=env*lerpf(.79,.132,hiss)/maxf(.000001,a+i+u+e+o)
	var aim:=PackedFloat32Array([a*scale0,i*scale0,u*scale0,e*scale0,o*scale0])
	energy=.0
	for n in 5:
		var k:=1.-exp(-t*(49. if aim[n]>weights[n] else 37.))
		weights[n]=lerpf(weights[n],aim[n],k)
		energy+=weights[n]
	return weights

# Some heads have a separate O, some only U. Use convex blends on the
# reduced rigs; adding every alternate spelling would double the aperture.
static func drive(key:String,w:PackedFloat32Array,has_o:bool,has_i:bool)->float:
	if w.size()!=5:return -1.
	match KEYS.get(key,-1):
		0:return w[0]+(.0 if has_o else w[4]*.39)+(.0 if has_i else w[1]*.09)
		1:return w[1]
		2:return w[2]+(.0 if has_o else w[4]*.61)
		3:return w[3]+(.0 if has_i else w[1]*.68)
		4:return w[4]
	return -1.
