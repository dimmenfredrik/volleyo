# Run from the project directory with godot --headless -s tests/test_figure.gd
extends SceneTree

const Tint = preload("res://run/tint.gd")
const Figure = preload("res://figure.gd")
const Looks = preload("res://looks/looks.gd")
const DT := 1 / 60.0
const STEP := 8.6 * 1.85 * DT # phase per frame, as main.gd counts it
const HOPS := [0, 3, 6]
var failed := 0

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS  ", description)
	else:
		failed += 1
		printerr("FAIL  ", description)

func _initialize() -> void:
	run.call_deferred()

func step(f: Node2D, frames: int, motion := Vector2.ZERO, power := 0.0, stun := 0.0) -> void:
	for i in frames:
		f.pose(motion, f.stride + motion.length() * 1.85 * DT, power, stun)
		f.advance(DT)

func sane(f: Node2D) -> bool:
	for t in [f.t_head, f.t_torso, f.t_back, f.t_foot_n, f.t_foot_f, f.t_thigh_n, f.t_hand_n, f.t_hand_f]:
		if not t.is_finite() or t.origin.length() > 260:
			return false
	return true

func grounded(f: Node2D) -> bool:
	return absf(maxf(f.sole_near.y, f.sole_far.y)) < 3

## Height of the neck when the figure stands straight. The looks have very different bodies.
func neck_height(f: Node2D) -> float:
	return (f.leg + f.hip_near.y - f.neck.y) * f.k

func upright(f: Node2D) -> bool:
	return absf(f.cur[f.TILT]) < .35 and f.t_head.origin.y < -.85 * neck_height(f) and grounded(f)

func run() -> void:
	var setups := true
	var acts := true
	var ends := true
	var moods := true
	var idle := true
	var running := true
	var hops := true
	var clear := true
	var rises := true
	var falls := true
	var missing := []
	for look in Looks.LIST.size():
		for id in 10:
			for part in ["head", "blink", "yell", "hurt", "torso", "arm", "hand", "thigh", "foot"]:
				if Looks.texture(look, Looks.NAMES[id], part) == null:
					missing.append("%s/%s_%s" % [Looks.LIST[look].id, Looks.NAMES[id], part])
			var f := Figure.new()
			root.add_child(f)
			f.setup(id, int(id / 5.0), look)
			setups = setups and f.side == (1 if id < 5 else -1) and sane(f) and is_finite(f.k) and f.k > 0
			for i in 60:
				step(f, 1)
				idle = idle and upright(f) and absf(f.sole_near.y) < 2 and absf(f.sole_far.y) < 2
			for name in ["shoot", "pass", "cross", "tackle", "skill", "save", "nonsense"]:
				for motion in [Vector2.ZERO, Vector2(9, 2)]:
					f.act(name)
					for i in 75:
						step(f, 1, motion)
						acts = acts and sane(f)
					ends = ends and f.acting == ""
			step(f, 30)
			ends = ends and upright(f)
			for name in ["cheer", "sulk", "present", ""]:
				f.mood(name)
				for i in 90:
					step(f, 1)
					moods = moods and sane(f)
			moods = moods and upright(f)
			f.held = true # on foot: the flights have their own check below
			for motion in [Vector2(8.6, 0), Vector2(-11.5, 0), Vector2(0, 8.6), Vector2(0, -8.6), Vector2(6, 6)]:
				step(f, 30, motion)
				var low := -99.0
				var high := 99.0
				for i in 40:
					step(f, 1, motion)
					low = maxf(low, maxf(f.sole_near.y, f.sole_far.y))
					high = minf(high, maxf(f.sole_near.y, f.sole_far.y))
					# The middle of the near fist, seen from the torso, stays below the neck.
					var fist: Vector2 = f.t_torso.affine_inverse() * (f.t_hand_n * Vector2(0, 82))
					clear = clear and (fist.y > f.neck.y + 20 or fist.x < f.neck.x - 40) # behind the head is fine: a gull has wings
					running = running and sane(f) and maxf(f.sole_near.y, f.sole_far.y) < 17
				if id in HOPS:
					hops = hops and low > -2 and high < -8
				elif f.curl == 0:
					running = running and low > -4 and high > -9
			step(f, 20, Vector2(9, 0), .4)
			acts = acts and sane(f)
			for push in [-9.0, 9.0]:
				for length in [.32, .57]:
					step(f, 20)
					var left: float = length
					var lowest := -99.0
					while left > 0:
						step(f, 1, Vector2(push, 0), 0, left)
						lowest = maxf(lowest, f.t_head.origin.y)
						left -= DT
					falls = falls and lowest > -.55 * neck_height(f)
					step(f, 12)
					rises = rises and upright(f)
			f.set_look(look + 1)
			step(f, 2)
			f.free()
	var steps := {} # no two run alike
	var whole := true
	for id in Looks.NAMES.size():
		var f := Figure.new()
		root.add_child(f)
		f.setup(id, 0, 1)
		step(f, 60)
		whole = whole and sane(f)
		var sums := []
		sums.resize(f.cur.size())
		sums.fill(0.0)
		for i in 240:
			step(f, 1, Vector2(8.6, 0))
			whole = whole and sane(f) and maxf(f.sole_near.y, f.sole_far.y) < 6
			for q in sums.size():
				sums[q] += absf(f.cur[q]) / 240
		steps[id] = sums
		f.free()
	var alike := []
	for one in steps:
		for two in steps:
			if one < two:
				var apart := 0.0
				for q in steps[one].size():
					apart += absf(steps[one][q] - steps[two][q])
				if apart < .35:
					alike.append("%s and %s" % [Looks.NAMES[one], Looks.NAMES[two]])
	var tours := true
	for id in Figure.WINGED:
		for ball in [false, true]:
			var f := Figure.new()
			root.add_child(f)
			f.setup(id, 0, 1)
			f.held = ball
			var up := 0
			var landed := 0
			for i in 480:
				step(f, 1, Vector2(8.6, 0))
				up += 1 if f.fly > .9 else 0
				landed += 1 if f.fly == 0 and maxf(f.sole_near.y, f.sole_far.y) > -2 else 0
			tours = tours and landed > 30 and (up == 0 if ball else up > 60)
			step(f, 60)
			tours = tours and f.fly == 0 and grounded(f)
			f.free()
	check(tours, "gull, moth and grim fly and run in turns, and keep to the ground with the ball")
	check(whole, "every character runs in one piece and on the ground")
	check(alike.is_empty(), "no two characters run alike %s" % [alike])
	check(setups, "every look and character can be set up")
	check(acts, "every act and the special can be stepped")
	check(ends, "acts end upright")
	check(moods, "moods can be set and cleared")
	check(idle, "both soles stay on the ground in idle")
	check(running, "soles stay near the ground while running")
	check(hops, "gull, king and hound land and leave the ground")
	check(clear, "the near hand never covers the mouth while running")
	check(falls, "a stun knocks the figure flat")
	check(rises, "the figure stands 0.2 s after a stun")
	slide()
	rubber()
	rolling()
	stomping()
	turning()
	colors()
	cost()
	if missing:
		print("NOTE  %d parts are missing, first: %s" % [missing.size(), missing[0]])
	print("%d FAILED" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)

