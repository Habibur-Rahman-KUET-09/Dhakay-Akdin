## A stop's own street, from a real photograph (game/stops/<id>.jpg, from
## Wikimedia Commons: tool/fetch_stops.py; authors in SOURCES.json): a big
## picture standing far up the road, fading in while the bus is at that
## stop and out as it leaves, so Farmgate looks like Farmgate.
extends MeshInstance3D

const WIDTH := 40.0

var _mat := StandardMaterial3D.new()
var _alpha := 0.0
var _id := ""


func _init() -> void:
	name = "StopView"
	var q := QuadMesh.new()
	q.size = Vector2(WIDTH, WIDTH / 2.0)
	mesh = q
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.disable_fog = true
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mat.albedo_color = Color(1, 1, 1, 0)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Who took stop `id`'s photograph, and its licence ("" if none).
static func credit(id: String) -> String:
	var c: Dictionary = sources().get(id, {})
	return "" if c.is_empty() else "%s · %s" % [str(c.get("author", "")), str(c.get("license", ""))]


## Every photograph's source: {stop: {title, page, author, license}}.
static func sources() -> Dictionary:
	var path := "res://stops/SOURCES.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## The photograph of stop `id`, or null when the game has none.
static func photo(id: String) -> Texture2D:
	var path := "res://stops/%s.jpg" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Each frame: `id`'s picture shown (at) or not, fading over a second or so.
func show_stop(id: String, at: bool, dt: float) -> void:
	if at and id != _id:
		var tex := photo(id)
		if tex != null and _alpha < 0.05:
			_mat.albedo_texture = tex
			_id = id
	var want := 1.0 if at and id == _id and _mat.albedo_texture != null else 0.0
	_alpha = move_toward(_alpha, want, dt * 1.4)
	_mat.albedo_color.a = _alpha
	visible = _alpha > 0.01
