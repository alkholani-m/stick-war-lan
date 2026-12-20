extends Node2D

static var _arrow_tex: Texture2D = null
static var _arrow_checked: bool = false
static var _spear_tex: Texture2D = null
static var _spear_checked: bool = false

var team: int = 0
var proj_type: String = "arrow"
var speed: float = 680.0
var damage: int = 16
var velocity: Vector2 = Vector2.ZERO
var gravity: float = 440.0
var use_gravity: bool = false
var life: float = 3.2
var stuck: bool = false
var battlefield: Node2D = null
var _trail_timer: float = 0.0

func _get_arrow_tex() -> Texture2D:
	if not _arrow_checked:
		_arrow_checked = true
		if ResourceLoader.exists("res://assets/weapons/arrow.png"):
			_arrow_tex = load("res://assets/weapons/arrow.png")
	return _arrow_tex

func _get_spear_tex() -> Texture2D:
	if not _spear_checked:
		_spear_checked = true
		if ResourceLoader.exists("res://assets/weapons/spear_0.png"):
			_spear_tex = load("res://assets/weapons/spear_0.png")
	return _spear_tex

func setup(p_team: int, start_pos: Vector2, end_pos: Vector2, p_damage: int, p_bf: Node2D, p_type: String = "arrow", p_custom_vel: Vector2 = Vector2.ZERO) -> void:
	team = p_team; proj_type = p_type; position = start_pos; damage = p_damage; battlefield = p_bf
	if proj_type == "magic":
		speed = 400.0
		var dir: Vector2 = (end_pos - start_pos).normalized()
		velocity = dir * speed
		rotation = dir.angle()
	elif proj_type == "thrown_spear":
		use_gravity = true
		gravity = 420.0
		if p_custom_vel != Vector2.ZERO:
			velocity = p_custom_vel
		else:
			var dir_s: Vector2 = (end_pos - start_pos).normalized()
			velocity = dir_s * 620.0 + Vector2(0, -110.0)
		rotation = velocity.angle()
	elif p_custom_vel != Vector2.ZERO:
		velocity = p_custom_vel
		use_gravity = true
		gravity = 480.0
		rotation = velocity.angle()
	else:
		speed = 720.0 if proj_type == "fire_arrow" else 660.0
		var dir: Vector2 = (end_pos - start_pos).normalized()
		velocity = dir * speed
		use_gravity = (proj_type == "fire_arrow" or proj_type == "arrow")
		if use_gravity:
			var dist: float = absf(end_pos.x - start_pos.x)
			velocity.y -= clampf(dist * 0.28, 30.0, 165.0)
		rotation = velocity.angle()

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0: queue_free(); return
	if stuck:
		modulate.a = clampf(life / 1.2, 0.0, 1.0)
		return
	if position.y >= 540.0:
		if proj_type in ["arrow", "fire_arrow", "thrown_spear"]:
			stuck = true
			life = 7.0
			velocity = Vector2.ZERO
			return
		queue_free(); return

	if use_gravity:
		velocity.y += gravity * delta
		rotation = velocity.angle()
	position += velocity * delta

	if proj_type == "fire_arrow" and battlefield:
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.03
			battlefield.spawn_spark(position, Color(1.0, 0.52, 0.12), 1)

	if not battlefield: return

	if proj_type == "magic":
		for unit in battlefield.units:
			if not is_instance_valid(unit) or unit.team == team or unit.is_inside_fort or unit.is_dying: continue
			if absf(unit.position.x - position.x) <= 32.0 and absf((unit.position.y - 30.0) - position.y) <= 52.0:
				for u2 in battlefield.units:
					if is_instance_valid(u2) and u2.team != team and not u2.is_inside_fort and not u2.is_dying and absf(u2.position.x - position.x) <= 78.0:
						u2.take_damage(damage)
				battlefield.spawn_spark(position, Color(0.75, 0.45, 1.0), 10)
				battlefield.play_sfx_at("magic", position.x)
				queue_free(); return
	else:
		# Expanded arrow/spear hitbox (32 x 52) for crisp, satisfying hits
		for unit in battlefield.units:
			if not is_instance_valid(unit) or unit.team == team or unit.is_inside_fort or unit.is_dying: continue
			if absf(unit.position.x - position.x) <= 32.0 and absf((unit.position.y - 30.0) - position.y) <= 52.0:
				var final_dmg: int = damage
				if unit.unit_type == "spear" and unit.shield_mode != "none":
					if unit.shield_mode == "up" and velocity.y > 40.0:
						final_dmg = maxi(1, int(float(damage) * 0.25))
						battlefield.spawn_spark(position, Color(0.95, 0.90, 0.55), 6)
					elif unit.shield_mode == "front" and absf(velocity.y) < 160.0:
						final_dmg = maxi(1, int(float(damage) * 0.25))
						battlefield.spawn_spark(position, Color(0.95, 0.90, 0.55), 6)
				unit.take_damage(final_dmg)
				if final_dmg == damage:
					battlefield.spawn_spark(position, Color(1.0, 0.45, 0.12) if proj_type == "fire_arrow" else Color(1.0, 0.92, 0.65), 6 if proj_type == "fire_arrow" else 4)
				queue_free(); return

	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
	if absf(position.x - enemy_base_x) <= 52.0 and position.y >= 285.0:
		battlefield.damage_base(1 - team, damage)
		battlefield.spawn_spark(position, Color(1.0, 0.55, 0.15) if proj_type == "fire_arrow" else Color(0.95, 0.85, 0.55), 5)
		queue_free()

