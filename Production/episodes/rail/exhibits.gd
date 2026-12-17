extends RefCounted
# Three signed-off evidence shapes: carbon copy with clipping stamp, half-cold
# café noir and a worn bass pick bearing the mark of a pressure-wheel.
const HEADER="""<svg viewBox="0 0 600 600" width="1024" height="1024" xmlns="http://www.w3.org/2000/svg"><defs>
<linearGradient id="paper" x1="0" y1="0" x2="0.6" y2="1"><stop offset="0" stop-color="#fff8dc"/><stop offset="0.57" stop-color="#ffdf99"/><stop offset="1" stop-color="#e7af59"/></linearGradient>
<linearGradient id="glaze" x1="-.2" x2="1" y1="0" y2=".31"><stop offset="0" stop-color="#fffcef"/><stop offset=".42" stop-color="#fff7d5"/><stop offset=".7" stop-color="#cdddec"/><stop offset="1" stop-color="#726e8b"/></linearGradient>
<linearGradient id="berry" x1=".13" y1="0" x2=".88" y2=".81"><stop offset="0" stop-color="#d91e2a"/><stop offset="1" stop-color="#610c2e"/></linearGradient>
<linearGradient id="palm" x2="0.5" y2="1"><stop offset="0" stop-color="#ace4ce"/><stop offset=".24" stop-color="#25646a"/><stop offset=".84" stop-color="#132c47"/><stop offset="1" stop-color="#071023"/></linearGradient>
</defs><g stroke-linejoin="round" stroke-linecap="round">"""
const SLIP="""<g transform="rotate(-12 300 300)">
<path d="M112 88L389 68 476 146 482 518 126 548Z" fill="#bb8055" stroke="#220f1b" stroke-width="24"/>
<path d="M139 66H402L484 146V529H139Z" fill="url(#paper)" stroke="#240f19" stroke-width="10"/>
<path d="M158 89H388L462 163V508H158Z" fill="none" stroke="#83503b" stroke-width="7"/>
<path d="M168 109H388L449 168V491H168Z" fill="none" stroke="#b27841" stroke-width="3"/>
<path d="M398 69L386 160 480 145Z" fill="#fff8dc" stroke="#703e32" stroke-width="7"/>
<path d="M181 176H392L428 208H174V176Z" fill="#6c1932"/>
<path d="M189 246H429M186 284H426M187 331H421M193 395H295M238 221V369M360 221V369M184 448H313" fill="none" stroke="#713c31" stroke-width="5"/>
<path d="M219 123L251 127 276 120 292 149 252 136 208 151Z" fill="#10445c"/>
<path d="M205 406Q226 373 238 412L253 388 256 428 306 403 316 417" fill="none" stroke="#16395a" stroke-width="7"/>
<path d="M195 187H378M210 196H273" fill="none" stroke="#f3bf76" stroke-width="4"/>
<path d="M261 263H315M386 269H402M269 314H332M273 348H308M379 303H421M380 342H408" fill="none" stroke="#8a5c39" stroke-width="4"/>
<path d="M438 468L471 546 431 529 411 566 383 484 333 543 315 507 274 518 346 447Z" fill="#ca1428" stroke="#350e1e" stroke-width="9"/>
<circle cx="397" cy="422" r="80" fill="url(#berry)" stroke="#5b1528" stroke-width="9"/>
<circle cx="397" cy="422" r="59" fill="none" stroke="#ea9750" stroke-width="6"/>
<path d="M397 375L410 407 451 420 410 434 397 469 389 436 346 420 387 408Z" fill="#efbc54"/>
<path d="M200 100V68Q192 27 222 27Q243 27 241 70V130Q226 173 223 127V58" fill="none" stroke="#774828" stroke-width="17"/>
<path d="M197 106V53Q202 21 223 27L230 33 M236 77V122Q233 147 224 127L223 74" fill="none" stroke="#ffec98" stroke-width="6"/></g>"""
const COFFEE="""<ellipse cx="303" cy="415" rx="251" ry="121" fill="url(#glaze)" stroke="#171023" stroke-width="19"/>
<ellipse cx="311" cy="405" rx="224" ry="103" fill="none" stroke="#b47732" stroke-width="8"/>
<path d="M284 444Q117 401 128 362Q243 364 356 323L495 381 421 460Z" fill="#636781" opacity=".63"/>
<path d="M428 215Q527 141 547 240Q567 319 414 382L389 357Q507 283 486 247Q451 238 418 290Z" fill="url(#paper)" stroke="#210f21" stroke-width="15"/>
<path d="M95 198Q103 397 223 416Q442 459 455 203Z" fill="url(#glaze)" stroke="#200d1b" stroke-width="16"/>
<path d="M111 226Q242 334 443 212L439 248Q230 357 111 253Z M153 354Q283 410 402 349L388 373Q265 445 161 363Z" fill="#304d69" stroke="#d59842" stroke-width="5"/>
<ellipse cx="274" cy="191" rx="184" ry="85" fill="url(#glaze)" stroke="#190d21" stroke-width="14"/>
<ellipse cx="272" cy="195" rx="164" ry="64" fill="#53242b" stroke="#e0a657" stroke-width="9"/>
<path d="M116 214 Q141 131 302 154 Q405 160 427 214 C401 235 355 256 275 257 Q181 260 116 214Z" fill="#261628"/>
<path d="M135 189Q142 153 258 145M311 158Q376 151 400 187" fill="none" stroke="#ffe4ad" stroke-width="6"/>
<path d="M188 206Q294 163 358 193L312 216 326 202 278 202 239 226 259 204Z" fill="#805041"/>
<path d="M102 363Q202 448 391 401Q446 366 494 398L458 444 338 433 229 490 119 430Z" fill="none" stroke="#ca9b66" stroke-width="5"/>
<path d="M405 419L140 498Q94 522 145 547L456 442Q516 420 471 395L428 389Z" fill="url(#glaze)" stroke="#271222" stroke-width="11"/>
<path d="M425 424L155 514M415 436L468 425" fill="none" stroke="#a9824d" stroke-width="4"/>
<path d="M253 301L281 301 302 323 286 350 251 352 227 329Z" fill="url(#berry)" stroke="#571426" stroke-width="6"/>
<path d="M270 306L274 323 293 326 275 330 268 347 263 332 239 326 264 322Z" fill="#ffdb7b"/>"""
const PICK="""<g transform="rotate(18 300 300)">
<path d="M71 186C66 33 504 21 534 173Q555 320 343 537Q299 570 252 529Q46 320 71 186Z" fill="#071423" stroke="#0b0b14" stroke-width="27"/>
<path d="M91 179C89 41 486 33 521 174Q551 308 327 530Q296 553 267 519Q67 297 91 179Z" fill="url(#palm)" stroke="#19645e" stroke-width="9"/>
<path d="M126 183C132 79 455 68 484 191Q493 295 308 497Q288 504 277 486Q117 292 126 183Z" fill="none" stroke="#90dacb" stroke-width="5"/>
<path d="M93 212Q83 130 195 92L121 146Z M368 83Q479 119 482 131L351 92Z M99 252L191 365 158 340Z" fill="#b6fae3"/>
<circle cx="297" cy="251" r="121" fill="#0c3850" stroke="#b48944" stroke-width="7"/>
<circle cx="297" cy="251" r="101" fill="none" stroke="#fbd27c" stroke-width="4"/>
<circle cx="297" cy="251" r="73" fill="#07162b" stroke="#6fb4b6" stroke-width="5"/>
<path d="M299 142L317 224 393 250 318 274 297 355 278 275 201 250 278 229Z" fill="url(#paper)"/>
<circle cx="299" cy="251" r="24" fill="#a52339"/>
<path d="M307 410L324 387 321 429 269 452 302 420 291 386Z M284 495L268 458 298 484 362 415 333 473Z" fill="#cfb584"/>
<path d="M228 405L289 457M248 396L295 435M324 453L397 364" fill="none" stroke="#cad4c6" stroke-width="5"/>
</g>"""
static var atlas:Dictionary={}
static func picture(index:int)->Texture2D:
	if DisplayServer.get_name()=="headless":return null
	if atlas.has(index):return atlas[index]
	var image:=Image.new()
	var svg:=HEADER+str([SLIP,COFFEE,PICK][index])+"</g></svg>"
	if image.load_svg_from_string(svg)!=OK:return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	atlas[index]=ImageTexture.create_from_image(image)
	return atlas[index]

