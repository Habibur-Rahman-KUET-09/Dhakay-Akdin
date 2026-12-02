## How loud the music, the voices and the street (everything else: horns,
## bells, rain, coins…) are, each on its own (the settings' sliders), kept
## in the settings file. Three buses under Master: "Music", "Voice" and
## "Street"; every sound player added anywhere goes to "Street" unless it
## asks for another (music.gd and voice.gd do), so the many places that
## make a sound need not know about it.
extends RefCounted

const SETTINGS := "user://settings.cfg"
const BUSES := ["Music", "Voice", "Street"]
const KEYS := {"Music": "music_volume", "Voice": "voice_volume", "Street": "street_volume"}

static var _ready_done := false


## Once, at the start: the buses, the levels, and new players to Street.
static func setup(tree: SceneTree) -> void:
	if _ready_done:
		return
	_ready_done = true
	for name in BUSES:
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, name)
			AudioServer.set_bus_send(i, "Master")
	apply()
	tree.node_added.connect(_to_street)


static func _to_street(n: Node) -> void:
	if (n is AudioStreamPlayer or n is AudioStreamPlayer2D or n is AudioStreamPlayer3D) and str(n.bus) == "Master":
		n.bus = "Street"


## 0..1 for "Music", "Voice" or "Street".
static func level(bus: String) -> float:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		return clampf(float(c.get_value("sound", KEYS[bus], 1.0)), 0.0, 1.0)
	return 1.0


static func save_level(bus: String, value: float) -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS)
	c.set_value("sound", KEYS[bus], clampf(value, 0.0, 1.0))
	c.save(SETTINGS)
	apply()


static func apply() -> void:
	for name in BUSES:
		var i := AudioServer.get_bus_index(name)
		if i < 0:
			continue
		var v := level(name)
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
