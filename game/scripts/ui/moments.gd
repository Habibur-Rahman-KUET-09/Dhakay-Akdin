## A few pictures of the day as it is played, for the day's reel
## (ui/reel.gd): every so often while a character's day goes on, what is on
## the screen, small. Put on the root by home.gd when a day starts, so it
## lives through the change of scene; it stops at the day's end screen, or
## when the home screen is back. Nothing is saved: the pictures are kept
## in memory until the next day starts.
extends Node

## The size each picture is kept at (a reel's frame is 540 x 960).
const SIZE := Vector2i(360, 640)
## At most this many; the first a few seconds in, then evenly through the day.
const MOST := 8

## The day's pictures, oldest first.
static var shots: Array[Image] = []

var _every := 8.0
var _next := 4.0
var _t := 0.0
var _in_day := false
var _look := 1.0


## A new day: the old pictures go, and one picture every `day_seconds / MOST`.
static func start(root: Node, day_seconds: float) -> void:
	shots.clear()
	for n in root.get_children():
		if n.name == "Moments":
			n.queue_free()
	var m: Node = (load("res://scripts/ui/moments.gd") as GDScript).new()
	m.name = "Moments"
	m._every = maxf(5.0, day_seconds / float(MOST))
	m._next = minf(4.0, m._every * 0.5)
	root.add_child(m)


func _process(dt: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var home := scene.scene_file_path.ends_with("main.tscn")
	if not _in_day:
		# The home screen until the day's scene takes its place.
		_in_day = not home
		return
	# Back home, or (looked at once a second) the day is over: done.
	_look -= dt
	if home or (_look <= 0.0 and _over(scene)):
		queue_free()
		return
	if _look <= 0.0:
		_look = 1.0
	# Waiting while the scene loads (its first frames are a loading screen).
	if not scene.is_processing():
		return
	_t += dt
	if _t < _next or shots.size() >= MOST:
		return
	_next = _t + _every
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	# Cut to the reel's shape (9:16) round the middle, then small.
	var w := img.get_width()
	var h := img.get_height()
	var want_w := mini(w, int(h * 9.0 / 16.0))
	var want_h := mini(h, int(w * 16.0 / 9.0))
	img = img.get_region(Rect2i((w - want_w) / 2, (h - want_h) / 2, want_w, want_h))
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_BILINEAR)
	shots.append(img)


static func _over(scene: Node) -> bool:
	for n in scene.find_children("*", "Control", true, false):
		var sc = n.get_script()
		if sc != null and str(sc.resource_path).ends_with("day_end.gd"):
			return true
	return false
