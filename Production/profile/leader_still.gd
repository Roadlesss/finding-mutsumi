extends RefCounted
const Films:=preload("res://profile/reels.gd")
# A pause still must be read before the menu draws. A transition still must
# wait for a live frame. Do not let either write into a newly selected slot.
var paused_frame:Image
var pending:=""
var scene_epoch:=-1
var serial:=0
var last_exposure:=-9000
var age:=0
var reading:=false

func cancel():
	serial+=1
	pending=""
	paused_frame=null
	age=0
	reading=false

func request(g):
	if DisplayServer.get_name()=="headless" or not g.journal.started:return
	var id:String=g.journal.film_token
	var where:=str(g.chapter)+"."+str(g.journal.section)
	var tag:=id+"/"+where
	if tag!=pending or scene_epoch!=g.epoch:
		serial+=1
		age=0
		reading=false
	pending=tag
	scene_epoch=g.epoch

static func _small(g)->Image:
	var tex:Texture2D=g.get_viewport().get_texture()
	if tex==null:return null
	return Films.prepare(tex.get_image())

func freeze(g):
	if g.menu.visible or DisplayServer.get_name()=="headless":return
	paused_frame=_small(g)
	if not pending.is_empty() and scene_epoch==g.epoch and paused_frame:
		_record(g,paused_frame)

func update(g):
	if pending=="" or reading or g.changing or g.cinema.active or g.menu.visible or g.get_tree().paused:return
	if scene_epoch!=g.epoch or not is_instance_valid(g.live):
		cancel()
		return
	age+=1
	if age<5 or Time.get_ticks_msec()-last_exposure<900:return
	var ticket:=serial
	reading=true
	await RenderingServer.frame_post_draw
	if not is_instance_valid(g) or ticket!=serial:return
	reading=false
	if g.changing or g.menu.visible or g.cinema.active or scene_epoch!=g.epoch or pending=="":return
	_record(g,_small(g))

func _record(g,im:Image):
	if not im:return
	var stamp:String=g.journal.film_token+"/"+str(g.chapter)+"."+str(g.journal.section)
	if stamp!=pending:return
	pending=""
	last_exposure=Time.get_ticks_msec()
	if not g.journal.films.photograph(g.journal.film_token,im):
		g.journal._report("still",g.journal.films.error)
