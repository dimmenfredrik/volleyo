extends RefCounted
## Pitch size in metres, measured from the centre spot. Rules, AI, camera and
## stadium all read these, so this is the only place to change the size.
const W := 23.0 # centre to side board
const L := 35.0 # centre to goal line
# AI and kick-off positions were tuned on a 36 x 54 pitch. These stretch them.
const KX := W / 18.0
const KY := L / 27.0
