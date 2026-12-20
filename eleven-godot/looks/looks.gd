extends RefCounted
## The drawn looks and the CHOSEN one the game uses: their colours, part textures and joints. See SPEC.md.
const NAMES := ["gull", "troll", "inky", "king", "bucket", "skull", "hound", "moth", "chilli", "yeti"]
const CHOSEN := 1 # Oddballs
const LIST := [
	{"id": "brawl", "name": "Brawlers", "colors": {"ink": Color("17141f"), "home": Color("ffcb1f"), "home_trim": Color("26305e"), "away": Color("f5423f"), "away_trim": Color("fffaf0"), "accent": Color("73edbb")}},
	{"id": "oddball", "name": "Oddballs", "colors": {"ink": Color("1b1830"), "home": Color("ffd23c"), "home_trim": Color("2b3573"), "away": Color("f24a52"), "away_trim": Color("fff6e6"), "accent": Color("8ee8d0")}},
	{"id": "rowdy", "name": "Rowdies", "colors": {"ink": Color("141a2e"), "home": Color("ffc414"), "home_trim": Color("1f2b5c"), "away": Color("ef3a35"), "away_trim": Color("ffffff"), "accent": Color("5fe3b0")}},
]
const JOINTS := {
	"scale": 1.0, "neck": [120, 44], "shoulder_near": [78, 72], "shoulder_far": [162, 72],
	"hip_near": [98, 176], "hip_far": [142, 176], "elbow": [60, 94], "knee": [60, 90],
	"sole": 124, "back_at": [120, 110], "back_flap": 1.0, "hat": [176, 74, 1.1, 0, 0]}

static var textures := {}
static var rigs := {}
static var inks := {}
static var units := {}

static func path(look: int, file: String) -> String:
	return "res://looks/%s/%s" % [LIST[look].id, file]

## The hat that marks your own team, the same for everyone. Only Oddballs has one.
static func hat(look: int) -> Texture2D:
	var file := path(look, "hat.svg")
	if not textures.has(file):
		textures[file] = load(file) as Texture2D if ResourceLoader.exists(file) else null
	return textures[file]

## From the hat to the head drawing, both in drawing units.
static func hat_place(look: int, who: String) -> Transform2D:
	var at: Array = joint(look, who, "hat")
	return Transform2D(at[3], Vector2(at[2], at[2]), 0, Vector2(at[0], at[1]))

static func texture(look: int, who: String, part: String) -> Texture2D:
	var file := path(look, "%s_%s.svg" % [who, part])
	if not textures.has(file):
		textures[file] = load(file) as Texture2D if ResourceLoader.exists(file) else null
	return textures[file]

## Joint or number from rig.json, else the default. Pairs come back as Vector2.
static func joint(look: int, who: String, key: String) -> Variant:
	if not rigs.has(look):
		var file := path(look, "rig.json")
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
		rigs[look] = data if data is Dictionary else {}
	var own: Variant = rigs[look].get(who)
	var v: Variant = JOINTS[key]
	if own is Dictionary and own.has(key):
		v = own[key]
	return Vector2(v[0], v[1]) if v is Array and v.size() == 2 else v

## The drawn area of a part, in drawing units. Without a picture it is the whole canvas.
static func ink(look: int, who: String, part: String, canvas: Vector2) -> Rect2:
	var key := "%d%s_%s" % [look, who, part]
	if not inks.has(key):
		var tex := texture(look, who, part)
		var img: Image = tex.get_image() if tex else null
		inks[key] = Rect2(Vector2.ZERO, canvas)
		if img and not img.is_empty():
			var r := Rect2(img.get_used_rect())
			var by := canvas / Vector2(img.get_size())
			inks[key] = Rect2(r.position * by, r.size * by)
	return inks[key]

## Distance from the soles to the top of the head, in drawing units.
static func tall(look: int, who: String) -> float:
	var top := 310 - ink(look, who, "head", Vector2(360, 360)).position.y
	return top + 180 - joint(look, who, "neck").y + joint(look, who, "knee").y - 24 + float(joint(look, who, "sole")) - 24

## Drawing units to pixels. The average figure of a look is 100 px tall, and the artist's
## "scale" keeps its meaning between the figures.
static func unit(look: int, who: String) -> float:
	if not units.has(look):
		var sum := 0.0
		for n in NAMES:
			sum += tall(look, n) * float(joint(look, n, "scale"))
		units[look] = 100.0 * NAMES.size() / sum
	return units[look] * float(joint(look, who, "scale"))
