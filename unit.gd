extends Node2D

const UNIT_DATA: Dictionary = {
	"miner":    {"cost": 150,  "hp": 70,  "damage": 8,  "speed": 98.0,  "range": 38.0,  "cooldown": 0.95, "pop": 1, "scale": 0.92, "row": "mine",  "train_time": 1.8},
	"sword":    {"cost": 125,  "hp": 115, "damage": 18, "speed": 138.0, "range": 44.0,  "cooldown": 0.65, "pop": 1, "scale": 1.0,  "row": "mid",   "train_time": 1.6},
	"archer":   {"cost": 300,  "hp": 75,  "damage": 16, "speed": 112.0, "range": 365.0, "cooldown": 1.15, "pop": 1, "scale": 0.98, "row": "back",  "train_time": 2.4},
	"spear":    {"cost": 500,  "hp": 265, "damage": 28, "speed": 100.0, "range": 54.0,  "cooldown": 0.95, "pop": 2, "scale": 1.12, "row": "front", "train_time": 3.4},
	"magikill": {"cost": 1200, "hp": 135, "damage": 32, "speed": 84.0,  "range": 310.0, "cooldown": 2.4,  "pop": 3, "scale": 1.08, "row": "back",  "train_time": 5.0},
	"giant":    {"cost": 1500, "hp": 800, "damage": 66, "speed": 68.0,  "range": 70.0,  "cooldown": 1.6,  "pop": 4, "scale": 1.75, "row": "front", "train_time": 6.2},
	"minion":   {"cost": 0,    "hp": 55,  "damage": 12, "speed": 125.0, "range": 36.0,  "cooldown": 0.85, "pop": 0, "scale": 0.72, "row": "front", "train_time": 0.5},
}

static var _tex_cache: Dictionary = {}

var team: int = 0
var unit_type: String = "sword"
var is_leader: bool = false
var is_player_controlled: bool = false

var max_hp: int = 100
var hp: int = 100
var damage: int = 18
var speed: float = 120.0
var attack_range: float = 42.0
var attack_cooldown: float = 0.7
var pop_cost: int = 1
var unit_scale: float = 1.0
var row_role: String = "mid"

var weapon_lvl: int = 0
var armor_lvl: int = 0
var miner_lvl: int = 0

var attack_timer: float = 0.0
var summon_timer: float = 4.5
var anim_time: float = 0.0
var swing_timer: float = 0.0
var hit_flash: float = 0.0
var knockback_vx: float = 0.0
var battlefield: Node2D = null

var lane_y: float = 498.0
var slot_offset_x: float = 0.0
var is_moving: bool = false
var _dust_timer: float = 0.0

var idle_action: String = "none"
var idle_action_timer: float = 0.0
var idle_cooldown: float = 2.0

var is_garrisoned: bool = false
var is_inside_fort: bool = false
var _shelter_x: float = 120.0
var _shelter_y: float = 490.0
var _door_x: float = 215.0
var _garrison_stage: int = 0

var mining_state: String = "to_mine"
var mining_timer: float = 0.0
var carried_gold: int = 0
var target_mine: Vector2 = Vector2(600.0, 480.0)

var _projectile_script = preload("res://projectile.gd")

func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path): return _tex_cache[path]
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path); _tex_cache[path] = t; return t
	_tex_cache[path] = null; return null

func setup(p_team: int, p_type: String, p_bf: Node2D, p_lane_y: float = 498.0, p_slot_x: float = 0.0, p_upgrades: Dictionary = {}, p_leader: bool = false) -> void:
	team = p_team; unit_type = p_type; battlefield = p_bf; lane_y = p_lane_y; slot_offset_x = p_slot_x; is_leader = p_leader
	weapon_lvl = int(p_upgrades.get("weapon", 0)); armor_lvl = int(p_upgrades.get("armor", 0)); miner_lvl = int(p_upgrades.get("miner", 0))
	idle_cooldown = randf_range(1.2, 4.8)

	var data: Dictionary = UNIT_DATA[p_type]
	max_hp = int(float(data["hp"]) * (1.0 + armor_lvl * 0.22))
	hp = max_hp
	damage = int(float(data["damage"]) * (1.0 + weapon_lvl * 0.22))
	speed = float(data["speed"]) * (1.0 + miner_lvl * 0.12 if p_type == "miner" else 1.0)
	attack_range = data["range"]; attack_cooldown = data["cooldown"]
	pop_cost = data["pop"]; unit_scale = data["scale"]; row_role = data["row"]
	position.y = lane_y

	_door_x = battlefield.PLAYER_FORT_DOOR_X if team == 0 else battlefield.ENEMY_FORT_DOOR_X
	var shelters: Array = battlefield.get_shelter_positions(team)
	var pick: Vector2 = shelters[randi() % shelters.size()]
	_shelter_x = pick.x; _shelter_y = pick.y
	if unit_type == "miner" and battlefield: target_mine = battlefield.get_random_mine_pos(team)

