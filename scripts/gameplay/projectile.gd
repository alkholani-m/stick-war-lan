extends Node2D

var team: int = 0
var proj_type: String = "arrow" # "arrow", "fire_arrow", "thrown_spear", "magic"
var speed: float = 680.0
var damage: int = 16
var velocity: Vector2 = Vector2.ZERO
var gravity: float = 680.0
var use_gravity: bool = false
var life: float = 3.2
var stuck: bool = false
var battlefield: Node2D = null
var _trail_timer: float = 0.0

var target_ground_y: float = 528.0
var magic_start_x: float = 0.0
var magic_target_dist: float = 290.0
var magic_dir_x: float = 1.0

func setup(p_team: int, start_pos: Vector2, end_pos: Vector2, p_damage: int, p_bf: Node2D, p_type: String = "arrow", p_custom_vel: Vector2 = Vector2.ZERO, p_ground_y: float = 528.0) -> void:
	team = p_team
	proj_type = p_type
	position = start_pos
	damage = p_damage
	battlefield = p_bf
	target_ground_y = p_ground_y

	if proj_type == "magic":
		speed = 460.0
		magic_start_x = start_pos.x
		magic_dir_x = 1.0 if end_pos.x >= start_pos.x else -1.0
		magic_target_dist = clampf(absf(end_pos.x - start_pos.x), 180.0, 320.0)
		velocity = Vector2(magic_dir_x * speed, 0.0)
		rotation = 0.0
	elif proj_type == "thrown_spear":
		use_gravity = false
		gravity = 0.0
		if p_custom_vel != Vector2.ZERO:
			velocity = p_custom_vel
		else:
			var dir_x: float = 1.0 if end_pos.x >= start_pos.x else -1.0
			velocity = Vector2(dir_x * 780.0, 0.0)
		rotation = velocity.angle()
	elif p_custom_vel != Vector2.ZERO:
		velocity = p_custom_vel
		use_gravity = true
		gravity = float(ArcherRig.CFG["gravity"])
		rotation = velocity.angle()
	else:
		speed = 760.0 if proj_type == "fire_arrow" else 740.0
		gravity = float(ArcherRig.CFG["gravity"])
		var dx: float = end_pos.x - start_pos.x
		var dy: float = end_pos.y - start_pos.y
		var dist: float = absf(dx)
		var flight_t: float = clampf(dist / speed, 0.18, 1.35)
		velocity = Vector2(dx / flight_t, (dy - 0.5 * gravity * flight_t * flight_t) / flight_t)
		use_gravity = true
		rotation = velocity.angle()

