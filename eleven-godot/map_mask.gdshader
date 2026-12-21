// Masks for the season map (map_screen.gd), the way Slay the Spire uses them: the fog over the
// floors far ahead and the round ink wipe (see map/mask.gdshaderinc). Everything drawn with
// this material is masked. The paper under it has its own shader with the same masks
// (map/paper.gdshader).
shader_type canvas_item;

#include "res://map/mask.gdshaderinc"

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR = mask(COLOR);
}
