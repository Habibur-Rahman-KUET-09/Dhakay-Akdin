## Ratul's delivery cycle as drawn in its pictures (people/delivery_cycle_toon.glb),
## ready to ride: its two wheels cut out of the one AI-made mesh at import
## (people/cycle_import.gd) so they turn, and the same metas as
## Models.player_bicycle ("wheels", "body", "colours", "cyclist") with
## where Ratul sits, pedals and holds on, measured on this model. Its own
## paint is kept ("real"). Faces -Z; floor at y = 0.
extends RefCounted

const ToonRickshaw = preload("res://scripts/world/toon_rickshaw.gd")

const NAME := "delivery_cycle_toon"
## The wheels in the model's own coordinates (front towards +Z).
const WHEELS := [
	{"at": Vector3(-0.02, 0.34, 0.41), "x": Vector2(-0.1, 0.06), "r": 0.35},
	{"at": Vector3(-0.02, 0.34, -0.41), "x": Vector2(-0.1, 0.06), "r": 0.35},
]
## Measured on the model, in the game's coordinates (front -Z).
const SADDLE := Vector3(0, 0.9, 0.15)
const CRANK := Vector3(0, 0.32, 0.02)
const GRIP := Vector3(0.29, 1.12, -0.12)


static func has() -> bool:
	return ResourceLoader.exists("res://people/%s.glb" % NAME)


## At import: the body and the wheels apart.
static func cut(scene: Node) -> int:
	return ToonRickshaw.cut_wheels(scene, WHEELS)


## The cycle, or null when the game has no such model or an old import.
static func make(box: Color, frame: Color) -> Node3D:
	if not has():
		return null
	var model := (load("res://people/%s.glb" % NAME) as PackedScene).instantiate() as Node3D
	var body_mi := model.find_child("Body", true, false) as MeshInstance3D
	if body_mi == null or model.find_child("Wheel0", true, false) == null:
		model.free()
		return null
	var root := Node3D.new()
	root.name = "Bicycle"
	var turn := Basis(Vector3.UP, PI)
	model.transform = Transform3D(turn, Vector3.ZERO)
	root.add_child(model)
	var wheels: Array[Node3D] = []
	for i in WHEELS.size():
		var pivot := model.find_child("Wheel%d" % i, true, false) as Node3D
		if pivot == null:
			continue
		var at: Vector3 = WHEELS[i].at
		pivot.get_parent().remove_child(pivot)
		pivot.owner = null
		for c in pivot.get_children():
			c.owner = null
		pivot.transform = Transform3D(Basis.IDENTITY, turn * at)
		for c in pivot.get_children():
			(c as Node3D).transform = Transform3D(turn, Vector3.ZERO)
		root.add_child(pivot)
		wheels.append(pivot)
	# No drawn rider: Ratul himself rides. An empty one for the scene.
	var cyclist := MeshInstance3D.new()
	cyclist.name = "Cyclist"
	cyclist.visible = false
	root.add_child(cyclist)
	root.set_meta("cyclist", cyclist)
	root.set_meta("wheels", wheels)
	root.set_meta("body", body_mi)
	root.set_meta("colours", [box, frame])
	root.set_meta("real", true)
	root.set_meta("toon", true)
	root.set_meta("saddle", SADDLE)
	root.set_meta("crank", CRANK)
	root.set_meta("grip", GRIP)
	return root
