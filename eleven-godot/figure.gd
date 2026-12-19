extends Node3D
## Chunky 3D cartoon cast built from primitives: oversized heads, googly eyes,
## soft clay shading, stubby limbs. Soles at the origin, front faces +Z (towards camera).
const INK = Color("1d1a2b")
const WHITE = Color("fbf7ee")
const NAVY = Color("2a3466")
const GOLD = Color("ffbd29")
const ORANGE = Color("f07a2f")
const PINK = Color("ff9aa6")
const GRASS = Color("5fbf5a")
const SPRUCE = Color("2c7f4f")
const BARK = Color("7a4a2a")
const MINT = Color("73e3b8")
const VIOLET = Color("6d55a0")
const BONE = Color("efe8d6")
const SHOE = Color("2b2a33")

static var meshes := {}
static var mats := {}

var kind := 0
var side := 1
var kit := GOLD
var trim := NAVY
var skin := WHITE
var bulk := 1.0
var yaw := 0.0
var body := Node3D.new()
var rig := Node3D.new()
const SIZE = 1.5
const LEAN = -0.5
var head := Node3D.new()
var legs := []
var arms := []
var wings := []
var pupils := []
var ring := MeshInstance3D.new()
var height := 3.1

func setup(id: int, team: int):
	kind = id
	side = 1 if team == 0 else -1
	kit = Color("ffcf26") if team == 0 else Color("ff4846")
	trim = NAVY if team == 0 else WHITE
	skin = [WHITE, Color("7f948a"), Color("ff6a55"), Color("66c35a"), Color("9fb4c2"), BONE, Color("b8683a"), Color("4b3f7a"), Color("e7323a"), Color("eef8ff")][id]
	bulk = 1.3 if id in [1, 9] else (1.12 if id == 4 else 1.0)
	yaw = 0.0 if team == 0 else PI * 0.15
	var shadow = part(self, "disc", Color(0.02, 0.08, 0.13, 0.26), Vector3(0, 0.03, 0), Vector3(0.72 * bulk * SIZE, 1, 0.72 * bulk * SIZE), Vector3.ZERO, true)
	shadow.name = "Shadow"
	ring = part(self, "ring", GOLD, Vector3(0, 0.05, 0), Vector3(1.15 * bulk * SIZE, 1, 1.15 * bulk * SIZE), Vector3.ZERO, true)
	ring.visible = false
	add_child(rig)
	rig.scale = Vector3.ONE * SIZE
	rig.rotation.x = LEAN
	rig.add_child(body)
	_legs()
	_torso()
	_arms()
	body.add_child(head)
	head.position = Vector3(0, 2.25, 0)
	match kind:
		0: gull()
		1: troll()
		2: inky()
		3: king()
		4: bucket()
		5: skull()
		6: hound()
		7: moth()
		8: chilli()
		9: yeti()

# --- building blocks -------------------------------------------------------

static func mesh(key: String) -> Mesh:
	if meshes.has(key):
		return meshes[key]
	var m: Mesh
	match key:
		"ball":
			m = SphereMesh.new()
			m.radius = 0.5
			m.height = 1.0
			m.radial_segments = 20
			m.rings = 10
		"cap":
			m = CapsuleMesh.new()
			m.radius = 0.5
			m.height = 2.0
			m.radial_segments = 14
			m.rings = 4
		"cyl":
			m = CylinderMesh.new()
			m.top_radius = 0.5
			m.bottom_radius = 0.5
			m.height = 1.0
			m.radial_segments = 16
			m.rings = 1
		"cone":
			m = CylinderMesh.new()
			m.top_radius = 0.0
			m.bottom_radius = 0.5
			m.height = 1.0
			m.radial_segments = 14
			m.rings = 1
		"taper":
			m = CylinderMesh.new()
			m.top_radius = 0.5
			m.bottom_radius = 0.36
			m.height = 1.0
			m.radial_segments = 16
			m.rings = 1
		"box":
			m = BoxMesh.new()
		"disc":
			m = CylinderMesh.new()
			m.top_radius = 1.0
			m.bottom_radius = 1.0
			m.height = 0.02
			m.radial_segments = 24
			m.rings = 1
		"ring":
			m = TorusMesh.new()
			m.inner_radius = 0.82
			m.outer_radius = 1.0
			m.rings = 28
			m.ring_segments = 6
		"torus":
			m = TorusMesh.new()
			m.inner_radius = 0.38
			m.outer_radius = 0.5
			m.rings = 20
			m.ring_segments = 8
	meshes[key] = m
	return m

