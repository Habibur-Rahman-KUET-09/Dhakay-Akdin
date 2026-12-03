## The real-looking people made from photos (tool/characters, the
## "characters" workflow), by who they play. Someone without a model here
## stays a cartoon hero (heroes.gd).
extends RefCounted

const Person = preload("res://scripts/world/person.gd")

const FILES := {"rickshaw": "rahim_toon", "tea": "monir_toon", "fuchka": "julekha_toon", "bus": "babu_toon",
		"hawker": "kashem_toon", "boat": "haripada_toon", "delivery": "ratul_toon"}
## What each does now and then (person.gd gesture): Kashem holds his
## basket in his right hand, so only nods.
const GESTURES := {"rickshaw": "nod", "tea": "thumb", "fuchka": "wave", "bus": "call", "hawker": "nod", "boat": "row", "delivery": "wave"}
## Made from a cartoon turnaround rather than photos: they stand on the
## cartoon stage with the cartoon things, not on the street photo.
const TOON := ["rickshaw", "tea", "fuchka", "bus", "hawker", "boat", "delivery"]
## How far their arms come down from the model's A-pose when standing.
## Little (Kashem none: his arms hold the basket as made): further, the
## arm goes in through the sleeve and the shirt's
## side (the AI's shape is one skin) and shows as torn cloth.
const ARMS_DOWN := {"rickshaw": 0.12, "tea": 0.12, "fuchka": 0.12, "bus": 0.12, "hawker": 0.0, "boat": 0.12, "delivery": 0.12}


## A thing made from a cartoon turnaround (people/<name>.glb, no rig),
## standing on y = 0 and facing -Z like the people; null if there is none.
static func thing(name: String) -> Node3D:
	var at := "res://people/%s.glb" % name
	if not ResourceLoader.exists(at):
		return null
	var model := (load(at) as PackedScene).instantiate() as Node3D
	var holder := Node3D.new()
	holder.name = name
	# glTF things face +Z; the game's face -Z.
	model.rotation.y = PI
	holder.add_child(model)
	return holder


## The side characters (game/people/crowd/<name>.glb, made like the cast
## from their pictures, lighter): who can stand for a rider of each kind.
const CROWD := {
	"woman": ["p_saree", "p_hijab", "p_borka"],
	"woman_elder": ["p_grandma"],
	"woman_student": ["p_schoolgirl", "p_hijab"],
	"elder": ["p_elder"],
	"student": ["p_student", "p_kid"],
	"man": ["p_office", "p_worker", "p_trader", "p_man"],
}


## Everyone from the street (not the police, Ostad or the checker).
const STREET := ["p_office", "p_student", "p_saree", "p_worker", "p_hijab", "p_trader", "p_schoolgirl",
		"p_man", "p_borka", "p_kid"]


## A side character to put in a seat or the aisle, or null when the game
## has none of that kind (the old figures stand in).
static func crowd(kind: String, id: int) -> Node3D:
	var names: Array = CROWD.get(kind, CROWD.man).filter(func(n): return ResourceLoader.exists("res://people/crowd/%s.glb" % n))
	if names.is_empty():
		return null
	return crowd_named(str(names[id % names.size()]))


## The side character called `name` ("p_driver"…), or null.
static func crowd_named(name: String) -> Node3D:
	var at := "res://people/crowd/%s.glb" % name
	if not ResourceLoader.exists(at):
		return null
	var p := Person.new()
	p.name = name
	p.setup(load(at) as PackedScene, "wave")
	if not p.has_rig():
		p.free()
		return null
	# Many at once: no shadows of their own; standing at rest until put
	# otherwise (sit).
	for m in p.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.call("stand")
	p.lively = true
	return p


## Anyone from the street (not the uniformed ones), by a number that picks
## who; `elder` for the old ones. Null when the game has none of them.
static func crowd_street(id: int, elder := false) -> Node3D:
	var pool: Array = ["p_elder", "p_grandma"] if elder else STREET
	var names: Array = pool.filter(func(n): return ResourceLoader.exists("res://people/crowd/%s.glb" % n))
	if names.is_empty():
		return null
	return crowd_named(str(names[absi(id) % names.size()]))


## The picture each one was drawn from (a cut-out front view, game/people/
## pictures), shown on the home page as it is: and how tall they stand.
const PICTURES := {"rickshaw": "rahim", "tea": "monir", "fuchka": "julekha", "bus": "babu", "hawker": "kashem",
		"boat": "haripada", "delivery": "ratul"}
const TALL := {"rickshaw": 1.68, "tea": 1.66, "fuchka": 1.56, "bus": 1.7, "hawker": 1.66, "boat": 1.64, "delivery": 1.72}


static func picture(who: String) -> Texture2D:
	var at := "res://people/pictures/%s.png" % PICTURES.get(who, "")
	if not PICTURES.has(who) or not ResourceLoader.exists(at):
		return null
	return load(at) as Texture2D


static func toon(who: String) -> bool:
	return who in TOON


static func path(who: String) -> String:
	return "res://people/%s.glb" % FILES.get(who, "")


static func has(who: String) -> bool:
	return FILES.has(who) and ResourceLoader.exists(path(who))


## The person, facing -Z, standing on y = 0; null if there is none.
static func make(who: String) -> Node3D:
	if not has(who):
		return null
	var scene := load(path(who)) as PackedScene
	if scene == null:
		return null
	var p := Person.new()
	p.name = "Person"
	p.arms_down = float(ARMS_DOWN.get(who, 0.0))
	return p.setup(scene, str(GESTURES.get(who, "wave")))
