extends Node2D
## The weather you can see, drawn over the pitch in screen space: rain streaks, snowflakes,
## gusts of wind and the shimmer of heat. Light enough that players and the ball stay readable.

const Weather = preload("res://run/weather.gd")
var kind := &""
var wind := 0.0 # m/s, sign gives the direction
var venue := &"" # the ground, see WIND
## How much the streaks of wind show. White on the dark roof stands out far more than on ice.
const WIND := {&"city": .15, &"dunes": .22}
var bits := []
var clock := 0.0
var rng := RandomNumberGenerator.new()

func set_kind(new_kind: StringName):
	if new_kind == kind and not bits.is_empty():
		return
	kind = new_kind
	bits.clear()
	rng.seed = 5
	var n: int = {&"rain": 140, &"snow": 90, &"wind": 16, &"heat": 16}.get(kind, 0)
	for i in n:
		bits.append([Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720)), rng.randf_range(.6, 1.4)])

func _process(dt):
	if not visible or kind == &"":
		return
	clock += dt
	var side := signf(wind) if wind != 0 else 1.0
	for b in bits:
		match kind:
			&"rain":
				b[0] += Vector2(-140, 900) * b[1] * dt
			&"snow":
				b[0] += Vector2(sin(clock * 1.3 + b[1] * 9) * 30, 70 * b[1]) * dt
			&"wind":
				b[0] += Vector2(420 * side, sin(clock * 2 + b[1] * 5) * 30) * b[1] * dt
			&"heat":
				b[0] += Vector2(0, -18 * b[1]) * dt
		b[0] = Vector2(fposmod(b[0].x, 1340) - 30, fposmod(b[0].y, 760) - 20)
	queue_redraw()

func _draw():
	match kind:
		&"rain":
			draw_rect(Rect2(0, 0, 1280, 720), Color(.1, .16, .3, .14))
			for b in bits:
				draw_line(b[0], b[0] + Vector2(-5, 30) * b[1], Color(.8, .9, 1, .4), 1.8, true)
		&"snow":
			draw_rect(Rect2(0, 0, 1280, 720), Color(.85, .9, 1, .08))
			for b in bits:
				draw_circle(b[0], 2.4 * b[1], Color(1, 1, 1, .75), true, -1, true)
		&"wind":
			var side := signf(wind) if wind != 0 else 1.0
			for b in bits:
				var pts := PackedVector2Array()
				var cols := PackedColorArray()
				for k in 10: # thin, and gone at both ends
					pts.append(b[0] - Vector2(k * 12 * side, sin(clock * 5 + k * .5 + b[1] * 4) * 3))
					cols.append(Color(1, 1, 1, WIND.get(venue, .26) * sin(k / 9.0 * PI)))
				draw_polyline_colors(pts, cols, 1.8, true)
		&"heat":
			draw_rect(Rect2(0, 0, 1280, 720), Color(1, .55, .15, .11))
			for b in bits:
				var pts := PackedVector2Array()
				for k in 14:
					pts.append(b[0] + Vector2(k * 9 - 60, sin(clock * 5 + k * .8 + b[1] * 6) * 3))
				draw_polyline(pts, Color(1, .92, .7, .26), 2.2, true)
