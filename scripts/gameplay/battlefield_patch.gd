# Stick War LAN - battlefield.gd patch (Wide Road, Mines Lower Arc, Formation, Spike Traps)

const LANE_MIN_Y: float = 472.0
const LANE_BASE_Y: float = 528.0
const LANE_MAX_Y: float = 588.0

const PLAYER_MINES: Array = [
	Vector2(500, 505), Vector2(590, 512), Vector2(685, 518),
	Vector2(545, 566), Vector2(648, 574)
]
const ENEMY_MINES: Array = [
	Vector2(3100, 505), Vector2(3010, 512), Vector2(2915, 518),
	Vector2(3055, 566), Vector2(2952, 574)
]

var active_trappers: Dictionary = {0: null, 1: null}
var traps: Array = [] # [{team, pos, hp, triggered}]

# الترتيب التلقائي للرصة: واحد بالمنتصف، اثنان يتوزعان أعلى/أسفل...
func get_formation_slot(team: int, unit_type: String, u: Node2D) -> Vector2:
	var group: Array = []
	for other in units:
		if is_instance_valid(other) and not other.is_dying and other.team == team and other.unit_type == unit_type:
			group.append(other)
	var idx: int = group.find(u)
	var count: int = maxi(1, group.size())
	var center_offset: float = float(idx) - float(count - 1) * 0.5
	var y_spacing: float = 28.0
	var x_base: float = 820.0 if team == 0 else (WORLD_WIDTH - 820.0)
	var dir: float = 1.0 if team == 0 else -1.0
	match unit_type:
		"archer": x_base -= dir * 130.0
		"magikill": x_base -= dir * 170.0
		"giant": x_base += dir * 35.0
	var target_x: float = x_base - dir * absf(center_offset) * 18.0
	var target_y: float = clampf(LANE_BASE_Y + center_offset * y_spacing, LANE_MIN_Y, LANE_MAX_Y)
	return Vector2(target_x, target_y)

func can_queue_trapper(team: int) -> bool:
	return active_trappers.get(team) == null

func spawn_spike_trap(team: int, pos: Vector2) -> void:
	traps.append({"team": team, "pos": pos, "hp": 3, "triggered": false})

func on_trapper_returned(team: int, _u: Node2D) -> void:
	active_trappers[team] = null

func _update_traps() -> void:
	for i in range(traps.size() - 1, -1, -1):
		var tr: Dictionary = traps[i]
		for u in units:
			if not is_instance_valid(u) or u.is_dying or u.team == tr["team"]:
				continue
			if u.position.distance_to(tr["pos"]) < 26.0:
				tr["triggered"] = true
				tr["hp"] -= 1
				u.take_damage(32)
				u.slow_timer = 2.0
				u.apply_knockdown((1.0 if u.facing < 0 else -1.0) * 140.0, 150.0)
				if tr["hp"] <= 0:
					traps.remove_at(i)
					break

func _draw_road_and_traps() -> void:
	# الطريق الترابي الموسّع
	draw_rect(Rect2(-120, LANE_MIN_Y, WORLD_WIDTH + 240, LANE_MAX_Y - LANE_MIN_Y), Color(0.56, 0.44, 0.26, 0.30))
	draw_rect(Rect2(-120, LANE_MIN_Y, WORLD_WIDTH + 240, 4), Color(0.42, 0.32, 0.18, 0.28))
	draw_rect(Rect2(-120, LANE_MAX_Y - 4, WORLD_WIDTH + 240, 4), Color(0.42, 0.32, 0.18, 0.28))

	# رسم الفخاخ (تظهر بوضوح لصاحبها، وشبه مخفية للخصم حتى تتفعل)
	for tr in traps:
		var is_mine: bool = (tr["team"] == 0)
		var alpha: float = 0.95 if (is_mine or tr["triggered"]) else 0.18
		var p: Vector2 = tr["pos"]
		for k in range(-2, 3):
			var sx: float = p.x + float(k) * 8.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx - 4, p.y + 4),
				Vector2(sx, p.y - (14.0 if tr["triggered"] else 8.0)),
				Vector2(sx + 4, p.y + 4)
			]), Color(0.75, 0.78, 0.82, alpha))
