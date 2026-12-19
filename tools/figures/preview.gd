extends SceneTree
## Contact sheet for cut-out figures. It reads the SVG files directly, so no import is needed.
##   godot --headless --path tools/figures -s preview.gd -- LOOK_DIR OUT.png [sheet|small|faces] [name,name]
## sheet: every figure standing and running. small: size on the pitch. faces: the four heads.
const NAMES := ["gull", "troll", "inky", "king", "bucket", "skull", "hound", "moth", "chilli", "yeti"]
const CANVAS := {"head": [180, 310], "torso": [120, 180], "arm": [60, 24], "hand": [60, 24], "thigh": [60, 24], "foot": [60, 24], "back": [220, 180]}
const SIZE := {"head": [360, 360], "torso": [240, 220], "arm": [120, 130], "hand": [140, 150], "thigh": [120, 130], "foot": [170, 140], "back": [440, 360]}
const DEFAULTS := {"scale": 1.0, "neck": [120, 44], "shoulder_near": [78, 72], "shoulder_far": [162, 72], "hip_near": [98, 176], "hip_far": [142, 176], "elbow": [60, 94], "knee": [60, 90], "sole": 124, "back_at": [120, 110]}
var dir := ""
var rig := {}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	var mode: String = a[2] if a.size() > 2 else "sheet"
	var names: Array = Array(a[3].split(",")) if a.size() > 3 else NAMES
	if FileAccess.file_exists(dir + "/rig.json"):
		rig = JSON.parse_string(FileAccess.get_file_as_string(dir + "/rig.json"))
	var faces := mode == "faces"
	var small := mode == "small"
	var cols := 4 if faces else (names.size() if small else mini(names.size(), 5))
	var cell := Vector2i(300, 300) if faces else (Vector2i(120, 130) if small else Vector2i(330, 420))
	var rows := names.size() if faces else (2 if small else ceili(names.size() / 5.0) * 2)
	var sheet := Image.create(cols * cell.x, rows * cell.y, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("5fae62") if not faces else Color("8f98a3"))
	for i in names.size():
		if faces:
			for j in 4:
				var img := part(names[i], ["head", "blink", "yell", "hurt"][j], 300.0 / 360)
				if img:
					sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(j * cell.x, i * cell.y))
			continue
		for pose in 2:
			var at := Vector2i(i % cols, (i / cols) * 2 + pose) * cell
			figure(sheet, names[i], Vector2(at) + Vector2(cell.x * .45, cell.y * .95), .2 if small else .8, pose == 1)
	sheet.save_png(a[1])
	print("wrote ", a[1], " ", sheet.get_size())
	quit()

func part(who: String, what: String, k: float) -> Image:
	var path := "%s/%s_%s.svg" % [dir, who, what]
	if not FileAccess.file_exists(path):
		if what != "back":
			printerr("missing ", path)
		return null
	var img := Image.new()
	if img.load_svg_from_string(FileAccess.get_file_as_string(path), k) != OK or img.is_empty():
		printerr("cannot render ", path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	var key := what if SIZE.has(what) else "head"
	var want := Vector2(SIZE[key][0], SIZE[key][1]) * k
	if absf(img.get_width() - want.x) > 2 or absf(img.get_height() - want.y) > 2:
		printerr("wrong canvas size in ", path, ": ", img.get_size() / k)
	return img

func joint(who: String, key: String) -> Vector2:
	var v: Array = rig.get(who, {}).get(key, DEFAULTS[key])
	return Vector2(v[0], v[1])

func figure(sheet: Image, who: String, floor_at: Vector2, size: float, run: bool) -> void:
	var r: Dictionary = rig.get(who, {})
	var k: float = size * float(r.get("scale", 1.0))
	var knee := joint(who, "knee") - Vector2(60, 24)
	var elbow := joint(who, "elbow") - Vector2(60, 24)
	var leg: float = 180.0 - 176 + knee.y + float(r.get("sole", 124)) - 24
	var hips := Transform2D(.12 if run else 0.0, Vector2(k, k), 0, floor_at - Vector2(0, (leg - (6 if run else 0)) * k))
	var torso := func(key: String) -> Vector2: return joint(who, key) - Vector2(120, 180)
	stamp(sheet, who, "back", hips.translated_local(torso.call("back_at")), false)
	for far in [true, false]:
		if not far:
			stamp(sheet, who, "torso", hips, false)
			stamp(sheet, who, "yell" if run else "head", hips.translated_local(torso.call("neck")), false)
		var s := 1.0 if far else -1.0
		var tag := "far" if far else "near"
		var thigh := hips.translated_local(torso.call("hip_" + tag)).rotated_local((-.9 * s - .1) if run else 0.0)
		var shin := thigh.translated_local(knee).rotated_local((.35 if far else 1.1) if run else 0.0)
		stamp(sheet, who, "foot", shin, far)
		stamp(sheet, who, "thigh", thigh, far)
		if not far:
			stamp(sheet, who, "torso", hips, false)
			stamp(sheet, who, "yell" if run else "head", hips.translated_local(torso.call("neck")), false)
		var arm := hips.translated_local(torso.call("shoulder_" + tag)).rotated_local(.9 * s if run else (-.15 if far else .15))
		stamp(sheet, who, "hand", arm.translated_local(elbow).rotated_local(-1.2 if run else -.15), far)
		stamp(sheet, who, "arm", arm, far)

func stamp(sheet: Image, who: String, what: String, t: Transform2D, dark: bool) -> void:
	var k := t.get_scale().x
	var img := part(who, what, k * 2)
	if img == null:
		return
	var key := what if CANVAS.has(what) else "head"
	var pivot := Vector2(CANVAS[key][0], CANVAS[key][1])
	var local := t.translated_local(-pivot).scaled_local(Vector2.ONE / (2 * k))
	var box := local * Rect2(Vector2.ZERO, img.get_size())
	var inv := local.affine_inverse()
	for y in range(maxi(0, floori(box.position.y)), mini(sheet.get_height(), ceili(box.end.y))):
		for x in range(maxi(0, floori(box.position.x)), mini(sheet.get_width(), ceili(box.end.x))):
			var c := Color(0, 0, 0, 0)
			for o in [Vector2(.25, .25), Vector2(.75, .25), Vector2(.25, .75), Vector2(.75, .75)]:
				var q := Vector2i((inv * (Vector2(x, y) + o)).floor())
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
					var p := img.get_pixelv(q)
					c += Color(p.r * p.a, p.g * p.a, p.b * p.a, p.a) * .25
			if c.a > 0.003:
				var d := .78 if dark else 1.0
				var b := sheet.get_pixel(x, y)
				sheet.set_pixel(x, y, Color(c.r * d + b.r * (1 - c.a), c.g * d + b.g * (1 - c.a), c.b * d + b.b * (1 - c.a)))