## How far a planted boot moves over the grass, as a share of the distance run.
func slide() -> void:
	var worst := 0.0
	for look in [Looks.CHOSEN]: # the gaits are fitted to the look the game uses
		for id in 10:
			var f := Figure.new()
			root.add_child(f)
			f.setup(id, 0, look)
			step(f, 60, Vector2(8.6, 0))
			var slid := 0.0
			var ran := 0.0
			var old := Vector2.ZERO
			var rolled := false
			for i in 120:
				step(f, 1, Vector2(8.6, 0))
				var sole: Vector2 = f.sole_near
				var toe: bool = (f.t_foot_n * Vector2(f.toe_x, f.shank)).y > (f.t_foot_n * Vector2(f.heel_x, f.shank)).y
				if f.cur[f.NY] < .001:
					if old != Vector2.ZERO and toe == rolled:
						slid += absf(sole.x - old.x + STEP * f.CYCLE / TAU)
						ran += STEP * f.CYCLE / TAU
					old = sole
					rolled = toe
				else:
					old = Vector2.ZERO
			worst = maxf(worst, slid / maxf(ran, 1))
			f.free()
	check(worst < .25, "planted feet hold the grass, worst slide %d %%" % roundi(worst * 100))

func make(id: int) -> Node2D:
	var f := Figure.new()
	root.add_child(f)
	f.setup(id, 0, Looks.CHOSEN)
	return f

func rubber() -> void:
	var good := true
	for id in 10:
		var f := make(id)
		step(f, 60, Vector2(11.6, 0))
		good = good and f.jelly < -.02
		var most := 0.0
		for i in 15:
			step(f, 1)
			most = maxf(most, f.jelly)
		good = good and most > .1
		step(f, 45)
		good = good and absf(f.jelly) < .02 and absf(f.drag) < .02 and upright(f)
		step(f, 3, Vector2.ZERO, 0, .5)
		good = good and f.jelly > .05
		f.free()
	check(good, "everyone stretches in a sprint, squashes on a sudden stop or a hit, and settles")

