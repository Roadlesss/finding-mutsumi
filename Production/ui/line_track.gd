extends RefCounted
# Current and queued dialogue always contain the original, unbroken script.
# Only the printed subtitle advances through this timeline. All times in seconds.
# Optional voice_cues = [{"text": String, "start": 0.0, "end": 1.72}, ...].
# Times run from the start of the audio clip. Unvoiced gaps really are silent.
# Reject partial/transcribed variants: this file cannot override the signed lines.
const STOP:="。！？!?"
const JOIN:="，、；：,;—…"
const CLOSE:="”’」』）》】〕〉〗"
const OPEN:="“‘「『（《【〔〈〖"
const STICK:=STOP+JOIN+CLOSE+"."
var cuts:Array[Dictionary]=[]
var index:=-1
var timed:=false
var capacity:=0
var width:=0.
var face:Font
var px:=0

# Never touch the source, the pronunciation text or the cue validator.
static func printed(s:String)->String:
	var lines:=s.split("\n")
	for n in lines.size():
		var item:=lines[n].strip_edges()
		var end:=item.length()
		while end>0 and item[end-1] in CLOSE:end-=1
		lines[n]=item.left(end).trim_suffix("。").trim_suffix("，")+item.substr(end)
	return "\n".join(lines)

static func normalized(s:String)->String:
	return s.replace("\n","").replace("\r","").replace(" ","").replace("　","").replace("\t","")

static func valid(text:String,cues:Array)->bool:
	if cues.is_empty():return false
	var all:=""
	var last:=0.
	for row in cues:
		if not row is Dictionary or not (row.get("text") is String):return false
		for key in ["start","end"]:
			if not (row.get(key) is float or row.get(key) is int) or not is_finite(row[key]):return false
		if row.start<last or row.end<=row.start or normalized(row.text).is_empty():return false
		all+=str(row.text)
		last=float(row.end)
	return normalized(text)==normalized(all)

func _fits(s:String)->bool:
	if s.length()>capacity:return false
	return face==null or face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=width

func _clauses(s:String)->PackedStringArray:
	# Work on whole graphemes. A note inside quotation marks is read
	# together even when a sentence inside it ends before the close quote.
	var out:=PackedStringArray()
	var closers:PackedStringArray=[]
	var start:=0
	for i in s.length():
		var ch:=s[i]
		var next:=s.substr(i+1,1)
		var opener:=OPEN.find(ch)
		var closed:=false
		if not closers.is_empty() and ch==closers[-1]:
			closers.resize(closers.size()-1)
			closed=closers.is_empty()
		elif opener>=0:closers.append(CLOSE[opener])
		elif ch=="\"":closers.append(ch)
		if not closers.is_empty():continue
		var span:=i+1-start
		var tail:=s.length()-i-1
		var boundary:=ch in STOP or (closed and i>0 and s[i-1] in STOP)
		if closed and next=="…":boundary=true
		if not next.is_empty() and next in (CLOSE+STOP+"，、,:；"):continue
		if ch in "，,；;" and span>=6 and tail>=5:
			# Keep the verb introducing a quotation attached to the quote.
			boundary=span>=10 or next in OPEN or not _fits(s.substr(start))
		if ch=="…" and next!="…" and span>=8 and tail>=6:boundary=true
		if ch=="—" and next!="—" and span>=8 and tail>=6:boundary=true
		if boundary:
			out.append(s.substr(start,span))
			start=i+1
	if start<s.length():out.append(s.substr(start))
	return out

func _fit_section(line:String)->PackedStringArray:
	# Prefer the last useful pause before the margin. Never leave punctuation
	# at the left edge or a single-character tail when an earlier break fits.
	var parts:=PackedStringArray()
	var text:=line.strip_edges()
	while not text.is_empty():
		if _fits(text):
			parts.append(text)
			break
		# If only the lead-in overflows, move the *whole* short quote to
		# the next beat. Very long quotes still obey the physical width.
		var n:=mini(capacity,text.length()-1)
		for j in range(1,n+1):
			var q:=OPEN.find(text[j])
			if q<0:continue
			var close:=text.find(CLOSE[q],j+1)
			if close<0 or not _fits(text.substr(j,close+1-j)):continue
			if _fits(text.left(close+1)):continue
			n=j
			break
		var weak:=-1
		var end:=0
		for i in range(n,0,-1):
			if text[i] in STICK or text[i-1] in OPEN:continue
			if not _fits(text.left(i)):continue
			if end==0:end=i
			if i<4 or i<end*.31:break
			if text[i-1] in JOIN and text.length()-i>=3:
				if weak==-1:weak=i
				if text[i-1] in "，；,":
					weak=i
					break
		if weak>0:end=weak
		elif text.length()-end<4 and end>=8:
			var k:=end-3
			while k>2 and (text[k] in STICK or text[k-1] in OPEN):k-=1
			end=k
		if end<=0:end=maxi(n,1)
		parts.append(text.left(end).strip_edges())
		text=text.substr(end).strip_edges()
	return parts

func _slices(s:String,exact:bool)->PackedStringArray:
	var result:=PackedStringArray()
	for hard in s.replace("\r","").split("\n",false):
		var pieces:=_clauses(hard) if not exact and (hard.length()>28 or not _fits(hard)) else PackedStringArray([hard])
		var carry:=""
		for p in pieces:
			var next:=carry+p
			# Do not split a complete quoted phrase because of a short preceding exclamation.
			if carry and not _fits(next) and _fits(p):
				result.append(carry)
				next=p
			carry=""
			if next.length()<5 and _fits(next):
				carry=next
				continue
			result.append_array(_fit_section(next))
		if carry!="":
			if result.size() and _fits(result[-1]+carry):result[-1]+=carry
			else:result.append(carry)
	return result

func _span(s:String,begin:float,end:float):
	var rows:=_slices(s,timed)
	if rows.is_empty():return
	var weights:=PackedFloat32Array()
	var sum:=0.
	for row in rows:
		var w:=.0
		for c in row:
			if c in STOP:w+=1.47
			elif c in JOIN:w+=.68
			elif c in OPEN+CLOSE:w+=.17
			else:w+=1.
		w=maxf(w,1.)
		weights.append(w)
		sum+=w
	var floor_sec:=minf(2.23,(end-begin)*.64/rows.size())
	var stretch:=(end-begin-floor_sec*rows.size())/sum
	var cursor:=begin
	for i in rows.size():
		var next:=cursor+floor_sec+stretch*weights[i]
		if i+1==rows.size():next=end
		cuts.append({"text":rows[i],"start":cursor,"end":next})
		cursor=next

func reset():
	cuts.clear()
	index=-1
	timed=false

func compose(s:String,seconds:float,font:Font,pts:int,room:float,cues:Array=[],max_glyphs:int=32):
	reset()
	px=pts
	face=font
	width=maxf(room,5.*px)
	capacity=clampi(max_glyphs,5,40)
	timed=valid(s,cues)
	if timed:
		for cue in cues:_span(cue.text, cue.start, cue.end)
	else:_span(s,0.,seconds)

func at(seconds:float)->String:
	if index>=0 and cuts[index].start<=seconds and seconds<cuts[index].end:return printed(cuts[index].text)
	index=-1
	for i in cuts.size():
		if seconds<cuts[i].start:break
		if seconds<cuts[i].end:
			index=i
			return printed(cuts[i].text)
	return ""
