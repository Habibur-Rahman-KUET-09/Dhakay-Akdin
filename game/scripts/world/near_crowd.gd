## The people waiting at shop fronts (clutter.gd) near the camera, made
## like the cast (people/crowd): the many far ones stay one cheap
## multimesh, the near ones a few at a time are the real thing, so no
## blocky figure stands beside the stall or the rickshaw.
extends Node

const People = preload("res://scripts/world/people.gd")

## How near, and how many at most (the nearest).
var radius := 26.0
var most := 12
## Nearer than this (inside a stall's own space) nobody stands at all.
var clear := 0.0
## What they are near (the stall, the rickshaw).
var follow: Node3D

var _clutter: Node3D
var _multi: MultiMesh
var _spots: Array = []
var _shown := {}
var _wait := 0.0


## Takes over the waiting people of `clutter` around `near`.
static func attach(clutter: Node3D, near: Node3D, r := 26.0, n := 12, keep_clear := 0.0) -> Node:
	var me = load("res://scripts/world/near_crowd.gd").new()
	me.name = "NearCrowd"
	me.follow = near
	me.radius = r
	me.most = n
	me.clear = keep_clear
	me._clutter = clutter
	if clutter.has_meta("people"):
		me._multi = (clutter.get_meta("people") as MultiMeshInstance3D).multimesh
		me._spots = clutter.get_meta("people_spots")
	clutter.add_child(me)
	return me


func _process(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or follow == null or _multi == null or not is_instance_valid(follow):
		return
	_wait = 0.4
	refresh()


## Swaps the near ones in (and the ones left behind back out).
func refresh() -> void:
	var at := _clutter.to_local(follow.global_position)
	var near: Array = []
	for i in _spots.size():
		var d := ((_spots[i] as Transform3D).origin - at).length()
		if d < clear:
			var gone: Transform3D = _spots[i]
			gone.basis = Basis.from_scale(Vector3.ONE * 0.001)
			_multi.set_instance_transform(i, gone)
		elif d < radius:
			near.append([d, i])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var want := {}
	for k in mini(most, near.size()):
		want[near[k][1]] = true
	for i in _shown.keys():
		if not want.has(i):
			(_shown[i] as Node3D).queue_free()
			_shown.erase(i)
			_multi.set_instance_transform(i, _spots[i])
	for i in want:
		if _shown.has(i):
			continue
		var made: Node3D = People.crowd_street(int(i) * 13 + 7, int(i) % 6 == 0)
		if made == null:
			return
		made.transform = _spots[i]
		_clutter.add_child(made)
		_shown[i] = made
		# Out of the multimesh while the real one stands there.
		var gone: Transform3D = _spots[i]
		gone.basis = Basis.from_scale(Vector3.ONE * 0.001)
		_multi.set_instance_transform(i, gone)