func rolling() -> void:
	var f := make(8)
	step(f, 60, Vector2(8.5, 0))
	var walks: bool = f.roll == 0
	var turns := 0.0
	var old := 0.0
	for i in 60:
		step(f, 1, Vector2(9.5, 0))
		turns += absf(wrapf(f.roll - old, -PI, PI))
		old = f.roll
	f.act("shoot")
	step(f, 12, Vector2(9.5, 0))
	check(walks and turns > TAU and f.roll == 0, "chilli rolls in a sprint and is upright again for a shot")
	f.free()

func stomping() -> void:
	var count := []
	for id in 10:
		var f := make(id)
		step(f, 30, Vector2(8, 0))
		var n := 0
		for i in 60:
			step(f, 1, Vector2(8, 0))
			n += int(f.stomped)
		for i in 60:
			step(f, 1)
			n += 100 * int(f.stomped and i > 20)
		count.append(n)
		f.free()
	check(count[1] > 3 and count[1] < 12 and count[9] > 3 and count[9] < 12 and count.count(0) == 8, "only the troll and the yeti stomp, and only on the run %s" % [count])

func turning() -> void:
	var f := Figure.new()
	root.add_child(f)
	f.setup(0, 0)
	step(f, 10, Vector2(8, 0))
	step(f, 1, Vector2(-8, 0))
	check(f.side == -1 and f.facing == -1 and f.t_torso.x.x < 0, "the figure turns in a single frame")
	step(f, 20, Vector2(.9, -8.5))
	var steady: bool = f.side == -1
	step(f, 2, Vector2(3, -8))
	check(steady and f.side == 1, "a small drift sideways does not turn a figure running up the pitch")
	step(f, 2, Vector2(-8, 0))
	step(f, 40)
	var widest := 0.0
	var slimmest := 99.0
	for i in 900:
		step(f, 1)
		widest = maxf(widest, absf(f.t_torso.determinant()))
		slimmest = minf(slimmest, absf(f.t_torso.determinant()))
	check(f.side == -1 and f.facing == -1 and slimmest > widest * .9, "glances and blinks in idle never turn the figure")
	slimmest = 99
	for side in [1, -1]:
		f.side = side
		for i in 12:
			step(f, 1)
			slimmest = minf(slimmest, absf(f.t_torso.determinant()))
	var wide := slimmest > widest * .75
	slimmest = 99
	f.act("skill")
	for i in 40:
		step(f, 1)
		slimmest = minf(slimmest, absf(f.t_torso.get_scale().x / f.t_torso.get_scale().y)) # y is negative when mirrored
	check(wide and slimmest > .8, "a figure never looks thin, not even in a turn or a spin")
	f.free()

## Share of a drawing in the key pink that becomes the team colour, and of blue and red.
func shares(tex: Texture2D) -> Vector3:
	var img: Image = tex.get_image()
	img.clear_mipmaps()
	if img.is_compressed():
		img.decompress()
	var n := Vector4.ZERO
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			if c.a > .5:
				n += Vector4(1 if Tint.is_key(c) else 0, 1 if c.b > c.r + .3 else 0, 1 if c.r > c.b + .35 and c.g < .42 else 0, 1)
	return Vector3(n.x, n.y, n.z) / n.w

func colors() -> void:
	var natural := true
	var kits := true
	var teams := true
	for id in 10:
		var who: String = Looks.NAMES[id]
		var head := Looks.texture(Looks.CHOSEN, who, "head")
		var torso := Looks.texture(Looks.CHOSEN, who, "torso")
		var face := shares(head)
		if face.x > .3:
			natural = false
			print("      ", who, " head is ", face.x, " team colour")
		var shirt := shares(torso)
		if shirt.x < .1:
			kits = false
			print("      ", who, " shirt is only ", shirt.x, " team colour")
		var blue := shares(Tint.picture(torso, 0))
		var red := shares(Tint.picture(torso, 1))
		if blue.x > .01 or red.x > .01 or blue.y < shirt.x * .8 or red.z < shirt.x * .8:
			teams = false
			print("      ", who, " blue shirt ", blue, " red shirt ", red)
	check(natural, "faces keep the character's own colours")
	check(kits, "every character wears a shirt in the team colour")
	check(teams, "the shirt turns blue for your team and red for the other, with no pink left")

func cost() -> void:
	var cast := []
	for id in 10:
		var f := Figure.new()
		root.add_child(f)
		f.setup(id, int(id / 5.0))
		cast.append(f)
	var start := Time.get_ticks_usec()
	for i in 300:
		for f in cast:
			step(f, 1, Vector2(9, 1))
	var each := (Time.get_ticks_usec() - start) / 300000.0
	check(each < 4, "ten figures take %.2f ms a frame" % each)
	for f in cast:
		f.free()
