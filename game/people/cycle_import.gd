## Run by Godot when it imports the drawn delivery cycle
## (people/delivery_cycle_toon.glb, set in its .import file): cuts its
## wheels out (world/toon_cycle.gd) once, here, so they turn in the game.
@tool
extends EditorScenePostImport

const ToonCycle = preload("res://scripts/world/toon_cycle.gd")


func _post_import(scene: Node) -> Object:
	print("cycle_import: %d wheels cut out" % ToonCycle.cut(scene))
	return scene
