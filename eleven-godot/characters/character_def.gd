extends Resource
## Who a character is in a match. Plain data: nothing here knows about a team, a slot or a run.
## The same definition can be used by both teams and by several squads at once.
## Upgrades later change a copy of this (see PROGRESSION_DESIGN.md), never the original.

@export var id := &""
@export var display_name := ""
@export var art := "" ## folder name of the drawings in looks/<look>/, as in Looks.NAMES
@export var art_team := 0 ## the team colour the drawings are made in: 0 blue, 1 red. See run/tint.gd
@export var tags: Array[StringName] = []

@export_group("Running")
@export var speed := 8.5 ## m/s, plain running
@export var shake := .04 ## how hard the camera bumps when it stomps (only the heavy ones stomp)
@export var shot := 1.0 ## shot power, times the plain kick
@export var air := 0.0 ## m higher it wins balls in the air, with longer reach and harder headers

@export_group("Handling")
## How the body moves and how the ball sits on the foot. Defaults are the plain feel every
## character had before; a style in characters/handling.gd sets them all at once.
@export var style := &"" ## "glider", "electric", "dancer", "train", "heavy" or "" (plain)
@export var accel := 1.0 ## push-off, times the team's acceleration
@export var burst := .4 ## share of the push left near top speed: high = explosive in a straight line
@export var brake := 1.0 ## how quickly it slows when you let go, times the plain coast
@export var turn := 1.0 ## turn rate, times the plain curve
@export var cut := 1.0 ## how hard a reversal plants and pushes off the new way
@export var carry := 1.0 ## top speed with the ball, as a share of running speed
@export var tether := .95 ## m from the body to the ball under control
@export var touch := 0.0 ## s between touches while running. 0: the ball is glued to the boot
@export var push := 0.0 ## how far each touch sends the ball ahead, as extra share of run speed
@export var grip := 0.0 ## 1/s, how fast the ball comes back to the foot. 0: rigid
@export var soft := 1.0 ## first touch: share of the incoming pace it kills (1 = dead at the feet)
@export var jitter := 0.0 ## rad, how much each touch wanders off line

@export_group("Special")
## "" none (keepers), "dash", "charge", "snatch", "leap", "blast", "tongue", "decoy",
## "pick" (takes the ball without a tackle), "bone" (a trap on the grass), "fetch" (kicks ahead and
## chases, or calls the ball), "dust" (a cloud that slows them), "beam" (floats it over everyone to a teammate),
## "crate" (a crate from the crane lands on them, and stays), "warp" (gone, and back a few metres on)
## or "stone" (a statue nobody moves, and whoever bumps into it falls).
@export var special := &""
@export var special_name := "" ## shown in the HUD
@export var cooldown := 0.0 ## s
@export var duration := .42 ## s the special is active
@export var rush := 19.0 ## m/s the special carries it along facing. 0: it stays under control
@export var lift := -1.0 ## airborne while the special has more than this left. -1: never airborne
@export var reach := 0.0 ## m, for snatch, blast and tongue
@export var rams := false ## knocks over opponents it runs into while the special is active
@export var steady := false ## cannot be knocked over or lose the ball while the special is active
@export var sound := &"skill"
@export var winded := 0.0 ## s flat out after a special that did not win the ball

@export_group("Quirks")
@export var boils := false ## the longer it keeps the ball, the harder it shoots, until it boils over
@export var light := 1.0 ## times as long on the ground when knocked over

@export_group("Computer")
## When the computer uses the special with the ball: "always", "sometimes" or "never".
@export var cpu_with_ball := &"always"
@export var cpu_when_pressing := false ## uses the special to win the ball
@export var keeper_reflex := .65 ## s ahead a keeper reads a shot
@export var sticky := false ## a keeper the ball sticks to: no rebounds, but slow to throw it out

func is_keeper() -> bool:
	return special == &""
