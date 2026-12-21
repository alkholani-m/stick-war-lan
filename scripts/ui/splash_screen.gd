extends Node2D

const VIEW_W: float = 1152.0
const VIEW_H: float = 648.0
var elapsed: float = 0.0
var duration: float = 2.6
var transitioned: bool = false

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration and not transitioned:
		transitioned = true
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	queue_redraw()

func _draw() -> void:
	var t: float = clampf(elapsed / duration, 0.0, 1.0)
	var fade: float = clampf(elapsed / 0.35, 0.0, 1.0)
	var out_col: Color = Color(0.04, 0.04, 0.06, fade)

	# Sunny Sky Gradient
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(VIEW_W, 0), Vector2(VIEW_W, 470), Vector2(0, 470)])
	var sky_cols := PackedColorArray([
		Color(0.16, 0.46, 0.86), Color(0.16, 0.46, 0.86),
		Color(0.66, 0.86, 0.99), Color(0.66, 0.86, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	# Soft Mountains
	draw_colored_polygon(PackedVector2Array([Vector2(-40, 470), Vector2(180, 260), Vector2(440, 470)]), Color(0.28, 0.52, 0.42))
	draw_colored_polygon(PackedVector2Array([Vector2(280, 470), Vector2(560, 220), Vector2(860, 470)]), Color(0.24, 0.48, 0.36))
	draw_colored_polygon(PackedVector2Array([Vector2(700, 470), Vector2(960, 265), Vector2(1220, 470)]), Color(0.28, 0.52, 0.42))

	# Seamless Green Grass Ground
	var g_pts := PackedVector2Array([Vector2(0, 445), Vector2(VIEW_W, 445), Vector2(VIEW_W, VIEW_H), Vector2(0, VIEW_H)])
	var g_cols := PackedColorArray([
		Color(0.24, 0.64, 0.25), Color(0.24, 0.64, 0.25),
		Color(0.11, 0.38, 0.15), Color(0.11, 0.38, 0.15)
	])
	draw_polygon(g_pts, g_cols)

	# Title
	var font: Font = ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(0, 204), "STICK WAR", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 64, Color(0.05, 0.05, 0.08, fade))
		draw_string(font, Vector2(0, 198), "STICK WAR", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 64, Color(1.0, 0.96, 0.88, fade))
		draw_string(font, Vector2(0, 248), "L  E  G  A  C  Y   //   LAN", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 24, Color(0.98, 0.84, 0.20, fade))

	# Wooden / Golden Loading Bar
	var bar_w: float = 640.0
	var bar_h: float = 28.0
	var bx: float = (VIEW_W - bar_w) * 0.5
	var by: float = 492.0

	draw_rect(Rect2(bx - 4, by - 4, bar_w + 8, bar_h + 8), Color(0.12, 0.09, 0.05, 0.95))
	draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.22, 0.18, 0.14, 0.95))
	draw_rect(Rect2(bx, by, bar_w * t, bar_h), Color(0.96, 0.78, 0.16))
	draw_rect(Rect2(bx, by, bar_w * t, 8.0), Color(1.0, 0.92, 0.45, 0.75))

	# Marching Vector Characters above the loading bar
	var walk_y: float = by - 6.0
	var types: Array = ["miner", "sword", "archer", "spear"]
	for i in range(types.size()):
		var cx: float = bx + clampf(bar_w * t - float(i) * 58.0, -30.0, bar_w - 20.0)
		if cx >= bx - 10.0:
			_draw_mini_unit(Vector2(cx, walk_y), types[i], elapsed * 9.0 + float(i) * 1.4, out_col)

	if font:
		draw_string(font, Vector2(0, by + 58), "LOADING  %d%%" % int(t * 100.0), HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 18, Color(1.0, 0.98, 0.92, 0.95))

func _draw_mini_unit(pos: Vector2, ut: String, cyc: float, out_col: Color) -> void:
	var wp: float = sin(cyc)
	var bob: float = absf(wp) * 3.0
	var fill := Color(0.11, 0.12, 0.16)
	var team_col := Color(0.20, 0.62, 1.0)
	var hip := pos + Vector2(0, -22 - bob)
	var sh := hip + Vector2(2, -18)
	var hd := sh + Vector2(2, -8)

	draw_line(hip, pos + Vector2(-wp * 9, 0), out_col, 6.2, true)
	draw_line(hip, pos + Vector2(wp * 9, 0), out_col, 6.2, true)
	draw_line(hip, sh, out_col, 8.4, true)
	draw_line(hip, sh, fill, 5.4, true)
	draw_circle(hd, 7.6, out_col)
	draw_circle(hd, 6.2, fill)

	if ut == "miner":
		draw_arc(hd + Vector2(0, -1), 7.2, PI, TAU, 12, Color(0.95, 0.78, 0.16), 4.2, true)
		draw_line(sh + Vector2(6, 4), sh + Vector2(18, -10), Color(0.56, 0.35, 0.16), 3.2, true)
	elif ut == "sword":
		draw_arc(hd, 6.8, PI, TAU, 12, team_col, 3.0, true)
		draw_line(sh + Vector2(6, 2), sh + Vector2(24, -4), Color(0.84, 0.88, 0.92), 3.4, true)
	elif ut == "archer":
		draw_arc(sh + Vector2(8, 2), 11.0, -1.2, 1.2, 12, Color(0.56, 0.35, 0.16), 3.0, true)
	elif ut == "spear":
		draw_colored_polygon(PackedVector2Array([hd + Vector2(-8, -4), hd + Vector2(0, -15), hd + Vector2(8, -4)]), team_col)
		draw_line(sh + Vector2(-6, 4), sh + Vector2(28, -4), Color(0.56, 0.35, 0.16), 3.0, true)
		draw_rect(Rect2(sh.x - 10, sh.y - 6, 8, 20), Color(0.28, 0.32, 0.38))
