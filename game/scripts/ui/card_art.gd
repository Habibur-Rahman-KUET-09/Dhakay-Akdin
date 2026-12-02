## The album's cards as pictures: a real photograph of each place, food,
## ride or festival (game/cards/<id>.jpg, from Wikimedia Commons:
## tool/fetch_cards.py; who took each in SOURCES.json, shown in the
## settings' credits). A card without one shows its set's icon as before.
extends RefCounted


static func photo(id: String) -> Texture2D:
	var path := "res://cards/%s.jpg" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Every photograph's source: {card: {title, page, author, license}}.
static func sources() -> Dictionary:
	var path := "res://cards/SOURCES.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## The photograph filling a box `size` (cut to fit, rounded by a panel
## round it), or null when the card has none.
static func picture(id: String, size: Vector2) -> Control:
	var tex := photo(id)
	if tex == null:
		return null
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.custom_minimum_size = size
	r.clip_contents = true
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
