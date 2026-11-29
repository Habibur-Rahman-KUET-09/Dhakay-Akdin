## Rahim Chacha's rickshaw as it really looks, to go with the real-looking
## Rahim (people.gd): round steel tubes, a leather saddle on springs, wire
## wheels with 32 spokes, a pleated rexine hood sagging between its bows,
## a tufted vinyl seat with piping, a plank footboard, a chain, tassels
## along the hood's front, and the same painted art as the cartoon one
## (models.gd _art, _hood_side). Each stuff is its own material (glossy
## paint, chrome, dark steel, rubber, rexine, vinyl, wood), the colours
## worked out here rather than by the traffic shader.
##
## The same layout and metas as Models.player_rickshaw ("body", "wheels",
## "rider", "colours"), facing -Z, so the street and the home stage treat
## it alike; meta "real" tells them not to repaint it.
extends RefCounted

const Models = preload("res://scripts/world/models.gd")
const Graphics = preload("res://scripts/ui/graphics.gd")

## The bright colours of rickshaw art, for the decoration codes.
const DECO := [Color("C62828"), Color("F6B800"), Color("2E9E6B"), Color("1E6FB0"), Color("E91E63"), Color("F4F1E8"), Color("7B1FA2"), Color("FF6F00")]
const STEEL := Color("2A2C30")
const CHROME := Color("D9DCE0")
const RUBBER := Color("161616")
const LEATHER := Color("3A2418")
const PLANK := Color("8A5B33")
const VINYL := Color("1F4E9C")
const HC := Vector3(0, 1.1, 0.62)
const HOOD_R := 0.6
const HOOD_W := 0.56
const BOWS := [15.0, 45.0, 75.0, 105.0]


## A Builder that turns the decoration codes into colours as it goes (the
## same rule as the traffic shader), so the art can be drawn by models.gd.
class Paint extends Models.Builder:
	var hood := Color.WHITE
	var body := Color.WHITE
	var shift := 0
	## The colour of its stuff, for tubes drawn without one.
	var tone := Color.WHITE

	func _vertex(v: Vector3, n: Vector3, c: Color, code: float, limb: Vector2) -> void:
		var out := c
		if code > 0.9:
			out = c
		elif code > 0.6:
			out = hood * c
		elif code > 0.4:
			out = body * c
		else:
			var k := int(code * 25.5 + 0.5) - 2
			out = DECO[(k + shift) % DECO.size()] * c
		st.set_color(Color(out.r, out.g, out.b, 1.0))
		st.set_uv(limb)
		st.set_normal(n)
		st.add_vertex(v)

	## A round tube from a to b.
	func tube(a: Vector3, b: Vector3, radius: float, c := Color.TRANSPARENT, sides := 10) -> void:
		if c.a == 0.0:
			c = tone
		var along := b - a
		var y := along.normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var m := CylinderMesh.new()
		m.top_radius = radius
		m.bottom_radius = radius
		m.height = along.length()
		m.radial_segments = sides
		m.rings = 1
		add(m, Transform3D(Basis(x, y, z), (a + b) / 2), c)

	## A tube along a path of points.
	func bent(points: Array, radius: float, c := Color.TRANSPARENT, sides := 10) -> void:
		if c.a == 0.0:
			c = tone
		for i in points.size() - 1:
			tube(points[i], points[i + 1], radius, c, sides)
			if i > 0:
				ball(radius, points[i], c, Vector3.ONE, 1.0, Vector2.ZERO, sides)


static func make(hood: Color, body: Color, style := 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Rickshaw"
	var parts := {}
	for k in ["paint", "cloth", "chrome", "steel", "rubber", "vinyl", "wood"]:
		var p := Paint.new()
		p.hood = hood
		p.body = body
		p.shift = style * 2
		p.tone = {"steel": STEEL, "chrome": CHROME, "rubber": RUBBER, "vinyl": VINYL, "wood": PLANK}.get(k, Color.WHITE)
		parts[k] = p
	_frame(parts)
	_carriage(parts, style)
	_hood(parts, hood, style)
	var mesh := ArrayMesh.new()
	for k in parts:
		(parts[k] as Paint).st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(k))
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh
	root.add_child(mi)
	var wheels: Array[Node3D] = []
	var wheel := _wheel(0.34)
	for at in [Vector3(-0.6, 0.34, 0.45), Vector3(0.6, 0.34, 0.45), Vector3(0, 0.34, -1.2)]:
		var w := MeshInstance3D.new()
		w.mesh = wheel
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.position = at
		root.add_child(w)
		wheels.append(w)
	# No cartoon rider: the real Rahim rides it (person.gd ride).
	var rider := MeshInstance3D.new()
	rider.name = "Rider"
	rider.visible = false
	root.add_child(rider)
	root.set_meta("rider", rider)
	root.set_meta("wheels", wheels)
	root.set_meta("body", mi)
	root.set_meta("colours", [hood, body])
	root.set_meta("real", true)
	return root


