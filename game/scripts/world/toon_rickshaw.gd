## Rahim's rickshaw as drawn in its pictures (game/people/rickshaw_toon.glb,
## made by the characters workflow), ready to ride: its three wheels are
## cut out of the one AI-made mesh so they can turn, and it carries the
## same metas as Models.player_rickshaw ("wheels", "body", "rider",
## "colours") plus where Rahim sits, pedals and holds on, where the
## passenger sits and where the plate goes, measured on this model. Its
## own paint (from the picture) is kept: "real" says not to repaint it.
## Faces -Z like the others; floor at y = 0.
extends RefCounted

const NAME := "rickshaw_toon"
## Wider than the AI made it (its wheels stay round: only X).
const WIDEN := 1.2
## The wheels in the model's own coordinates (front towards +Z): the
## middle of each (fitted to the lower half of its tyre), how far round
## the axle the turning part reaches (spokes and rim: the plain tyre
## round them may stay), and the band of X they take.
const WHEELS := [
	{"at": Vector3(-0.385, 0.355, -0.517), "x": Vector2(-0.45, -0.325), "r": 0.31},
	{"at": Vector3(0.385, 0.355, -0.517), "x": Vector2(0.325, 0.45), "r": 0.31},
	{"at": Vector3(0.0, 0.3, 0.639), "x": Vector2(-0.035, 0.035), "r": 0.235},
]
const WHEEL_R := 0.355
## Measured on the model, in the game's coordinates (front -Z, widened).
const SADDLE := Vector3(0, 1.1, -0.03)
const CRANK := Vector3(0, 0.4, -0.12)
const GRIP := Vector3(0.38, 1.14, -0.53)
const CUSHION := Vector3(0, 0.97, 0.5)
const PLATE := Vector3(0, 0.78, 0.94)

static func has() -> bool:
	return ResourceLoader.exists("res://people/%s.glb" % NAME)


## The rickshaw, its wheels apart (cut when the model was imported:
## people/rickshaw_import.gd), or null when the game has no such model or
## an old import of it.
static func make(hood: Color, body: Color) -> Node3D:
	if not has():
		return null
	var model := (load("res://people/%s.glb" % NAME) as PackedScene).instantiate() as Node3D
	var body_mi := model.find_child("Body", true, false) as MeshInstance3D
	if body_mi == null or model.find_child("Wheel0", true, false) == null:
		model.free()
		return null
	var root := Node3D.new()
	root.name = "Rickshaw"
	# The model faces +Z; turned round (X and Z change sign) and widened.
	var turn := Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(WIDEN, 1, 1))
	model.transform = Transform3D(turn, Vector3.ZERO)
	root.add_child(model)
	# Each wheel hangs from the rickshaw itself, at its axle, so turning
	# it about X (as the scene does) spins it the way it rolls.
	var wheels: Array[Node3D] = []
	for i in WHEELS.size():
		var pivot := model.find_child("Wheel%d" % i, true, false) as Node3D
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
	# The scene paints and hides "rider": here there is no drawn rider
	# (Rahim himself rides), so an empty one.
	var rider := MeshInstance3D.new()
	rider.name = "Rider"
	rider.visible = false
	root.add_child(rider)
	root.set_meta("rider", rider)
	root.set_meta("wheels", wheels)
	root.set_meta("body", body_mi)
	root.set_meta("colours", [hood, body])
	root.set_meta("real", true)
	root.set_meta("toon", true)
	root.set_meta("saddle", SADDLE)
	root.set_meta("crank", CRANK)
	root.set_meta("grip", GRIP)
	root.set_meta("cushion", CUSHION)
	root.set_meta("plate", PLATE)
	return root


## At import: the model's one mesh cut in four, the body ("Body") and each
## wheel ("Wheel0".."Wheel2", a node at the wheel's middle holding its
## mesh), in the model's own coordinates. Returns how many wheels.
static func cut(scene: Node) -> int:
	return cut_wheels(scene, WHEELS)


