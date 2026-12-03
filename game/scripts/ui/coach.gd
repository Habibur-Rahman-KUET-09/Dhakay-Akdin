## The first day's coach: the character himself, in his picture and his own
## voice, tells what to do now, one thing at a time, with a bobbing arrow
## and a ring on the very button (or the person on the street) it is about.
## Each thing is said once; the player can close him for the day. On later
## days it says nothing (setup's `first_day`).
##
## A scene makes one, adds it on top of its buttons, and calls `say` when
## something happens for the first time ("a passenger is waiting"), with a
## Callable giving the screen rect to point at. Lines: strings.json
## "coach_<who>_<step>" and voices.json group "coach_<who>_<step>".
extends Control

const People = preload("res://scripts/world/people.gd")
const Look = preload("res://scripts/ui/look.gd")
const Voice = preload("res://scripts/ui/voice.gd")

const NAMES := {"rickshaw": "rickshawName", "tea": "teaName", "fuchka": "fuchkaName", "bus": "busName",
	"hawker": "hawkerName", "boat": "boatName", "delivery": "deliveryName"}

## Every thing each one can say (strings.json and voices.json have each;
## tests/test_content.gd checks).
const STEPS := {"rickshaw": ["pedal", "offer", "way", "auto"], "delivery": ["pedal", "order", "drop", "auto"],
	"tea": ["hello", "give", "wash", "done"], "fuchka": ["hello", "give", "done"],
	"bus": ["call", "fare", "change", "door", "notes"], "hawker": ["wait", "call", "sell", "off"],
	"boat": ["wait", "go", "oars", "bank"]}

var strings
var who := ""
var on := false
## The step said last, and how long its words stay.
var step := ""
var _said := {}
var _left := 0.0
## What the arrow points at: a Callable giving a screen Rect2 (a point is a
## rect of no size). Held while the words show, or until clear_point.
var _target := Callable()
var _held := false
var _t := 0.0
var _bubble: PanelContainer
var _text: Label
var _voice: Voice


func setup(strings_ref, who_key: String, first_day: bool) -> void:
	strings = strings_ref
	who = who_key
	on = first_day
	name = "Coach"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	_bubble = PanelContainer.new()
	_bubble.name = "CoachBubble"
	var st := Look.chunky_style(Look.CREAM, 18, 5, 3)
	st.content_margin_left = 10
	st.content_margin_right = 8
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	_bubble.add_theme_stylebox_override("panel", st)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	add_child(_bubble)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(row)
	var face := TextureRect.new()
	face.texture = face_of(who)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(62, 62)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	col.add_child(Look.label(strings.t(NAMES.get(who, "")), 15, true, Look.MAGENTA))
	_text = Look.label("", 16, true)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_text)
	# Closed, he says nothing more today.
	var close := Look.chunky("✕", Color.WHITE, Look.OUTLINE, 14, 3, 10)
	close.name = "CoachClose"
	close.custom_minimum_size = Vector2(40, 40)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(stop)
	row.add_child(close)
	_voice = Voice.new()
	add_child(_voice)


## His face: a square from the top of his picture (the whole figure is
## too small to know him by), centred on his head.
static func face_of(key: String) -> Texture2D:
	var tex := People.picture(key)
	if tex == null:
		return null
	var w := tex.get_width()
	var side := minf(tex.get_height() * 0.2, w)
	var cx := w * 0.5
	var img := tex.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		var head := img.get_region(Rect2i(0, 0, w, int(side * 0.5))).get_used_rect()
		if head.size.x > 0:
			cx = head.get_center().x
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(clampf(cx - side * 0.5, 0.0, w - side), 0.0, side, side)
	return at


## Says `what` (once a day), pointing at `target`. False when it was said
## already, or the coach is off.
func say(what: String, target := Callable(), values := {}, seconds := 9.0) -> bool:
	if not on or _said.has(what) or not (what in STEPS.get(who, [])):
		return false
	_said[what] = true
	step = what
	_text.text = strings.t("coach_%s_%s" % [who, what], values)
	_bubble.visible = true
	_left = seconds
	_target = target
	_held = false
	_voice.play("coach_%s_%s_0" % [who, what], true)
	_place_bubble()
	queue_redraw()
	return true


## Words showing now (the next thing waits until they are gone).
func busy() -> bool:
	return _bubble.visible


func said(what: String) -> bool:
	return _said.has(what)


## What matters now (`want`, "" for nothing new): said if not yet, and
## words about something else put away at once (that is past).
func follow(want: String, target := Callable()) -> void:
	if not on or want == "":
		return
	if busy() and step != want:
		done(step)
		return
	say(want, target)


## The arrow on `target` with no words, until clear_point (the next thing to
## press, while the player learns).
func point(target: Callable) -> void:
	if not on:
		return
	_target = target
	_held = true


func clear_point() -> void:
	if _held:
		_target = Callable()
		_held = false
		queue_redraw()


## The words away (what they said is done).
func done(what: String) -> void:
	if step == what and _bubble.visible:
		_left = 0.0


func stop() -> void:
	on = false
	_bubble.visible = false
	_target = Callable()
	_held = false
	_voice.stop()
	queue_redraw()


func _process(dt: float) -> void:
	if not on:
		return
	_t += dt
	if _bubble.visible:
		_left -= dt
		if _left <= 0.0:
			_bubble.visible = false
			if not _held:
				_target = Callable()
		else:
			_place_bubble()
	queue_redraw()


## The words where they hide nothing pointed at: up high, or lower when the
## thing is up high.
func _place_bubble() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport_rect().size
	var r := _rect()
	var w := minf(view.x - 24.0, 520.0)
	# Its width fixed: left to itself, the wrapping words shrink it to a
	# letter a line.
	_bubble.custom_minimum_size = Vector2(w, 0)
	_bubble.reset_size()
	var y := view.y * 0.3
	if r != Rect2() and r.get_center().y < view.y * 0.45:
		y = view.y * 0.55
	_bubble.position = Vector2((view.x - w) * 0.5, y)


func _rect() -> Rect2:
	if not _target.is_valid():
		return Rect2()
	var r = _target.call()
	return r if r is Rect2 else Rect2()


func _draw() -> void:
	if not on or not _target.is_valid():
		return
	var r := _rect()
	if r == Rect2():
		return
	var bob := sin(_t * 6.0) * 8.0
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	if r.size != Vector2.ZERO:
		var ring := r.grow(6.0 + pulse * 4.0)
		draw_rect(ring, Color(1, 0.85, 0.1, 0.35 + 0.4 * pulse), false, 4.0)
	# The arrow above it pointing down, or below it pointing up when there
	# is no room above.
	var c := r.get_center()
	var up := r.position.y < 90.0
	var tip := Vector2(c.x, (r.end.y + 10.0 + bob) if up else (r.position.y - 10.0 - bob))
	var s := -1.0 if up else 1.0
	var head := PackedVector2Array([tip, tip + Vector2(-22, -30 * s), tip + Vector2(22, -30 * s)])
	var shaft := Rect2(tip.x - 8.0, tip.y - (62.0 if s > 0 else -30.0), 16.0, 34.0)
	draw_rect(shaft.grow(3.0), Look.OUTLINE)
	draw_colored_polygon(PackedVector2Array([head[0] + Vector2(0, 5 * s), head[1] + Vector2(-5, -3 * s), head[2] + Vector2(5, -3 * s)]), Look.OUTLINE)
	draw_rect(shaft, Look.YELLOW)
	draw_colored_polygon(head, Look.YELLOW)
