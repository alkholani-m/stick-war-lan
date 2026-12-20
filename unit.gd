extends Node2D

const UNIT_DATA: Dictionary = {
	"miner":    {"cost": 150,  "hp": 70,  "damage": 5,  "speed": 48.0,  "range": 38.0,  "cooldown": 1.10, "pop": 1, "scale": 0.94, "row": "mine",  "train_time": 2.8},
	"sword":    {"cost": 125,  "hp": 115, "damage": 18, "speed": 74.0,  "range": 44.0,  "cooldown": 0.78, "pop": 1, "scale": 1.02, "row": "mid",   "train_time": 2.5},
	"archer":   {"cost": 300,  "hp": 75,  "damage": 16, "speed": 60.0,  "range": 365.0, "cooldown": 1.35, "pop": 1, "scale": 1.00, "row": "back",  "train_time": 3.5},
	"spear":    {"cost": 500,  "hp": 265, "damage": 28, "speed": 52.0,  "range": 54.0,  "cooldown": 1.12, "pop": 2, "scale": 1.14, "row": "front", "train_time": 5.0},
	"magikill": {"cost": 1200, "hp": 135, "damage": 32, "speed": 44.0,  "range": 310.0, "cooldown": 2.6,  "pop": 3, "scale": 1.10, "row": "back",  "train_time": 7.5},
	"giant":    {"cost": 1500, "hp": 800, "damage": 66, "speed": 36.0,  "range": 70.0,  "cooldown": 1.85, "pop": 4, "scale": 1.78, "row": "front", "train_time": 9.0},
	"minion":   {"cost": 0,    "hp": 55,  "damage": 12, "speed": 68.0,  "range": 36.0,  "cooldown": 0.95, "pop": 0, "scale": 0.74, "row": "front", "train_time": 0.5},
}

static var _tex_cache: Dictionary = {}

var team: int = 0
var unit_type: String = "sword"
var is_leader: bool = false
var is_player_controlled: bool = false
var facing_dir: float = 1.0

var max_hp: int = 100
var hp: int = 100
var damage: int = 18
var speed: float = 64.0
var attack_range: float = 42.0
var attack_cooldown: float = 0.8
var pop_cost: int = 1
var unit_scale: float = 1.0
var row_role: String = "mid"

var weapon_lvl: int = 0
var armor_lvl: int = 0
var miner_lvl: int = 0

var attack_timer: float = 0.0
var summon_timer: float = 4.5
var summon_cooldown: float = 7.5
var anim_time: float = 0.0
var swing_timer: float = 0.0
var leap_timer: float = 0.0
var leap_vx: float = 0.0
var has_leapt_to_target: bool = false
var combo_step: int = 0
var hit_flash: float = 0.0
var knockback_vx: float = 0.0
var battlefield: Node2D = null

var smooth_arm_angle: float = 1.25
var smooth_shield_angle: float = 1.75
var smooth_weapon_rot: float = 0.45
var smooth_torso_lean: float = 0.0
var smooth_bob: float = 0.0

var is_dying: bool = false
var death_timer: float = 5.0

var shield_mode: String = "none"
var has_spear: bool = true
var spear_regen_timer: float = 0.0
var squad_sub_row: int = 0

var lane_y: float = 498.0
var slot_offset_x: float = 0.0
var is_moving: bool = false
var _dust_timer: float = 0.0
var _was_leaping: bool = false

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
var target_mine: Vector2 = Vector2(475.0, 480.0)

var _projectile_script = preload("res://projectile.gd")

func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path): return _tex_cache[path]
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path); _tex_cache[path] = t; return t
	_tex_cache[path] = null; return null

func _get_tiered_tex(folder: String, base_name: String, lvl: int) -> String:
	for i in range(clampi(lvl, 0, 3), -1, -1):
		var path: String = "%s/%s_%d.png" % [folder, base_name, i]
		if ResourceLoader.exists(path):
			return path
	return "%s/%s.png" % [folder, base_name]

func setup(p_team: int, p_type: String, p_bf: Node2D, p_lane_y: float = 498.0, p_slot_x: float = 0.0, p_upgrades: Dictionary = {}, p_leader: bool = false) -> void:
	team = p_team; unit_type = p_type; battlefield = p_bf; lane_y = p_lane_y; slot_offset_x = p_slot_x; is_leader = p_leader
	facing_dir = 1.0 if team == 0 else -1.0
	weapon_lvl = int(p_upgrades.get("weapon", 0)); armor_lvl = int(p_upgrades.get("armor", 0)); miner_lvl = int(p_upgrades.get("miner", 0))
	idle_cooldown = randf_range(1.2, 4.8)

	var data: Dictionary = UNIT_DATA[p_type]
	max_hp = int(float(data["hp"]) * (1.0 + armor_lvl * 0.22))
	hp = max_hp
	damage = int(float(data["damage"]) * (1.0 + weapon_lvl * 0.22))
	speed = float(data["speed"]) * (1.0 + miner_lvl * 0.08 if p_type == "miner" else 1.0)
	attack_range = data["range"]; attack_cooldown = data["cooldown"]
	pop_cost = data["pop"]; unit_scale = data["scale"]; row_role = data["row"]
	position.y = lane_y

	_door_x = battlefield.PLAYER_FORT_DOOR_X if team == 0 else battlefield.ENEMY_FORT_DOOR_X
	var shelters: Array = battlefield.get_shelter_positions(team)
	var pick: Vector2 = shelters[randi() % shelters.size()]
	_shelter_x = pick.x; _shelter_y = pick.y
	if unit_type == "miner" and battlefield: target_mine = battlefield.get_random_mine_pos(team)

