# Cut-out figures: the contract

Three looks share one rig. Each look is a folder `looks/<look>/` holding SVG parts and a `rig.json`.
Looks: `brawl`, `oddball`, `rowdy`.

## The cast (keep these ids and who they are)

| id | name | team | who |
|---|---|---|---|
| 0 | gull | home | Cocky seagull. Hooked yellow beak with a red spot. Wings as arms. The star. |
| 1 | troll | home | Huge mossy Norwegian troll. Big nose, tusks, small spruce trees growing on its head. |
| 2 | inky | home | Coral-red octopus, sly. Tentacle arms, extra tentacles at the waist. |
| 3 | king | home | Frog king. Wide mouth, bulging eyes, crooked crown. Green. |
| 4 | bucket | home keeper | A dented metal bucket with a face slot, handle on top, big mint keeper gloves. |
| 5 | skull | away | Skeleton with a red bandana and a worn grin. Thin bone limbs. |
| 6 | hound | away | Long-snouted brown hound, floppy ears, tongue, tail. |
| 7 | moth | away | Nervous purple moth. Huge yellow eyes, feathered antennae, patterned wings. |
| 8 | chilli | away | Furious red chilli pepper with a green stem and gritted teeth. |
| 9 | yeti | away keeper | Shaggy white yeti, blue face, small horns, big mint keeper gloves. |

Home kit: yellow shirt (#ffcb1f family), navy shorts and trim. Away kit: red shirt (#f5423f family),
white shorts and trim. Keepers wear the team colours with a mint chest band. Each look may shift the
hues a little, but the two teams must stay easy to tell apart at 70 px tall.

## Parts

Everything is drawn in a three-quarter view facing RIGHT. The rig mirrors it for the left.
Limbs are drawn hanging straight down. Draw joints as full round ends so they overlap cleanly when bent.
Transparent background. Keep all ink inside the canvas.

| file | canvas | pivot (x,y) | next joint |
|---|---|---|---|
| `<name>_head.svg` | 360x360 | neck 180,310 | |
| `<name>_blink.svg` | as head | | same head, eyes closed |
| `<name>_yell.svg` | as head | | same head, mouth wide open, effort or joy |
| `<name>_hurt.svg` | as head | | same head, dizzy or in pain |
| `<name>_torso.svg` | 240x220 | hips 120,180 | neck 120,44 - near shoulder 78,72 - far shoulder 162,72 - near hip 98,176 - far hip 142,176 |
| `<name>_arm.svg` | 120x130 | shoulder 60,24 | elbow 60,94 |
| `<name>_hand.svg` | 140x150 | elbow 60,24 | forearm plus hand |
| `<name>_thigh.svg` | 120x130 | hip 60,24 | knee 60,90 |
| `<name>_foot.svg` | 170x140 | knee 60,24 | shin, sock and boot, toe pointing right, sole at y=124 |
| `<name>_back.svg` | 440x360 | 220,180 | optional: wings, tail, waist tentacles. Drawn behind all, pinned to the torso centre (120,110) |

"Near" is the limb closest to the viewer. One drawing serves both sides; the rig darkens the far one.

`rig.json` maps a name to overrides. Any key may be left out:

```json
{"troll": {"scale": 1.15, "neck": [120,40], "shoulder_near": [70,72], "shoulder_far": [170,72],
  "hip_near": [95,176], "hip_far": [145,176], "elbow": [60,94], "knee": [60,90], "sole": 124,
  "back_at": [120,110], "back_flap": 1.0}}
```

`scale` is the whole figure. `back_flap` 0..1 says how much the back part flaps (wings 1, tail 0.3).

Default standing height is about 66 + 100 + 136 + head. Shorten `knee`, `elbow` and `sole` (and draw the parts
shorter) for small-bodied looks. The joints in `rig.json` must match the drawings.

## SVG rules

Godot uses ThorVG. Use plain paths, ellipses, groups, transforms, solid fills, strokes and linear or
radial gradients. No filters, masks, CSS classes, fonts or `<text>`, embedded images or external links.

## Original work

The references (CycloManiacs, Tape to Tape) set the mood: thick ink, odd heads, deadpan faces.
Never copy or trace one of their characters, logos or layouts.

## Code interface

`looks/looks.gd` (owner: rig agent) is a static registry. `Looks.LIST` is an array of dictionaries with `id`, `name`
("Brawlers", "Oddballs", "Rowdies") and `colors` (`ink`, `home`, `home_trim`, `away`, `away_trim`, `accent`).
`Looks.texture(look, who, part) -> Texture2D` returns null when a part is missing. `Looks.NAMES` is the ten names by id.

`figure.gd` (owner: rig agent), `extends Node2D`. Soles at (0,0), about 100 px tall at scale 1, faces `side` (1 or -1).
- `setup(id: int, team: int, look := 0)`, `set_look(look: int)`
- `pose(motion: Vector2, phase: float, power: float, stun: float)`, called every frame, the same meaning as in `cast.gd`
- `act(name: String)`, a one-shot laid over the running: `shoot`, `pass`, `cross`, `tackle`, `skill`, `save`
- `mood(name: String)`, stays until changed: `""`, `cheer`, `sulk`, `present` (proud idle for the selection screen)
- `advance(dt: float)` moves the animation clock. The owner of the figure calls it, so tests can step it.

`stadium.gd` (owner: stadium agent), `extends Node3D`: `set_look(look: int)`, and `cheer(amount: float)` 0..1 for the crowd.

`select.gd` (owner: screen agent), `extends Node2D`, 1280x720: `look: int`, `pick: int` (highlighted figure 0-9),
signals `look_changed(look)` and `done()`, methods `open(look)`, `close()` and `handle(action: String) -> bool`
for `left`, `right`, `up`, `down`, `ok`, `back`, `look_next`, `look_prev`.

`main.gd`, `hud.gd`, `project.godot` and the tests belong to the screen agent, which also integrates.
