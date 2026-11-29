## Run by Godot when it imports a photo person (people/*.glb, set in the
## .import file): frees the arms from the sides (world/unweb.gd) once,
## here, with levels of detail, so the phone need not.
@tool
extends EditorScenePostImport

const Unweb = preload("res://scripts/world/unweb.gd")


func _post_import(scene: Node) -> Object:
	var skel := _find(scene, "Skeleton3D") as Skeleton3D
	if skel == null:
		return scene
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var cut := Unweb.free_arms(mi, skel, true)
		print("people_import: %s: %d faces between the arms and the body taken out" % [mi.name, cut])
	return scene


static func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null
