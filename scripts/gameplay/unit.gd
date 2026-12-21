extends Node2D

const UNIT_DATA: Dictionary = {
	"miner":    {"cost": 150,  "hp": 75,  "damage": 5,  "speed": 52.0, "range": 38.0,  "cooldown": 1.05, "pop": 1, "scale": 1.00, "row": "mine",  "train_time": 4.2},
	"sword":    {"cost": 125,  "hp": 120, "damage": 18, "speed": 78.0, "range": 44.0,  "cooldown": 0.78, "pop": 1, "scale": 1.02, "row": "mid",   "train_time": 3.6},
	"archer":   {"cost": 300,  "hp": 75,  "damage": 17, "speed": 64.0, "range": 380.0, "cooldown": 1.38, "pop": 1, "scale": 1.00, "row": "back",  "train_time": 4.8},
	"spear":    {"cost": 500,  "hp": 280, "damage": 30, "speed": 58.0, "range": 56.0,  "cooldown": 1.12, "pop": 2, "scale": 1.14, "row": "front", "train_time": 7.2},
	"magikill": {"cost": 1200, "hp": 140, "damage": 34, "speed": 48.0, "range": 320.0, "cooldown": 2.50, "pop": 3, "scale": 1.10, "row": "back",  "train_time": 10.5},
	"giant":    {"cost": 1500, "hp": 820, "damage": 70, "speed": 38.0, "range": 74.0,  "cooldown": 1.85, "pop": 4, "scale": 1.78, "row": "front", "train_time": 13.5},
	"trapper":  {"cost": 950,  "hp": 160, "damage": 0,  "speed": 68.0, "range": 32.0,  "cooldown": 1.00, "pop": 2, "scale": 1.04, "row": "front", "train_time": 6.5},
	"minion":   {"cost": 0,    "hp": 60,  "damage": 13, "speed": 74.0, "range": 36.0,  "cooldown": 0.95, "pop": 0, "scale": 0.74, "row": "front", "train_time": 0.5},
}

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
var z_height: float = 0.0
var z_vel: float = 0.0
var knock_rot: float = 0.0
var knockdown_timer: float = 0.0
var is_knocked_down: bool = false
var slow_timer: float = 0.0

var trap_state: String = "EXIT_TO_SPOT"
var trap_plant_timer: float = 0.0
var trap_target_x: float = 1320.0
var carried_spikes: bool = true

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

var lane_y: float = 528.0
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
var _shelter_y: float = 510.0
var _door_x: float = 215.0
var _garrison_stage: int = 0

var mining_state: String = "to_mine"
var mining_timer: float = 0.0
var carried_gold: int = 0
var target_mine: Vector2 = Vector2(500.0, 505.0)
var mine_side: float = -1.0

var stuck_arrows: Array = []

var _cycle: float = 0.0
var _mine_hit_phase: float = 0.0
var _hit_triggered: bool = false

func _get_projectile_script():
	if battlefield and battlefield.projectile_script != null:
		return battlefield.projectile_script
	return load("res://scripts/gameplay/projectile.gd")

func setup(p_team: int, p_type: String, p_bf: Node2D, p_lane_y: float = 528.0, p_slot_x: float = 0.0, p_upgrades: Dictionary = {}, p_leader: bool = false) -> void:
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
	z_index = int(position.y)

	_door_x = battlefield.PLAYER_FORT_DOOR_X if team == 0 else battlefield.ENEMY_FORT_DOOR_X
	var shelters: Array = battlefield.get_shelter_positions(team)
	var pick: Vector2 = shelters[randi() % shelters.size()]
	_shelter_x = pick.x; _shelter_y = pick.y
	if unit_type == "miner" and battlefield:
		var slot: Dictionary = battlefield.get_mine_slot(team, self)
		target_mine = slot["mine"]
		mine_side = slot["side"]

func apply_knockdown(force_x: float, lift_z: float = 190.0) -> void:
	if unit_type == "giant" or is_dying:
		return
	knockback_vx = force_x
	z_vel = lift_z
	is_knocked_down = true
	knockdown_timer = 0.45