static func mat(c: Color, flat := false) -> Material:
	var key = c.to_html() + ("f" if flat else "")
	if mats.has(key):
		return mats[key]
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	if flat:
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if c.a < 1:
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		s.roughness = 0.62
		s.metallic_specular = 0.35
		s.rim_enabled = true
		s.rim = 0.25
		s.rim_tint = 0.4
	mats[key] = s
	return s

func part(parent: Node3D, key: String, c: Color, pos: Vector3, size := Vector3.ONE, rot := Vector3.ZERO, flat := false) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = mesh(key)
	p.material_override = mat(c, flat)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	p.rotation = rot
	p.scale = size
	parent.add_child(p)
	return p

func blob(parent, c, pos, r, squash := Vector3.ONE) -> MeshInstance3D:
	return part(parent, "ball", c, pos, squash * r * 2.0)

func stick(parent, c, a: Vector3, b: Vector3, r: float) -> MeshInstance3D:
	## Capsule from a to b.
	var mid = (a + b) * 0.5
	var d = b - a
	var p = part(parent, "cap", c, mid, Vector3(r * 2, (d.length() + r * 2) * 0.5, r * 2))
	if d.length() > 0.001:
		var up = d.normalized()
		var axis = Vector3.UP.cross(up)
		if axis.length() > 0.0001:
			p.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)) * Basis.from_scale(p.scale)
		elif up.y < 0:
			p.basis = Basis(Vector3.RIGHT, PI) * Basis.from_scale(p.scale)
	return p

func eye(parent, pos: Vector3, r: float, sclera := WHITE, iris := INK):
	blob(parent, sclera, pos, r)
	var pupil = blob(parent, iris, pos + Vector3(0, 0, r * 0.9), r * 0.52, Vector3(1, 1, 0.4))
	blob(pupil, WHITE, Vector3(0.17, 0.19, 0.42), 0.24)
	pupils.append([pupil, pupil.position])

func eyes(parent, y: float, z: float, r := 0.27, gap := 0.25, sclera := WHITE):
	eye(parent, Vector3(-gap, y, z), r, sclera)
	eye(parent, Vector3(gap, y, z), r, sclera)

func brow(parent, pos: Vector3, tilt: float, w := 0.3):
	part(parent, "box", INK, pos, Vector3(w, 0.07, 0.08), Vector3(0, 0, tilt))

# --- body ------------------------------------------------------------------

func _legs():
	var leg_col = ORANGE if kind == 0 else (BONE if kind == 5 else skin)
	var thick = 0.17 * bulk if kind != 5 else 0.1
	for i in [-1, 1]:
		var hip = Node3D.new()
		hip.position = Vector3(i * 0.24 * bulk, 0.85, 0)
		body.add_child(hip)
		stick(hip, leg_col, Vector3.ZERO, Vector3(0, -0.62, 0), thick)
		# socks in kit colour, boots
		part(hip, "cyl", trim, Vector3(0, -0.52, 0), Vector3(thick * 2.3, 0.22, thick * 2.3))
		var boot = blob(hip, SHOE, Vector3(0, -0.76, 0.08), 0.22, Vector3(1, 0.6, 1.45))
		blob(boot, kit, Vector3(0, 0.25, 0.1), 0.35, Vector3(1.05, 0.3, 0.8))
		legs.append(hip)

