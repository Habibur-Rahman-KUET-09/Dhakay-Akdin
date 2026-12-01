## Run by Godot when it imports the cartoon rickshaw (people/rickshaw_toon.glb,
## set in its .import file): cuts its wheels out of the one AI-made mesh
## (world/toon_rickshaw.gd) once, here, so they can turn in the game.
@tool
extends EditorScenePostImport

const ToonRickshaw = preload("res://scripts/world/toon_rickshaw.gd")


func _post_import(scene: Node) -> Object:
	print("rickshaw_import: %d wheels cut out" % ToonRickshaw.cut(scene))
	return scene