static func _material(kind: String) -> StandardMaterial3D:
	var m := _material_full(kind)
	if Graphics.level() == "low":
		# A weak chip: no second gloss layer.
		m.clearcoat_enabled = false
	return m


static func _material_full(kind: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	match kind:
		"paint":
			m.roughness = 0.32
			m.metallic = 0.15
			m.clearcoat_enabled = true
			m.clearcoat = 0.6
			m.clearcoat_roughness = 0.2
		"cloth":
			m.roughness = 0.6
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"chrome":
			m.metallic = 0.9
			m.roughness = 0.16
		"steel":
			m.metallic = 0.55
			m.roughness = 0.42
		"rubber":
			m.roughness = 0.88
		"vinyl":
			m.roughness = 0.34
			m.clearcoat_enabled = true
			m.clearcoat = 0.4
		_:
			m.roughness = 0.75
	return m


## The bicycle at the front and the chassis under the seat.
static func _frame(parts: Dictionary) -> void:
	var s: Paint = parts["steel"]
	var c: Paint = parts["chrome"]
	var r: Paint = parts["rubber"]
	var hub := Vector3(0, 0.34, -1.2)
	var head_lo := Vector3(0, 0.9, -1.1)
	var head_hi := Vector3(0, 1.06, -1.08)
	# Fork: two blades from the hub up to the crown, the head tube above.
	for x in [-0.045, 0.045]:
		s.tube(hub + Vector3(x, 0, 0), Vector3(x, 0.88, -1.12), 0.014)
	s.tube(Vector3(-0.05, 0.89, -1.11), Vector3(0.05, 0.89, -1.11), 0.02)
	s.tube(head_lo, head_hi, 0.024)
	# Handlebar, swept back, with grips and a bell.
	c.tube(head_hi, Vector3(0, 1.15, -1.1), 0.014)
	c.bent([Vector3(-0.31, 1.15, -1.02), Vector3(-0.14, 1.15, -1.1), Vector3(0.14, 1.15, -1.1), Vector3(0.31, 1.15, -1.02)], 0.012)
	for x in [-1, 1]:
		r.tube(Vector3(x * 0.25, 1.15, -1.04), Vector3(x * 0.34, 1.15, -1.0), 0.019, RUBBER, 10)
	c.ball(0.03, Vector3(0.19, 1.18, -1.09), CHROME, Vector3(1, 0.6, 1), 1.0, Vector2.ZERO, 12)
	# Top tube, down tube, seat tube; the saddle on two springs.
	var crank := Vector3(0, 0.42, -0.52)
	s.tube(Vector3(0, 1.0, -1.09), Vector3(0, 0.98, -0.53), 0.02)
	s.tube(Vector3(0, 0.93, -1.09), crank, 0.024)
	s.tube(crank, Vector3(0, 1.0, -0.5), 0.022)
	c.tube(Vector3(0, 0.98, -0.5), Vector3(0, 1.02, -0.5), 0.013)
	for x in [-0.05, 0.05]:
		c.tube(Vector3(x, 1.02, -0.44), Vector3(x, 1.05, -0.44), 0.012, CHROME, 8)
	var saddle: Paint = parts["rubber"]
	saddle.ball(1.0, Vector3(0, 1.07, -0.5), LEATHER, Vector3(0.12, 0.035, 0.15), 1.0, Vector2.ZERO, 16)
	saddle.ball(1.0, Vector3(0, 1.07, -0.6), LEATHER, Vector3(0.05, 0.03, 0.09), 1.0, Vector2.ZERO, 12)
	# Chainring and the chain back to the axle's sprocket.
	var ring := crank + Vector3(0.07, 0, 0)
	var teeth := TorusMesh.new()
	teeth.inner_radius = 0.082
	teeth.outer_radius = 0.097
	teeth.rings = 28
	teeth.ring_segments = 4
	c.add(teeth, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)).scaled(Vector3(1, 0.4, 1)), ring), CHROME)
	for k in 5:
		var a := k * TAU / 5
		c.tube(ring, ring + Vector3(0, cos(a), sin(a)) * 0.085, 0.008, CHROME, 6)
	s.cyl(0.02, 0.16, crank, STEEL, Vector3(0, 0, 90), 10)
	var sprocket := Vector3(0.07, 0.34, 0.45)
	c.cyl(0.05, 0.008, sprocket, CHROME, Vector3(0, 0, 90), 16)
	s.tube(ring + Vector3(0, 0.095, 0), sprocket + Vector3(0, 0.05, 0), 0.006, STEEL, 4)
	s.tube(ring - Vector3(0, 0.095, 0), sprocket - Vector3(0, 0.05, 0), 0.006, STEEL, 4)
	# Two long bars from the crank to the rear axle; the axle; the chassis.
	for x in [-0.12, 0.12]:
		s.tube(Vector3(x, 0.44, -0.6), Vector3(x, 0.4, 0.45), 0.018)
	s.tube(Vector3(-0.66, 0.34, 0.45), Vector3(0.66, 0.34, 0.45), 0.022)
	for x in [-0.5, 0.5]:
		s.tube(Vector3(x, 0.48, -0.14), Vector3(x, 0.5, 0.9), 0.018)
		s.tube(Vector3(x, 0.5, 0.45), Vector3(x * 1.1, 0.34, 0.45), 0.016)
	for z in [-0.14, 0.3, 0.9]:
		s.tube(Vector3(-0.5, 0.49, z), Vector3(0.5, 0.49, z), 0.016)
	s.tube(Vector3(-0.12, 0.44, -0.3), Vector3(-0.5, 0.48, -0.14), 0.016)
	s.tube(Vector3(0.12, 0.44, -0.3), Vector3(0.5, 0.48, -0.14), 0.016)


