## The real-looking people made from photos (tool/characters, the
## "characters" workflow), by who they play. Someone without a model here
## stays a cartoon hero (heroes.gd).
extends RefCounted

const Person = preload("res://scripts/world/person.gd")

const FILES := {"rickshaw": "rahim_toon"}
const GESTURES := {"rickshaw": "nod"}
## Made from a cartoon turnaround rather than photos: they stand on the
## cartoon stage with the cartoon rickshaw, not on the street photo.
const TOON := ["rickshaw"]
## How far their arms come down from the model's A-pose when standing.
const ARMS_DOWN := {"rickshaw": 0.3}


static func path(who: String) -> String:
	return "res://people/%s.glb" % FILES.get(who, "")


static func toon(who: String) -> bool:
	return who in TOON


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
