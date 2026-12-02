## Looks after a day while it is played (put on the root by home.gd when a
## day starts, like moments.gd; gone when the home screen is back):
## - the phone takes the game away (a call, the home button, the
##   notifications pulled down): the day stops where it is, and a
##   "carry on" screen waits for the player;
## - the phone is slow (under 22 frames a second for ten seconds) on high
##   graphics: the extras go off at once, the setting becomes low, and the
##   player is told (once; the settings can turn them back on).
## Only in the exported game, so the tests' slow machine is left alone.
extends Node

const Look = preload("res://scripts/ui/look.gd")
const Graphics = preload("res://scripts/ui/graphics.gd")
const Reminder = preload("res://scripts/ui/reminder.gd")
const SETTINGS := "user://settings.cfg"
const SLOW_FPS := 22.0

var s: Object
var _in_day := false
var _paused_by_us := false
var _layer: CanvasLayer
var _pause_box: Control
var _warm := 8.0
var _t := 0.0
var _frames := 0
var _look := 1.0
var _over := false


static func start(root: Node, strings: Object) -> void:
	Reminder.played()
	for n in root.get_children():
		if n.name == "DayGuard":
			n.queue_free()
	var g: Node = (load("res://scripts/ui/day_guard.gd") as GDScript).new()
	g.name = "DayGuard"
	g.s = strings
	root.add_child(g)


static func _live() -> bool:
	return OS.has_feature("template") or OS.has_feature("mobile")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)


func _process(dt: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var home := scene.scene_file_path.ends_with("main.tscn")
	if not _in_day:
		_in_day = not home
		return
	if home:
		if _paused_by_us:
			get_tree().paused = false
		queue_free()
		return
	_look -= dt
	if _look <= 0.0:
		_look = 1.0
		_over = _day_over(scene)
	if get_tree().paused or _over or not _live() or not scene.is_processing():
		return
	_warm -= dt
	if _warm > 0.0:
		return
	_t += dt
	_frames += 1
	if _t >= 10.0:
		var fps := _frames / _t
		_t = 0.0
		_frames = 0
		if fps < SLOW_FPS:
			_lighten(scene)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pause()


func _pause() -> void:
	if not _in_day or _over or not _live() or get_tree().paused:
		return
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path.ends_with("main.tscn"):
		return
	get_tree().paused = true
	_paused_by_us = true
	if _pause_box != null:
		_pause_box.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.07, 0.09, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(shade)
	_pause_box = shade
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	var st := Look.chunky_style(Look.CREAM, 24, 6, 4)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", st)
	panel.custom_minimum_size = Vector2(320, 0)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)
	var title := Look.title(s.t("pausedTitle"), 40, Look.OUTLINE, false)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var line := Look.label(s.t("pausedLine"), 16, false, Look.MUTED)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(line)
	var go := Look.chunky(s.t("pausedGo"), Look.PARROT, Color.WHITE, 22, 6, 18)
	go.name = "PausedGo"
	go.custom_minimum_size = Vector2(0, 64)
	go.pressed.connect(_resume)
	col.add_child(go)


func _resume() -> void:
	if _pause_box != null:
		_pause_box.queue_free()
		_pause_box = null
	_paused_by_us = false
	get_tree().paused = false


## The phone is too slow for the extras: off now, low from now on.
func _lighten(scene: Node) -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS)
	if Graphics.level() != "high" or bool(c.get_value("graphics", "auto_low", false)):
		return
	Graphics.save_level("low")
	c.load(SETTINGS)
	c.set_value("graphics", "auto_low", true)
	c.save(SETTINGS)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	for w in scene.find_children("*", "WorldEnvironment", true, false):
		if (w as WorldEnvironment).environment != null:
			(w as WorldEnvironment).environment.glow_enabled = false
	for cam in scene.find_children("*", "Camera3D", true, false):
		if (cam as Camera3D).environment != null:
			(cam as Camera3D).environment.glow_enabled = false
	for sun in scene.find_children("*", "DirectionalLight3D", true, false):
		(sun as DirectionalLight3D).shadow_enabled = false
	var note := Look.label(s.t("autoLow"), 15, true, Color.WHITE)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_outline_color", Look.OUTLINE)
	note.add_theme_constant_override("outline_size", 6)
	note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	note.offset_left = -240
	note.offset_right = 240
	note.offset_top = 150
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(note)
	get_tree().create_timer(5.0).timeout.connect(note.queue_free)
	print("[graphics] slow phone: low from now on")


static func _day_over(scene: Node) -> bool:
	for n in scene.find_children("*", "Control", true, false):
		var sc = n.get_script()
		if sc != null and str(sc.resource_path).ends_with("day_end.gd"):
			return true
	return false