## Footboard, seat box, seat, backrest, mudguards and the art at the back.
static func _carriage(parts: Dictionary, style: int) -> void:
	var p: Paint = parts["paint"]
	var c: Paint = parts["chrome"]
	var v: Paint = parts["vinyl"]
	var w: Paint = parts["wood"]
	# Planks across the footboard, each a slightly different brown.
	for i in 6:
		var z := -0.12 + i * 0.07
		w.box(Vector3(1.0, 0.025, 0.062), Vector3(0, 0.52, z), PLANK.darkened(0.06 * (i % 3)).lightened(0.04 * (i % 2)))
	c.tube(Vector3(-0.5, 0.535, -0.155), Vector3(0.5, 0.535, -0.155), 0.008)
	# The seat box, painted, with chrome strips along its edges and a
	# picture on each side.
	p.box(Vector3(1.12, 0.32, 0.6), Vector3(0, 0.78, 0.6), Color.WHITE, Vector3.ZERO, Models.PAINT_B)
	for y in [0.62, 0.94]:
		c.tube(Vector3(-0.565, y, 0.3), Vector3(0.565, y, 0.3), 0.009)
	for x in [-1, 1]:
		var side := Vector3(x * 0.562, 0.78, 0.6)
		p.box(Vector3(0.006, 0.22, 0.48), side + Vector3(x * 0.002, 0, 0), Color.WHITE, Vector3.ZERO, Models.deco(style + 1))
		p.box(Vector3(0.006, 0.14, 0.38), side + Vector3(x * 0.005, 0, 0), Color("F6E7B0"))
		p.ball(0.045, side + Vector3(x * 0.008, 0, 0), Color.WHITE, Vector3(0.1, 1, 1), Models.deco(style + 3), Vector2.ZERO, 10)
		# A low painted wing beside the cushion, a stripe of art along it,
		# and the chrome armrest on two posts above.
		p.box(Vector3(0.03, 0.18, 0.56), Vector3(x * 0.56, 1.03, 0.62), Color.WHITE, Vector3.ZERO, Models.PAINT_B)
		p.box(Vector3(0.004, 0.05, 0.5), Vector3(x * 0.577, 1.05, 0.62), Color.WHITE, Vector3.ZERO, Models.deco(style + 2))
		c.bent([Vector3(x * 0.56, 1.24, 0.34), Vector3(x * 0.575, 1.25, 0.6), Vector3(x * 0.56, 1.25, 0.86)], 0.014)
		for z in [0.4, 0.82]:
			c.tube(Vector3(x * 0.565, 1.12, z), Vector3(x * 0.567, 1.245, z), 0.009)
	# The cushion, rounded at the front, with piping; the backrest leaning
	# back, tufted with buttons.
	v.box(Vector3(1.04, 0.09, 0.48), Vector3(0, 0.985, 0.62), VINYL)
	v.cyl(0.05, 1.04, Vector3(0, 0.985, 0.37), VINYL, Vector3(0, 0, 90), 14)
	c.tube(Vector3(-0.52, 1.035, 0.36), Vector3(0.52, 1.035, 0.36), 0.006, CHROME, 6)
	var back := Basis.from_euler(Vector3(deg_to_rad(-10), 0, 0))
	var bc := Vector3(0, 1.3, 0.87)
	v.box(Vector3(1.04, 0.5, 0.09), bc, VINYL, Vector3(-10, 0, 0))
	v.cyl(0.05, 1.04, bc + back * Vector3(0, 0.25, -0.01), VINYL, Vector3(0, 0, 90), 14)
	for i in 4:
		for j in 2:
			var at := bc + back * Vector3(-0.39 + i * 0.26, -0.1 + j * 0.2, -0.047)
			v.ball(0.018, at, VINYL.darkened(0.45), Vector3(1, 1, 0.5), 1.0, Vector2.ZERO, 8)
	# Mudguards over the rear wheels, with a chrome edge.
	for x in [-0.6, 0.6]:
		p.shell(Vector3(x, 0.34, 0.45), 0.4, 20, 160, 0.06, Color.WHITE, Models.PAINT_B, 16)
	# Painted art and its board at the back, as the cartoon one.
	p.box(Vector3(1.0, 0.48, 0.02), Vector3(0, 0.72, 0.91), Color("1C1C1C"))
	Models._art(p, Vector3(0, 0.72, 0.922), 0.95, 0.42, style)