func _trigger_magic_explosion() -> void:
	var blast_pos := Vector2(position.x, target_ground_y)
	var blast_radius: float = 95.0
	if battlefield:
		if battlefield.has_method("spawn_blast_ring"):
			battlefield.spawn_blast_ring(blast_pos, blast_radius, Color(1.0, 0.45, 0.12))
		if battlefield.has_method("spawn_ground_crack"):
			battlefield.spawn_ground_crack(blast_pos)
		if battlefield.has_method("spawn_dust"):
			battlefield.spawn_dust(blast_pos, 10, true)
		if battlefield.has_method("spawn_spark"):
			battlefield.spawn_spark(blast_pos + Vector2(0, -12), Color(1.0, 0.78, 0.25), 14)
		if battlefield.has_method("shake_camera"):
			battlefield.shake_camera(9.0)
		battlefield.play_sfx_at("giant", position.x)

		for u2 in battlefield.units:
			if not is_instance_valid(u2) or u2.team == team or u2.is_inside_fort or u2.is_dying:
				continue
			var dx: float = u2.position.x - blast_pos.x
			var dy: float = u2.position.y - blast_pos.y
			if absf(dx) <= blast_radius and absf(dy) <= 68.0:
				var push_dir: float = signf(dx) if absf(dx) > 4.0 else magic_dir_x
				u2.take_damage(damage, push_dir)
				if u2.has_method("apply_knockdown"):
					u2.apply_knockdown(push_dir * 210.0, 195.0)

		var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
		if absf(blast_pos.x - enemy_base_x) <= blast_radius:
			battlefield.damage_base(1 - team, damage)

	queue_free()

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if stuck:
		modulate.a = clampf(life / 1.2, 0.0, 1.0)
		return

	if proj_type == "magic":
		position += velocity * delta
		_trail_timer -= delta
		if _trail_timer <= 0.0 and battlefield:
			_trail_timer = 0.03
			battlefield.spawn_spark(position, Color(1.0, 0.55, 0.16), 2)
		if absf(position.x - magic_start_x) >= magic_target_dist:
			_trigger_magic_explosion()
		return

	if proj_type != "thrown_spear" and position.y >= target_ground_y:
		if proj_type in ["arrow", "fire_arrow"]:
			if battlefield and battlefield.has_method("spawn_ground_arrow"):
				battlefield.spawn_ground_arrow(Vector2(position.x, target_ground_y), rotation, proj_type == "fire_arrow")
			queue_free()
			return
		queue_free()
		return

	if use_gravity:
		velocity.y += gravity * delta
		rotation = velocity.angle()
	position += velocity * delta

	if proj_type == "fire_arrow" and battlefield:
		_trail_timer -= delta
		if _trail_timer <= 0.0:
			_trail_timer = 0.03
			battlefield.spawn_spark(position, Color(1.0, 0.52, 0.12), 1)

	if not battlefield:
		return

	for unit in battlefield.units:
		if not is_instance_valid(unit) or unit.team == team or unit.is_inside_fort or unit.is_dying:
			continue
		if absf(unit.position.x - position.x) <= 30.0 and absf((unit.position.y - 30.0) - position.y) <= 52.0:
			var final_dmg: int = damage
			var hit_shield: bool = false
			if unit.unit_type == "spear" and unit.shield_mode != "none":
				if unit.shield_mode == "shield_wall":
					final_dmg = maxi(1, int(float(damage) * 0.28))
					hit_shield = true
				elif unit.shield_mode == "up" and velocity.y > 40.0:
					final_dmg = maxi(1, int(float(damage) * 0.25))
					hit_shield = true
				elif unit.shield_mode == "front" and absf(velocity.y) < 160.0:
					final_dmg = maxi(1, int(float(damage) * 0.25))
					hit_shield = true
			elif unit.unit_type == "sword" and unit.shield_mode == "sword_block":
				final_dmg = maxi(1, int(float(damage) * 0.55))
				hit_shield = true

			var hit_dir: float = signf(velocity.x) if absf(velocity.x) > 1.0 else (1.0 if team == 0 else -1.0)
			unit.take_damage(final_dmg, hit_dir)
			if proj_type in ["arrow", "fire_arrow"] and unit.has_method("add_stuck_arrow"):
				unit.add_stuck_arrow(position - unit.position, rotation, hit_shield, proj_type == "fire_arrow")

			if hit_shield:
				battlefield.spawn_spark(position, Color(0.98, 0.92, 0.55), 6)
			else:
				battlefield.spawn_spark(position, Color(1.0, 0.45, 0.12) if proj_type == "fire_arrow" else Color(1.0, 0.92, 0.65), 6 if proj_type == "fire_arrow" else 4)
			queue_free()
			return

	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
	if absf(position.x - enemy_base_x) <= 52.0 and position.y >= 285.0:
		battlefield.damage_base(1 - team, damage)
		battlefield.spawn_spark(position, Color(1.0, 0.55, 0.15) if proj_type == "fire_arrow" else Color(0.95, 0.85, 0.55), 5)
		queue_free()

func _draw() -> void:
	if proj_type == "magic":
		draw_circle(Vector2.ZERO, 17.0, Color(0.98, 0.45, 0.09, 0.32))
		draw_circle(Vector2.ZERO, 11.0, Color(0.98, 0.45, 0.09, 0.88))
		draw_circle(Vector2.ZERO, 5.5, Color(1.0, 0.94, 0.54))
	elif proj_type == "thrown_spear":
		var sp_sc: float = float(SpearRig.CFG["draw_scale"]) * 1.14
		var sp_len: float = float(SpearRig.CFG["spear_len"])
		if not stuck:
			draw_line(Vector2(-85, 0), Vector2(-18, 0), Color(1.0, 0.92, 0.45, 0.32), 4.0, true)
		SpearRig._draw_spear_t(self, Transform2D(0.0, Vector2.ZERO).scaled_local(Vector2(sp_sc, sp_sc)), Vector2.ZERO, PI * 0.5, sp_len, team, sp_sc)
	else:
		var ar_sc: float = float(ArcherRig.CFG["draw_scale"])
		if not stuck:
			var t_col: Color = Color(1.0, 0.58, 0.18, 0.52) if proj_type == "fire_arrow" else (Color(1.0, 0.95, 0.72, 0.30) if team == 0 else Color(1.0, 0.48, 0.48, 0.30))
			draw_line(Vector2(-52, 0), Vector2(-18, 0), t_col, 2.8, true)
		if proj_type == "fire_arrow" and not stuck:
			draw_circle(Vector2(20, 0), 9.5, Color(1.0, 0.42, 0.08, 0.48))
			draw_circle(Vector2(20, 0), 5.2, Color(1.0, 0.85, 0.22, 0.88))
		ArcherRig._draw_arrow_local_t(self, Transform2D(0.0, Vector2.ZERO).scaled_local(Vector2(ar_sc, ar_sc)), Vector2.ZERO, 0.0, team, ar_sc)