## The same for any drawn thing with wheels (`wheels` as WHEELS), the
## drawn cycle too (toon_cycle.gd).
static func cut_wheels(scene: Node, wheels: Array) -> int:
	var found := scene.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		return 0
	var mi := found[0] as MeshInstance3D
	var src := mi.mesh
	if src == null or src.get_surface_count() == 0:
		return 0
	var a := src.surface_get_arrays(0)
	var mat := src.surface_get_material(0)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index = PackedInt32Array(range(verts.size()))
	# Which wheel each corner lies in (-1: none).
	var part := PackedInt32Array()
	part.resize(verts.size())
	for v in verts.size():
		part[v] = _wheel_of(verts[v], wheels)
	var tris: Array = [[]]
	for i in wheels.size():
		tris.append([])
	for t in range(0, index.size(), 3):
		var p0 := part[index[t]]
		var whole := p0 >= 0 and part[index[t + 1]] == p0 and part[index[t + 2]] == p0
		var into: Array = tris[p0 + 1] if whole else tris[0]
		into.append(index[t])
		into.append(index[t + 1])
		into.append(index[t + 2])
	mi.mesh = _mesh(a, tris[0], Vector3.ZERO, mat)
	mi.name = "Body"
	var n := 0
	for i in wheels.size():
		if tris[i + 1].is_empty():
			continue
		var pivot := Node3D.new()
		pivot.name = "Wheel%d" % i
		pivot.transform = mi.transform * Transform3D(Basis.IDENTITY, wheels[i].at)
		var w := MeshInstance3D.new()
		w.name = "Mesh"
		w.mesh = _mesh(a, tris[i + 1], wheels[i].at, mat)
		pivot.add_child(w)
		mi.get_parent().add_child(pivot)
		pivot.owner = scene
		w.owner = scene
		n += 1
	return n


static func _wheel_of(p: Vector3, wheels: Array) -> int:
	for i in wheels.size():
		var w: Dictionary = wheels[i]
		var band: Vector2 = w.x
		if p.x < band.x or p.x > band.y:
			continue
		var at: Vector3 = w.at
		if Vector2(p.y - at.y, p.z - at.z).length() <= float(w.get("r", WHEEL_R)):
			return i
	return -1


## The triangles listed, as their own mesh, moved so `origin` is at 0.
static func _mesh(a: Array, tri: Array, origin: Vector3, mat: Material) -> ArrayMesh:
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var remap := {}
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var keep := PackedInt32Array()
	var index := PackedInt32Array()
	for i in tri:
		if not remap.has(i):
			remap[i] = keep.size()
			keep.append(i)
		index.append(remap[i])
	var v2 := PackedVector3Array()
	v2.resize(keep.size())
	for k in keep.size():
		v2[k] = verts[keep[k]] - origin
	out[Mesh.ARRAY_VERTEX] = v2
	if a[Mesh.ARRAY_NORMAL] != null:
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var n2 := PackedVector3Array()
		n2.resize(keep.size())
		for k in keep.size():
			n2[k] = n[keep[k]]
		out[Mesh.ARRAY_NORMAL] = n2
	if a[Mesh.ARRAY_TANGENT] != null:
		var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var t2 := PackedFloat32Array()
		t2.resize(keep.size() * 4)
		for k in keep.size():
			for c in 4:
				t2[k * 4 + c] = t[keep[k] * 4 + c]
		out[Mesh.ARRAY_TANGENT] = t2
	if a[Mesh.ARRAY_TEX_UV] != null:
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var uv2 := PackedVector2Array()
		uv2.resize(keep.size())
		for k in keep.size():
			uv2[k] = uv[keep[k]]
		out[Mesh.ARRAY_TEX_UV] = uv2
	out[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	if index.is_empty():
		return m
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	m.surface_set_material(0, mat)
	return m