func _update_knockdown(delta: float) -> bool:
	if not is_knocked_down and z_height <= 0.0 and absf(knockback_vx) < 2.0:
		knock_rot = move_toward(knock_rot, 0.0, delta * 10.0)
		return false

	position.x = clampf(position.x + knockback_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
	knockback_vx = move_toward(knockback_vx, 0.0, delta * 420.0)

	z_vel -= 680.0 * delta
	z_height += z_vel * delta
	if z_height <= 0.0:
		z_height = 0.0
		if absf(z_vel) > 90.0:
			z_vel = -z_vel * 0.25
		else:
			z_vel = 0.0

	if z_height > 2.0:
		knock_rot = move_toward(knock_rot, PI * 0.5 * (-1.0 if facing_dir < 0.0 else 1.0), delta * 14.0)
	elif knockdown_timer > 0.0:
		knockdown_timer -= delta
		knock_rot = PI * 0.5 * (-1.0 if facing_dir < 0.0 else 1.0)
	else:
		knock_rot = move_toward(knock_rot, 0.0, delta * 12.0)
		if absf(knock_rot) < 0.08:
			is_knocked_down = false
	return true

func _process_trapper_ai(delta: float) -> void:
	if trap_state == "EXIT_TO_SPOT":
		carried_spikes = true
		facing_dir = 1.0 if trap_target_x >= position.x else -1.0
		if absf(position.x - trap_target_x) <= 14.0:
			trap_state = "PLANTING"
			trap_plant_timer = 1.25
			is_moving = false
		else:
			_move_towards(trap_target_x, battlefield.LANE_BASE_Y, delta)
	elif trap_state == "PLANTING":
		trap_plant_timer -= delta
		swing_timer = 0.25 if fmod(anim_time, 0.45) < 0.22 else 0.0
		if trap_plant_timer <= 0.0:
			carried_spikes = false
			battlefield.spawn_spike_trap(team, Vector2(position.x, position.y))
			trap_state = "RETURN_TO_FORT"
	elif trap_state == "RETURN_TO_FORT":
		var base_x: float = battlefield.PLAYER_BASE_X if team == 0 else battlefield.ENEMY_BASE_X
		facing_dir = 1.0 if base_x >= position.x else -1.0
		if absf(position.x - base_x) <= 28.0:
			battlefield.on_trapper_returned(team, self)
			queue_free()
		else:
			_move_towards(base_x, battlefield.LANE_BASE_Y, delta * 1.15)

func _process(delta: float) -> void:
	if not battlefield or not battlefield.match_started: return
	anim_time += delta
	z_index = int(position.y)

	if is_dying:
		hit_flash = 0.0
		death_timer -= delta
		if absf(knockback_vx) > 2.0:
			position.x = clampf(position.x + knockback_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
			knockback_vx = lerpf(knockback_vx, 0.0, delta * 5.0)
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
	slow_timer = maxf(0.0, slow_timer - delta)
	is_moving = false

	if _update_knockdown(delta):
		queue_redraw()
		return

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

	# فصل الجنود بلطف بدون التسبب في اهتزاز عند الوقوف في الرصة
	if unit_type != "miner" and unit_type != "trapper" and not is_player_controlled:
		var push_y: float = 0.0
		var push_x: float = 0.0
		for other in battlefield.units:
			if not is_instance_valid(other) or other == self or other.is_dying or other.is_inside_fort: continue
			if other.unit_type == "miner" or other.unit_type == "trapper": continue
			var diff: Vector2 = position - other.position
			var dist_sq: float = diff.length_squared()
			if dist_sq > 0.1 and dist_sq < 900.0:
				var d: float = sqrt(dist_sq)
				var strength: float = (30.0 - d) / 30.0
				push_x += (diff.x / d) * strength * 28.0
				push_y += (diff.y / d) * strength * 36.0
		if absf(push_x) > 1.2:
			position.x = clampf(position.x + push_x * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		if absf(push_y) > 1.2:
			position.y = clampf(position.y + push_y * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)

	if unit_type == "trapper":
		_process_trapper_ai(delta)
	elif is_player_controlled:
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

	var move_ratio: float = speed / 58.0
	var cycle_spd: float = (7.4 * move_ratio * (0.72 if (unit_type == "miner" and carried_gold > 0) else 1.0)) if is_moving else 0.0
	_cycle += delta * cycle_spd
	var wp: float = sin(_cycle) if is_moving else 0.0
	_update_pendulum_pose(delta, wp, is_moving)

	if is_moving:
		_dust_timer -= delta
		if _dust_timer <= 0.0: _dust_timer = 0.48; battlefield.spawn_dust(position + Vector2(0, 1))
	if visible:
		queue_redraw()

func _update_pendulum_pose(delta: float, walk_phase: float, moving: bool) -> void:
	var target_arm: float = 1.15
	var target_shield: float = 1.80
	var target_wrot: float = 0.25
	var target_lean: float = 0.08
	var target_bob: float = sin(anim_time * 2.5) * 0.8

	if unit_type == "miner":
		var has_gold: bool = (carried_gold > 0)
		if mining_state == "mining" and not moving:
			_mine_hit_phase = fmod(_mine_hit_phase + delta * 1.35, 1.0)
			if _mine_hit_phase < 0.55:
				var t: float = _mine_hit_phase / 0.55
				var e: float = t * t * (3.0 - 2.0 * t)
				target_arm = lerpf(0.58, -1.45, e)
				target_lean = lerpf(0.28, -0.06, e)
				target_wrot = lerpf(0.18, -0.55, e)
				_hit_triggered = false
			elif _mine_hit_phase < 0.72:
				var t: float = (_mine_hit_phase - 0.55) / 0.17
				var e: float = t * t
				target_arm = lerpf(-1.45, 0.62, e)
				target_lean = lerpf(-0.06, 0.44, e)
				target_wrot = lerpf(-0.55, 0.32, e)
			else:
				target_arm = 0.62; target_lean = 0.42; target_wrot = 0.28
				if not _hit_triggered:
					_hit_triggered = true
					if battlefield and not is_inside_fort:
						battlefield.play_sfx_at("mine", position.x)
						battlefield.spawn_spark(position + Vector2(facing_dir * 34.0, -14.0), Color(1.0, 0.88, 0.22), 5)
						battlefield.hit_mine(position)
		elif moving:
			target_lean = 0.44 if has_gold else 0.16
			target_arm = 0.98 - walk_phase * (0.20 if has_gold else 0.45)
			target_wrot = -0.22 + walk_phase * 0.16
			target_bob = absf(walk_phase) * (3.6 if has_gold else 2.6)
		else:
			target_lean = 0.12
			target_arm = 1.02
			target_wrot = -0.15
	elif unit_type == "trapper" and trap_state == "PLANTING":
		target_lean = 0.55
		target_arm = 0.55 + sin(anim_time * 12.0) * 0.45
		target_wrot = 0.35
	else:
		if unit_type == "giant": target_lean = 0.24
		elif unit_type == "sword": target_lean = 0.20 if moving else 0.10
		elif unit_type == "spear": target_lean = 0.10 if moving else 0.05

		if moving:
			target_arm = 1.35 - walk_phase * 0.55
			target_shield = 1.85 + walk_phase * 0.48
			target_bob = absf(walk_phase) * 2.8
			if unit_type == "spear":
				target_arm = 1.12 - walk_phase * 0.32
				target_shield = 2.05 + walk_phase * 0.35
				target_wrot = -0.12 - walk_phase * 0.10
			elif unit_type == "sword":
				target_arm = 1.28 - walk_phase * 0.62
				target_wrot = -0.18 + walk_phase * 0.18
			else:
				target_wrot = (target_arm - 1.50) * 0.45
		else:
			if unit_type == "spear": target_arm = 1.05; target_shield = 1.78; target_wrot = -0.08
			elif unit_type == "sword": target_arm = 1.08; target_shield = 1.85; target_wrot = -0.12
			elif unit_type == "archer": target_arm = 0.20; target_shield = 0.15; target_wrot = 0.0
			else: target_arm = 1.15; target_shield = 1.78; target_wrot = 0.12

		if leap_timer > 0.0:
			target_arm = -1.25; target_wrot = -1.10; target_lean = 0.30
		elif swing_timer > 0.0:
			if unit_type == "spear":
				if combo_step == 0: target_arm = 0.12; target_wrot = 0.02; target_lean = 0.24
				elif combo_step == 1: target_arm = 1.90; target_wrot = -0.16; target_lean = -0.10
				else: target_arm = 1.65; target_shield = 0.10; target_wrot = -0.08; target_lean = 0.28
			elif unit_type == "archer":
				target_arm = 0.08; target_wrot = -0.05; target_lean = -0.06
			else:
				if combo_step == 0: target_arm = 0.12; target_wrot = 0.08; target_lean = 0.26
				elif combo_step == 1: target_arm = 1.95; target_wrot = -0.28; target_lean = -0.12
				else: target_arm = -0.85; target_wrot = 0.85; target_lean = 0.32
		elif battlefield and battlefield.game_over and battlefield.winner_team == team:
			target_arm = -1.20; target_wrot = -0.55; target_lean = 0.04
		elif idle_action == "stretch":
			target_arm = -1.05; target_bob = sin(anim_time * 6.0) * 5.0

		if unit_type == "spear":
			if shield_mode == "up": target_shield = -1.25
			elif shield_mode == "front": target_shield = 0.15
		elif unit_type == "sword" and shield_mode == "sword_block":
			target_arm = -0.15
			target_wrot = -1.35
			target_lean = -0.06

	if hit_flash > 0.0: target_lean -= 0.22

	var blend: float = clampf(delta * 11.0, 0.0, 1.0)
	var atk_blend: float = clampf(delta * 18.0, 0.0, 1.0) if (swing_timer > 0.0 or leap_timer > 0.0 or (unit_type == "miner" and mining_state == "mining")) else blend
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
	var p: Node2D = Node2D.new(); p.set_script(_get_projectile_script()); battlefield.add_child(p)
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
	if slow_timer > 0.0: spd_mult *= 0.55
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
			if unit_type == "sword": leap_timer = 0.30; leap_vx = facing_dir * 135.0
			if unit_type == "magikill":
				_fire_projectile(position + Vector2(facing_dir * 280.0, -30.0), "magic", true)
				battlefield.play_sfx_at("magic", position.x)
			else:
				battlefield.play_sfx_at("sword", position.x)

func fire_aimed_arrow(launch_vel: Vector2) -> void:
	if attack_timer > 0.0 or is_dying: return
	attack_timer = 0.55; swing_timer = 0.24
	facing_dir = 1.0 if launch_vel.x >= 0.0 else -1.0
	var p: Node2D = Node2D.new(); p.set_script(_get_projectile_script()); battlefield.add_child(p)
	p.setup(team, position + Vector2(facing_dir * 16.0, -40.0 * unit_scale), Vector2.ZERO, int(damage * 1.45), battlefield, "arrow", launch_vel)
	battlefield.last_player_arrow = p
	battlefield.play_sfx_at("arrow", position.x)

func _manual_mine_action() -> void:
	if attack_timer > 0.0: return
	attack_timer = 0.68; swing_timer = 0.26; mining_state = "mining"
	var near_mine: bool = false
	for mp in (battlefield.PLAYER_MINES if team == 0 else battlefield.ENEMY_MINES):
		if position.distance_to(mp) <= 68.0: near_mine = true; break
	if near_mine:
		carried_gold += 25 + miner_lvl * 10
		battlefield.play_sfx_at("mine", position.x)
		battlefield.spawn_spark(position + Vector2(facing_dir * 34.0, -14.0), Color(0.98, 0.85, 0.25), 4)
		battlefield.hit_mine(position)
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
		_move_towards(_door_x, 512.0, delta)
		if absf(position.x - _door_x) <= 18.0: _garrison_stage = 1
	elif _garrison_stage == 1:
		_move_towards(_shelter_x, _shelter_y, delta)
		if absf(position.x - _shelter_x) <= 16.0: _garrison_stage = 2; is_garrisoned = true; is_inside_fort = true
	else:
		is_garrisoned = true; is_inside_fort = true

func _process_miner(delta: float) -> void:
	var home_x: float = battlefield.PLAYER_BASE_X if team == 0 else battlefield.ENEMY_BASE_X
	var stand_x: float = target_mine.x + mine_side * 28.0
	if mining_state == "to_mine":
		if absf(position.x - stand_x) <= 14.0 and absf(position.y - target_mine.y) <= 16.0:
			mining_state = "mining"
			mining_timer = maxf(2.4, 4.4 - miner_lvl * 0.45)
			facing_dir = 1.0 if target_mine.x >= position.x else -1.0
		else:
			_move_towards(stand_x, target_mine.y, delta)
	elif mining_state == "mining":
		facing_dir = 1.0 if target_mine.x >= position.x else -1.0
		mining_timer -= delta
		if mining_timer <= 0.0:
			carried_gold = 70 + miner_lvl * 25
			mining_state = "returning"
	elif mining_state == "returning":
		if absf(position.x - home_x) <= 32.0:
			if battlefield.is_authority():
				battlefield.add_gold(team, carried_gold)
				battlefield.spawn_float_text(Vector2(home_x, 420.0), "+%d" % carried_gold, Color(0.98, 0.86, 0.24))
				battlefield.play_sfx_at("coin", home_x)
			carried_gold = 0
			var slot: Dictionary = battlefield.get_mine_slot(team, self)
			target_mine = slot["mine"]
			mine_side = slot["side"]
			mining_state = "to_mine"
		else:
			_move_towards(home_x, lane_y, delta)

func _process_combat(delta: float, cmd: String) -> void:
	var incoming_arrow: bool = battlefield.has_enemy_archer_in_range(team, position.x, 460.0)
	if unit_type == "spear":
		if incoming_arrow: shield_mode = "up" if squad_sub_row >= 1 else "front"
		else: shield_mode = "none"
	elif unit_type == "sword":
		shield_mode = "sword_block" if (incoming_arrow and swing_timer <= 0.0) else "none"

	var target_unit = _find_nearest_enemy_unit()
	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
	if cmd == "defend":
		var fpos: Vector2 = battlefield.get_formation_pos(self)
		if target_unit and absf(target_unit.position.x - fpos.x) <= 440.0:
			idle_action = "none"
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			var dist_u: float = absf(target_unit.position.x - position.x)
			if unit_type == "sword" and not has_leapt_to_target and dist_u <= 105.0 and dist_u >= 52.0:
				has_leapt_to_target = true; leap_timer = 0.30; leap_vx = facing_dir * 145.0
				combo_step = 2; swing_timer = 0.32; return
			if dist_u <= attack_range: _try_attack_unit(target_unit)
			else: _move_towards(target_unit.position.x, target_unit.position.y, delta)
		else:
			has_leapt_to_target = false
			if absf(position.x - fpos.x) > 10.0 or absf(position.y - fpos.y) > 8.0:
				idle_action = "none"; _move_towards(fpos.x, fpos.y, delta)
			else:
				facing_dir = 1.0 if team == 0 else -1.0
				_update_idle_exercise(delta)
		return

	idle_action = "none"
	if target_unit:
		var dist_u: float = absf(target_unit.position.x - position.x)
		if unit_type == "sword" and not has_leapt_to_target and dist_u <= 105.0 and dist_u >= 52.0:
			has_leapt_to_target = true; facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			leap_timer = 0.30; leap_vx = facing_dir * 145.0; combo_step = 2; swing_timer = 0.32; return
		if dist_u <= attack_range:
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			_try_attack_unit(target_unit); return
		if unit_type == "spear" and has_spear and dist_u <= 320.0 and dist_u >= 115.0:
			var high_value: bool = target_unit.unit_type in ["archer", "magikill", "giant"]
			if high_value or randf() < 0.08:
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
	# Deadzone لمنع الاهتزاز السريع في الرصة
	if absf(dx) <= 8.0 and absf(dy) <= 6.0:
		is_moving = false
		return
	var spd_mult: float = 1.0
	if slow_timer > 0.0: spd_mult *= 0.55
	if unit_type == "miner" and carried_gold > 0: spd_mult = 0.62
	if unit_type == "spear" and shield_mode != "none": spd_mult = 0.42
	if unit_type == "sword" and shield_mode == "sword_block": spd_mult = 0.78
	var move_spd: float = speed * spd_mult
	if absf(dx) > 8.0:
		facing_dir = 1.0 if dx > 0.0 else -1.0
		position.x = clampf(position.x + signf(dx) * minf(absf(dx), move_spd * delta), 35.0, battlefield.WORLD_WIDTH - 35.0); is_moving = true
	if absf(dy) > 6.0:
		position.y = clampf(position.y + signf(dy) * minf(absf(dy), move_spd * 0.45 * delta), battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y); is_moving = true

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
			target_unit.apply_knockdown(kb_dir * 240.0, 220.0)
			battlefield.shake_camera(6.5)
			battlefield.spawn_dust(target_unit.position)
			battlefield.spawn_ground_crack(position + Vector2(facing_dir * 42.0, 2.0))
			battlefield.play_sfx_at("giant", position.x)
		elif is_shield_bash:
			target_unit.apply_knockdown(kb_dir * 220.0, 195.0)
			battlefield.shake_camera(3.5); battlefield.spawn_spark(target_unit.position + Vector2(0, -30), Color(0.95, 0.90, 0.65), 6); battlefield.play_sfx_at("giant", position.x)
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
	var p: Node2D = Node2D.new(); p.set_script(_get_projectile_script()); battlefield.add_child(p)
	p.setup(team, position + Vector2(facing_dir * 14.0, -42.0 * unit_scale), target_pos, int(damage * (1.35 if bonus else 1.0)), battlefield, p_type)

func add_stuck_arrow(rel_pos: Vector2, angle: float, on_shield: bool, is_fire: bool) -> void:
	if stuck_arrows.size() >= 6: stuck_arrows.pop_front()
	stuck_arrows.append({"pos": rel_pos, "angle": angle, "shield": on_shield, "fire": is_fire})

func take_damage(amount: int) -> void:
	if is_inside_fort or is_dying: return
	var final_dmg: int = amount
	if shield_mode == "sword_block":
		final_dmg = maxi(1, int(amount * 0.65))
		battlefield.spawn_spark(position + Vector2(facing_dir * 12.0, -34.0 * unit_scale), Color(1.0, 0.96, 0.65), 3)
	hp -= final_dmg; hit_flash = 0.10
	battlefield.spawn_float_text(position + Vector2(randf_range(-8, 8), -66 * unit_scale), "-%d" % final_dmg, Color(1.0, 0.42, 0.42))
	if hp <= 0:
		is_dying = true; hit_flash = 0.0; death_timer = 5.0
		if is_player_controlled: battlefield.release_direct_control()
		battlefield.spawn_blood(position, -facing_dir, 9)
		battlefield.spawn_dust(position)
		battlefield.on_unit_died(self)

func _tier_metal(lvl: int) -> Array:
	if lvl == 1: return [Color(0.76, 0.58, 0.28), Color(0.96, 0.84, 0.48)]
	elif lvl == 2: return [Color(0.92, 0.72, 0.16), Color(1.0, 0.94, 0.52)]
	elif lvl >= 3: return [Color(0.24, 0.76, 0.92), Color(0.82, 0.98, 1.0)]
	return [Color(0.46, 0.50, 0.56), Color(0.84, 0.88, 0.92)]

func _build_smooth_closed_curve(ctrl_pts: Array, samples_per_seg: int = 6) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = ctrl_pts.size()
	if n < 3: return PackedVector2Array(ctrl_pts)
	for i in range(n):
		var p0: Vector2 = ctrl_pts[(i - 1 + n) % n]
		var p1: Vector2 = ctrl_pts[i]
		var p2: Vector2 = ctrl_pts[(i + 1) % n]
		var p3: Vector2 = ctrl_pts[(i + 2) % n]
		for j in range(samples_per_seg):
			var t: float = float(j) / float(samples_per_seg)
			var t2: float = t * t; var t3: float = t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	return out

func _draw_3d_capsule(a: Vector2, mid: Vector2, b: Vector2, fill: Color, hi_col: Color, out_col: Color, w_upper: float, w_lower: float, hi_off: Vector2) -> void:
	draw_line(a, mid, out_col, w_upper + 3.2, true)
	draw_circle(a, (w_upper + 3.2) * 0.5, out_col)
	draw_circle(mid, (w_upper + 2.8) * 0.5, out_col)
	draw_line(mid, b, out_col, w_lower + 3.2, true)
	draw_circle(b, (w_lower + 2.8) * 0.5, out_col)

	draw_line(a, mid, fill, w_upper, true)
	draw_circle(a, w_upper * 0.5, fill)
	draw_circle(mid, w_upper * 0.47, fill)
	draw_line(mid, b, fill, w_lower, true)
	draw_circle(b, w_lower * 0.48, fill)

	draw_line(a + hi_off, mid + hi_off, hi_col, maxf(1.1, w_upper * 0.26), true)
	draw_line(mid + hi_off * 0.85, b + hi_off * 0.85, hi_col, maxf(0.9, w_lower * 0.24), true)

func _draw_bezier_strap(p0: Vector2, p1: Vector2, p2: Vector2, col: Color, hi_col: Color, out_col: Color, width: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(15):
		var t: float = float(i) / 14.0; var omt: float = 1.0 - t
		pts.append(omt * omt * p0 + 2.0 * omt * t * p1 + t * t * p2)
	draw_polyline(pts, out_col, width + 2.2, true)
	draw_polyline(pts, col, width, true)
	draw_polyline(pts, hi_col, maxf(0.8, width * 0.28), true)

func _draw_hand_grip(hand: Vector2, fill: Color, hi: Color, out_col: Color, s: float, dir: float) -> void:
	draw_circle(hand, 4.1 * s, out_col)
	draw_circle(hand, 2.9 * s, fill)
	draw_circle(hand + Vector2(0.8 * dir * s, -0.8 * s), 1.3 * s, Color(hi.r, hi.g, hi.b, 0.5))

func _draw_vector_pickaxe(hand: Vector2, angle: float, s: float, out_col: Color, dir: float) -> void:
	draw_set_transform(hand, angle, Vector2(dir, 1.0))
	var wood: Color = Color(0.56, 0.35, 0.16); var wood_hi: Color = Color(0.82, 0.58, 0.32)
	draw_line(Vector2(-8.0 * s, 0), Vector2(33.0 * s, 0), out_col, 7.2 * s, true)
	draw_circle(Vector2(-8.0 * s, 0), 3.6 * s, out_col); draw_circle(Vector2(33.0 * s, 0), 3.6 * s, out_col)
	draw_line(Vector2(-8.0 * s, 0), Vector2(33.0 * s, 0), wood, 4.4 * s, true)
	draw_circle(Vector2(-8.0 * s, 0), 2.2 * s, wood); draw_circle(Vector2(33.0 * s, 0), 2.2 * s, wood)
	draw_line(Vector2(-4.0 * s, -1.1 * s), Vector2(29.0 * s, -1.1 * s), wood_hi, 1.3 * s, true)
	var mc: Array = _tier_metal(miner_lvl)
	var blade: PackedVector2Array = _build_smooth_closed_curve([
		Vector2(23.0 * s, -4.5 * s), Vector2(29.5 * s, -13.0 * s), Vector2(33.5 * s, -22.0 * s),
		Vector2(30.0 * s, -12.0 * s), Vector2(28.0 * s, 0.0), Vector2(30.0 * s, 12.0 * s),
		Vector2(33.5 * s, 22.0 * s), Vector2(29.5 * s, 13.0 * s), Vector2(23.0 * s, 4.5 * s), Vector2(20.5 * s, 0.0),
	], 5)
	draw_colored_polygon(blade, mc[0])
	var lp: PackedVector2Array = blade.duplicate(); lp.append(blade[0])
	draw_polyline(lp, out_col, 2.0 * s, true)
	draw_line(Vector2(25.0 * s, -4.0 * s), Vector2(32.0 * s, -18.5 * s), mc[1], 1.6 * s, true)
	draw_circle(Vector2(24.5 * s, 0.0), 4.2 * s, out_col); draw_circle(Vector2(24.5 * s, 0.0), 2.8 * s, Color(0.28, 0.30, 0.36))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_giant_3d_sack(sack_pos: Vector2, s: float, out_col: Color, dir: float) -> void:
	var has_gold: bool = (carried_gold > 0)
	var bag_col: Color = Color(0.72, 0.52, 0.28) if not has_gold else Color(0.90, 0.68, 0.22)
	var bag_dark: Color = Color(0.46, 0.31, 0.14) if not has_gold else Color(0.64, 0.44, 0.08)
	var bag_hi: Color = Color(0.86, 0.66, 0.38) if not has_gold else Color(1.0, 0.88, 0.42)
	var sz: float = 1.44 if has_gold else 1.14
	draw_set_transform(sack_pos + Vector2(0, 9.2 * s * sz), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, 17.5 * s * sz, Color(0, 0, 0, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var pts: PackedVector2Array = _build_smooth_closed_curve([
		sack_pos + Vector2(-14.0 * dir * s * sz, 6.5 * s * sz), sack_pos + Vector2(-18.5 * dir * s * sz, -2.5 * s * sz),
		sack_pos + Vector2(-13.0 * dir * s * sz, -11.5 * s * sz), sack_pos + Vector2(-1.5 * dir * s * sz, -13.0 * s * sz),
		sack_pos + Vector2(7.5 * dir * s * sz, -10.5 * s * sz), sack_pos + Vector2(13.5 * dir * s * sz, -2.0 * s * sz),
		sack_pos + Vector2(11.5 * dir * s * sz, 7.5 * s * sz), sack_pos + Vector2(-1.0 * dir * s * sz, 10.0 * s * sz),
	], 6)
	draw_colored_polygon(pts, bag_col)
	var shade: PackedVector2Array = _build_smooth_closed_curve([
		sack_pos + Vector2(-13.0 * dir * s * sz, 6.0 * s * sz), sack_pos + Vector2(-1.0 * dir * s * sz, 9.5 * s * sz),
		sack_pos + Vector2(10.5 * dir * s * sz, 6.8 * s * sz), sack_pos + Vector2(11.5 * dir * s * sz, 0.5 * s * sz),
		sack_pos + Vector2(-1.5 * dir * s * sz, 3.0 * s * sz), sack_pos + Vector2(-14.5 * dir * s * sz, 0.0),
	], 4)
	draw_colored_polygon(shade, bag_dark)
	draw_circle(sack_pos + Vector2(-5.0 * dir * s * sz, -5.0 * s * sz), 7.2 * s * sz, Color(bag_hi.r, bag_hi.g, bag_hi.b, 0.48))
	if has_gold:
		draw_circle(sack_pos + Vector2(-3.5 * dir * s * sz, -12.0 * s * sz), 5.6 * s * sz, Color(0.98, 0.80, 0.16))
		draw_circle(sack_pos + Vector2(3.0 * dir * s * sz, -12.2 * s * sz), 5.0 * s * sz, Color(1.0, 0.90, 0.34))
		draw_circle(sack_pos + Vector2(-0.5 * dir * s * sz, -15.0 * s * sz), 4.2 * s * sz, Color(1.0, 0.96, 0.56))
	var lp: PackedVector2Array = pts.duplicate(); lp.append(pts[0])
	draw_polyline(lp, out_col, 2.2 * s, true)
	draw_arc(sack_pos + Vector2(-2.0 * dir * s * sz, -1.0 * s * sz), 8.2 * s * sz, 0.4, 1.5, 10, Color(bag_dark.r, bag_dark.g, bag_dark.b, 0.72), 1.6 * s, true)
	var knot: Vector2 = sack_pos + Vector2(7.0 * dir * s * sz, -9.0 * s * sz)
	draw_circle(knot, 4.0 * s, out_col); draw_circle(knot, 2.5 * s, Color(0.46, 0.28, 0.12))

func _draw_vector_sword(hand: Vector2, angle: float, s: float, out_col: Color, dir: float) -> void:
	draw_set_transform(hand, angle, Vector2(dir, 1.0))
	var mc: Array = _tier_metal(weapon_lvl)
	draw_line(Vector2(-8.0 * s, 0), Vector2(3.0 * s, 0), out_col, 5.6 * s, true)
	draw_line(Vector2(-8.0 * s, 0), Vector2(3.0 * s, 0), Color(0.36, 0.20, 0.10), 3.4 * s, true)
	draw_circle(Vector2(-9.0 * s, 0), 3.2 * s, out_col)
	draw_circle(Vector2(-9.0 * s, 0), 2.1 * s, mc[0])
	var blade: PackedVector2Array = _build_smooth_closed_curve([
		Vector2(4.0 * s, -3.2 * s), Vector2(22.0 * s, -4.4 * s),
		Vector2(38.0 * s, -0.4 * s), Vector2(22.0 * s, 3.6 * s), Vector2(4.0 * s, 3.2 * s),
	], 4)
	draw_colored_polygon(blade, mc[0])
	var lp: PackedVector2Array = blade.duplicate(); lp.append(blade[0])
	draw_polyline(lp, out_col, 1.9 * s, true)
	draw_line(Vector2(6.0 * s, -1.5 * s), Vector2(33.0 * s, -0.5 * s), mc[1], 1.5 * s, true)
	draw_line(Vector2(3.8 * s, -8.5 * s), Vector2(3.8 * s, 8.5 * s), out_col, 5.2 * s, true)
	draw_line(Vector2(3.8 * s, -7.2 * s), Vector2(3.8 * s, 7.2 * s), mc[0], 2.9 * s, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_vector_spear(hand: Vector2, angle: float, s: float, out_col: Color, dir: float) -> void:
	draw_set_transform(hand, angle, Vector2(dir, 1.0))
	var wood: Color = Color(0.46, 0.28, 0.12); var wood_hi: Color = Color(0.68, 0.44, 0.22); var mc: Array = _tier_metal(weapon_lvl)
	draw_line(Vector2(-26.0 * s, 0), Vector2(46.0 * s, 0), out_col, 6.2 * s, true)
	draw_line(Vector2(-26.0 * s, 0), Vector2(46.0 * s, 0), wood, 3.8 * s, true)
	draw_line(Vector2(-22.0 * s, -0.9 * s), Vector2(44.0 * s, -0.9 * s), wood_hi, 1.0 * s, true)
	draw_circle(Vector2(-26.5 * s, 0), 2.8 * s, out_col); draw_circle(Vector2(-26.5 * s, 0), 1.8 * s, mc[0])
	draw_rect(Rect2(40.0 * s, -3.4 * s, 5.5 * s, 6.8 * s), Color(0.28, 0.16, 0.08))
	draw_rect(Rect2(40.0 * s, -3.4 * s, 5.5 * s, 6.8 * s), out_col, false, 1.2 * s)
	var tip: PackedVector2Array = _build_smooth_closed_curve([
		Vector2(44.0 * s, 0.0), Vector2(50.0 * s, -5.8 * s),
		Vector2(65.0 * s, 0.0), Vector2(50.0 * s, 5.8 * s),
	], 4)
	draw_colored_polygon(tip, mc[0])
	var lp: PackedVector2Array = tip.duplicate(); lp.append(tip[0])
	draw_polyline(lp, out_col, 2.0 * s, true)
	draw_line(Vector2(48.0 * s, -1.8 * s), Vector2(61.0 * s, -0.3 * s), mc[1], 1.4 * s, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_vector_shield_tower(sh_hand: Vector2, rot: float, s: float, out_col: Color, team_col: Color, dir: float) -> void:
	draw_set_transform(sh_hand, rot, Vector2(dir, 1.0))
	var mc: Array = _tier_metal(armor_lvl)
	var sh_pts: PackedVector2Array = _build_smooth_closed_curve([
		Vector2(-6.0 * s, -22.5 * s), Vector2(6.5 * s, -21.5 * s),
		Vector2(9.2 * s, -10.0 * s), Vector2(9.8 * s, 0.0), Vector2(9.2 * s, 10.0 * s),
		Vector2(6.5 * s, 21.5 * s), Vector2(-6.0 * s, 22.5 * s), Vector2(-7.8 * s, 0.0),
	], 3)
	draw_colored_polygon(sh_pts, Color(0.24, 0.27, 0.32))
	draw_rect(Rect2(-6.5 * s, -7.5 * s, 15.2 * s, 15.0 * s), team_col.darkened(0.18))
	var lp: PackedVector2Array = sh_pts.duplicate(); lp.append(sh_pts[0])
	draw_polyline(lp, mc[0], 3.4 * s, true)
	draw_polyline(lp, out_col, 1.8 * s, true)
	draw_line(Vector2(-3.0 * s, 4.5 * s), Vector2(2.0 * s, -5.0 * s), mc[1], 2.2 * s, true)
	draw_line(Vector2(2.0 * s, -5.0 * s), Vector2(6.0 * s, 4.5 * s), mc[1], 2.2 * s, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_vector_quiver(sh: Vector2, s: float, out_col: Color, team_col: Color, dir: float) -> void:
	var q_top: Vector2 = sh + Vector2(-6.5 * dir * s, -6.5 * s)
	var q_bot: Vector2 = sh + Vector2(-12.5 * dir * s, 11.0 * s)
	draw_line(sh + Vector2(-1.0 * dir * s, 2.0 * s), q_bot + Vector2(4.0 * dir * s, -4.0 * s), Color(0.28, 0.16, 0.08), 2.2 * s, true)
	for i in range(-1, 2):
		var off_x: float = float(i) * 3.0 * dir * s
		var a_base: Vector2 = q_top + Vector2(off_x, 0.0)
		var a_tip: Vector2 = a_base + Vector2(3.5 * dir * s, -9.5 * s + absf(float(i)) * 1.5 * s)
		draw_line(a_base, a_tip, out_col, 2.4 * s, true)
		draw_line(a_base, a_tip, Color(0.66, 0.48, 0.28), 1.3 * s, true)
		draw_line(a_tip + Vector2(-1.5 * dir * s, 1.5 * s), a_tip + Vector2(-3.2 * dir * s, 0.2 * s), team_col, 2.0 * s, true)
		draw_line(a_tip + Vector2(0.8 * dir * s, 1.5 * s), a_tip + Vector2(2.6 * dir * s, 0.5 * s), Color.WHITE, 1.6 * s, true)
	draw_line(q_top, q_bot, out_col, 9.6 * s, true)
	draw_line(q_top, q_bot, Color(0.42, 0.24, 0.11), 6.8 * s, true)
	draw_line(q_top + Vector2(-1.2 * dir * s, 0), q_bot + Vector2(-1.2 * dir * s, 0), Color(0.60, 0.36, 0.18), 2.2 * s, true)
	draw_line(q_top + Vector2(-4.0 * dir * s, 0.5 * s), q_top + Vector2(4.0 * dir * s, -0.5 * s), out_col, 3.8 * s, true)
	draw_line(q_top + Vector2(-3.6 * dir * s, 0.5 * s), q_top + Vector2(3.6 * dir * s, -0.5 * s), Color(0.82, 0.66, 0.24), 2.0 * s, true)

func _draw_vector_bow(hand: Vector2, angle: float, s: float, out_col: Color, team_col: Color, dir: float) -> void:
	draw_set_transform(hand, angle, Vector2(dir, 1.0))
	var pull: float = 8.0 * s if swing_timer > 0.0 else 0.0
	draw_line(Vector2(-3.5 * s, -19.5 * s), Vector2(-3.5 * s - pull, 0.0), Color(0.92, 0.90, 0.82), 1.5 * s, true)
	draw_line(Vector2(-3.5 * s - pull, 0.0), Vector2(-3.5 * s, 19.5 * s), Color(0.92, 0.90, 0.82), 1.5 * s, true)
	draw_arc(Vector2(-10.5 * s, 0.0), 21.5 * s, -1.25, 1.25, 20, out_col, 6.2 * s, true)
	draw_arc(Vector2(-10.5 * s, 0.0), 21.5 * s, -1.25, 1.25, 20, Color(0.56, 0.34, 0.14), 3.6 * s, true)
	draw_arc(Vector2(-10.5 * s, 0.0), 22.0 * s, -0.95, 0.95, 14, Color(0.76, 0.52, 0.26), 1.2 * s, true)
	draw_line(Vector2(-3.5 * s - pull, 0.0), Vector2(18.0 * s - pull, 0.0), out_col, 2.8 * s, true)
	draw_line(Vector2(-3.5 * s - pull, 0.0), Vector2(18.0 * s - pull, 0.0), Color(0.68, 0.50, 0.28), 1.5 * s, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(18.0 * s - pull, -2.6 * s), Vector2(23.5 * s - pull, 0.0), Vector2(18.0 * s - pull, 2.6 * s)
	]), Color(0.84, 0.88, 0.92))
	draw_line(Vector2(-3.0 * s - pull, -2.4 * s), Vector2(0.0 - pull, 0.0), team_col, 1.8 * s, true)
	draw_line(Vector2(-3.0 * s - pull, 2.4 * s), Vector2(0.0 - pull, 0.0), team_col, 1.8 * s, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_vector_staff(hand: Vector2, angle: float, s: float, out_col: Color, team_col: Color, dir: float) -> void:
	draw_set_transform(hand, angle, Vector2(dir, 1.0))
	draw_line(Vector2(0, 22.0 * s), Vector2(0, -26.0 * s), out_col, 6.4 * s, true)
	draw_line(Vector2(0, 22.0 * s), Vector2(0, -26.0 * s), Color(0.42, 0.24, 0.12), 3.8 * s, true)
	draw_arc(Vector2(0, -32.0 * s), 8.2 * s, 0.15, PI - 0.15, 14, out_col, 4.4 * s, true)
	draw_arc(Vector2(0, -32.0 * s), 8.2 * s, 0.15, PI - 0.15, 14, Color(0.88, 0.72, 0.24), 2.4 * s, true)
	var orb_p: Vector2 = Vector2(0, -32.5 * s)
	var pulse: float = 0.86 + 0.14 * sin(anim_time * 6.5)
	draw_circle(orb_p, 13.0 * s * pulse, Color(team_col.r, team_col.g, team_col.b, 0.22))
	draw_circle(orb_p, 8.8 * s * pulse, Color(team_col.r, team_col.g, team_col.b, 0.36))
	draw_circle(orb_p, 6.4 * s, out_col)
	draw_circle(orb_p, 5.0 * s, team_col)
	draw_circle(orb_p + Vector2(-1.6 * s, -1.6 * s), 2.2 * s, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_vector_club(hand: Vector2, angle: float, s: float, out_col: Color, dir: float) -> void:
	draw_set_transform(hand, angle, Vector2(dir, 1.0))
	var club_pts: PackedVector2Array = _build_smooth_closed_curve([
		Vector2(-4.0 * s, -2.5 * s), Vector2(18.0 * s, -6.8 * s),
		Vector2(30.0 * s, -9.2 * s), Vector2(34.5 * s, 0.0),
		Vector2(30.0 * s, 9.2 * s), Vector2(18.0 * s, 6.8 * s), Vector2(-4.0 * s, 2.5 * s),
	], 5)
	draw_colored_polygon(club_pts, Color(0.46, 0.28, 0.13))
	var lp: PackedVector2Array = club_pts.duplicate(); lp.append(club_pts[0])
	draw_polyline(lp, out_col, 2.4 * s, true)
	var sp_col: Color = _tier_metal(weapon_lvl)[0]
	for sp_data in [[Vector2(24, -7), Vector2(26, -13)], [Vector2(28, 6), Vector2(31, 12)], [Vector2(33, 0), Vector2(38, 0)]]:
		draw_line(sp_data[0] * s, sp_data[1] * s, out_col, 4.2 * s, true)
		draw_line(sp_data[0] * s, sp_data[1] * s, sp_col, 2.2 * s, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	var dir: float = facing_dir
	var s: float = unit_scale
	var is_hit: bool = (hit_flash > 0.0 and not is_dying)
	var team_col: Color = Color(0.20, 0.62, 1.0) if team == 0 else Color(0.96, 0.24, 0.24)
	if unit_type == "minion": team_col = Color(0.56, 0.44, 0.96) if team == 0 else Color(0.88, 0.34, 0.66)
	elif unit_type == "trapper": team_col = Color(0.96, 0.72, 0.16) if team == 0 else Color(0.96, 0.34, 0.18)

	var fill: Color = Color.WHITE if is_hit else (Color(0.11, 0.12, 0.16) if team == 0 else Color(0.44, 0.08, 0.10))
	var back: Color = Color.WHITE if is_hit else (Color(0.06, 0.07, 0.10) if team == 0 else Color(0.28, 0.04, 0.05))
	var hi: Color = Color.WHITE if is_hit else (Color(0.32, 0.36, 0.44) if team == 0 else Color(0.76, 0.24, 0.26))
	var out_col: Color = Color(0.025, 0.025, 0.035)
	var hi_off: Vector2 = Vector2(1.4 * dir * s, -0.8 * s)

	if is_dying:
		var fp: float = clampf((5.0 - death_timer) / 0.35, 0.0, 1.0)
		draw_set_transform(Vector2(0, -6.0 * s), -dir * fp * 1.48, Vector2.ONE)
	elif absf(knock_rot) > 0.01 or z_height > 0.5:
		draw_set_transform(Vector2(0, -z_height), knock_rot, Vector2.ONE)

	var celeb_y: float = -absf(sin(anim_time * 7.5 + float(get_instance_id() % 7))) * 22.0 * s if (not is_dying and battlefield and battlefield.game_over and battlefield.winner_team == team) else 0.0
	var leap_y: float = -sin((leap_timer / 0.30) * PI) * 20.0 * s if leap_timer > 0.0 else 0.0

	if not is_dying and is_player_controlled:
		var pulse: float = 0.7 + 0.3 * sin(anim_time * 8.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, 24.0 * s, 0, TAU, 28, Color(1.0, 0.86, 0.24, pulse), 4.2)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 17.5 * s, Color(0, 0, 0, 0.34))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying and idle_action == "pushup":
		var pump: float = (0.5 + 0.5 * sin(anim_time * 7.5)) * 7.0 * s
		var p_hip: Vector2 = Vector2(-18.0 * dir * s, -6.0 * s)
		var p_sh: Vector2 = Vector2(11.0 * dir * s, -12.0 * s - pump)
		var p_hd: Vector2 = Vector2(21.0 * dir * s, -15.0 * s - pump)
		_draw_3d_capsule(p_hip, Vector2(-22 * dir * s, -3 * s), Vector2(-26 * dir * s, 0), fill, hi, out_col, 6.2 * s, 5.0 * s, hi_off)
		_draw_3d_capsule(p_hip, (p_hip + p_sh) * 0.5, p_sh, fill, hi, out_col, 7.6 * s, 7.2 * s, hi_off)
		_draw_3d_capsule(p_sh, p_sh + Vector2(3 * dir * s, 6 * s), Vector2(12.0 * dir * s, 0), fill, hi, out_col, 4.8 * s, 4.0 * s, hi_off)
		draw_circle(p_hd, 8.8 * s, out_col); draw_circle(p_hd, 7.6 * s, fill)
		return

	if not is_dying and idle_action == "backflip":
		var p: float = 1.0 - clampf(idle_action_timer / 0.95, 0.0, 1.0)
		draw_set_transform(Vector2(0, -28.0 * s - sin(p * PI) * 44.0 * s), -dir * p * TAU, Vector2.ONE)

	var origin_y: float = (28.0 * s if (not is_dying and idle_action == "backflip") else 0.0) + celeb_y + leap_y
	var wp: float = sin(_cycle) if (is_moving and not is_dying) else 0.0
	var lift1: float = maxf(0.0, cos(_cycle)) if (is_moving and not is_dying) else 0.0
	var lift2: float = maxf(0.0, -cos(_cycle)) if (is_moving and not is_dying) else 0.0
	var bob: float = smooth_bob * s
	var has_gold: bool = (unit_type == "miner" and carried_gold > 0)
	var stride: float = 13.0 if has_gold else 16.5

	var hip: Vector2 = Vector2(0, origin_y - 29.0 * s - bob)
	var lean_x: float = sin(smooth_torso_lean) * 20.0 * dir * s
	var sh: Vector2 = hip + Vector2(lean_x, -21.5 * s)
	var torso_w: float = (11.5 if unit_type == "giant" else (9.8 if unit_type == "spear" else 9.0)) * s

	var b_foot: Vector2 = Vector2(-wp * stride * dir * s, origin_y - lift2 * 6.5 * s)
	var b_knee: Vector2 = (hip + b_foot) * 0.5 + Vector2(7.6 * dir * s, -3.5 * s)
	_draw_3d_capsule(hip, b_knee, b_foot, back, hi * 0.55, out_col, 7.2 * s, 5.6 * s, hi_off * 0.6)

	if unit_type == "miner":
		var sack_dist: float = 36.0 if has_gold else 28.0
		var sack_y: float = origin_y + (-10.0 if has_gold else -11.0) * s + absf(wp) * 2.0 * s
		var sack_pos: Vector2 = Vector2(-sack_dist * dir * s, sack_y)
		var sz: float = 1.44 if has_gold else 1.14
		var strap_target: Vector2 = sack_pos + Vector2(7.0 * dir * s * sz, -9.0 * s * sz)
		var strap_ctrl: Vector2 = (sh + strap_target) * 0.5 + Vector2(-4.0 * dir * s, 8.0 * s)
		_draw_bezier_strap(sh + Vector2(-1.5 * dir * s, 2.0 * s), strap_ctrl, strap_target, Color(0.50, 0.30, 0.13), Color(0.76, 0.50, 0.24), out_col, 2.8 * s)
		_draw_giant_3d_sack(sack_pos, s, out_col, dir)
	elif unit_type == "trapper" and carried_spikes:
		var sp_p: Vector2 = sh + Vector2(-14.0 * dir * s, 4.0 * s)
		for k in range(-1, 2):
			draw_colored_polygon(PackedVector2Array([
				sp_p + Vector2(float(k) * 5.0 - 3.0, 6.0),
				sp_p + Vector2(float(k) * 5.0, -10.0),
				sp_p + Vector2(float(k) * 5.0 + 3.0, 6.0)
			]), Color(0.78, 0.80, 0.84))

	if unit_type == "archer":
		_draw_vector_quiver(sh, s, out_col, team_col, dir)

	var f_foot: Vector2 = Vector2(wp * stride * dir * s, origin_y - lift1 * 6.5 * s)
	var f_knee: Vector2 = (hip + f_foot) * 0.5 + Vector2(7.6 * dir * s, -3.5 * s)
	_draw_3d_capsule(hip, f_knee, f_foot, fill, hi, out_col, 7.6 * s, 6.0 * s, hi_off)

	var arm_len: float = 22.0 * s
	var sh_elbow: Vector2 = sh + Vector2(cos(smooth_shield_angle) * (arm_len * 0.48) * dir, sin(smooth_shield_angle) * (arm_len * 0.48))
	var sh_hand: Vector2 = sh + Vector2(cos(smooth_shield_angle) * (arm_len * 0.88) * dir, sin(smooth_shield_angle) * (arm_len * 0.88))
	if unit_type == "spear":
		_draw_3d_capsule(sh, sh_elbow, sh_hand, back, hi * 0.55, out_col, 6.0 * s, 4.8 * s, hi_off * 0.6)

	if unit_type == "magikill":
		var sway: float = sin(anim_time * 4.2) * 3.0 * s
		var robe: PackedVector2Array = _build_smooth_closed_curve([
			sh + Vector2(-5.5 * s, 0), sh + Vector2(5.5 * s, 0),
			Vector2(14.5 * s + sway, origin_y - 3.0 * s), Vector2(-14.5 * s + sway, origin_y - 3.0 * s),
		], 4)
		draw_colored_polygon(robe, back)
		var rlp: PackedVector2Array = robe.duplicate(); rlp.append(robe[0])
		draw_polyline(rlp, out_col, 2.2 * s, true)
		draw_line(sh, Vector2(sway, origin_y - 4.0 * s), team_col, 2.8 * s, true)
	else:
		_draw_3d_capsule(hip, (hip + sh) * 0.5, sh, fill, hi, out_col, torso_w, torso_w * 0.92, hi_off)
		draw_line(hip + Vector2(-5.2 * s, -1.5 * s), hip + Vector2(5.2 * s, -1.5 * s), out_col, 4.8 * s, true)
		draw_line(hip + Vector2(-4.8 * s, -1.5 * s), hip + Vector2(4.8 * s, -1.5 * s), team_col, 3.0 * s, true)

	if is_leader:
		draw_line(sh + Vector2(-7 * dir * s, 2 * s), sh + Vector2(-7 * dir * s, -44 * s), Color(0.96, 0.80, 0.24), 2.5, true)
		draw_colored_polygon(PackedVector2Array([sh + Vector2(-7 * dir * s, -44 * s), sh + Vector2(-27 * dir * s, -36 * s + sin(anim_time * 7.0) * 3.0), sh + Vector2(-7 * dir * s, -27 * s)]), Color(0.98, 0.80, 0.22))

	var head: Vector2 = sh + Vector2(2.4 * dir * s, -10.2 * s)
	draw_circle(head, 9.6 * s, out_col); draw_circle(head, 8.4 * s, fill)
	draw_circle(head + Vector2(2.0 * dir * s, -2.5 * s), 4.0 * s, Color(hi.r, hi.g, hi.b, 0.35))
	draw_line(head + Vector2(2.4 * dir * s, -1.4 * s), head + Vector2(6.0 * dir * s, -0.4 * s), Color.WHITE if team == 0 else Color(1.0, 0.50, 0.50), 2.0 * s, true)

	if unit_type == "miner":
		var h_col: Color = Color(0.90, 0.70, 0.16) if miner_lvl < 2 else (Color(1.0, 0.85, 0.22) if miner_lvl == 2 else Color(0.28, 0.85, 0.98))
		var h_hi: Color = Color(1.0, 0.92, 0.56) if miner_lvl < 3 else Color(0.84, 0.99, 1.0)
		draw_arc(head + Vector2(0, -1.6 * s), 9.6 * s, PI, TAU, 24, out_col, 7.6 * s, true)
		draw_arc(head + Vector2(0, -1.6 * s), 9.6 * s, PI, TAU, 24, h_col, 5.4 * s, true)
		draw_arc(head + Vector2(0, -1.6 * s), 10.6 * s, PI + 0.3, TAU - 0.5, 16, h_hi, 1.6 * s, true)
		draw_line(head + Vector2(-10.2 * s, -1.5 * s), head + Vector2(12.2 * dir * s, -0.4 * s), out_col, 4.4 * s, true)
		draw_line(head + Vector2(-9.5 * s, -1.5 * s), head + Vector2(11.5 * dir * s, -0.4 * s), h_col, 2.2 * s, true)
		var lamp: Vector2 = head + Vector2(8.2 * dir * s, -6.5 * s)
		draw_circle(lamp, 7.0 * s, Color(1.0, 0.96, 0.58, 0.22))
		draw_circle(lamp, 3.4 * s, Color(1.0, 0.98, 0.76))
	elif unit_type == "trapper":
		draw_arc(head + Vector2(0, -1.5 * s), 9.2 * s, PI, TAU, 20, out_col, 6.2 * s, true)
		draw_arc(head + Vector2(0, -1.5 * s), 9.2 * s, PI, TAU, 20, team_col, 4.2 * s, true)
	elif unit_type == "sword":
		var w1: float = sin(anim_time * 9.5) * 3.0 * s
		var w2: float = cos(anim_time * 8.2) * 2.5 * s
		draw_arc(head, 8.7 * s, PI + 0.15, TAU - 0.15, 16, out_col, 5.4 * s, true)
		draw_arc(head, 8.7 * s, PI + 0.15, TAU - 0.15, 16, team_col, 3.2 * s, true)
		var knot_p: Vector2 = head + Vector2(-8.2 * dir * s, -2.0 * s)
		draw_circle(knot_p, 2.5 * s, out_col); draw_circle(knot_p, 1.5 * s, team_col)
		_draw_bezier_strap(knot_p, knot_p + Vector2(-6.0 * dir * s, -2.0 * s + w1), knot_p + Vector2(-13.5 * dir * s, 2.5 * s + w1), team_col, team_col.lightened(0.25), out_col, 2.2 * s)
		_draw_bezier_strap(knot_p, knot_p + Vector2(-5.0 * dir * s, 2.5 * s + w2), knot_p + Vector2(-11.0 * dir * s, 6.5 * s + w2), team_col.darkened(0.15), team_col, out_col, 1.8 * s)
	elif unit_type == "archer":
		var hood: PackedVector2Array = _build_smooth_closed_curve([
			head + Vector2(-12.0 * dir * s, -4.0 * s), head + Vector2(-2.0 * dir * s, -12.5 * s),
			head + Vector2(9.0 * dir * s, -4.0 * s), head + Vector2(4.0 * dir * s, 2.0 * s),
			head + Vector2(-9.0 * dir * s, 2.0 * s),
		], 4)
		draw_colored_polygon(hood, team_col.darkened(0.12))
		var hlp: PackedVector2Array = hood.duplicate(); hlp.append(hood[0])
		draw_polyline(hlp, out_col, 2.0 * s, true)
	elif unit_type == "spear":
		var mc: Array = _tier_metal(armor_lvl)
		var plume: PackedVector2Array = _build_smooth_closed_curve([
			head + Vector2(-13.5 * dir * s, -4.5 * s),
			head + Vector2(-10.5 * dir * s, -15.5 * s),
			head + Vector2(-2.0 * dir * s, -22.5 * s),
			head + Vector2(8.5 * dir * s, -15.0 * s),
			head + Vector2(10.5 * dir * s, -10.0 * s),
			head + Vector2(1.5 * dir * s, -11.5 * s),
			head + Vector2(-7.5 * dir * s, -8.5 * s),
		], 4)
		draw_colored_polygon(plume, team_col)
		var plp: PackedVector2Array = plume.duplicate(); plp.append(plume[0])
		draw_polyline(plp, out_col, 1.9 * s, true)
		draw_line(head + Vector2(-5.0 * dir * s, -9.8 * s), head + Vector2(4.0 * dir * s, -10.2 * s), mc[0], 3.8 * s, true)
		draw_arc(head + Vector2(0, -1.0 * s), 9.8 * s, PI * 0.92, TAU * 0.52, 24, out_col, 7.8 * s, true)
		draw_arc(head + Vector2(0, -1.0 * s), 9.8 * s, PI * 0.92, TAU * 0.52, 24, mc[0], 5.4 * s, true)
		var cheek: PackedVector2Array = _build_smooth_closed_curve([
			head + Vector2(-3.5 * dir * s, 0.5 * s),
			head + Vector2(8.5 * dir * s, 0.5 * s),
			head + Vector2(7.5 * dir * s, 8.2 * s),
			head + Vector2(-1.5 * dir * s, 7.0 * s),
		], 3)
		draw_colored_polygon(cheek, mc[0])
		var clp: PackedVector2Array = cheek.duplicate(); clp.append(cheek[0])
		draw_polyline(clp, out_col, 1.6 * s, true)
		draw_line(head + Vector2(2.8 * dir * s, -1.2 * s), head + Vector2(6.5 * dir * s, -0.3 * s), Color.WHITE if team == 0 else Color(1.0, 0.45, 0.45), 2.2 * s, true)
	elif unit_type == "magikill":
		var b_sway: float = sin(anim_time * 4.2) * 2.0 * s
		var beard: PackedVector2Array = _build_smooth_closed_curve([
			head + Vector2(-4.0 * dir * s, 3.0 * s), head + Vector2(7.0 * dir * s, 3.0 * s),
			head + Vector2(4.0 * dir * s + b_sway, 22.0 * s), head + Vector2(-3.0 * dir * s + b_sway * 0.6, 14.0 * s),
		], 4)
		draw_colored_polygon(beard, Color(0.92, 0.93, 0.96))
		var blp: PackedVector2Array = beard.duplicate(); blp.append(beard[0])
		draw_polyline(blp, out_col, 1.8 * s, true)
		var hat: PackedVector2Array = _build_smooth_closed_curve([
			head + Vector2(-13.0 * dir * s, -5.0 * s), head + Vector2(-4.0 * dir * s, -26.0 * s),
			head + Vector2(12.0 * dir * s, -5.0 * s),
		], 4)
		draw_colored_polygon(hat, team_col.darkened(0.15))
		var htl: PackedVector2Array = hat.duplicate(); htl.append(hat[0])
		draw_polyline(htl, out_col, 2.0 * s, true)
	elif unit_type == "giant":
		var mc: Array = _tier_metal(armor_lvl)
		draw_arc(head + Vector2(0, -1.0 * s), 10.2 * s, PI, TAU, 24, out_col, 7.6 * s, true)
		draw_arc(head + Vector2(0, -1.0 * s), 10.2 * s, PI, TAU, 24, mc[0], 5.2 * s, true)

	var elbow: Vector2 = sh + Vector2(cos(smooth_arm_angle) * (arm_len * 0.52) * dir, sin(smooth_arm_angle) * (arm_len * 0.52))
	var hand: Vector2 = sh + Vector2(cos(smooth_arm_angle) * arm_len * dir, sin(smooth_arm_angle) * arm_len)
	_draw_3d_capsule(sh, elbow, hand, fill, hi, out_col, 6.4 * s, 5.2 * s, hi_off)

	var weapon_rot: float = smooth_weapon_rot * dir
	if swing_timer > 0.08 and unit_type in ["sword", "spear", "giant"]:
		var arc_r: float = 38.0 * s if unit_type == "giant" else (34.0 * s if unit_type == "spear" else 30.0 * s)
		var arc_a1: float = -1.05 if dir > 0 else PI - 0.75
		var arc_a2: float = 0.75 if dir > 0 else PI + 1.05
		var arc_alpha: float = clampf(swing_timer / 0.34, 0.0, 1.0)
		var arc_center: Vector2 = sh + Vector2(14.0 * dir * s, 4.0 * s)
		draw_arc(arc_center, arc_r, arc_a1, arc_a2, 16, Color(team_col.r, team_col.g, team_col.b, 0.30 * arc_alpha), 9.0 * s, true)
		draw_arc(arc_center, arc_r + 1.5 * s, arc_a1 + 0.15, arc_a2 - 0.15, 14, Color(1.0, 0.98, 0.92, 0.75 * arc_alpha), 3.4 * s, true)
	if unit_type == "miner":
		_draw_vector_pickaxe(hand, (smooth_arm_angle + smooth_weapon_rot) * dir, s, out_col, dir)
	elif unit_type == "sword":
		_draw_vector_sword(hand, weapon_rot, s, out_col, dir)
	elif unit_type == "archer":
		_draw_vector_bow(hand, weapon_rot * 0.3, s, out_col, team_col, dir)
	elif unit_type == "spear":
		var sh_rot: float = (smooth_shield_angle - 1.57) * 0.35 * dir
		if shield_mode == "up": sh_rot = -1.35 * dir
		elif shield_mode == "front": sh_rot = 0.0
		_draw_vector_shield_tower(sh_hand, sh_rot, s, out_col, team_col, dir)
		if has_spear: _draw_vector_spear(hand, weapon_rot, s, out_col, dir)
		else: _draw_vector_sword(hand, weapon_rot, s * 0.85, out_col, dir)
	elif unit_type == "magikill":
		_draw_vector_staff(hand, weapon_rot * 0.25, s, out_col, team_col, dir)
	elif unit_type == "giant":
		_draw_vector_club(hand, weapon_rot, s, out_col, dir)

	_draw_hand_grip(hand, fill, hi, out_col, s, dir)

	for sa in stuck_arrows:
		draw_set_transform(sa["pos"], sa["angle"], Vector2.ONE)
		var start_x: float = -12.0 if sa["shield"] else -16.0
		var tip_x: float = 2.0 if sa["shield"] else 6.0
		draw_line(Vector2(start_x, 0), Vector2(tip_x, 0), Color(0.32, 0.20, 0.10), 2.0, true)
		draw_line(Vector2(start_x, -2.5), Vector2(start_x + 4.0, 0), Color.WHITE, 1.5, true)
		draw_line(Vector2(start_x, 2.5), Vector2(start_x + 4.0, 0), Color.WHITE, 1.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if is_dying or idle_action == "backflip" or absf(knock_rot) > 0.01 or z_height > 0.5:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying and (hp < max_hp or is_player_controlled):
		var ratio: float = clampf(float(hp) / float(max(1, max_hp)), 0.0, 1.0)
		var bw: float = 38.0 * s; var bh: float = 6.0; var by: float = -84.0 * s - bob + celeb_y + leap_y
		var bar_col: Color = Color(0.18, 0.90, 0.36) if ratio > 0.55 else (Color(0.98, 0.82, 0.16) if ratio > 0.28 else Color(0.96, 0.24, 0.24))
		draw_rect(Rect2(-bw * 0.5 - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Color(0.04, 0.04, 0.06, 0.94))
		draw_rect(Rect2(-bw * 0.5, by, bw, bh), Color(0.14, 0.14, 0.18, 0.88))
		draw_rect(Rect2(-bw * 0.5, by, bw * ratio, bh), bar_col)
