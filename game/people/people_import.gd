## Run by Godot when it imports a person (people/*.glb, set in the .import
## file). It used to cut the arms free here (world/unweb.gd): no longer.
@tool
extends EditorScenePostImport


func _post_import(scene: Node) -> Object:
	# Nothing is cut any more: the faces it took out between the arms and
	# the body left holes at every sleeve and armpit ("cut hands"). The
	# characters workflow already gives each corner to the arm or the body
	# (photo_fit.arm_tubes, split_arms) and, for those whose arms reach
	# far, takes out the webs below the elbows (cut_webs).
	return scene


static func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null
