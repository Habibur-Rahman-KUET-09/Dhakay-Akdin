## A character in 3D on the home page, the star of it: cute, outlined, in
## their outfit (heroes.gd), standing on their own ground (the road, the
## paving by the stall, the park, the ghat) in front of their own things
## (the rickshaw, the stall, the cart, the bus, the boat). They breathe,
## blink and now and then do their thing (ring the bell, pour, wave, call,
## row); a tap (poke) makes them jump and say their line.
extends SubViewportContainer

const Models = preload("res://scripts/world/models.gd")
const Look = preload("res://scripts/ui/look.gd")
const Graphics = preload("res://scripts/ui/graphics.gd")
const Heroes = preload("res://scripts/world/heroes.gd")
const Voice = preload("res://scripts/ui/voice.gd")
const People = preload("res://scripts/world/people.gd")
const City = preload("res://scripts/world/city.gd")
const RealRickshaw = preload("res://scripts/world/real_rickshaw.gd")
## The street photo behind a real-looking person by day, and how far it is
## turned so the road runs away behind him.
const BACKDROP := "res://backdrops/street_day.jpg"
const BACKDROP_TURN := 0.0
## Photo asphalt under a real person, fading out into the street photo.
const GROUND_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	ALBEDO = texture(tex, wpos.xz * 0.35).rgb * vec3(0.92, 0.9, 0.88);
	ROUGHNESS = 0.95;
	ALPHA = 1.0 - smoothstep(2.2, 5.5, length(wpos.xz));
}
"""

var who := "rickshaw"
var progress: Object
var open := true
## By night: blue moonlight and a warm street lamp.
var night := false
var _vp: SubViewport
var _pivot: Node3D
var _camera: Camera3D
var _hero: Node3D
var _voice: Node
var _t := 0.0
var _blink_in := 2.0
var _blink_left := 0.0
var _gesture_in := 2.5
var _busy := false
## A real-looking person (people.gd) instead of a cartoon hero: softer,
## warmer light with shadows, and their own idle and gestures.
var _real := false
var _photo: Texture2D
## Their picture (People.picture), standing in the stage as a cut-out.
var _picture: Texture2D
## How far the camera stands, and the height it looks at (per character).
var _dist := 5.0
var _look_y := 1.0


func setup(p_who: String, p_progress: Object, p_open := true, p_night := false) -> SubViewportContainer:
	who = p_who
	progress = p_progress
	open = p_open
	night = p_night
	return self


func _ready() -> void:
	# The 3D is drawn at the phone's own pixels, not the layout's (half as
	# many on most phones, which made it look blurred): the viewport is
	# sized here (_fit) and drawn scaled into this box (_draw), so it hangs
	# under a plain node where the container does not resize it.
	stretch = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED if Graphics.level() == "low" else Viewport.MSAA_2X
	var holder := Node.new()
	holder.name = "Viewport"
	add_child(holder)
	holder.add_child(_vp)
	resized.connect(_fit)
	_fit()
	# Their own picture on the home page if there is one (exactly as drawn);
	# else the 3D person made from it, or the cartoon hero.
	_picture = People.picture(who)
	_real = People.has(who) and _picture == null
	if _real:
		_vp.transparent_bg = _backdrop() == null
		_real_light()
	else:
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("8FA3D9") if night else Color("FFF4E0")
		env.ambient_light_energy = 0.5 if night else 0.75
		var we := WorldEnvironment.new()
		we.environment = env
		_vp.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, -35, 0)
		sun.light_energy = 0.35 if night else 1.15
		sun.light_color = Color("AFC2FF") if night else Color.WHITE
		_vp.add_child(sun)
	if night and not _real:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(1.6, 3.0, -1.6)
		lamp.omni_range = 9.0
		lamp.light_energy = 2.2
		lamp.light_color = Color("FFC46B")
		_vp.add_child(lamp)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_build()
	_camera = Camera3D.new()
	_camera.fov = 36
	_vp.add_child(_camera)
	_place_camera()
	_voice = Voice.new()
	add_child(_voice)
	if not open:
		modulate = Color(0.55, 0.55, 0.55, 0.9)


## Pixels per layout unit: the phone's own, up to 2 (1.5 on low graphics:
## one small scene, worth the sharper face).
func _sharpness() -> float:
	var layout := get_viewport().get_visible_rect().size.x if get_viewport() != null else 0.0
	if layout <= 0.0:
		return 1.0
	var most := 1.5 if Graphics.level() == "low" else 2.0
	return clampf(float(DisplayServer.window_get_size().x) / layout, 1.0, most)


func _fit() -> void:
	if _vp == null:
		return
	var k := _sharpness()
	_vp.size = Vector2i(maxi(1, roundi(size.x * k)), maxi(1, roundi(size.y * k)))
	queue_redraw()


func _draw() -> void:
	if _vp != null:
		draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, size), false)


func _process(dt: float) -> void:
	_t += dt
	# A slow turn to show him round; less for a real person, whose street
	# behind stays still.
	_pivot.rotation.y = sin(_t * 0.3) * (0.12 if _real else 0.32)
	if _camera != null:
		_camera.position.y = _look_y + 0.75 + sin(_t * 0.8) * 0.02
	if _hero == null:
		return
	if _picture != null:
		# Breathing, from the feet: a little taller and thinner, and back.
		var b := sin(_t * 2.1)
		_hero.scale = Vector3(1.0 - 0.006 * b, 1.0 + 0.011 * b, 1.0)
		_gesture_in -= dt
		if _gesture_in <= 0.0 and not _busy:
			gesture("hop")
			_gesture_in = randf_range(5.0, 8.0)
		return
	if _real:
		_hero.idle(dt)
		_gesture_in -= dt
		if _gesture_in <= 0.0 and not _busy:
			gesture(_hero.gesture_kind)
			_gesture_in = randf_range(5.5, 9.0)
		return
	# Breathing, the head swaying a little.
	_hero.scale = Vector3(1.0, 1.0 + sin(_t * 2.2) * 0.012, 1.0)
	var head: Node3D = _hero.get_meta("head")
	head.rotation.z = sin(_t * 0.9) * 0.05
	head.rotation.x = sin(_t * 0.6) * 0.03
	# A blink every few seconds.
	var lids: Node3D = _hero.get_meta("lids")
	if _blink_left > 0.0:
		_blink_left -= dt
		lids.visible = _blink_left > 0.0
	else:
		_blink_in -= dt
		if _blink_in <= 0.0:
			_blink_left = 0.12
			lids.visible = true
			_blink_in = randf_range(2.0, 4.5)
	# Their thing, now and then.
	_gesture_in -= dt
	if _gesture_in <= 0.0 and not _busy:
		gesture(str(_hero.get_meta("gesture")))
		_gesture_in = randf_range(4.5, 7.5)


func _place_camera() -> void:
	# The models look along -Z: the camera stands in front of them.
	_camera.position = Vector3(0.45, _look_y + 0.75, -_dist)
	_camera.look_at(Vector3(0.15, _look_y, 0.4), Vector3.UP)


## A tap on them: a jump, a wave and their line.
func poke() -> void:
	if _hero == null or not open:
		return
	if _real:
		_busy = false
		gesture("wave")
		if _voice != null:
			_voice.say("catch_" + who, true)
		return
	if _picture != null:
		_busy = false
		gesture("jump")
		if _voice != null:
			_voice.say("catch_" + who, true)
		return
	var up := create_tween()
	up.tween_property(_hero, "position:y", _hero.position.y + 0.32, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(_hero, "position:y", _hero.position.y, 0.24).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_busy = false
	gesture("wave")
	if _voice != null:
		_voice.say("catch_" + who, true)


## Their thing: ring (the bell held out and shaken), pour (the kettle
## tipped), wave, thumb (a thumbs up held out), call (a hand up to call
## people), row (both arms forward and back).
func gesture(kind: String) -> void:
	if _hero == null or _busy:
		return
	_busy = true
	if _real:
		var t: Tween = _hero.gesture(kind)
		t.tween_callback(func(): _busy = false)
		return
	if _picture != null:
		# A picture can only hop: a little one now and then, a jump when
		# tapped, squashing as it lands.
		var high := 0.3 if kind == "jump" else 0.1
		var base := _hero.position.y
		var tw := create_tween()
		tw.tween_property(_hero, "position:y", base + high, 0.16 + high * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_hero, "position:y", base, 0.2 + high * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_hero, "scale", Vector3(1.06, 0.92, 1.0), 0.07)
		tw.tween_property(_hero, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _busy = false)
		return
	var r: Node3D = _hero.get_meta("arm_r")
	var l: Node3D = _hero.get_meta("arm_l")
	var tw := create_tween()
	match kind:
		"wave":
			tw.tween_property(r, "rotation", Vector3(0, 0, 2.5), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for k in 3:
				tw.tween_property(r, "rotation:z", 2.15, 0.14).set_trans(Tween.TRANS_SINE)
				tw.tween_property(r, "rotation:z", 2.65, 0.14).set_trans(Tween.TRANS_SINE)
		"ring":
			tw.tween_property(r, "rotation", Vector3(1.25, 0, 0.3), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for k in 4:
				tw.tween_property(r, "rotation:z", 0.5, 0.07)
				tw.tween_property(r, "rotation:z", 0.1, 0.07)
		"pour":
			tw.tween_property(r, "rotation", Vector3(0.9, 0, 0.35), 0.35).set_trans(Tween.TRANS_SINE)
			tw.tween_property(r, "rotation", Vector3(1.1, 0, 0.75), 0.4).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.5)
		"thumb":
			tw.tween_property(r, "rotation", Vector3(1.5, 0, 0.2), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.7)
		"call":
			tw.tween_property(r, "rotation", Vector3(2.4, 0, 0.5), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			for k in 2:
				tw.tween_property(r, "rotation:x", 2.1, 0.18)
				tw.tween_property(r, "rotation:x", 2.5, 0.18)
		"row":
			for k in 2:
				tw.tween_property(r, "rotation:x", 0.7, 0.35).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(l, "rotation:x", 0.7, 0.35).set_trans(Tween.TRANS_SINE)
				tw.tween_property(r, "rotation:x", -0.35, 0.35).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(l, "rotation:x", -0.35, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(r, "rotation", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(l, "rotation", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _busy = false)


func _look(slot: String, owner := "") -> Dictionary:
	if progress == null:
		return {}
	return progress.worn(owner if owner != "" else who, slot)


## A thing of theirs, painted and outlined.
func _painted(mesh: Mesh, a: Color, b: Color, at := Vector3.ZERO, yaw := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var paint := Models.traffic_material(PackedColorArray([a, b]), false)
	paint.set_shader_parameter("custom_data", Vector4(0, 0, 0, 1))
	if not _real:
		paint.next_pass = Heroes.outline(0.02)
	m.material_override = paint
	m.position = at
	m.rotation.y = yaw
	_pivot.add_child(m)
	return m


## A cartoon thing made from its pictures (game/people/<name>.glb) on the
## stage, or null when the game has none (the old model then stands in).
func _thing(name: String, at: Vector3, yaw: float, size := 1.0) -> Node3D:
	var made := People.thing(name)
	if made == null:
		return null
	made.position = at
	made.rotation.y = yaw
	made.scale = Vector3.ONE * size
	_pivot.add_child(made)
	return made


func _plain(mesh: Mesh, at := Vector3.ZERO, yaw := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := Models.material()
	if not _real:
		mat.next_pass = Heroes.outline(0.02)
	m.material_override = mat
	m.position = at
	m.rotation.y = yaw
	_pivot.add_child(m)
	return m


## Their ground: a round of road, paving, park or river, with its marks.
func _ground(fill: Color, radius := 2.6) -> void:
	var g := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.12
	disc.radial_segments = 48
	g.mesh = disc
	var m := StandardMaterial3D.new()
	m.albedo_color = fill.darkened(0.35) if night else fill
	m.roughness = 1.0
	if not _real or People.toon(who):
		m.next_pass = Heroes.outline(0.03)
	g.material_override = m
	g.position.y = -0.06
	_pivot.add_child(g)


func _marks(colour: Color, at: Array, size: Vector3) -> void:
	for p in at:
		var mark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		mark.mesh = box
		var m := StandardMaterial3D.new()
		m.albedo_color = colour.darkened(0.35) if night else colour
		mark.material_override = m
		mark.position = p
		_pivot.add_child(mark)


func _build() -> void:
	_dist = 4.6
	_look_y = 0.85
	var hero_at := Vector3(-0.45, 0, -0.35)
	if _real and not People.toon(who):
		_build_real()
		return
	match who:
		"rickshaw":
			_ground(Color("6B6E76"))
			_marks(Color("F2F0EA"), [Vector3(-1.6, 0.005, 0.9), Vector3(-0.4, 0.005, 0.9), Vector3(0.8, 0.005, 0.9), Vector3(2.0, 0.005, 0.9)], Vector3(0.7, 0.02, 0.12))
			var paint := _look("paint")
			var art := _look("art")
			if _thing("rickshaw_toon", Vector3(1.1, 0, 1.3), -0.75, 1.1) == null:
				var r := Models.player_rickshaw(Color(str(paint.get("hood", Look.YELLOW.to_html(false)))), Color(str(paint.get("body", Look.MAGENTA.to_html(false)))), int(art.get("style", 0)))
				(r.get_meta("rider") as MeshInstance3D).visible = false
				_paint_vehicle(r)
				r.position = Vector3(1.0, 0, 1.1)
				r.rotation.y = -0.75
				_pivot.add_child(r)
		"delivery":
			_ground(Color("6B6E76"))
			_marks(Color("F6B800"), [Vector3(-1.2, 0.005, 0.8), Vector3(0.2, 0.005, 0.8), Vector3(1.6, 0.005, 0.8)], Vector3(0.9, 0.02, 0.1))
			hero_at = Vector3(-0.2, 0, -0.3)
			_thing("delivery_cycle_toon", Vector3(1.0, 0, 0.9), -0.9)
		"tea":
			_ground(Color("B9714F"))
			_marks(Color("9C5A3E"), [Vector3(-1.5, 0.005, -0.5), Vector3(0, 0.005, -1.3), Vector3(1.3, 0.005, -0.4), Vector3(-0.6, 0.005, 1.4)], Vector3(0.5, 0.02, 0.25))
			if _thing("tea_stall_toon", Vector3(1.0, 0, 1.6), -0.3, 0.82) == null:
				_plain(Models.tea_stall(), Vector3(0.7, 0, 1.5), -0.3)
		"fuchka":
			_ground(Color("8BC34A"))
			_marks(Color("D7CCB0"), [Vector3(0.8, 0.005, 0.6)], Vector3(2.2, 0.02, 1.6))
			var cart := _look("cart")
			var made := _thing("fuchka_cart_toon", Vector3(1.0, 0, 1.0), -0.5, 0.9)
			if made != null:
				made.name = "Cart"
			else:
				var m := _plain(Models.fuchka_cart(Color(str(cart.get("body", "1C7C54"))), Color(str(cart.get("trim", "F6B800")))), Vector3(0.9, 0, 0.9), -0.5)
				m.name = "Cart"
		"bus", "hawker":
			_ground(Color("6B6E76"), 3.2)
			_marks(Color("F2F0EA"), [Vector3(-1.4, 0.005, -1.0), Vector3(0.2, 0.005, -1.0), Vector3(1.8, 0.005, -1.0)], Vector3(0.9, 0.02, 0.12))
			_painted(Models.bus(), Color("3F8F32") if who == "bus" else Color("1E6FB0"), Color("F6B800"), Vector3(2.2, 0, 3.8), PI / 2 - 0.25)
			hero_at = Vector3(-0.3, 0, -0.5)
			_dist = 5.6
			_look_y = 1.0
		"boat":
			_ground(Color("4F8DB8"), 3.0)
			var look := _look("boat")
			if _thing("boat_toon", Vector3(1.3, -0.2, 0.2), PI / 2.3, 0.5) == null:
				var hull := _painted(Models.boat(false), Color(str(look.get("body", "2E7D4F"))), Color(str(look.get("trim", "F6B800"))), Vector3(1.0, 0.04, 1.4), PI / 2.3)
				hull.scale = Vector3.ONE * 0.75
			# The ghat's wooden steps where he stands.
			_marks(Color("8D6E63"), [Vector3(-0.45, 0.06, -0.35)], Vector3(1.4, 0.12, 1.1))
			hero_at = Vector3(-0.45, 0.12, -0.35)
	if _picture != null:
		_hero = _picture_hero(_picture, float(People.TALL.get(who, 1.66)))
		# Life size: the camera a little back from a cartoon hero's, looking
		# at their middle, so all of them shows and they fill the stage.
		_dist = clampf(_dist * 0.82, 3.7, 4.6)
		_look_y = 0.92
		hero_at.x += 0.2
		_hero.position = hero_at
		_pivot.add_child(_hero)
		_blob(hero_at + Vector3(0, 0, 0.02), Vector2(0.8, 0.45), 0.0, 0.5)
		return
	if _real:
		_hero = People.make(who)
		_real = _hero != null and _hero.has_rig()
		if _real:
			_hero.wear(_look("outfit"))
		if _hero != null and not _real:
			_hero.free()
			_hero = null
	if _real:
		# Life size: the camera stands back to see all of them, and they
		# stand a little more in the middle.
		_dist = maxf(_dist, 4.4)
		_look_y = 0.85
		hero_at.x += 0.2
	if _hero == null:
		_hero = Heroes.hero(who, _look("outfit") if who in ["rickshaw", "tea", "fuchka"] else {})
	_hero.position = hero_at
	_hero.rotation.y = 0.25
	_pivot.add_child(_hero)
	if who == "tea":
		_steam()


func _paint_vehicle(v: Node3D) -> void:
	var colours: Array = v.get_meta("colours")
	var paint := Models.traffic_material(PackedColorArray([colours[0], colours[1]]), false)
	paint.set_shader_parameter("custom_data", Vector4(0, 0, 0, 1))
	if not _real or People.toon(who):
		paint.next_pass = Heroes.outline(0.02)
	(v.get_meta("body") as MeshInstance3D).material_override = paint
	var plain := Models.material()
	for w in v.get_meta("wheels"):
		(w as MeshInstance3D).material_override = plain


## The street photo behind a real-looking person by day (a Poly Haven
## panorama, game/backdrops), or null: by night, or if it is missing.
func _backdrop() -> Texture2D:
	if night or People.toon(who) or not FileAccess.file_exists(BACKDROP):
		return null
	if _photo == null:
		var img := Image.new()
		if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(BACKDROP)) != OK:
			return null
		_photo = ImageTexture.create_from_image(img)
	return _photo


## A real-looking person on a real street: the photo all round, a patch of
## asphalt under him that fades into the photo's road and takes his shadow,
## and his rickshaw parked behind, half out of the picture, so he is the
## one you look at.
func _build_real() -> void:
	_hero = People.make(who)
	_real = _hero != null and _hero.has_rig()
	if not _real:
		if _hero != null:
			_hero.free()
		_hero = Heroes.hero(who, _look("outfit") if who in ["rickshaw", "tea", "fuchka"] else {})
	else:
		_hero.wear(_look("outfit"))
	var toon := People.toon(who)
	if toon:
		# A cartoon person on the cartoon stage: the round of road with its
		# marks, the cartoon rickshaw, the home page's drawing behind.
		_ground(Color("6B6E76"), 3.0)
		_marks(Color("F2F0EA"), [Vector3(-1.6, 0.005, 0.9), Vector3(-0.4, 0.005, 0.9), Vector3(0.8, 0.005, 0.9), Vector3(2.0, 0.005, 0.9)], Vector3(0.7, 0.02, 0.12))
	else:
		_real_ground()
	if who == "rickshaw" and toon:
		var paint := _look("paint")
		var art := _look("art")
		var r := Models.player_rickshaw(Color(str(paint.get("hood", Look.YELLOW.to_html(false)))), Color(str(paint.get("body", Look.MAGENTA.to_html(false)))), int(art.get("style", 0)))
		(r.get_meta("rider") as MeshInstance3D).visible = false
		_paint_vehicle(r)
		r.position = Vector3(1.35, 0, 1.7)
		r.rotation.y = -0.55
		_pivot.add_child(r)
		_blob(Vector3(1.35, 0, 1.7), Vector2(1.4, 2.3), -0.55, 0.5)
	elif who == "rickshaw":
		var paint := _look("paint")
		var art := _look("art")
		var r := RealRickshaw.make(Color(str(paint.get("hood", Look.YELLOW.to_html(false)))), Color(str(paint.get("body", Look.MAGENTA.to_html(false)))), int(art.get("style", 0)))
		r.position = Vector3(1.35, 0, 1.7)
		r.rotation.y = -0.55
		_pivot.add_child(r)
		_blob(Vector3(1.35, 0, 1.7), Vector2(1.4, 2.3), -0.55, 0.7)
	# Life size and in the middle: the camera comes close to see his face.
	_dist = 3.7
	_look_y = 0.82
	_hero.position = Vector3(0.12, 0, -0.2)
	_hero.rotation.y = 0.2
	_pivot.add_child(_hero)
	_blob(_hero.position + Vector3(0, 0, 0.02), Vector2(0.75, 0.5), 0.2, 0.85)


## Their picture standing in the stage: always turned to the camera, as
## drawn (no light on it, so the colours are the picture's own), its feet on
## the ground at the node's origin, so it breathes and hops from the feet.
func _picture_hero(tex: Texture2D, tall: float) -> Node3D:
	var hero := Node3D.new()
	hero.name = "Picture"
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = tall / float(tex.get_height())
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position.y = tall / 2.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if night:
		s.modulate = Color(0.62, 0.66, 0.82)
	hero.add_child(s)
	return hero


## A soft dark patch on the ground where something stands, so it sits on
## the street instead of floating over it.
func _blob(at: Vector3, size: Vector2, yaw: float, strength: float) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, strength))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.45, Color(0, 0, 0, strength * 0.55))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	m.render_priority = 1
	var q := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = size
	q.mesh = quad
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = at + Vector3(0, 0.006, 0)
	q.rotation.y = yaw
	_pivot.add_child(q)


func _real_ground() -> void:
	var g := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14, 14)
	g.mesh = plane
	var m := ShaderMaterial.new()
	m.shader = _ground_shader()
	m.set_shader_parameter("tex", City._texture(City._photo("asphalt")))
	g.material_override = m
	g.position.y = 0.002
	_vp.add_child(g)


static func _ground_shader() -> Shader:
	var sh := Shader.new()
	sh.code = GROUND_CODE
	return sh


## Light for a real-looking person. By day it comes from the street photo
## itself (the sky all round, the sun where the photo has it); by night, or
## without the photo, from a soft made-up sky. A warm sun with soft shadows,
## and a cool light from behind that draws their edge out. Filmic tones,
## a little less colour, so skin and cloth do not burn out.
func _real_light() -> void:
	var sky := Sky.new()
	var photo := _backdrop()
	var env := Environment.new()
	if photo != null:
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = photo
		pano.energy_multiplier = 0.95
		sky.sky_material = pano
		env.background_mode = Environment.BG_SKY
		env.sky_rotation = Vector3(0, BACKDROP_TURN, 0)
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color("1B2A4A") if night else Color("6F9BD1")
		sky_mat.sky_horizon_color = Color("4A4E68") if night else Color("E9D9C2")
		sky_mat.ground_bottom_color = Color("1A1A1E") if night else Color("5A4A3C")
		sky_mat.ground_horizon_color = Color("3A3A44") if night else Color("C9B79F")
		sky_mat.sun_angle_max = 30.0
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_CLEAR_COLOR
	env.sky = sky
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.04
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45 if night else 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -150, 0)
	sun.light_energy = 0.4 if night else 1.5
	sun.light_color = Color("AFC2FF") if night else Color("FFE6C7")
	sun.shadow_enabled = Graphics.level() != "low"
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 12.0
	_vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 35, 0)
	rim.light_energy = 0.35 if night else 0.75
	rim.light_color = Color("BFD4FF")
	_vp.add_child(rim)
	if night:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(1.6, 3.0, -1.6)
		lamp.omni_range = 9.0
		lamp.light_energy = 2.2
		lamp.light_color = Color("FFC46B")
		_vp.add_child(lamp)


## Steam rising from Monir's kettle.
func _steam() -> void:
	var p := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.04
	ball.height = 0.08
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	ball.material = m
	p.mesh = ball
	p.amount = 14
	p.lifetime = 1.6
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 0.35, 0)
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.3
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.0)])
	p.color_ramp = fade
	var arm: Node3D = _hero.get_meta("arm_r")
	p.position = Vector3(0, -0.45, -0.2)
	arm.add_child(p)