func _torso():
	var w = 0.52 * bulk
	# shorts
	part(body, "cyl", trim, Vector3(0, 0.95, 0), Vector3(w * 2.05, 0.32, w * 1.6))
	if kind == 5:
		# ribcage peeks between shirt and shorts
		part(body, "cyl", BONE, Vector3(0, 1.12, 0), Vector3(0.35, 0.2, 0.3))
	var shirt = blob(body, kit, Vector3(0, 1.42, 0), 0.5, Vector3(w * 2.25, 1.05, w * 1.75))
	part(body, "cyl", trim, Vector3(0, 1.79, 0), Vector3(w * 1.2, 0.08, w * 1.0))
	# shirt stripe and number patch
	part(shirt, "box", trim, Vector3(0, 0.0, 0.42), Vector3(0.13, 0.7, 0.1))
	if kind == 4 or kind == 9:
		part(shirt, "box", MINT, Vector3(0, 0.12, 0.4), Vector3(0.55, 0.3, 0.14))

func _arms():
	var thick = 0.13 * (1.35 if kind in [1, 9] else 1.0)
	if kind == 5:
		thick = 0.08
	var col = BONE if kind == 5 else skin
	for i in [-1, 1]:
		var sh = Node3D.new()
		sh.position = Vector3(i * 0.6 * bulk, 1.68, 0)
		body.add_child(sh)
		blob(sh, kit, Vector3(-0.04 if sh.position.x > 0 else 0.04, -0.05, 0), 0.17 * bulk)
		if kind == 0:
			# wings instead of arms
			var wing = blob(sh, Color("9cc3dc"), Vector3(i * 0.15, -0.35, -0.05), 0.42, Vector3(0.35, 1.25, 0.9))
			blob(wing, WHITE, Vector3(0, -0.18, 0.12), 0.38, Vector3(0.9, 0.6, 0.7))
			blob(wing, INK, Vector3(0, -0.45, 0), 0.25, Vector3(0.9, 0.35, 0.8))
		else:
			stick(sh, col, Vector3.ZERO, Vector3(i * 0.12, -0.6, 0.05), thick)
			var glove = MINT if kind in [4, 9] else (Color("c8a046") if kind in [1] else col)
			blob(sh, glove, Vector3(i * 0.14, -0.72, 0.06), 0.17 * (1.5 if kind in [4, 9] else 1.0) * bulk)
		arms.append(sh)

# --- heads -----------------------------------------------------------------

func gull():
	var h = blob(head, WHITE, Vector3(0, 0.05, 0), 0.62, Vector3(1, 1.05, 1))
	blob(head, Color("9cc3dc"), Vector3(0, 0.18, -0.2), 0.6, Vector3(0.95, 0.85, 0.8))
	# tuft
	for i in 3:
		stick(head, WHITE, Vector3(0, 0.55, -0.1), Vector3((i - 1) * 0.18, 0.9, -0.25 + i * 0.05), 0.06)
	eyes(head, 0.2, 0.48, 0.24, 0.22)
	brow(head, Vector3(-0.22, 0.48, 0.6), -0.35)
	brow(head, Vector3(0.22, 0.48, 0.6), 0.35)
	# hooked yellow beak with red spot
	var beak = part(head, "cone", GOLD, Vector3(0, -0.15, 0.82), Vector3(0.38, 0.75, 0.3), Vector3(PI * 0.6, 0, 0))
	blob(beak, Color("e8402f"), Vector3(0, 0.1, -0.35), 0.18, Vector3(1.2, 0.8, 1))
	blob(head, Color("f0a020"), Vector3(0, -0.28, 0.62), 0.16, Vector3(1.3, 0.6, 1.4))
	h.name = "Gull"

func troll():
	head.position.y = 2.2
	blob(head, skin, Vector3(0, 0, 0), 0.72, Vector3(1.25, 0.95, 1))
	blob(head, Color("6a7d72"), Vector3(0, -0.28, 0.12), 0.62, Vector3(1.2, 0.6, 1))
	# big potato nose and tusks
	blob(head, Color("a7b39a"), Vector3(0, -0.02, 0.72), 0.24, Vector3(1.2, 1, 1))
	for i in [-1, 1]:
		part(head, "cone", WHITE, Vector3(i * 0.32, -0.28, 0.62), Vector3(0.12, 0.28, 0.12))
		blob(head, skin, Vector3(i * 0.85, 0.05, 0), 0.16, Vector3(0.6, 1.2, 0.8))
	eyes(head, 0.22, 0.56, 0.25, 0.3)
	brow(head, Vector3(-0.3, 0.5, 0.68), -0.2, 0.38)
	brow(head, Vector3(0.3, 0.5, 0.68), 0.2, 0.38)
	# mossy hair and a spruce on top
	blob(head, GRASS, Vector3(0, 0.45, -0.1), 0.55, Vector3(1.3, 0.45, 1.1))
	part(head, "cyl", BARK, Vector3(0, 0.72, -0.05), Vector3(0.12, 0.3, 0.12))
	for i in 3:
		part(head, "cone", SPRUCE, Vector3(0, 0.95 + i * 0.28, -0.05), Vector3(0.75 - i * 0.18, 0.45, 0.75 - i * 0.18))

