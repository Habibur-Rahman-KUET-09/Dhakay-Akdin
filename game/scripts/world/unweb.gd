## Frees a photo person's arms from their sides. The AI shapes them with
## the arms hanging against the body, joined to the shirt and the lungi by
## a skin of faces whose corners follow partly the arm and partly the body:
## when the arm lifts, that skin stretches into a sheet ("flesh coming
## out"). Here, below the shoulder, each corner is given wholly to the arm
## (if it lies within the arm's thickness of its bones) or wholly to the
## body, and the faces left joining the two are taken out, so the arm moves
## clear. The shoulder itself keeps its smooth blend.
extends RefCounted

const ARM_PARTS := ["upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"]
## How thick the arm is round its bones: upper arm, forearm, hand.
const RADIUS := [0.08, 0.06, 0.06]
## How far below the shoulder joint the arm is freed.
const BELOW_SHOULDER := 0.07

## The freed mesh for each model, made once.
static var _made := {}


## Gives mi a freed copy of its mesh. Returns how many faces went. Done
## when the model is imported (people/people_import.gd, with levels of
## detail), so in the game only an old import needs it.
static func free_arms(mi: MeshInstance3D, skel: Skeleton3D, with_lods := false) -> int:
	var src := mi.mesh as ArrayMesh
	if src == null or mi.skin == null or src.has_meta("arms_freed"):
		return 0
	var key := src.resource_path + str(src.get_rid().get_id())
	if _made.has(key):
		mi.mesh = _made[key][0]
		return _made[key][1]
	# The arm's bones, from the skeleton's rest, in the mesh's space.
	# (The mesh hangs under the skeleton: works before either is in the tree.)
	var to_mesh := Transform3D()
	var up: Node = mi
	while up != null and up != skel:
		if up is Node3D:
			to_mesh = (up as Node3D).transform * to_mesh
		up = up.get_parent()
	to_mesh = to_mesh.affine_inverse()
	var arms := {}
	for side in ["l", "r"]:
		var pts: Array[Vector3] = []
		for b in ["upperarm_", "lowerarm_", "hand_"]:
			var i := skel.find_bone(b + side)
			if i < 0:
				return 0
			pts.append(to_mesh * skel.get_bone_global_rest(i).origin)
		pts.append(pts[2] + (pts[2] - pts[1]).normalized() * 0.1)
		arms[side] = pts
	# Which skin binds are arm bones, and of which side.
	var bind_side := {}
	for j in mi.skin.get_bind_count():
		var n := String(mi.skin.get_bind_name(j))
		if n == "":
			var bi := mi.skin.get_bind_bone(j)
			n = skel.get_bone_name(bi) if bi >= 0 else ""
		for part in ARM_PARTS:
			if n.begins_with(part) and (n.ends_with("_l") or n.ends_with("_r")):
				bind_side[j] = n.right(1)
	var body_bind := -1
	for j in mi.skin.get_bind_count():
		if String(mi.skin.get_bind_name(j)) == "spine_03":
			body_bind = j
	var upper_bind := {}
	for j in mi.skin.get_bind_count():
		for side in ["l", "r"]:
			if String(mi.skin.get_bind_name(j)) == "upperarm_" + side:
				upper_bind[side] = j
	if upper_bind.size() < 2:
		return 0
	var im := ImporterMesh.new()
	var cut := 0
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var per := bones.size() / maxi(1, verts.size())
		# 1 on the arm, 0 on the body; and whether below the shoulder.
		var on_arm := PackedInt32Array()
		on_arm.resize(verts.size())
		var below := PackedByteArray()
		below.resize(verts.size())
		for v in verts.size():
			var share := {"l": 0.0, "r": 0.0}
			for k in per:
				var j := bones[v * per + k]
				if bind_side.has(j):
					share[bind_side[j]] += weights[v * per + k]
			var side := "l" if share["l"] >= share["r"] else "r"
			var p := verts[v]
			var arm: Array = arms[side]
			var mine_share: float = share[side]
			var keep_arm: bool = mine_share > 0.5
			var sleeve_side := "r" if signf(p.x) == signf((arms["r"][0] as Vector3).x) else "l"
			var sa: Array = arms[sleeve_side]
			var in_sleeve: bool = p.y > (sa[1] as Vector3).y - 0.04 and absf(p.x) > absf((sa[0] as Vector3).x) - 0.015
			if p.y > (arm[0] as Vector3).y - BELOW_SHOULDER or (mine_share < 0.02 and not in_sleeve):
				on_arm[v] = 1 if keep_arm else 0
				continue
			below[v] = 1
			keep_arm = keep_arm or (mine_share > 0.08 and _within(p, arm))
			# The sleeve: the AI's shirt hangs round the upper arm, but its
			# weights came from the body. Out beyond the chest's side, from
			# the elbow up, it goes with the upper arm.
			var sleeve: bool = in_sleeve and not keep_arm
			if sleeve:
				side = sleeve_side
				keep_arm = true
			on_arm[v] = 1 if keep_arm else 0
			if sleeve:
				bones[v * per] = upper_bind[side]
				weights[v * per] = 1.0
				for k in range(1, per):
					weights[v * per + k] = 0.0
				continue
			# Wholly one or the other.
			var total := 0.0
			for k in per:
				var j := bones[v * per + k]
				var mine: bool = str(bind_side.get(j, "")) == side
				if mine != keep_arm:
					weights[v * per + k] = 0.0
				total += weights[v * per + k]
			if total <= 0.0:
				# Nothing of the body left on it: the chest holds it.
				bones[v * per] = body_bind if body_bind >= 0 else bones[v * per]
				weights[v * per] = 1.0
				for k in range(1, per):
					weights[v * per + k] = 0.0
			else:
				for k in per:
					weights[v * per + k] /= total
		# Faces joining an arm corner to a body corner go.
		var kept := PackedInt32Array()
		for t in range(0, index.size(), 3):
			var x := on_arm[index[t]]
			var y := on_arm[index[t + 1]]
			var z := on_arm[index[t + 2]]
			var low := below[index[t]] + below[index[t + 1]] + below[index[t + 2]]
			if low > 0 and not (x == y and y == z):
				cut += 1
				continue
			kept.append(index[t])
			kept.append(index[t + 1])
			kept.append(index[t + 2])
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		a[Mesh.ARRAY_INDEX] = kept
		var mat := src.surface_get_material(s)
		if mat is BaseMaterial3D:
			# The cut edges show their inside, not a hole.
			mat = mat.duplicate()
			(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mat, src.surface_get_name(s))
	if with_lods:
		im.generate_lods(25.0, 60.0, [])
	var out := im.get_mesh()
	out.set_meta("arms_freed", true)
	_made[key] = [out, cut]
	mi.mesh = out
	return cut


## Whether p lies within the arm's thickness of its bones.
static func _within(p: Vector3, arm: Array) -> bool:
	for i in 3:
		var a: Vector3 = arm[i]
		var b: Vector3 = arm[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if p.distance_to(a + ab * t) < RADIUS[i]:
			return true
	return false
