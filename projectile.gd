extends Node2D

var team: int = 0
var proj_type: String = "arrow"
var speed: float = 700.0
var damage: int = 16
var velocity: Vector2 = Vector2.ZERO
var life: float = 2.4
var stuck: bool = false
var battlefield: Node2D = null

func setup(p_team: int, start_pos: Vector2, end_pos: Vector2, p_damage: int, p_bf: Node2D, p_type: String = "arrow") -> void:
	team = p_team; proj_type = p_type; position = start_pos; damage = p_damage; battlefield = p_bf
	if proj_type == "magic": speed = 430.0
	var dir: Vector2 = (end_pos - start_pos).normalized()
	velocity = dir * speed
	rotation = dir.angle()

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0: queue_free(); return
	if stuck:
		modulate.a = clampf(life / 1.0, 0.0, 1.0); return
	if position.y >= 542.0:
		if proj_type == "arrow": stuck = true; life = 2.8; velocity = Vector2.ZERO; return
		queue_free(); return
	position += velocity * delta
	if not battlefield: return

	if proj_type == "magic":
		for unit in battlefield.units:
			if not is_instance_valid(unit) or unit.team == team or unit.is_inside_fort: continue
			if absf(unit.position.x - position.x) <= 28.0 and absf((unit.position.y - 26.0) - position.y) <= 44.0:
				for u2 in battlefield.units:
					if is_instance_valid(u2) and u2.team != team and not u2.is_inside_fort and absf(u2.position.x - position.x) <= 78.0:
						u2.take_damage(damage)
				battlefield.spawn_spark(position, Color(0.75, 0.45, 1.0), 10)
				battlefield.play_sfx_at("magic", position.x)
				queue_free(); return
	else:
		for unit in battlefield.units:
			if not is_instance_valid(unit) or unit.team == team or unit.is_inside_fort: continue
			if absf(unit.position.x - position.x) <= 22.0 and absf((unit.position.y - 26.0) - position.y) <= 40.0:
				unit.take_damage(damage)
				battlefield.spawn_spark(position, Color(1.0, 0.92, 0.65), 4)
				queue_free(); return

	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
	if absf(position.x - enemy_base_x) <= 44.0 and position.y >= 290.0:
		battlefield.damage_base(1 - team, damage)
		battlefield.spawn_spark(position, Color(0.95, 0.85, 0.55), 5)
		queue_free()

func _draw() -> void:
	if proj_type == "magic":
		var col: Color = Color(0.55, 0.35, 1.0) if team == 0 else Color(1.0, 0.35, 0.65)
		draw_circle(Vector2.ZERO, 12.0, Color(col.r, col.g, col.b, 0.25))
		draw_circle(Vector2.ZERO, 7.0, col.lightened(0.25))
		draw_circle(Vector2.ZERO, 3.2, Color.WHITE)
	else:
		var col: Color = Color(0.95, 0.97, 1.0) if team == 0 else Color(1.0, 0.72, 0.72)
		draw_line(Vector2(-13, 0), Vector2(10, 0), col, 2.5)
		draw_line(Vector2(-13, 0), Vector2(-17, -3), Color(0.85, 0.85, 0.9), 1.5)
		draw_line(Vector2(-13, 0), Vector2(-17, 3), Color(0.85, 0.85, 0.9), 1.5)
		draw_polygon(PackedVector2Array([Vector2(14, 0), Vector2(7, -4), Vector2(7, 4)]), PackedColorArray([col, col, col]))