func inky():
	head.position.y = 2.35
	blob(head, skin, Vector3(0, 0.12, -0.05), 0.72, Vector3(1, 1.25, 1))
	for p in [Vector3(-0.3, 0.6, 0.35), Vector3(0.36, 0.4, 0.45), Vector3(-0.45, 0.2, 0.42), Vector3(0.1, 0.78, 0.2)]:
		blob(head, PINK, p, 0.08, Vector3(1, 1, 0.5))
	eyes(head, 0.0, 0.5, 0.27, 0.27)
	blob(head, Color("c23b3b"), Vector3(0, -0.36, 0.55), 0.12, Vector3(1.4, 1, 0.8))
	# four extra tentacles around the waist
	for i in 4:
		var a = TAU * (i + 0.5) / 4.0
		var root = Vector3(cos(a) * 0.45, 1.2, sin(a) * 0.38)
		var tip = Vector3(cos(a) * 1.0, 0.95, sin(a) * 0.85)
		var t = Node3D.new()
		body.add_child(t)
		stick(t, skin, root, tip, 0.1)
		blob(t, skin, tip + Vector3(0, 0.1, 0), 0.12)
		wings.append(t)

func king():
	head.position.y = 2.15
	blob(head, skin, Vector3(0, 0, 0.05), 0.68, Vector3(1.3, 0.85, 1))
	blob(head, Color("d2ed76"), Vector3(0, -0.22, 0.25), 0.55, Vector3(1.25, 0.5, 0.9))
	part(head, "box", INK, Vector3(0, -0.12, 0.72), Vector3(0.75, 0.05, 0.05))
	# bulging frog eyes on top
	for i in [-1, 1]:
		blob(head, skin, Vector3(i * 0.36, 0.45, 0.25), 0.27)
		eye(head, Vector3(i * 0.36, 0.5, 0.36), 0.23)
	# crown
	var crown = part(head, "cyl", GOLD, Vector3(0, 0.62, -0.18), Vector3(0.55, 0.22, 0.55))
	for i in 5:
		var a = TAU * i / 5.0
		part(crown, "cone", GOLD, Vector3(cos(a) * 0.4, 1.0, sin(a) * 0.4), Vector3(0.3, 1.4, 0.3))
	blob(crown, Color("e7323a"), Vector3(0, 0, 0.5), 0.14, Vector3(1, 1.4, 0.6))

func bucket():
	head.position.y = 2.3
	var b = part(head, "taper", skin, Vector3(0, 0.05, 0), Vector3(1.15, 1.1, 1.15))
	part(head, "cyl", Color("6f8798"), Vector3(0, 0.6, 0), Vector3(1.22, 0.08, 1.22))
	part(head, "torus", Color("6f8798"), Vector3(0, 0.6, 0), Vector3(1.2, 1.4, 1.2), Vector3(0, 0, PI * 0.5))
	blob(b, Color("587791"), Vector3(-0.35, 0, 0.12), 0.3, Vector3(0.6, 1.8, 0.6))
	part(head, "box", INK, Vector3(0, 0.02, 0.5), Vector3(0.85, 0.42, 0.12))
	eyes(head, 0.03, 0.58, 0.18, 0.2, Color("ffe57a"))
	# antenna
	stick(head, INK, Vector3(0.3, 0.6, 0), Vector3(0.38, 0.95, 0), 0.03)
	blob(head, ORANGE, Vector3(0.38, 1.0, 0), 0.09)

