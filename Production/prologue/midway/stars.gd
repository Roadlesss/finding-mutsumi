extends RefCounted

# Original pixel silhouettes. The four craft are lit from above, with a
# contrasting lower hull. Image pixels use nearest filtering on the curved CRT.
const PILOT=[
	"..kk.................",
	"...kkkk..............",
	"....kcckk............",
	"....kbbcckkk.........",
	"..kkkwwwwwwkk........",
	".kawwwctttrwwkkk.....",
	"pkgkwctwttttwwwwkkkk.",
	"pwgwccccccccccccccwwk",
	"pkgknnnnnnnncccckkkk.",
	".knnnnbbbbbbbbbk.....",
	"..kkknnnnnnnnk.......",
	"....kbbcbkkk.........",
	"....kbbkk............",
	"...kkkk..............",
	"..kk................."]
const SWIFT=[
	"...........kkk..",
	".......kkkkcgk..",
	"....kkkrrrcgk...",
	"..kkrwwwrnbk....",
	".krrppkrrnkkk...",
	"krwwppkrbcbcckk.",
	"kccgbbknnnbnnk..",
	".knnggknnkknk...",
	"..kkkkknnnk.....",
	"......kkkbkkk...",
	".........kkgkk..",
	"...........kkk.."]
const MANTA=[
	"...............kkk.",
	"..........kkkkkrpk.",
	"......kkkkcwwccck..",
	"..kkkkpncccccbkk...",
	".krppkwwbbbbbk.....",
	"kcccngtwwwtbnkk....",
	"kgccknttttnncckkk..",
	"kcwwrrnggnnnbbbbkkk",
	"kgccknnnnnbbnnnkkk.",
	"kcccnnttttnnk......",
	".krgpkwwbbnnbk.....",
	"..kkkkpnbbbbbnkk...",
	"......kkkknnnbbbk..",
	"..........kkkkkrpk.",
	"...............kkk."]
const MINER=[
	".......kkk......",
	".....kkwppkk....",
	"...kkwprrrnpkk..",
	"..kwcrrkkbbrppk.",
	".kwcrkkgkkbbnrk.",
	"kwprkcwppckbrggk",
	"kprkkwppwwkknpgk",
	"kprkkgcwwgkknrgk",
	"krrnkccggcknnrrk",
	".krbnkkgkkbnbrk.",
	".kggnbbkkbbnnnk.",
	"..kgnnnnnnnngk..",
	"...kkngnnnkkk...",
	".....kkrrkk.....",
	".......kkk......"]
const DREAD=[
	"..............................kkk...",
	".........................kkkkkpgnk..",
	"...................kkkkkkwwrccnpk...",
	"............kkkkkkkwwwwwcccccnnk....",
	".......kkkkkwwwcccccccrrrnnnnnk.....",
	"....kkkccccccccccrccrnnnngggnk......",
	".kkkwwwwwwwwwwcbgnrnnnnnngkkk.......",
	"kgccccccggrrbnnnnkkkknnnnk..kkk.....",
	".kkkkkkkbbbbnkkkkrcccknbk...kcrkk...",
	"........kkkkkccrwwcckknnkkkkkccgk...",
	".........kkkrrkwwkkkrrrnbbcwcccrk...",
	"........krrkkkrccttcckrrrrbbbbnnk...",
	"......kkrkkgggwwtttttckkkrrgnnnkkk..",
	"....kkwwknkgpgwwtttttcwnnkkbbnccckk.",
	"...kwwcconkrrrkwtttttcbnngknnbbbbbkk",
	"..kccbccbnkkkkbkwtttcknkgnkgnnnnnnnk"]
const TINT={
	"k":Color("12182e"),"w":Color("fffad4"),"c":Color("6aeee9"),"b":Color("336fa8"),
	"n":Color("263159"),"g":Color("e27e41"),"p":Color("ffd04e"),"r":Color("de3f52"),
	"t":Color("5da4da"),"a":Color("dd3049"),"o":Color("ff8795")}
static func _texture(arr:Array,flip:=false)->Texture2D:
	var w:=0
	for s in arr:w=maxi(w,s.length())
	var img:=Image.create(w,arr.size()*(2 if flip else 1),false,Image.FORMAT_RGBA8)
	for y in arr.size():
		var s:String=arr[y]
		for x in s.length():
			if not TINT.has(s[x]):continue
			var tone:Color=TINT[s[x]]
			img.set_pixel(x,y,tone)
			if flip:img.set_pixel(x,img.get_height()-1-y,tone.darkened(.233))
	return ImageTexture.create_from_image(img)
static func fleet()->Array:
	return [_texture(PILOT),_texture(SWIFT),_texture(MANTA),_texture(MINER),_texture(DREAD,true)]
