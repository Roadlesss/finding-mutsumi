extends "res://prologue/atelier.gd"
# Standing maple easel. The chalk belongs to the face of the slate so no
# physical symbol, floating card or overlapping decal can poke through it.
const Campus=preload("res://prologue/campus/pigment.gd")
const EASEL:=Vector3(2.603,0.,-6.064)
const AZIMUTH:=-2.224
const WOOD:="oak/b47c47"
const PIN:="metal/d6a35b"
const DARK_OAK:="oak/785034"
const ARTWORK:="""<svg width="960" height="510" viewBox="0 0 960 510" xmlns="http://www.w3.org/2000/svg">
<g fill="none" stroke-linecap="round" stroke-linejoin="round">
 <g stroke="#b4e4de" stroke-width="4" opacity=".7">
  <path d="M47 122 V51 H119 M837 51 H910 V121 M911 385 V456 H836 M121 456 H47 V387"/>
  <path d="M58 99 V62 H91 M871 62 H900 V97 M902 411 V445 H866 M88 445 H59 V410" stroke-width="2"/>
 </g>
 <g transform="rotate(-7 208 254)" stroke="#fff5d9">
  <path d="M78 308 L79 208 Q80 194 97 193 L151 192 L168 165 L236 165 L257 194 L307 192 Q322 194 322 211 L321 322 Q320 339 303 338 L97 338 Q77 337 78 319 Z" stroke-width="8"/>
  <path d="M96 187 L97 175 H126 V188 M171 188 H224 M267 212 L299 211 V225 H268 Z M79 237 L139 236 M276 237 L321 237 M79 311 H144 M265 310 H321" stroke-width="5"/>
  <circle cx="204" cy="268" r="59" stroke-width="7"/>
  <circle cx="204" cy="268" r="46" stroke-width="4"/>
  <path d="M170 271 Q174 241 201 237" stroke-width="9" stroke="#ffe494"/>
  <path d="M164 381 H243 M233 370 L248 381 L235 393" stroke="#ffe494" stroke-width="6"/>
 </g>
 <g stroke="#ffe494" stroke-width="6">
  <path d="M346 225 L412 192 M355 251 L415 245 M349 277 L409 302"/>
  <path d="M284 140 L283 109 M310 151 L330 123 M334 171 L363 158"/>
 </g>
 <g stroke="#f8f3d5">
  <path d="M436 356 L488 354 L495 414 M839 191 L845 233 L889 241" stroke-width="7"/>
  <path d="M426 363 L485 364 L487 408 M852 200 L857 223 L881 229" stroke-width="3"/>
  <path d="M487 350 L797 167 L844 201 L600 389 Z" stroke-width="8"/>
  <path d="M498 364 L605 406 L840 217 M525 329 L631 362 M576 298 L667 332 M623 271 L708 303 M666 247 L737 279 M704 224 L764 258 M735 205 L789 237 M766 187 L816 222" stroke-width="4"/>
 </g>
 <g stroke="#ffe494" stroke-width="8">
  <path d="M551 337 L702 235 M723 219 L776 184 M744 184 H777 L767 211"/>
  <path d="M807 82 Q804 117 786 121 Q805 123 808 153 Q811 123 830 121 Q812 116 807 82 Z" stroke-width="4"/>
 </g>
 <g fill="#ffbcb3">
  <path d="M132 90 C163 97 159 122 181 128 Q142 135 136 110 L142 112Z"/>
  <path d="M578 124 Q544 128 535 160 Q572 162 579 134 L572 139Z"/>
  <path d="M773 374 Q800 335 825 363 L814 362 L816 369 Q797 365 773 374"/>
 </g>
</g></svg>"""

static var plate:ShaderMaterial
static func _chalk()->ShaderMaterial:
	if plate:return plate
	var cell:=Image.new()
	if cell.load_svg_from_string(ARTWORK,2.)!=OK:return Campus.varnish("slate")
	cell.generate_mipmaps()
	plate=ShaderMaterial.new()
	plate.shader=preload("res://prologue/campus/slate_art.gdshader")
	plate.set_shader_parameter("drawing",ImageTexture.create_from_image(cell))
	var slate=Campus.varnish("slate")
	for map in ["sheet_tone","sheet_rough","sheet_normal"]:
		plate.set_shader_parameter(map,slate.get_shader_parameter(map))
	return plate

func mount(school):
	g=school.game
	name="ChalkBridge"
	position=EASEL
	rotation.y=AZIMUTH
	var at:=Vector3(0.,1.479,.0)
	for side in [-1.,1.]:
		var post:float=side*.812
		var heel:=bezel(self,Vector3(post,.052,-.056),Vector3(.478,.105,.114),.022,DARK_OAK)
		heel.rotation.y=PI*.5
		bezel(self,Vector3(post,.919,-.101),Vector3(.117,1.632,.122),.007,WOOD)
		for z in [-.258,.145]:
			beam(self,Vector3(post,.083,z),Vector3(post,.331,-.1),.024,PIN)
		for y in [.152,.693,1.643]:
			rod(self,Vector3(post,y,-.101),.085,.031,PIN)
		beam(self,Vector3(post,.402,-.111),Vector3(side*.466,.944,-.111),.032,DARK_OAK)
		wall(self,Vector3(post,.498,-.071),Vector3(.124,.996,.283))
	bezel(self,Vector3(.0,.527,-.101),Vector3(1.51,.083,.082),.008,WOOD)
	bezel(self,Vector3(.0,.952,-.104),Vector3(1.51,.096,.087),.008,WOOD)
	bezel(self,at,Vector3(2.013,1.174,.08),.052,WOOD)
	bezel(self,at+Vector3.BACK*.044,Vector3(1.924,1.067,.008),.018,PIN)
	var slate:=bezel(self,at+Vector3.BACK*.055,Vector3(1.903,1.047,.014),.014,SEA)
	slate.material_override=_chalk()
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			rod(self,at+Vector3(i*.975,j*.547,.044),.014,.008,PIN).rotation.x=PI*.5
	bezel(self,Vector3(.0,.912,.101),Vector3(1.83,.054,.127),.015,DARK_OAK)
	beam(self,Vector3(-.679,.951,.092),Vector3(-.529,.951,.104),.012,IVORY)
	beam(self,Vector3(-.485,.951,.115),Vector3(-.383,.951,.102),.012,"ffcca5")
	wall(self,at+Vector3.BACK*.009,Vector3(2.013,1.174,.108))
	batch(self)