func skull():
	head.position.y = 2.3
	blob(head, BONE, Vector3(0, 0.08, 0), 0.62, Vector3(1, 1, 1))
	part(head, "box", BONE, Vector3(0, -0.4, 0.22), Vector3(0.62, 0.3, 0.55))
	part(head, "torus", Color("e8402f"), Vector3(0, 0.32, 0), Vector3(1.35, 0.9, 1.35))
	for i in [-1, 1]:
		blob(head, INK, Vector3(i * 0.25, 0.1, 0.42), 0.27, Vector3(1, 1.1, 0.5))
	eyes(head, 0.1, 0.5, 0.2, 0.25)
	part(head, "cone", INK, Vector3(0, -0.15, 0.6), Vector3(0.14, 0.14, 0.08), Vector3(0, 0, PI))
	for i in 4:
		part(head, "box", WHITE, Vector3(-0.18 + i * 0.12, -0.38, 0.5), Vector3(0.09, 0.14, 0.05))

func hound():
	head.position.y = 2.2
	blob(head, skin, Vector3(0, 0, 0), 0.58)
	# long snout, black nose, mouth
	stick(head, Color("d08b55"), Vector3(0, -0.12, 0.25), Vector3(0, -0.15, 0.95), 0.25)
	blob(head, INK, Vector3(0, -0.06, 1.18), 0.13, Vector3(1.3, 1, 1))
	blob(head, PINK, Vector3(0.08, -0.38, 0.8), 0.09, Vector3(1, 0.5, 1.4))
	# floppy ears
	for i in [-1, 1]:
		var ear = blob(head, Color("6e3a2a"), Vector3(i * 0.55, -0.15, -0.05), 0.28, Vector3(0.4, 1.3, 0.8))
		ear.rotation.z = i * 0.25
		wings.append(ear)
	eyes(head, 0.22, 0.42, 0.22, 0.22)
	brow(head, Vector3(-0.22, 0.46, 0.55), 0.25, 0.22)
	brow(head, Vector3(0.22, 0.46, 0.55), -0.25, 0.22)
	# wagging tail
	var tail = Node3D.new()
	tail.position = Vector3(0, 1.05, -0.5)
	body.add_child(tail)
	stick(tail, skin, Vector3.ZERO, Vector3(0, 0.45, -0.25), 0.08)
	wings.append(tail)

func moth():
	head.position.y = 2.25
	blob(head, skin, Vector3(0, 0, 0), 0.6, Vector3(1.05, 1, 1))
	blob(head, Color("d8cff0"), Vector3(0, -0.3, 0.2), 0.42, Vector3(1.4, 0.6, 1))
	eyes(head, 0.12, 0.45, 0.3, 0.28, Color("ffd84a"))
	for i in [-1, 1]:
		stick(head, VIOLET, Vector3(i * 0.18, 0.5, 0.1), Vector3(i * 0.45, 1.05, 0.25), 0.03)
		blob(head, GOLD, Vector3(i * 0.45, 1.08, 0.25), 0.09)
	# big wings on the back
	for i in [-1, 1]:
		var w = Node3D.new()
		w.position = Vector3(i * 0.15, 1.6, -0.4)
		body.add_child(w)
		var wing = blob(w, VIOLET, Vector3(i * 0.7, 0.15, 0), 0.75, Vector3(1.3, 1.1, 0.1))
		blob(wing, GOLD, Vector3(0, 0.1, 0.4), 0.28, Vector3(1, 1, 0.5))
		blob(wing, Color("38305c"), Vector3(0, 0.1, 0.5), 0.14, Vector3(1, 1, 0.5))
		wings.append(w)

func chilli():
	head.position.y = 2.2
	var pod = part(head, "cone", skin, Vector3(0, -0.15, 0.05), Vector3(1.05, 1.6, 1.0), Vector3(PI, 0, 0))
	pod.rotation.z = 0.12
	blob(head, skin, Vector3(0, 0.55, 0), 0.55, Vector3(1, 0.6, 1))
	blob(head, Color("ff7a6e"), Vector3(-0.22, 0.45, 0.3), 0.12, Vector3(0.6, 1.6, 0.5))
	part(head, "cyl", SPRUCE, Vector3(0, 0.82, 0), Vector3(0.55, 0.1, 0.55))
	stick(head, GRASS, Vector3(0, 0.85, 0), Vector3(-0.15, 1.25, -0.1), 0.07)
	eyes(head, 0.32, 0.42, 0.22, 0.22)
	brow(head, Vector3(-0.22, 0.58, 0.55), -0.45)
	brow(head, Vector3(0.22, 0.58, 0.55), 0.45)
	part(head, "box", WHITE, Vector3(0, 0.02, 0.48), Vector3(0.35, 0.1, 0.06))