func _process(delta: float) -> void:
	if not battlefield or not battlefield.match_started: return
	anim_time += delta

	if is_dying:
		death_timer -= delta
		modulate.a = clampf(death_timer / 1.2, 0.0, 1.0)
		if death_timer <= 0.0: queue_free()
		queue_redraw()
		return

	if battlefield.game_over:
		_update_pendulum_pose(delta, 0.0, false)
		queue_redraw()
		return

	attack_timer = maxf(0.0, attack_timer - delta)
	swing_timer = maxf(0.0, swing_timer - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	is_moving = false

	if leap_timer > 0.0:
		_was_leaping = true
		leap_timer = maxf(0.0, leap_timer - delta)
		position.x = clampf(position.x + leap_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
	elif _was_leaping:
		_was_leaping = false
		battlefield.spawn_dust(position)

	if unit_type == "spear" and not has_spear:
		spear_regen_timer -= delta
		if spear_regen_timer <= 0.0: has_spear = true

	if unit_type == "magikill":
		summon_timer = maxf(0.0, summon_timer - delta)

	if absf(knockback_vx) > 2.0:
		position.x = clampf(position.x + knockback_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		knockback_vx = lerpf(knockback_vx, 0.0, delta * 9.0)

	if unit_type != "miner" and not is_player_controlled:
		var push_y: float = 0.0
		var push_x: float = 0.0
		for other in battlefield.units:
			if not is_instance_valid(other) or other == self or other.is_dying or other.is_inside_fort: continue
			if other.unit_type == "miner": continue
			var diff: Vector2 = position - other.position
			var dist_sq: float = diff.length_squared()
			if dist_sq > 0.1 and dist_sq < 900.0:
				var d: float = sqrt(dist_sq)
				var strength: float = (30.0 - d) / 30.0
				push_x += (diff.x / d) * strength * 22.0
				push_y += (diff.y / d) * strength * 32.0
		if absf(push_x) > 0.5:
			position.x = clampf(position.x + push_x * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		if absf(push_y) > 0.5:
			position.y = clampf(position.y + push_y * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)

	if is_player_controlled:
		visible = true; is_inside_fort = false; is_garrisoned = false; idle_action = "none"
		_process_direct_control(delta)
	else:
		shield_mode = "none"
		var cmd: String = battlefield.get_army_command(team)
		if cmd == "garrison":
			idle_action = "none"
			_process_garrison(delta)
			visible = not is_inside_fort
		else:
			if is_inside_fort or is_garrisoned:
				is_inside_fort = false; is_garrisoned = false; _garrison_stage = 0; visible = true; position.x = _door_x
			if unit_type == "magikill" and summon_timer <= 0.0:
				if battlefield.is_authority() and battlefield.try_summon_minion(self):
					summon_timer = summon_cooldown
			if unit_type == "miner": idle_action = "none"; _process_miner(delta)
			else: _process_combat(delta, cmd)

	var wp: float = sin(anim_time * 7.8) if is_moving else 0.0
	_update_pendulum_pose(delta, wp, is_moving)

	if is_moving:
		_dust_timer -= delta
		if _dust_timer <= 0.0: _dust_timer = 0.44; battlefield.spawn_dust(position + Vector2(0, 1))
	if visible:
		queue_redraw()

func _update_pendulum_pose(delta: float, walk_phase: float, moving: bool) -> void:
	var target_arm: float = 1.25
	var target_shield: float = 1.85
	var target_wrot: float = 0.55
	var target_lean: float = 0.8
	var target_bob: float = sin(anim_time * 2.6) * 0.9

	if unit_type == "miner": target_lean = 7.4 if carried_gold > 0 else 4.8
	elif unit_type == "giant": target_lean = 5.2
	elif unit_type == "sword": target_lean = 3.2 if moving else 1.8
	elif unit_type == "spear": target_lean = 2.0 if moving else 1.0

	if moving:
		target_arm = 1.57 - walk_phase * 0.78
		target_shield = 1.57 + walk_phase * 0.70
		target_bob = absf(walk_phase) * 3.0
		if unit_type == "spear":
			target_arm = 1.57 - walk_phase * 0.45
			target_wrot = -walk_phase * 0.16
		elif unit_type == "sword":
			target_wrot = target_arm - 0.55
		else:
			target_wrot = (target_arm - 1.57) * 0.65
	else:
		if unit_type == "spear": target_arm = 1.38; target_shield = 1.72; target_wrot = 0.05
		elif unit_type == "sword": target_arm = 1.28; target_shield = 1.88; target_wrot = 0.65
		else: target_arm = 1.25; target_shield = 1.80; target_wrot = 0.25

	if leap_timer > 0.0:
		target_arm = -1.35; target_wrot = -1.25; target_lean = 5.5
	elif swing_timer > 0.0:
		if unit_type == "spear":
			if combo_step == 0: target_arm = 0.12; target_wrot = 0.04; target_lean = 4.6
			elif combo_step == 1: target_arm = 2.05; target_wrot = -0.18; target_lean = -1.5
			else: target_arm = 1.75; target_shield = 0.10; target_wrot = -0.10; target_lean = 5.2
		else:
			if combo_step == 0: target_arm = 0.15; target_wrot = 0.15; target_lean = 4.8
			elif combo_step == 1: target_arm = 2.15; target_wrot = -0.35; target_lean = -1.8
			else: target_arm = -0.85; target_wrot = 0.95; target_lean = 5.5
	elif battlefield and battlefield.game_over and battlefield.winner_team == team:
		target_arm = -1.20; target_wrot = -0.55; target_lean = 0.5
	elif idle_action == "stretch":
		target_arm = -1.05; target_bob = sin(anim_time * 6.0) * 5.0

	if unit_type == "spear":
		if shield_mode == "up": target_shield = -1.25
		elif shield_mode == "front": target_shield = 0.15

	if hit_flash > 0.0: target_lean -= 3.8

	var blend: float = clampf(delta * 10.5, 0.0, 1.0)
	var atk_blend: float = clampf(delta * 16.0, 0.0, 1.0) if (swing_timer > 0.0 or leap_timer > 0.0) else blend
	smooth_arm_angle = lerpf(smooth_arm_angle, target_arm, atk_blend)
	smooth_shield_angle = lerpf(smooth_shield_angle, target_shield, blend)
	smooth_weapon_rot = lerpf(smooth_weapon_rot, target_wrot, atk_blend)
	smooth_torso_lean = lerpf(smooth_torso_lean, target_lean, blend)
	smooth_bob = lerpf(smooth_bob, target_bob, blend)

func trigger_spear_throw() -> void:
	if unit_type != "spear" or not has_spear or is_dying: return
	has_spear = false; spear_regen_timer = 5.0; swing_timer = 0.34
	var t_unit = _find_nearest_enemy_unit()
	var end_p: Vector2 = t_unit.position + Vector2(0, -30.0) if t_unit else position + Vector2(facing_dir * 320.0, -20.0)
	var p: Node2D = Node2D.new(); p.set_script(_projectile_script); battlefield.add_child(p)
	p.setup(team, position + Vector2(facing_dir * 16.0, -40.0 * unit_scale), end_p, int(damage * 1.4), battlefield, "thrown_spear")
	battlefield.play_sfx_at("sword", position.x)

func trigger_magikill_summon() -> void:
	if unit_type != "magikill" or summon_timer > 0.0 or is_dying: return
	if battlefield.try_summon_minion(self):
		summon_timer = summon_cooldown
		battlefield.play_sfx_at("magic", position.x)

func _process_direct_control(delta: float) -> void:
	var mv_x: float = battlefield.direct_move_x
	var mv_y: float = battlefield.direct_move_y
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv_x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv_x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv_y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv_y -= 1.0

	if unit_type == "spear": shield_mode = battlefield.direct_shield_mode

	var spd_mult: float = 1.15
	if unit_type == "miner" and carried_gold > 0: spd_mult = 0.68
	if unit_type == "spear" and shield_mode != "none": spd_mult = 0.42
	var move_spd: float = speed * spd_mult

	if absf(mv_x) > 0.08:
		position.x = clampf(position.x + mv_x * move_spd * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		facing_dir = 1.0 if mv_x > 0.0 else -1.0
		is_moving = true
	if absf(mv_y) > 0.08:
		position.y = clampf(position.y + mv_y * move_spd * 0.55 * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
		is_moving = true

	if unit_type == "miner":
		if battlefield.direct_mine_held: _manual_mine_action()
		elif battlefield.direct_attack_held or Input.is_key_pressed(KEY_SPACE): _manual_miner_fight()
		return

	var want_atk: bool = battlefield.direct_attack_held or Input.is_key_pressed(KEY_SPACE)
	if want_atk and unit_type != "archer":
		var t_unit = _find_nearest_enemy_unit()
		var e_bx: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
		if t_unit and absf(t_unit.position.x - position.x) <= attack_range + 30.0:
			_try_attack_unit(t_unit, true)
		elif absf(e_bx - position.x) <= attack_range + 50.0:
			_try_attack_base(e_bx, true)
		elif attack_timer <= 0.0:
			attack_timer = attack_cooldown * 0.85; swing_timer = 0.34
			combo_step = (combo_step + 1) % 3
			if unit_type == "sword": leap_timer = 0.34; leap_vx = facing_dir * 145.0
			if unit_type == "magikill":
				_fire_projectile(position + Vector2(facing_dir * 280.0, -30.0), "magic", true)
				battlefield.play_sfx_at("magic", position.x)
			else:
				battlefield.play_sfx_at("sword", position.x)

func fire_aimed_arrow(launch_vel: Vector2) -> void:
	if attack_timer > 0.0 or is_dying: return
	attack_timer = 0.55; swing_timer = 0.24
	facing_dir = 1.0 if launch_vel.x >= 0.0 else -1.0
	var p: Node2D = Node2D.new(); p.set_script(_projectile_script); battlefield.add_child(p)
	p.setup(team, position + Vector2(facing_dir * 16.0, -40.0 * unit_scale), Vector2.ZERO, int(damage * 1.45), battlefield, "arrow", launch_vel)
	battlefield.last_player_arrow = p
	battlefield.play_sfx_at("arrow", position.x)

func _manual_mine_action() -> void:
	if attack_timer > 0.0: return
	attack_timer = 0.65; swing_timer = 0.26
	var near_mine: bool = false
	for mp in (battlefield.PLAYER_MINES if team == 0 else battlefield.ENEMY_MINES):
		if position.distance_to(mp) <= 68.0: near_mine = true; break
	if near_mine:
		carried_gold += 25 + miner_lvl * 10
		battlefield.play_sfx_at("mine", position.x)
		battlefield.spawn_spark(position + Vector2(facing_dir * 14.0, -18.0), Color(0.98, 0.85, 0.25), 4)
	var home_x: float = battlefield.PLAYER_BASE_X if team == 0 else battlefield.ENEMY_BASE_X
	if carried_gold > 0 and absf(position.x - home_x) <= 75.0:
		battlefield.add_gold(team, carried_gold)
		battlefield.spawn_float_text(Vector2(home_x, 420.0), "+%d" % carried_gold, Color(0.98, 0.86, 0.24))
		battlefield.play_sfx_at("coin", home_x)
		carried_gold = 0

func _manual_miner_fight() -> void:
	if attack_timer > 0.0: return
	attack_timer = 1.05; swing_timer = 0.28
	var t_unit = _find_nearest_enemy_unit()
	if t_unit and absf(t_unit.position.x - position.x) <= 46.0:
		t_unit.take_damage(4)
		battlefield.spawn_spark(t_unit.position + Vector2(0, -28), Color(1.0, 0.92, 0.65), 3)
	battlefield.play_sfx_at("sword", position.x)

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
		if absf(position.x - target_mine.x) <= 24.0 and absf(position.y - target_mine.y) <= 18.0:
			mining_state = "mining"; mining_timer = maxf(1.8, 3.5 - miner_lvl * 0.40)
			facing_dir = 1.0 if target_mine.x >= position.x else -1.0
		else: _move_towards(target_mine.x, target_mine.y, delta)
	elif mining_state == "mining":
		mining_timer -= delta
		var was_swing: bool = swing_timer > 0.0
		swing_timer = 0.24 if fmod(anim_time, 0.72) < 0.24 else 0.0
		if swing_timer > 0.0 and not was_swing:
			battlefield.play_sfx_at("mine", position.x)
			battlefield.spawn_spark(position + Vector2(facing_dir * 14.0, -18.0), Color(0.98, 0.85, 0.25), 3)
		if mining_timer <= 0.0: carried_gold = 70 + miner_lvl * 25; mining_state = "returning"
	elif mining_state == "returning":
		if absf(position.x - home_x) <= 32.0:
			if battlefield.is_authority():
				battlefield.add_gold(team, carried_gold)
				battlefield.spawn_float_text(Vector2(home_x, 420.0), "+%d" % carried_gold, Color(0.98, 0.86, 0.24))
				battlefield.play_sfx_at("coin", home_x)
			carried_gold = 0; target_mine = battlefield.get_random_mine_pos(team); mining_state = "to_mine"
		else: _move_towards(home_x, lane_y, delta)

func _process_combat(delta: float, cmd: String) -> void:
	if unit_type == "spear":
		var incoming_arrow: bool = battlefield.has_enemy_archer_in_range(team, position.x, 460.0)
		if incoming_arrow: shield_mode = "up" if squad_sub_row >= 1 else "front"
		else: shield_mode = "none"

	var target_unit = _find_nearest_enemy_unit()
	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
	if cmd == "defend":
		var fpos: Vector2 = battlefield.get_formation_pos(self)
		if target_unit and absf(target_unit.position.x - fpos.x) <= 440.0:
			idle_action = "none"
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			var dist_u: float = absf(target_unit.position.x - position.x)
			if unit_type == "sword" and not has_leapt_to_target and dist_u <= 110.0 and dist_u >= 52.0:
				has_leapt_to_target = true; leap_timer = 0.36; leap_vx = facing_dir * 160.0
				combo_step = 2; swing_timer = 0.36; return
			if dist_u <= attack_range: _try_attack_unit(target_unit)
			else: _move_towards(target_unit.position.x, target_unit.position.y, delta)
		else:
			has_leapt_to_target = false
			if absf(position.x - fpos.x) > 8.0 or absf(position.y - fpos.y) > 4.0:
				idle_action = "none"; _move_towards(fpos.x, fpos.y, delta)
			else:
				facing_dir = 1.0 if team == 0 else -1.0
				_update_idle_exercise(delta)
		return

	idle_action = "none"
	if target_unit:
		var dist_u: float = absf(target_unit.position.x - position.x)
		if unit_type == "sword" and not has_leapt_to_target and dist_u <= 110.0 and dist_u >= 52.0:
			has_leapt_to_target = true; facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			leap_timer = 0.36; leap_vx = facing_dir * 160.0; combo_step = 2; swing_timer = 0.36; return
		if dist_u <= attack_range:
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			_try_attack_unit(target_unit); return
		if unit_type == "spear" and has_spear and dist_u <= 290.0 and dist_u >= 110.0 and randf() < 0.015:
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			trigger_spear_throw(); return
		if dist_u < absf(enemy_base_x - position.x): _move_towards(target_unit.position.x, lane_y, delta); return
	if absf(enemy_base_x - position.x) <= attack_range + 30.0:
		facing_dir = 1.0 if enemy_base_x >= position.x else -1.0
		_try_attack_base(enemy_base_x)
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
	var spd_mult: float = 1.0
	if unit_type == "miner" and carried_gold > 0: spd_mult = 0.65
	if unit_type == "spear" and shield_mode != "none": spd_mult = 0.42
	var move_spd: float = speed * spd_mult
	if absf(dx) > 4.0:
		facing_dir = 1.0 if dx > 0.0 else -1.0
		position.x = clampf(position.x + signf(dx) * move_spd * delta, 35.0, battlefield.WORLD_WIDTH - 35.0); is_moving = true
	if absf(dy) > 2.0:
		position.y = clampf(position.y + signf(dy) * move_spd * 0.45 * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y); is_moving = true

func _find_nearest_enemy_unit():
	var closest = null; var best_dist: float = 99999.0
	for u in battlefield.units:
		if not is_instance_valid(u) or u == self or u.team == team or u.is_garrisoned or u.is_inside_fort or u.is_dying: continue
		var d: float = absf(u.position.x - position.x)
		if d < best_dist: best_dist = d; closest = u
	return closest

func _try_attack_unit(target_unit, bonus: bool = false) -> void:
	if attack_timer > 0.0: return
	attack_timer = attack_cooldown * (0.8 if bonus else 1.0); swing_timer = 0.36
	var is_shield_bash: bool = (unit_type == "spear" and combo_step == 2)
	combo_step = (combo_step + 1) % 3
	var dmg: int = int(damage * (1.35 if bonus else 1.0))
	if unit_type == "spear" and not has_spear: dmg = int(dmg * 0.55)
	if unit_type == "archer": _fire_projectile(target_unit.position + Vector2(0, -34), "arrow", bonus); battlefield.play_sfx_at("arrow", position.x)
	elif unit_type == "magikill": _fire_projectile(target_unit.position + Vector2(0, -32), "magic", bonus); battlefield.play_sfx_at("magic", position.x)
	else:
		target_unit.take_damage(dmg)
		var kb_dir: float = facing_dir
		if unit_type == "giant":
			target_unit.knockback_vx = kb_dir * 200.0
			battlefield.shake_camera(6.5)
			battlefield.spawn_dust(target_unit.position)
			battlefield.spawn_ground_crack(position + Vector2(facing_dir * 42.0, 2.0))
			battlefield.play_sfx_at("giant", position.x)
		elif is_shield_bash:
			target_unit.knockback_vx = kb_dir * 135.0; battlefield.shake_camera(2.5); battlefield.spawn_spark(target_unit.position + Vector2(0, -30), Color(0.95, 0.90, 0.65), 6); battlefield.play_sfx_at("giant", position.x)
		else:
			target_unit.knockback_vx = kb_dir * 48.0; battlefield.spawn_spark(target_unit.position + Vector2(0, -30), Color(1.0, 0.92, 0.65), 4); battlefield.play_sfx_at("sword", position.x)

func _try_attack_base(enemy_base_x: float, bonus: bool = false) -> void:
	if attack_timer > 0.0: return
	attack_timer = attack_cooldown; swing_timer = 0.34
	combo_step = (combo_step + 1) % 3
	var dmg: int = int(damage * (1.3 if bonus else 1.0))
	if unit_type == "spear" and not has_spear: dmg = int(dmg * 0.55)
	if unit_type == "archer": _fire_projectile(Vector2(enemy_base_x, 420), "arrow", bonus); battlefield.play_sfx_at("arrow", position.x)
	elif unit_type == "magikill": _fire_projectile(Vector2(enemy_base_x, 420), "magic", bonus); battlefield.play_sfx_at("magic", position.x)
	else:
		battlefield.damage_base(1 - team, dmg)
		battlefield.shake_camera(4.5 if unit_type == "giant" else 1.8)
		if unit_type == "giant":
			battlefield.spawn_ground_crack(position + Vector2(facing_dir * 42.0, 2.0))
		battlefield.spawn_spark(Vector2(enemy_base_x + (-20 if team == 0 else 20), 430), Color(0.98, 0.85, 0.45), 5)
		battlefield.play_sfx_at("giant" if unit_type == "giant" else "sword", position.x)

func _fire_projectile(target_pos: Vector2, p_type: String, bonus: bool = false) -> void:
	var p: Node2D = Node2D.new(); p.set_script(_projectile_script); battlefield.add_child(p)
	p.setup(team, position + Vector2(facing_dir * 14.0, -42.0 * unit_scale), target_pos, int(damage * (1.35 if bonus else 1.0)), battlefield, p_type)

func take_damage(amount: int) -> void:
	if is_inside_fort or is_dying: return
	hp -= amount; hit_flash = 0.12
	battlefield.spawn_float_text(position + Vector2(randf_range(-8, 8), -66 * unit_scale), "-%d" % amount, Color(1.0, 0.42, 0.42))
	if hp <= 0:
		is_dying = true; death_timer = 5.0
		if is_player_controlled: battlefield.release_direct_control()
		battlefield.spawn_blood(position)
		battlefield.spawn_dust(position)
		battlefield.on_unit_died(self)

# Draw sprite anchored at its handle/pivot point so weapons attach directly to the hand with zero gap!
func _draw_sprite_anchored(path: String, pivot: Vector2, sz: Vector2, local_offset: Vector2, rot: float = 0.0, flip_x: bool = false, tint: Color = Color.WHITE) -> bool:
	var tex: Texture2D = _get_tex(path)
	if not tex: return false
	draw_set_transform(pivot, rot, Vector2(-1.0 if flip_x else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-sz * 0.5 + local_offset, sz), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

func _draw_outlined_limb(a: Vector2, mid: Vector2, b: Vector2, fill_col: Color, w_upper: float, w_lower: float, outline_w: float = 2.0) -> void:
	var out_col: Color = Color(0.05, 0.05, 0.06)
	draw_line(a, mid, out_col, w_upper + outline_w)
	draw_circle(mid, (w_upper + outline_w) * 0.46, out_col)
	draw_line(mid, b, out_col, w_lower + outline_w)
	draw_line(a, mid, fill_col, w_upper)
	draw_circle(mid, w_upper * 0.44, fill_col)
	draw_line(mid, b, fill_col, w_lower)

func _draw() -> void:
	var dir: float = facing_dir
	var flip_x: bool = (facing_dir < 0.0)
	var s: float = unit_scale
	var team_col: Color = Color(0.18, 0.58, 0.98) if team == 0 else Color(0.95, 0.24, 0.24)
	if unit_type == "minion": team_col = Color(0.56, 0.44, 0.96) if team == 0 else Color(0.88, 0.34, 0.66)

	var stick_fill: Color = Color.WHITE if hit_flash > 0.0 else (Color(0.14, 0.15, 0.18) if team == 0 else Color(0.42, 0.08, 0.09))
	var stick_back: Color = Color.WHITE if hit_flash > 0.0 else (Color(0.09, 0.10, 0.12) if team == 0 else Color(0.28, 0.04, 0.05))
	var out_col: Color = Color(0.04, 0.04, 0.05)

	var w_tint: Color = Net.get_tier_tint(weapon_lvl)
	var a_tint: Color = Net.get_tier_tint(armor_lvl)
	var m_tint: Color = Net.get_tier_tint(miner_lvl)

	if is_dying:
		var fall_prog: float = clampf((5.0 - death_timer) / 0.35, 0.0, 1.0)
		draw_set_transform(Vector2(0, -6.0 * s), -dir * fall_prog * 1.48, Vector2.ONE)

	var celeb_y: float = 0.0
	if not is_dying and battlefield and battlefield.game_over and battlefield.winner_team == team:
		celeb_y = -absf(sin(anim_time * 7.5 + float(get_instance_id() % 7))) * 22.0 * s

	var leap_y: float = -sin((leap_timer / 0.36) * PI) * 34.0 * s if leap_timer > 0.0 else 0.0

	if not is_dying and is_player_controlled:
		var pulse: float = 0.7 + 0.3 * sin(anim_time * 8.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, 24.0 * s, 0, TAU, 28, Color(1.0, 0.86, 0.24, pulse), 4.2)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 15.0 * s, Color(0, 0, 0, 0.36))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying and idle_action == "pushup":
		var pump: float = (0.5 + 0.5 * sin(anim_time * 7.5)) * 7.0 * s
		var hip: Vector2 = Vector2(-18.0 * dir * s, -6.0 * s)
		var sh: Vector2 = Vector2(11.0 * dir * s, -12.0 * s - pump)
		var hd: Vector2 = Vector2(21.0 * dir * s, -15.0 * s - pump)
		draw_line(hip, Vector2(-26.0 * dir * s, 0), out_col, 5.5 * s)
		draw_line(hip, Vector2(-26.0 * dir * s, 0), stick_fill, 3.6 * s)
		draw_line(hip, sh, out_col, 7.0 * s)
		draw_line(hip, sh, stick_fill, 4.8 * s)
		_draw_outlined_limb(sh, sh + Vector2(3 * dir * s, 6 * s), Vector2(12.0 * dir * s, 0), stick_fill, 3.4 * s, 3.0 * s, 1.8 * s)
		draw_circle(hd, 8.2 * s, stick_fill); draw_arc(hd, 8.2 * s, 0, TAU, 16, out_col, 2.2)
		return

	if not is_dying and idle_action == "backflip":
		var p: float = 1.0 - clampf(idle_action_timer / 0.95, 0.0, 1.0)
		draw_set_transform(Vector2(0, -28.0 * s - sin(p * PI) * 44.0 * s), -dir * p * TAU, Vector2.ONE)

	# Taller, slimmer Stick War: Legacy proportions with wider athletic stride!
	var origin_y: float = (28.0 * s if (not is_dying and idle_action == "backflip") else 0.0) + celeb_y + leap_y
	var walk_phase: float = sin(anim_time * 7.8) if (is_moving and not is_dying) else 0.0
	var bob: float = smooth_bob * s
	var lean_x: float = smooth_torso_lean * dir * s
	var torso_w: float = (9.5 if unit_type == "giant" else (6.2 if unit_type == "spear" else 5.2)) * s

	var hip_pos: Vector2 = Vector2(0, origin_y - 27.0 * s - bob)
	var sh_pos: Vector2 = Vector2(lean_x, origin_y - 47.0 * s - bob)

	# Wide stride with clearly bent knees like the official game
	var l_knee: Vector2 = hip_pos + Vector2((-walk_phase * 8.5 + 4.8 * dir) * s, 13.5 * s)
	var l_foot: Vector2 = Vector2(-walk_phase * 14.5 * s, origin_y)
	var r_knee: Vector2 = hip_pos + Vector2((walk_phase * 8.5 + 4.8 * dir) * s, 13.5 * s)
	var r_foot: Vector2 = Vector2(walk_phase * 14.5 * s, origin_y)
	_draw_outlined_limb(hip_pos, l_knee, l_foot, stick_back, torso_w * 0.78, torso_w * 0.66, 2.0 * s)
	_draw_outlined_limb(hip_pos, r_knee, r_foot, stick_fill, torso_w * 0.78, torso_w * 0.66, 2.0 * s)

	var arm_len: float = 19.5 * s
	var w_dir_vec: Vector2 = Vector2(cos(smooth_arm_angle) * dir, sin(smooth_arm_angle))
	var w_elbow: Vector2 = sh_pos + w_dir_vec * (arm_len * 0.52)
	var hand: Vector2 = sh_pos + w_dir_vec * arm_len

	var sh_dir_vec: Vector2 = Vector2(cos(smooth_shield_angle) * dir, sin(smooth_shield_angle))
	var sh_elbow: Vector2 = sh_pos + sh_dir_vec * (arm_len * 0.48)
	var sh_hand: Vector2 = sh_pos + sh_dir_vec * (arm_len * 0.88)

	if unit_type in ["sword", "spear"]:
		_draw_outlined_limb(sh_pos, sh_elbow, sh_hand, stick_back, torso_w * 0.68, torso_w * 0.58, 1.8 * s)

	if unit_type == "archer":
		_draw_sprite_anchored("res://assets/weapons/quiver.png", sh_pos + Vector2(-7.0 * dir * s, 6.0 * s + walk_phase * 1.5 * s), Vector2(26.0 * s, 30.0 * s), Vector2.ZERO, -0.18 * dir, flip_x, Color.WHITE)

	if unit_type == "magikill":
		var sway: float = sin(anim_time * 4.2) * 3.0 * s
		var robe: PackedVector2Array = PackedVector2Array([sh_pos + Vector2(-4 * s, 0), sh_pos + Vector2(4 * s, 0), Vector2(13.5 * s + sway, origin_y - 3.0 * s), Vector2(-13.5 * s + sway, origin_y - 3.0 * s)])
		draw_colored_polygon(robe, stick_back)
		draw_line(sh_pos, Vector2(sway, origin_y - 4.0 * s), team_col, 2.4 * s)
	elif unit_type == "giant":
		draw_colored_polygon(PackedVector2Array([hip_pos + Vector2(-8 * s, 0), hip_pos + Vector2(8 * s, 0), sh_pos + Vector2(13 * s, 0), sh_pos + Vector2(-11 * s, 0)]), stick_fill)
	elif unit_type == "spear":
		draw_colored_polygon(PackedVector2Array([hip_pos + Vector2(-5.5 * s, 0), hip_pos + Vector2(5.5 * s, 0), sh_pos + Vector2(8 * s, 0), sh_pos + Vector2(-8 * s, 0)]), stick_fill)
	else:
		draw_line(hip_pos, sh_pos, out_col, torso_w + 2.2 * s)
		draw_line(hip_pos, sh_pos, stick_fill, torso_w)
		draw_line(hip_pos + Vector2(-3.2 * s, -2.0 * s), hip_pos + Vector2(3.2 * s, -2.0 * s), team_col, 3.0 * s)

	if is_leader:
		draw_line(sh_pos + Vector2(-7 * dir * s, 2 * s), sh_pos + Vector2(-7 * dir * s, -44 * s), Color(0.96, 0.80, 0.24), 2.5)
		draw_colored_polygon(PackedVector2Array([sh_pos + Vector2(-7 * dir * s, -44 * s), sh_pos + Vector2(-27 * dir * s, -36 * s + sin(anim_time * 7.0) * 3.0), sh_pos + Vector2(-7 * dir * s, -27 * s)]), Color(0.98, 0.80, 0.22))

	var head_pos: Vector2 = sh_pos + Vector2(1.5 * dir * s, -8.8 * s)
	draw_circle(head_pos, 8.2 * s, stick_fill)
	draw_arc(head_pos, 8.2 * s, 0, TAU, 18, out_col, 2.2)
	draw_circle(head_pos + Vector2(3.2 * dir * s, -1.0 * s), 1.3 * s, Color(0.95, 0.96, 1.0) if team == 0 else Color(1.0, 0.48, 0.48))

	_draw_outlined_limb(sh_pos, w_elbow, hand, stick_fill, torso_w * 0.72, torso_w * 0.60, 1.8 * s)

	var weapon_rot: float = smooth_weapon_rot * dir
	if swing_timer > 0.1 and unit_type in ["sword", "spear", "giant"]:
		draw_arc(sh_pos + Vector2(12 * dir * s, 2 * s), 28.0 * s, -0.9 if dir > 0 else PI - 0.9, 0.7 if dir > 0 else PI + 0.7, 10, Color(w_tint.r, w_tint.g, w_tint.b, 0.55), 3.8)

	# Weapons anchored DIRECTLY at `hand` so there is ZERO gap between handle and fist!
	if unit_type == "miner":
		var drag_bob: float = sin(anim_time * 7.8) * 2.0 * s if (is_moving and not is_dying) else 0.0
		var bag_x: float = (-24.0 if carried_gold > 0 else -18.0) * dir * s
		var bag_y: float = (-12.0 if carried_gold > 0 else -16.0) * s + drag_bob + celeb_y
		var bag_c: Vector2 = Vector2(bag_x, bag_y)
		draw_line(sh_pos + Vector2(-2.0 * dir * s, 2.0 * s), bag_c + Vector2(7.0 * dir * s, -7.0 * s), Color(0.28, 0.16, 0.07), 2.4 * s)
		draw_line(sh_pos + Vector2(1.0 * dir * s, 4.0 * s), bag_c + Vector2(5.0 * dir * s, -4.0 * s), Color(0.22, 0.12, 0.05), 2.0 * s)
		var bag_base: String = "bag_full" if carried_gold > 0 else "bag"
		_draw_sprite_anchored(_get_tiered_tex("res://assets/bags", bag_base, miner_lvl), bag_c, Vector2(36.0 * s, 36.0 * s), Vector2.ZERO, (-0.18 if carried_gold > 0 else 0.0) * dir, flip_x, Color.WHITE)
		var cap_path: String = _get_tiered_tex("res://assets/helmets", "miner_cap", miner_lvl)
		_draw_sprite_anchored(cap_path, head_pos + Vector2(0, -5.0 * s), Vector2(30.0 * s, 28.0 * s), Vector2.ZERO, 0.0, flip_x, Color.WHITE if "miner_cap_" in cap_path else m_tint)
		var pick_path: String = _get_tiered_tex("res://assets/weapons", "pickaxe", miner_lvl)
		_draw_sprite_anchored(pick_path, hand, Vector2(34.0 * s, 34.0 * s), Vector2(4.0 * s, -10.0 * s), weapon_rot, flip_x, Color.WHITE if "pickaxe_" in pick_path else m_tint)
	elif unit_type == "sword":
		_draw_sprite_anchored(_get_tiered_tex("res://assets/helmets", "bandana", armor_lvl), head_pos + Vector2(-2 * dir * s, -2 * s), Vector2(26 * s, 18 * s), Vector2.ZERO, 0.0, flip_x, a_tint)
		_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "sword", weapon_lvl), hand, Vector2(38 * s, 38 * s), Vector2(4.0 * s, -12.0 * s), weapon_rot, flip_x, w_tint)
		_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "shield_round", armor_lvl), sh_hand, Vector2(24 * s, 24 * s), Vector2.ZERO, (smooth_shield_angle - 1.57) * 0.35 * dir, flip_x, a_tint)
	elif unit_type == "archer":
		_draw_sprite_anchored(_get_tiered_tex("res://assets/helmets", "archer_hood", armor_lvl), head_pos + Vector2(-1 * dir * s, -3 * s), Vector2(26 * s, 22 * s), Vector2.ZERO, 0.0, flip_x, a_tint)
		_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "bow", weapon_lvl), hand, Vector2(28 * s, 38 * s), Vector2(2.0 * s, 0.0), weapon_rot * 0.35, flip_x, w_tint)
	elif unit_type == "spear":
		_draw_sprite_anchored(_get_tiered_tex("res://assets/helmets", "spartan", armor_lvl), head_pos + Vector2(-1 * dir * s, -8.5 * s), Vector2(34.0 * s, 34.0 * s), Vector2.ZERO, 0.0, flip_x, a_tint)
		var sh_rot: float = (smooth_shield_angle - 1.57) * 0.35 * dir
		if shield_mode == "up": sh_rot = -1.35 * dir
		elif shield_mode == "front": sh_rot = 0.0
		_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "shield_tower", armor_lvl), sh_hand, Vector2(32.0 * s, 40.0 * s), Vector2.ZERO, sh_rot, flip_x, a_tint)
		if has_spear:
			# Larger, bolder spear anchored right in the fist!
			_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "spear", weapon_lvl), hand, Vector2(88.0 * s, 32.0 * s), Vector2(14.0 * s, 0.0), weapon_rot, flip_x, w_tint)
		else:
			_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "sword", weapon_lvl), hand, Vector2(22.0 * s, 22.0 * s), Vector2(2.0 * s, -6.0 * s), weapon_rot, flip_x, w_tint)
	elif unit_type == "magikill":
		var beard_sway: float = sin(anim_time * 4.2) * 2.2 * s
		var beard_pts: PackedVector2Array = PackedVector2Array([
			head_pos + Vector2(-4.5 * dir * s, 3.0 * s),
			head_pos + Vector2(7.0 * dir * s, 2.5 * s),
			head_pos + Vector2(8.5 * dir * s + beard_sway, 16.0 * s),
			head_pos + Vector2(2.5 * dir * s + beard_sway, 25.0 * s),
			head_pos + Vector2(-3.5 * dir * s + beard_sway * 0.6, 15.0 * s),
		])
		draw_colored_polygon(beard_pts, Color(0.92, 0.93, 0.96))
		draw_polyline(beard_pts, out_col, 2.0 * s)
		_draw_sprite_anchored(_get_tiered_tex("res://assets/helmets", "wizard_hat", armor_lvl), head_pos + Vector2(-1.0 * dir * s, -12.0 * s), Vector2(36.0 * s, 32.0 * s), Vector2.ZERO, 0.0, flip_x, a_tint)
		_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "staff", weapon_lvl), hand, Vector2(34.0 * s, 58.0 * s), Vector2(0.0, -14.0 * s), weapon_rot * 0.35, flip_x, w_tint)
	elif unit_type == "giant":
		_draw_sprite_anchored(_get_tiered_tex("res://assets/helmets", "giant_helmet", armor_lvl), head_pos + Vector2(0, -6 * s), Vector2(32 * s, 28 * s), Vector2.ZERO, 0.0, flip_x, a_tint)
		_draw_sprite_anchored(_get_tiered_tex("res://assets/weapons", "club", weapon_lvl), hand, Vector2(46 * s, 46 * s), Vector2(4.0 * s, -14.0 * s), weapon_rot, flip_x, w_tint)

	if is_dying or idle_action == "backflip":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying and hp < max_hp:
		var bw: float = 36.0 * s; var bh: float = 4.8; var by: float = -82.0 * s - bob + celeb_y + leap_y
		draw_rect(Rect2(-bw * 0.5, by, bw, bh), Color(0.08, 0.08, 0.12, 0.88))
		draw_rect(Rect2(-bw * 0.5, by, bw * clampf(float(hp) / float(max_hp), 0.0, 1.0), bh), Color(0.18, 0.90, 0.40) if team == 0 else Color(0.96, 0.28, 0.28))