## The hood: rexine stretched over four bows, sagging a little between
## them, bands of colour across it (style 0), the painted fans on its sides
## and a row of tassels along the front.
static func _hood(parts: Dictionary, hood: Color, style: int) -> void:
	var cl: Paint = parts["cloth"]
	var s: Paint = parts["steel"]
	var c: Paint = parts["chrome"]
	var from := 5.0
	var to := 120.0
	var rows := 58
	var cols := 14
	for i in rows:
		var a0 := lerpf(from, to, float(i) / rows)
		var a1 := lerpf(from, to, float(i + 1) / rows)
		var colour := _hood_colour(hood, (a0 + a1) / 2, style)
		for j in cols:
			var x0 := lerpf(-HOOD_W, HOOD_W, float(j) / cols)
			var x1 := lerpf(-HOOD_W, HOOD_W, float(j + 1) / cols)
			var q := [_hood_point(a0, x0), _hood_point(a0, x1), _hood_point(a1, x1), _hood_point(a1, x0)]
			cl.quad(q[0], q[1], q[2], q[3], colour)
	# The bows: steel hoops under the cloth, ends on the side hinges.
	for a in BOWS:
		var pts := []
		for j in 9:
			pts.append(_hood_point(a, lerpf(-HOOD_W, HOOD_W, j / 8.0)) - _out(a) * 0.012)
		s.bent(pts, 0.012, STEEL, 6)
	for x in [-1, 1]:
		c.cyl(0.035, 0.02, HC + Vector3(x * (HOOD_W + 0.01), 0, 0), CHROME, Vector3(0, 0, 90), 12)
		Models._hood_side(cl, HC + Vector3(x * (HOOD_W - 0.004), 0, 0), x, style)
	# Tassels along the front edge, in turns of colour, a bead at each end.
	var edge_a := to
	for i in 22:
		var x := lerpf(-HOOD_W + 0.02, HOOD_W - 0.02, i / 21.0)
		var top := _hood_point(edge_a, x)
		var long := 0.12 + 0.025 * float((i * 7) % 3)
		var colour: Color = DECO[(i + style) % DECO.size()]
		cl.quad(top + Vector3(-0.018, 0, 0), top + Vector3(0.018, 0, 0), top + Vector3(0.008, -long, -0.01), top + Vector3(-0.008, -long, -0.01), colour)
		c.ball(0.012, top + Vector3(0, -long - 0.01, -0.01), DECO[(i + 3) % DECO.size()], Vector3.ONE, 1.0, Vector2.ZERO, 6)
	match style:
		0:
			for x in [-1, 1]:
				var foot := _hood_point(edge_a, x * 0.5)
				c.tube(foot, foot + Vector3(0, 0.4, 0), 0.006, CHROME, 6)
				var tip := foot + Vector3(0, 0.4, 0)
				cl.quad(tip, tip + Vector3(0, -0.14, 0), tip + Vector3(0, -0.07, -0.2), tip + Vector3(0, -0.07, -0.2), DECO[3 if x < 0 else 1])
		1:
			# Coloured diamonds studded on the hood.
			for j in 6:
				var a := 20.0 + j * 17.0
				for i in 7:
					var x := -0.45 + i * 0.15 + (0.075 if j % 2 == 1 else 0.0)
					if absf(x) > 0.5:
						continue
					var p := _hood_point(a, x) + _out(a) * 0.004
					var t := Vector3(0, cos(deg_to_rad(a)), -sin(deg_to_rad(a)))
					cl.quad(p + Vector3(-0.045, 0, 0), p - t * 0.045, p + Vector3(0.045, 0, 0), p + t * 0.045, DECO[(i + j) % DECO.size()])