func yeti():
	head.position.y = 2.25
	for p in [Vector3(0, 0.1, 0), Vector3(-0.4, 0.3, -0.05), Vector3(0.4, 0.3, -0.05), Vector3(0, 0.55, -0.1), Vector3(-0.3, -0.25, 0), Vector3(0.3, -0.25, 0)]:
		blob(head, skin, p, 0.5)
	blob(head, Color("9cc8e0"), Vector3(0, -0.05, 0.38), 0.45, Vector3(1.2, 0.9, 0.5))
	eyes(head, 0.18, 0.62, 0.22, 0.22)
	brow(head, Vector3(-0.22, 0.42, 0.75), 0.3)
	brow(head, Vector3(0.22, 0.42, 0.75), -0.3)
	part(head, "box", INK, Vector3(0, -0.25, 0.6), Vector3(0.5, 0.14, 0.08))
	for i in [-1, 1]:
		part(head, "cone", WHITE, Vector3(i * 0.15, -0.26, 0.66), Vector3(0.1, 0.16, 0.06), Vector3(PI, 0, 0))

# --- animation -------------------------------------------------------------

func top() -> Vector3:
	return rig.to_global(body.position + Vector3(0, height + 0.45, 0))

func pose(motion: Vector2, phase: float, power: float, stun: float, lift := 0.0, controlled := false, t := 0.0):
	var speed = clampf(motion.length() / 6.0, 0, 1)
	if absf(motion.x) > 0.8:
		side = 1 if motion.x > 0 else -1
	# Face the run, but keep at least a three-quarter view towards the camera.
	if motion.length() > 0.6:
		var want = clampf(atan2(motion.x, motion.y), -1.25, 1.25)
		if motion.y < -0.3 and absf(motion.x) < 0.8:
			want = side * 1.15
		yaw = lerp_angle(yaw, want, 0.25)
	var swing = sin(phase) * speed
	var bob = absf(sin(phase)) * 0.12 * speed
	body.position = Vector3(0, lift + bob, 0)
	body.rotation = Vector3(0.18 * speed, yaw, 0)
	for i in 2:
		legs[i].rotation.x = swing * 0.9 * (1 if i == 0 else -1)
	for i in arms.size():
		var s = -1 if i == 0 else 1
		arms[i].rotation = Vector3(-swing * 0.8 * (1 if i == 0 else -1), 0, s * (0.15 + speed * 0.1))
		if power > 0:
			arms[i].rotation.z = s * 2.4
	match kind:
		0:
			for i in arms.size():
				var s = -1 if i == 0 else 1
				arms[i].rotation.z = s * (0.3 + absf(sin(phase * 2)) * 0.5 * speed + (1.4 if power > 0 else 0.0))
		2, 6:
			for i in wings.size():
				wings[i].rotation.y = sin(t * 9 + i) * 0.35
		7:
			for i in wings.size():
				var s = -1 if i == 0 else 1
				wings[i].rotation.y = s * (0.3 + sin(t * (24 if power > 0 else 8)) * 0.35)
	# eyes wobble a little: googly
	for p in pupils:
		p[0].position = p[1] + Vector3(sin(t * 7 + phase) * 0.04, cos(t * 5) * 0.03, 0)
	if stun > 0:
		body.rotation = Vector3(-1.35, yaw, sin(t * 20) * 0.1)
		body.position.y = 0.35
	head.rotation = Vector3(0, 0, sin(phase) * 0.06 * speed)
	ring.visible = controlled
	if controlled:
		var s = (1.15 * bulk + sin(t * 6) * 0.05) * SIZE
		ring.scale = Vector3(s, 1, s)
