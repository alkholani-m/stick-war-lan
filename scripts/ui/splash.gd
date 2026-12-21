extends Node2D
const VIEW_W: float = 1152.0
const VIEW_H: float = 648.0
var elapsed: float = 0.0
var duration: float = 2.0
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
	var fade: float = clampf(elapsed / 0.45, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(elapsed * 4.2)
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.035, 0.045, 0.075))
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H * 0.42), Color(0.05, 0.075, 0.125, 0.7))
	draw_rect(Rect2(0, 0, VIEW_W, 4), Color(0.18, 0.76, 0.96, 0.85))
	draw_rect(Rect2(0, VIEW_H - 4, VIEW_W, 4), Color(0.95, 0.78, 0.22, 0.85))
	var c: Vector2 = Vector2(VIEW_W * 0.5, 232.0)
	draw_circle(c, 112.0, Color(0.18, 0.76, 0.96, 0.07 + 0.05 * pulse))
	draw_arc(c, 74.0, 0.0, TAU, 48, Color(0.95, 0.78, 0.22, 0.55 * fade), 2.5)
	draw_arc(c, 66.0, -PI * 0.7 + elapsed * 1.4, -PI * 0.1 + elapsed * 1.4, 24, Color(0.22, 0.82, 1.0, 0.85 * fade), 3.0)
	var blade: Color = Color(0.92, 0.96, 1.0, fade); var gold: Color = Color(0.98, 0.80, 0.24, fade)
	draw_line(c + Vector2(-42, 42), c + Vector2(42, -42), blade, 6.0)
	draw_line(c + Vector2(42, 42), c + Vector2(-42, -42), blade, 6.0)
	draw_line(c + Vector2(-28, 12), c + Vector2(-12, 28), gold, 4.5)
	draw_line(c + Vector2(28, 12), c + Vector2(12, 28), gold, 4.5)
	var sh = PackedVector2Array([c + Vector2(0, -34), c + Vector2(28, -20), c + Vector2(22, 16), c + Vector2(0, 34), c + Vector2(-22, 16), c + Vector2(-28, -20)])
	draw_colored_polygon(sh, Color(0.08, 0.13, 0.22, fade))
	draw_polyline(PackedVector2Array([sh[0], sh[1], sh[2], sh[3], sh[4], sh[5], sh[0]]), gold, 3.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 6), c + Vector2(-14, -10), c + Vector2(-5, -2), c + Vector2(0, -14), c + Vector2(5, -2), c + Vector2(14, -10), c + Vector2(14, 6)]), gold)
	var font: Font = ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(0, 368), "STICK WAR  //  LAN", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 42, Color(0.95, 0.98, 1.0, fade))
		draw_string(font, Vector2(0, 398), "TACTICAL 2.5D EDITION", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 14, Color(0.28, 0.80, 0.98, 0.85 * fade))
		var bar_w: float = 420.0; var bx: float = (VIEW_W - bar_w) * 0.5; var by: float = 472.0
		draw_rect(Rect2(bx, by, bar_w, 10.0), Color(0.11, 0.15, 0.22, 0.95))
		draw_rect(Rect2(bx, by, bar_w * t, 10.0), Color(0.20, 0.78, 0.98))
		draw_rect(Rect2(bx, by, bar_w * t, 3.0), Color(0.98, 0.84, 0.30, 0.85))
		draw_string(font, Vector2(0, by + 32), "LOADING  %d%%" % int(t * 100.0), HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 13, Color(0.65, 0.75, 0.88, 0.9))