## A point on the hood's cloth at angle a (degrees, 0 to the back, 90 up)
## and across at x: sagging in between the bows, a little at the sides.
static func _hood_point(a: float, x: float) -> Vector3:
	var gap := 1.0
	for bow in BOWS:
		gap = minf(gap, absf(a - bow) / 15.0)
	var sag := 0.028 * sin(clampf(gap, 0.0, 1.0) * PI / 2.0) * (1.0 - pow(absf(x) / HOOD_W, 6.0))
	return HC + Vector3(x, 0, 0) + _out(a) * (HOOD_R - sag)


static func _out(a: float) -> Vector3:
	var r := deg_to_rad(a)
	return Vector3(0, sin(r), cos(r))


## The hood's colour at angle a: its paint, with bands of decoration
## colour across it (style 0) or a broad band at the back (style 2).
static func _hood_colour(hood: Color, a: float, style: int) -> Color:
	match style:
		0:
			for k in 5:
				var a0 := 12.0 + k * 22.0
				if a >= a0 and a < a0 + 6.0:
					return DECO[k % DECO.size()]
		2:
			if a >= 12.0 and a < 26.0:
				return DECO[1]
			if a >= 62.0 and a < 66.0:
				return DECO[3]
	return hood


## A wire wheel, axle along X: a tyre with tread, a chrome rim, a hub and
## 32 thin spokes laced from the hub's two flanges.
static func _wheel(radius: float) -> ArrayMesh:
	var tyre := Paint.new()
	var t := TorusMesh.new()
	t.inner_radius = radius - 0.045
	t.outer_radius = radius
	t.rings = 48
	t.ring_segments = 10
	tyre.add(t, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)), Vector3.ZERO), RUBBER)
	var metal := Paint.new()
	var rim := TorusMesh.new()
	rim.inner_radius = radius - 0.062
	rim.outer_radius = radius - 0.04
	rim.rings = 48
	rim.ring_segments = 6
	metal.add(rim, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)), Vector3.ZERO), CHROME)
	metal.cyl(0.028, 0.14, Vector3.ZERO, CHROME, Vector3(0, 0, 90), 12)
	for x in [-0.05, 0.05]:
		metal.cyl(0.042, 0.006, Vector3(x, 0, 0), CHROME, Vector3(0, 0, 90), 16)
	for k in 32:
		var a := k * TAU / 32
		var side := -0.05 if k % 2 == 0 else 0.05
		var at := Vector3(side, cos(a + 0.25) * 0.04, sin(a + 0.25) * 0.04)
		var to := Vector3(0, cos(a), sin(a)) * (radius - 0.058)
		metal.tube(at, to, 0.0025, CHROME, 4)
	var mesh := ArrayMesh.new()
	tyre.st.commit(mesh)
	mesh.surface_set_material(0, _material("rubber"))
	metal.st.commit(mesh)
	mesh.surface_set_material(1, _material("chrome"))
	return mesh