func _draw() -> void:
	if proj_type == "magic":
		var col: Color = Color(0.55, 0.35, 1.0) if team == 0 else Color(1.0, 0.35, 0.65)
		draw_circle(Vector2.ZERO, 12.0, Color(col.r, col.g, col.b, 0.25))
		draw_circle(Vector2.ZERO, 7.0, col.lightened(0.25))
		draw_circle(Vector2.ZERO, 3.2, Color.WHITE)
	elif proj_type == "thrown_spear":
		if not stuck:
			draw_line(Vector2(-68, 0), Vector2(-18, 0), Color(1.0, 0.90, 0.55, 0.35), 4.0)
		var stex: Texture2D = _get_spear_tex()
		if stex:
			draw_texture_rect(stex, Rect2(-44.0, -16.0, 88.0, 32.0), false, Color.WHITE if team == 0 else Color(1.0, 0.78, 0.78))
		else:
			draw_line(Vector2(-32, 0), Vector2(32, 0), Color(0.65, 0.52, 0.32), 4.0)
	else:
		if not stuck:
			var t_col: Color = Color(1.0, 0.58, 0.18, 0.48) if proj_type == "fire_arrow" else (Color(1.0, 0.95, 0.72, 0.32) if team == 0 else Color(1.0, 0.48, 0.48, 0.32))
			draw_line(Vector2(-56, 0), Vector2(-10, 0), t_col, 3.5)
		if proj_type == "fire_arrow" and not stuck:
			draw_circle(Vector2(14, 0), 9.0, Color(1.0, 0.42, 0.08, 0.45))
			draw_circle(Vector2(14, 0), 5.0, Color(1.0, 0.85, 0.22, 0.85))
		var tex: Texture2D = _get_arrow_tex()
		if tex:
			var tint: Color = Color(1.0, 0.72, 0.35) if proj_type == "fire_arrow" else (Color.WHITE if team == 0 else Color(1.0, 0.78, 0.78))
			draw_texture_rect(tex, Rect2(-22.0, -14.0, 44.0, 28.0), false, tint)
		else:
			var col: Color = Color(1.0, 0.55, 0.15) if proj_type == "fire_arrow" else (Color(0.95, 0.97, 1.0) if team == 0 else Color(1.0, 0.72, 0.72))
			draw_line(Vector2(-13, 0), Vector2(10, 0), col, 2.5)
			draw_line(Vector2(-13, 0), Vector2(-17, -3), Color(0.85, 0.85, 0.9), 1.5)
			draw_line(Vector2(-13, 0), Vector2(-17, 3), Color(0.85, 0.85, 0.9), 1.5)
			draw_polygon(PackedVector2Array([Vector2(14, 0), Vector2(7, -4), Vector2(7, 4)]), PackedColorArray([col, col, col]))