func _process(delta: float) -> void:
	if not battlefield or battlefield.game_over or not battlefield.match_started: return
	anim_time += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	swing_timer = maxf(0.0, swing_timer - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	is_moving = false

	if absf(knockback_vx) > 2.0:
		position.x = clampf(position.x + knockback_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		knockback_vx = lerpf(knockback_vx, 0.0, delta * 9.0)

	# DIRECT PLAYER CONTROL MODE!
	if is_player_controlled:
		visible = true; is_inside_fort = false; is_garrisoned = false; idle_action = "none"
		_process_direct_control(delta)
		queue_redraw()
		return

	var cmd: String = battlefield.get_army_command(team)
	if cmd == "garrison":
		idle_action = "none"
		_process_garrison(delta)
		visible = not is_inside_fort
		if visible: queue_redraw()
		return

	if is_inside_fort or is_garrisoned:
		is_inside_fort = false; is_garrisoned = false; _garrison_stage = 0; visible = true; position.x = _door_x

	if unit_type == "magikill":
		summon_timer -= delta
		if summon_timer <= 0.0:
			summon_timer = 7.5
			if battlefield.is_authority(): battlefield.try_summon_minion(self)

	if unit_type == "miner": idle_action = "none"; _process_miner(delta)
	else: _process_combat(delta, cmd)

	if is_moving:
		_dust_timer -= delta
		if _dust_timer <= 0.0: _dust_timer = 0.28; battlefield.spawn_dust(position + Vector2(0, 1))
	queue_redraw()

func _process_direct_control(delta: float) -> void:
	var mv_x: float = battlefield.direct_move_x
	var mv_y: float = battlefield.direct_move_y
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv_x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv_x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv_y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv_y -= 1.0

	if mv_x != 0.0:
		position.x = clampf(position.x + signf(mv_x) * speed * 1.15 * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		is_moving = true
	if mv_y != 0.0:
		position.y = clampf(position.y + signf(mv_y) * speed * 0.55 * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
		is_moving = true

	var want_atk: bool = battlefield.direct_attack_held or Input.is_key_pressed(KEY_SPACE)
	if want_atk:
		if unit_type == "miner":
			_manual_mine_action()
		else:
			var t_unit = _find_nearest_enemy_unit()
			var e_bx: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
			if t_unit and absf(t_unit.position.x - position.x) <= attack_range + 30.0:
				_try_attack_unit(t_unit, true)
			elif absf(e_bx - position.x) <= attack_range + 50.0:
				_try_attack_base(e_bx, true)
			elif attack_timer <= 0.0:
				attack_timer = attack_cooldown * 0.85; swing_timer = 0.28
				if unit_type == "archer":
					_fire_projectile(position + Vector2((320.0 if team == 0 else -320.0), -26.0), "arrow", true)
					battlefield.play_sfx_at("arrow", position.x)
				elif unit_type == "magikill":
					_fire_projectile(position + Vector2((280.0 if team == 0 else -280.0), -26.0), "magic", true)
					battlefield.play_sfx_at("magic", position.x)
				else:
					battlefield.play_sfx_at("sword", position.x)

func _manual_mine_action() -> void:
	if attack_timer > 0.0: return
	attack_timer = 0.42; swing_timer = 0.22
	var near_mine: bool = false
	for mp in (battlefield.PLAYER_MINES if team == 0 else battlefield.ENEMY_MINES):
		if position.distance_to(mp) <= 58.0: near_mine = true; break
	if near_mine:
		carried_gold += 40 + miner_lvl * 12
		battlefield.play_sfx_at("mine", position.x)
		battlefield.spawn_spark(position + Vector2(14.0 if team == 0 else -14.0, -18.0), Color(0.98, 0.85, 0.25), 4)
	var home_x: float = battlefield.PLAYER_BASE_X if team == 0 else battlefield.ENEMY_BASE_X
	if carried_gold > 0 and absf(position.x - home_x) <= 65.0:
		battlefield.add_gold(team, carried_gold)
		battlefield.spawn_float_text(Vector2(home_x, 420.0), "+%d" % carried_gold, Color(0.98, 0.86, 0.24))
		battlefield.play_sfx_at("coin", home_x)
		carried_gold = 0

func _process_garrison(delta: float) -> void:
	if _garrison_stage == 0:
		_move_towards(_door_x, 488.0, delta)
		if absf(position.x - _door_x) <= 18.0: _garrison_stage = 1
	elif _garrison_stage == 1:
		_move_towards(_shelter_x, _shelter_y, delta)
		if absf(position.x - _shelter_x) <= 16.0: _garrison_stage = 2; is_garrisoned = true; is_inside_fort = true
	else:
		is_garrisoned = true; is_inside_fort = true

func _process_miner(delta: float) -> void:
	var home_x: float = battlefield.PLAYER_BASE_X if team == 0 else battlefield.ENEMY_BASE_X
	if mining_state == "to_mine":
		if absf(position.x - target_mine.x) <= 22.0 and absf(position.y - target_mine.y) <= 18.0:
			mining_state = "mining"; mining_timer = maxf(0.8, 1.6 - miner_lvl * 0.25)
		else: _move_towards(target_mine.x, target_mine.y, delta)
	elif mining_state == "mining":
		mining_timer -= delta
		var was_swing: bool = swing_timer > 0.0
		swing_timer = 0.2 if fmod(anim_time, 0.55) < 0.2 else 0.0
		if swing_timer > 0.0 and not was_swing:
			battlefield.play_sfx_at("mine", position.x)
			battlefield.spawn_spark(position + Vector2(14.0 if team == 0 else -14.0, -18.0), Color(0.98, 0.85, 0.25), 3)
		if mining_timer <= 0.0: carried_gold = 100 + miner_lvl * 35; mining_state = "returning"
	elif mining_state == "returning":
		if absf(position.x - home_x) <= 28.0:
			if battlefield.is_authority():
				battlefield.add_gold(team, carried_gold)
				battlefield.spawn_float_text(Vector2(home_x, 420.0), "+%d" % carried_gold, Color(0.98, 0.86, 0.24))
				battlefield.play_sfx_at("coin", home_x)
			carried_gold = 0; target_mine = battlefield.get_random_mine_pos(team); mining_state = "to_mine"
		else: _move_towards(home_x, lane_y, delta)

func _process_combat(delta: float, cmd: String) -> void:
	var target_unit = _find_nearest_enemy_unit()
	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
	if cmd == "defend":
		var defend_x: float = battlefield.get_defend_x(team, row_role, is_leader) + slot_offset_x
		var defend_y: float = 498.0 if is_leader else lane_y
		if target_unit and absf(target_unit.position.x - defend_x) <= 440.0:
			idle_action = "none"
			if absf(target_unit.position.x - position.x) <= attack_range: _try_attack_unit(target_unit)
			else: _move_towards(target_unit.position.x, target_unit.position.y, delta)
		else:
			if absf(position.x - defend_x) > 8.0 or absf(position.y - defend_y) > 4.0:
				idle_action = "none"; _move_towards(defend_x, defend_y, delta)
			else: _update_idle_exercise(delta)
		return

	idle_action = "none"
	if target_unit:
		var dist_u: float = absf(target_unit.position.x - position.x)
		if dist_u <= attack_range: _try_attack_unit(target_unit); return
		if dist_u < absf(enemy_base_x - position.x): _move_towards(target_unit.position.x, lane_y, delta); return
	if absf(enemy_base_x - position.x) <= attack_range + 30.0: _try_attack_base(enemy_base_x)
	else: _move_towards(enemy_base_x, lane_y, delta)

func _update_idle_exercise(delta: float) -> void:
	if unit_type == "giant" or unit_type == "minion": return
	if idle_action != "none":
		idle_action_timer -= delta
		if idle_action == "drill": swing_timer = 0.2 if fmod(anim_time, 0.7) < 0.22 else 0.0
		if idle_action_timer <= 0.0: idle_action = "none"; idle_cooldown = randf_range(2.2, 5.5)
	else:
		idle_cooldown -= delta
		if idle_cooldown <= 0.0:
			var roll: float = randf()
			if is_leader: idle_action = "drill"; idle_action_timer = 1.8
			elif roll < 0.30: idle_action = "pushup"; idle_action_timer = 2.6
			elif roll < 0.58: idle_action = "stretch"; idle_action_timer = 2.2
			elif roll < 0.80: idle_action = "backflip"; idle_action_timer = 0.95
			else: idle_action = "drill"; idle_action_timer = 1.7

func _move_towards(tx: float, ty: float, delta: float) -> void:
	var dx: float = tx - position.x; var dy: float = ty - position.y
	if absf(dx) > 4.0:
		position.x = clampf(position.x + signf(dx) * speed * delta, 35.0, battlefield.WORLD_WIDTH - 35.0); is_moving = true
	if absf(dy) > 2.0:
		position.y = clampf(position.y + signf(dy) * speed * 0.45 * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y); is_moving = true

func _find_nearest_enemy_unit():
	var closest = null; var best_dist: float = 99999.0
	for u in battlefield.units:
		if not is_instance_valid(u) or u == self or u.team == team or u.is_garrisoned or u.is_inside_fort: continue
		var d: float = absf(u.position.x - position.x)
		if d < best_dist: best_dist = d; closest = u
	return closest

func _try_attack_unit(target_unit, bonus: bool = false) -> void:
	if attack_timer > 0.0: return
	attack_timer = attack_cooldown * (0.8 if bonus else 1.0); swing_timer = 0.28
	var dmg: int = int(damage * (1.35 if bonus else 1.0))
	if unit_type == "archer": _fire_projectile(target_unit.position + Vector2(0, -30), "arrow", bonus); battlefield.play_sfx_at("arrow", position.x)
	elif unit_type == "magikill": _fire_projectile(target_unit.position + Vector2(0, -28), "magic", bonus); battlefield.play_sfx_at("magic", position.x)
	else:
		target_unit.take_damage(dmg)
		var kb_dir: float = 1.0 if team == 0 else -1.0
		if unit_type == "giant":
			target_unit.knockback_vx = kb_dir * 230.0; battlefield.shake_camera(5.5); battlefield.spawn_dust(target_unit.position); battlefield.play_sfx_at("giant", position.x)
		else:
			target_unit.knockback_vx = kb_dir * 65.0; battlefield.spawn_spark(target_unit.position + Vector2(0, -26), Color(1.0, 0.92, 0.65), 4); battlefield.play_sfx_at("sword", position.x)

func _try_attack_base(enemy_base_x: float, bonus: bool = false) -> void:
	if attack_timer > 0.0: return
	attack_timer = attack_cooldown; swing_timer = 0.28
	var dmg: int = int(damage * (1.3 if bonus else 1.0))
	if unit_type == "archer": _fire_projectile(Vector2(enemy_base_x, 420), "arrow", bonus); battlefield.play_sfx_at("arrow", position.x)
	elif unit_type == "magikill": _fire_projectile(Vector2(enemy_base_x, 420), "magic", bonus); battlefield.play_sfx_at("magic", position.x)
	else:
		battlefield.damage_base(1 - team, dmg)
		battlefield.shake_camera(3.5 if unit_type == "giant" else 1.8)
		battlefield.spawn_spark(Vector2(enemy_base_x + (-20 if team == 0 else 20), 430), Color(0.98, 0.85, 0.45), 5)
		battlefield.play_sfx_at("giant" if unit_type == "giant" else "sword", position.x)

func _fire_projectile(target_pos: Vector2, p_type: String, bonus: bool = false) -> void:
	var p: Node2D = Node2D.new(); p.set_script(_projectile_script); battlefield.add_child(p)
	p.setup(team, position + Vector2(14.0 if team == 0 else -14.0, -36.0 * unit_scale), target_pos, int(damage * (1.35 if bonus else 1.0)), battlefield, p_type)

func take_damage(amount: int) -> void:
	if is_inside_fort: return
	hp -= amount; hit_flash = 0.12
	battlefield.spawn_float_text(position + Vector2(randf_range(-8, 8), -58 * unit_scale), "-%d" % amount, Color(1.0, 0.42, 0.42))
	if hp <= 0:
		if is_player_controlled: battlefield.release_direct_control()
		battlefield.spawn_dust(position); battlefield.on_unit_died(self); queue_free()

func _draw_sprite(path: String, center: Vector2, sz: Vector2, rot: float = 0.0, flip_x: bool = false, tint: Color = Color.WHITE) -> bool:
	var tex: Texture2D = _get_tex(path)
	if not tex: return false
	draw_set_transform(center, rot, Vector2(-1.0 if flip_x else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _draw_jointed_limb(a: Vector2, mid: Vector2, b: Vector2, col: Color, w_upper: float, w_lower: float) -> void:
	draw_line(a, mid, col, w_upper)
	draw_circle(mid, w_upper * 0.46, col)
	draw_line(mid, b, col, w_lower)

func _draw() -> void:
	var dir: float = 1.0 if team == 0 else -1.0
	var flip_x: bool = (team == 1)
	var s: float = unit_scale
	var base_col: Color = Color(0.18, 0.58, 0.98) if team == 0 else Color(0.95, 0.28, 0.28)
	if unit_type == "minion": base_col = Color(0.56, 0.44, 0.96) if team == 0 else Color(0.88, 0.34, 0.66)
	var body_col: Color = Color.WHITE if hit_flash > 0.0 else base_col
	var head_col: Color = Color(0.92, 0.96, 1.0) if team == 0 else Color(1.0, 0.88, 0.88)
	var w_tint: Color = Net.get_tier_tint(weapon_lvl); var a_tint: Color = Net.get_tier_tint(armor_lvl); var m_tint: Color = Net.get_tier_tint(miner_lvl)

	# Selection halo ring when directly controlled by player!
	if is_player_controlled:
		var pulse: float = 0.7 + 0.3 * sin(anim_time * 8.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, 22.0 * s, 0, TAU, 28, Color(1.0, 0.86, 0.24, pulse), 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Contact ground shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 13.5 * s, Color(0, 0, 0, 0.36))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Special Push-up exercise pose
	if idle_action == "pushup":
		var pump: float = (0.5 + 0.5 * sin(anim_time * 7.5)) * 7.0 * s
		var hip: Vector2 = Vector2(-16.0 * dir * s, -6.0 * s)
		var sh: Vector2 = Vector2(10.0 * dir * s, -12.0 * s - pump)
		var hd: Vector2 = Vector2(20.0 * dir * s, -15.0 * s - pump)
		draw_line(hip, Vector2(-24.0 * dir * s, 0), body_col, 3.2 * s)
		draw_line(hip, sh, body_col, 4.4 * s)
		_draw_jointed_limb(sh, sh + Vector2(3 * dir * s, 6 * s), Vector2(12.0 * dir * s, 0), body_col, 2.8 * s, 2.4 * s)
		draw_circle(hd, 7.0 * s, head_col); draw_arc(hd, 7.0 * s, 0, TAU, 14, body_col, 2.0)
		return

	# Special Backflip somersault animation
	if idle_action == "backflip":
		var p: float = 1.0 - clampf(idle_action_timer / 0.95, 0.0, 1.0)
		draw_set_transform(Vector2(0, -24.0 * s - sin(p * PI) * 44.0 * s), -dir * p * TAU, Vector2.ONE)

	var origin_y: float = 24.0 * s if idle_action == "backflip" else 0.0
	var stretch_bob: float = sin(anim_time * 6.0) * 5.0 * s if idle_action == "stretch" else 0.0
	var walk_phase: float = sin(anim_time * 11.5) if is_moving else 0.0
	var bob: float = (absf(walk_phase) * 2.4 * s if is_moving else sin(anim_time * 2.8) * 0.9 * s) + stretch_bob
	var lean_x: float = (4.5 if unit_type == "miner" or unit_type == "giant" else (2.5 if unit_type == "sword" else 0.8)) * dir * s
	var torso_w: float = (8.8 if unit_type == "giant" else (5.6 if unit_type == "spear" else 4.2)) * s

	var hip_pos: Vector2 = Vector2(0, origin_y - 21.0 * s - bob)
	var sh_pos: Vector2 = Vector2(lean_x, origin_y - 40.0 * s - bob)

	# Jointed Legs (Hip -> Knee -> Foot)
	var l_knee: Vector2 = hip_pos + Vector2((-walk_phase * 5.0 + 3.0 * dir) * s, 10.5 * s)
	var l_foot: Vector2 = Vector2(-walk_phase * 9.0 * s, origin_y)
	var r_knee: Vector2 = hip_pos + Vector2((walk_phase * 5.0 + 3.0 * dir) * s, 10.5 * s)
	var r_foot: Vector2 = Vector2(walk_phase * 9.0 * s, origin_y)
	_draw_jointed_limb(hip_pos, l_knee, l_foot, body_col.darkened(0.14), torso_w * 0.72, torso_w * 0.58)
	_draw_jointed_limb(hip_pos, r_knee, r_foot, body_col, torso_w * 0.72, torso_w * 0.58)

	# Distinct Unit Torso / Silhouette
	if unit_type == "magikill":
		var sway: float = sin(anim_time * 4.5) * 3.0 * s
		draw_colored_polygon(PackedVector2Array([sh_pos + Vector2(-4 * s, 0), sh_pos + Vector2(4 * s, 0), Vector2(13.0 * s + sway, origin_y - 3.0 * s), Vector2(-13.0 * s + sway, origin_y - 3.0 * s)]), body_col.darkened(0.18))
		draw_line(sh_pos, Vector2(sway, origin_y - 4.0 * s), w_tint, 2.2 * s)
	elif unit_type == "giant":
		draw_colored_polygon(PackedVector2Array([hip_pos + Vector2(-8 * s, 0), hip_pos + Vector2(8 * s, 0), sh_pos + Vector2(13 * s, 0), sh_pos + Vector2(-11 * s, 0)]), body_col.darkened(0.08))
	elif unit_type == "spear":
		draw_colored_polygon(PackedVector2Array([hip_pos + Vector2(-5 * s, 0), hip_pos + Vector2(5 * s, 0), sh_pos + Vector2(8 * s, 0), sh_pos + Vector2(-8 * s, 0)]), body_col)
	else:
		draw_line(hip_pos, sh_pos, body_col, torso_w)

	# Leader golden waving pennant
	if is_leader:
		draw_line(sh_pos + Vector2(-8 * dir * s, 2 * s), sh_pos + Vector2(-8 * dir * s, -42 * s), Color(0.96, 0.80, 0.24), 2.6)
		draw_colored_polygon(PackedVector2Array([sh_pos + Vector2(-8 * dir * s, -42 * s), sh_pos + Vector2(-26 * dir * s, -34 * s + sin(anim_time * 7.0) * 3.0), sh_pos + Vector2(-8 * dir * s, -25 * s)]), Color(0.98, 0.80, 0.22))

	# Head
	var head_pos: Vector2 = sh_pos + Vector2(1.5 * dir * s, -8.5 * s)
	draw_circle(head_pos, 7.6 * s, head_col)
	draw_arc(head_pos, 7.6 * s, 0, TAU, 16, body_col, 2.2)

	# Jointed Arm (Shoulder -> Elbow -> Hand)
	var swing_rot: float = (0.76 if swing_timer > 0.0 else 0.0) * dir
	var elbow_off: Vector2 = Vector2(5.0 * dir * s, 7.0 * s) if idle_action != "stretch" else Vector2(4.0 * dir * s, -5.0 * s)
	var hand_off: Vector2 = Vector2((14.0 if swing_timer <= 0.0 else 18.0) * dir * s, (4.0 if swing_timer <= 0.0 else -2.0) * s) if idle_action != "stretch" else Vector2(10.0 * dir * s, -14.0 * s)
	var elbow: Vector2 = sh_pos + elbow_off
	var hand: Vector2 = sh_pos + hand_off
	_draw_jointed_limb(sh_pos, elbow, hand, body_col, torso_w * 0.65, torso_w * 0.52)

	if swing_timer > 0.1 and unit_type in ["sword", "spear", "giant"]:
		draw_arc(sh_pos + Vector2(12 * dir * s, 2 * s), 27.0 * s, -0.9 if dir > 0 else PI - 0.9, 0.7 if dir > 0 else PI + 0.7, 10, Color(w_tint.r, w_tint.g, w_tint.b, 0.55), 4.0)

	if idle_action == "backflip":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		if unit_type == "miner":
			# Curved leather backpack with straps & overflowing gold nuggets
			var bag_c: Vector2 = sh_pos + Vector2(-9.5 * dir * s, 8.0 * s)
			var bag_col: Color = Color(0.48, 0.30, 0.15).lerp(m_tint, 0.40)
			var bag_r: float = (6.8 + miner_lvl * 1.1) * s
			draw_line(sh_pos + Vector2(-2 * dir * s, 1 * s), bag_c, Color(0.24, 0.15, 0.08), 2.2 * s)
			draw_circle(bag_c, bag_r, bag_col)
			draw_arc(bag_c, bag_r, 0, TAU, 14, Color(0.22, 0.13, 0.06), 1.6)
			if carried_gold > 0:
				draw_circle(bag_c + Vector2(0, -bag_r * 0.65), 4.6 * s, Color(0.98, 0.84, 0.20))
				draw_circle(bag_c + Vector2(-3.2 * dir * s, -bag_r * 0.45), 3.4 * s, Color(1.0, 0.92, 0.45))
			_draw_sprite("res://assets/helmets/miner_cap.png", head_pos + Vector2(0, -5 * s), Vector2(24 * s, 18 * s), 0.0, flip_x, m_tint)
			_draw_sprite("res://assets/weapons/pickaxe.png", hand + Vector2(6 * dir * s, -6 * s), Vector2(26 * s, 26 * s), swing_rot, flip_x, m_tint)
		elif unit_type == "sword":
			_draw_sprite("res://assets/helmets/bandana.png", head_pos + Vector2(-2 * dir * s, -2 * s), Vector2(24 * s, 16 * s), 0.0, flip_x, a_tint)
			_draw_sprite("res://assets/weapons/sword.png", hand + Vector2(10 * dir * s, -10 * s), Vector2(30 * s, 30 * s), swing_rot, flip_x, w_tint)
			_draw_sprite("res://assets/weapons/shield_round.png", sh_pos + Vector2(-5 * dir * s, 7 * s), Vector2(18 * s, 18 * s), 0.0, flip_x, a_tint)
		elif unit_type == "archer":
			_draw_sprite("res://assets/helmets/archer_hood.png", head_pos + Vector2(-1 * dir * s, -3 * s), Vector2(24 * s, 20 * s), 0.0, flip_x, a_tint)
			_draw_sprite("res://assets/weapons/bow.png", hand + Vector2(4 * dir * s, -2 * s), Vector2(22 * s, 30 * s), 0.0, flip_x, w_tint)
		elif unit_type == "spear":
			_draw_sprite("res://assets/helmets/spartan.png", head_pos + Vector2(-1 * dir * s, -6 * s), Vector2(28 * s, 28 * s), 0.0, flip_x, a_tint)
			_draw_sprite("res://assets/weapons/shield_tower.png", sh_pos + Vector2(8 * dir * s, 8 * s), Vector2(21 * s, 27 * s), 0.0, flip_x, a_tint)
			_draw_sprite("res://assets/weapons/spear.png", hand + Vector2(12 * dir * s, -2 * s), Vector2(48 * s, 18 * s), swing_rot * 0.35, flip_x, w_tint)
		elif unit_type == "magikill":
			_draw_sprite("res://assets/helmets/wizard_hat.png", head_pos + Vector2(0, -10 * s), Vector2(28 * s, 28 * s), 0.0, flip_x, a_tint)
			_draw_sprite("res://assets/weapons/staff.png", hand + Vector2(6 * dir * s, -6 * s), Vector2(22 * s, 38 * s), swing_rot * 0.4, flip_x, w_tint)
		elif unit_type == "giant":
			_draw_sprite("res://assets/helmets/giant_helmet.png", head_pos + Vector2(0, -5 * s), Vector2(28 * s, 24 * s), 0.0, flip_x, a_tint)
			_draw_sprite("res://assets/weapons/club.png", hand + Vector2(10 * dir * s, -10 * s), Vector2(36 * s, 36 * s), swing_rot, flip_x, w_tint)

	if hp < max_hp:
		var bw: float = 34.0 * s; var bh: float = 4.5; var by: float = -70.0 * s - bob
		draw_rect(Rect2(-bw * 0.5, by, bw, bh), Color(0.08, 0.08, 0.12, 0.88))
		draw_rect(Rect2(-bw * 0.5, by, bw * clampf(float(hp) / float(max_hp), 0.0, 1.0), bh), Color(0.18, 0.90, 0.40) if team == 0 else Color(0.96, 0.28, 0.28))
