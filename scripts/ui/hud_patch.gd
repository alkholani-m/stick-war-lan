# Stick War LAN - hud.gd patch (Resource bar with icons & gold border + Trapper button cooldown)

const UNIT_COSTS: Dictionary = {
	"miner": 150, "sword": 125, "archer": 300,
	"spear": 500, "magikill": 1200, "giant": 1500, "trapper": 950
}

class HudStatIcon extends Control:
	var kind: String = ""
	func _init(p_kind: String) -> void:
		kind = p_kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		match kind:
			"gold":
				draw_circle(c, 9.5, Color(0.98, 0.80, 0.16))
				draw_arc(c, 9.5, 0, TAU, 20, Color(0.45, 0.28, 0.04), 2.0)
				draw_circle(c + Vector2(-2, -2), 3.0, Color(1.0, 0.96, 0.65, 0.85))
			"pop":
				draw_circle(c + Vector2(0, -4), 4.5, Color(0.92, 0.96, 1.0))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-7, 8), c + Vector2(-5, 1),
					c + Vector2(5, 1), c + Vector2(7, 8)
				]), Color(0.92, 0.96, 1.0))
			"archer":
				draw_line(c + Vector2(-8, 8), c + Vector2(8, -8), Color(0.48, 0.86, 1.0), 2.6, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(3, -8), c + Vector2(9, -9), c + Vector2(8, -3)
				]), Color(0.48, 0.86, 1.0))

# داخل update_resources(gold, pop, max_pop, castle_archers):
# for ut in unit_buttons.keys():
#     if ut == "trapper" and battlefield.has_method("can_queue_trapper") and not battlefield.can_queue_trapper(local_team):
#         unit_buttons[ut].disabled = true
#         unit_buttons[ut].modulate = Color(0.50, 0.52, 0.56, 0.45)
#     else:
#         unit_buttons[ut].disabled = false
#         unit_buttons[ut].modulate = Color(1, 1, 1, 1) if (gold >= UNIT_COSTS[ut] and pop < max_pop) else Color(0.65, 0.68, 0.72, 0.55)
