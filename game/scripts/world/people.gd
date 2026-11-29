## The real-looking people made from photos (tool/characters, the
## "characters" workflow), by who they play. Someone without a model here
## stays a cartoon hero (heroes.gd).
extends RefCounted

const Person = preload("res://scripts/world/person.gd")

const FILES := {"rickshaw": "rahim_toon", "tea": "monir_toon", "fuchka": "julekha_toon", "bus": "babu_toon",
		"hawker": "kashem_toon", "boat": "haripada_toon"}
## What each does now and then (person.gd gesture): Kashem holds his
## basket in his right hand, so only nods.
const GESTURES := {"rickshaw": "nod", "tea": "thumb", "fuchka": "wave", "bus": "call", "hawker": "nod", "boat": "row"}
## Made from a cartoon turnaround rather than photos: they stand on the
## cartoon stage with the cartoon things, not on the street photo.
const TOON := ["rickshaw", "tea", "fuchka", "bus", "hawker", "boat"]
## How far their arms come down from the model's A-pose when standing.
const ARMS_DOWN := {"rickshaw": 0.3, "tea": 0.35, "fuchka": 0.3, "bus": 0.3, "hawker": 0.1, "boat": 0.3}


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
