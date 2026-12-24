extends Node2D

const UNIT_DATA: Dictionary = {
	"miner":    {"cost": 150,  "hp": 75,  "damage": 5,  "speed": 58.0, "range": 38.0,  "cooldown": 1.05, "pop": 1, "scale": 1.00, "stride": 54.0, "train_time": 4.2},
	"sword":    {"cost": 125,  "hp": 120, "damage": 18, "speed": 88.0, "range": 48.0,  "cooldown": 0.78, "pop": 1, "scale": 1.02, "stride": 58.0, "train_time": 3.6},
	"archer":   {"cost": 300,  "hp": 75,  "damage": 17, "speed": 76.0, "range": 390.0, "cooldown": 1.38, "pop": 1, "scale": 1.00, "stride": 36.0, "train_time": 4.8},
	"spear":    {"cost": 500,  "hp": 260, "damage": 28, "speed": 68.0, "range": 56.0,  "cooldown": 1.08, "pop": 2, "scale": 1.02, "stride": 42.0, "train_time": 7.2},
	"magikill": {"cost": 1200, "hp": 140, "damage": 36, "speed": 50.0, "range": 310.0, "cooldown": 3.00, "pop": 3, "scale": 1.10, "stride": 52.0, "train_time": 10.5},
	"giant":    {"cost": 1500, "hp": 820, "damage": 75, "speed": 42.0, "range": 84.0,  "cooldown": 1.85, "pop": 4, "scale": 1.78, "stride": 82.0, "train_time": 13.5},
	"minion":   {"cost": 0,    "hp": 60,  "damage": 13, "speed": 82.0, "range": 38.0,  "cooldown": 0.95, "pop": 0, "scale": 0.78, "stride": 46.0, "train_time": 0.5},
}

const MAX_BLOOD_DROPS: int = 10
const MAX_BLOOD_PUDDLES: int = 6
const MAX_SPARKS: int = 6

var team: int = 0
var unit_type: String = "sword"
var is_player_controlled: bool = false
var facing_dir: float = 1.0

var max_hp: int = 100
var hp: int = 100
var damage: int = 18
var speed: float = 64.0
var stride_len: float = 56.0
var attack_range: float = 42.0
var attack_cooldown: float = 0.8
var pop_cost: int = 1
var unit_scale: float = 1.0

var weapon_lvl: int = 0
var armor_lvl: int = 0
var miner_lvl: int = 0
var miner_bag_lvl: int = 0
var miner_pick_lvl: int = 0
var shield_lvl: int = 0

var attack_timer: float = 0.0
var summon_timer: float = 3.0
var summon_cooldown: float = 3.0
var anim_time: float = 0.0
var walk_phase: float = 0.0
var run_blend: float = 0.0
var swing_timer: float = 0.0
var leap_timer: float = 0.0
var leap_vx: float = 0.0
var hit_flash: float = 0.0
var hit_stop_timer: float = 0.0
var knockback_vx: float = 0.0
var z_height: float = 0.0
var z_vel: float = 0.0
var knock_rot: float = 0.0
var knock_dir: float = 1.0
var knockdown_timer: float = 0.0
var is_knocked_down: bool = false
var slow_timer: float = 0.0

var battlefield: Node2D = null
var is_dying: bool = false
var death_timer: float = 5.0
var death_elapsed: float = 0.0
var shield_mode: String = "none"
var has_spear: bool = true
var spear_regen_timer: float = 0.0
var squad_sub_row: int = 0

var combo_step: int = 0
var has_used_opening_leap: bool = false
var _atk_anim_type: String = "chop"
var _atk_duration: float = 0.44
var _atk_elapsed: float = 0.0
var _atk_hit_fired: bool = false
var _atk_hit_ratio: float = 0.55
var _atk_target_unit: Node2D = null
var _atk_target_base_x: float = -1.0
var _atk_bonus: bool = false
var _prev_x: float = 0.0

var _blood_drops: Array = []
var _blood_puddles: Array = []
var _sparks: Array = []
var _stuck_arrows: Array = []

var lane_y: float = 528.0
var slot_offset_x: float = 0.0
var is_moving: bool = false
var _crowd_timer: float = 0.0
var _crowd_push: Vector2 = Vector2.ZERO

var is_garrisoned: bool = false
var is_inside_fort: bool = false
var _shelter_x: float = 120.0
var _shelter_y: float = 510.0
var _door_x: float = 215.0

var mining_state: String = "to_mine"
var mining_timer: float = 0.0
var carried_gold: int = 0
var target_mine: Vector2 = Vector2(500.0, 505.0)
var mine_side: float = -1.0

var _mine_hit_phase: float = 0.0
var _mine_hits_done: int = 0
var _mine_hit_triggered: bool = false

func _get_projectile_script():
	if battlefield and battlefield.projectile_script != null:
		return battlefield.projectile_script
	return load("res://scripts/gameplay/projectile.gd")

func _use_procedural_sword() -> bool: return unit_type == "sword"
func _use_procedural_miner() -> bool: return unit_type == "miner"
func _use_procedural_spear() -> bool: return unit_type == "spear"
func _use_procedural_archer() -> bool: return unit_type == "archer"
func _use_procedural_magikill() -> bool: return unit_type == "magikill"
func _use_procedural_minion() -> bool: return unit_type == "minion"
func _use_procedural_giant() -> bool: return unit_type == "giant"

func setup(p_team: int, p_type: String, p_bf: Node2D, p_lane_y: float = 528.0, p_slot_x: float = 0.0, p_upgrades: Dictionary = {}) -> void:
	team = p_team
	unit_type = p_type
	battlefield = p_bf
	lane_y = p_lane_y
	slot_offset_x = p_slot_x
	facing_dir = 1.0 if team == 0 else -1.0

	if team == Net.local_team:
		miner_bag_lvl = Net.get_part_level("miner_bag")
		miner_pick_lvl = Net.get_part_level("miner_pickaxe")
		miner_lvl = maxi(miner_bag_lvl, miner_pick_lvl)
		match p_type:
			"sword":
				weapon_lvl = Net.get_part_level("sword_blade")
				armor_lvl = Net.get_part_level("sword_helm")
			"archer":
				weapon_lvl = Net.get_part_level("archer_bow")
				armor_lvl = Net.get_part_level("archer_quiver")
			"spear":
				weapon_lvl = Net.get_part_level("spear_spear")
				shield_lvl = Net.get_part_level("spear_shield")
				armor_lvl = maxi(Net.get_part_level("spear_helm"), shield_lvl)
			"magikill":
				weapon_lvl = Net.get_part_level("magikill_staff")
				armor_lvl = Net.get_part_level("magikill_hat")
			"giant":
				weapon_lvl = Net.get_part_level("giant_club")
				armor_lvl = Net.get_part_level("giant_helm")
			_:
				weapon_lvl = int(p_upgrades.get("weapon", 0))
				armor_lvl = int(p_upgrades.get("armor", 0))
	else:
		weapon_lvl = int(p_upgrades.get("weapon", 0))
		armor_lvl = int(p_upgrades.get("armor", 0))
		miner_lvl = int(p_upgrades.get("miner", 0))
		miner_bag_lvl = miner_lvl
		miner_pick_lvl = miner_lvl
		shield_lvl = armor_lvl

	_crowd_timer = randf_range(0.0, 0.20)
	walk_phase = randf()

	var data: Dictionary = UNIT_DATA[p_type]
	max_hp = int(float(data["hp"]) * (1.0 + armor_lvl * 0.22))
	hp = max_hp
	damage = int(float(data["damage"]) * (1.0 + weapon_lvl * 0.22))
	speed = float(data["speed"]) * (1.0 + miner_bag_lvl * 0.08 if p_type == "miner" else 1.0)
	stride_len = float(data["stride"])
	attack_range = float(data["range"])
	attack_cooldown = float(data["cooldown"])
	if p_type == "archer":
		attack_cooldown = maxf(0.85, attack_cooldown * (1.0 - Net.get_part_level("archer_quiver") * 0.10 if team == Net.local_team else 1.0))
	pop_cost = int(data["pop"])
	unit_scale = float(data["scale"])
	position.y = lane_y
	_prev_x = position.x
	z_index = int(position.y)

	_door_x = battlefield.PLAYER_FORT_DOOR_X if team == 0 else battlefield.ENEMY_FORT_DOOR_X
	var shelters: Array = battlefield.get_shelter_positions(team)
	var pick: Vector2 = shelters[randi() % shelters.size()]
	_shelter_x = pick.x
	_shelter_y = pick.y
	if unit_type == "miner" and battlefield:
		var slot: Dictionary = battlefield.get_mine_slot(team, self)
		target_mine = slot["mine"]
		mine_side = slot["side"]

func add_stuck_arrow(rel_pos: Vector2, angle: float, hit_shield: bool, is_fire: bool) -> void:
	if _stuck_arrows.size() >= 4:
		_stuck_arrows.pop_front()
	_stuck_arrows.append({"pos": rel_pos, "angle": angle, "shield": hit_shield, "fire": is_fire})

func fire_aimed_arrow(vel: Vector2) -> void:
	if unit_type != "archer" or is_dying:
		return
	facing_dir = 1.0 if vel.x >= 0.0 else -1.0
	_atk_duration = 0.65
	_atk_elapsed = 0.0
	_atk_hit_fired = true
	swing_timer = _atk_duration
	var p: Node2D = Node2D.new()
	p.set_script(_get_projectile_script())
	battlefield.add_child(p)
	p.setup(team, position + Vector2(facing_dir * 14.0, -42.0 * unit_scale), position + vel, damage, battlefield, "arrow", vel, position.y)
	battlefield.last_player_arrow = p
	battlefield.play_sfx_at("arrow", position.x)

func trigger_spear_throw() -> void:
	if unit_type != "spear" or not has_spear or is_dying or is_knocked_down or swing_timer > 0.0:
		return
	_atk_anim_type = "spear_throw"
	_atk_duration = 0.72
	_atk_elapsed = 0.0
	_atk_hit_ratio = 0.38
	_atk_hit_fired = false
	swing_timer = _atk_duration

func trigger_magikill_summon() -> void:
	if unit_type != "magikill" or is_dying or is_knocked_down or swing_timer > 0.0 or summon_timer > 0.0:
		return
	if not battlefield.can_summon_minion(self):
		return
	summon_timer = summon_cooldown
	_atk_anim_type = "summon"
	_atk_duration = 1.35
	_atk_elapsed = 0.0
	_atk_hit_ratio = 0.77
	_atk_hit_fired = false
	swing_timer = _atk_duration

func _play_attack(is_opening_leap: bool = false) -> void:
	_atk_elapsed = 0.0
	_atk_hit_fired = false
	if _use_procedural_sword():
		if is_opening_leap:
			_atk_anim_type = "leap"
			_atk_duration = 0.56
			_atk_hit_ratio = 0.55
		elif combo_step == 0:
			_atk_anim_type = "chop"
			_atk_duration = 0.44
			_atk_hit_ratio = 0.50
			combo_step = 1
		else:
			_atk_anim_type = "thrust"
			_atk_duration = 0.48
			_atk_hit_ratio = 0.52
			combo_step = 0
	elif _use_procedural_spear():
		if shield_mode == "shield_wall":
			_atk_anim_type = "guard_poke"
			_atk_duration = 0.42
			_atk_hit_ratio = 0.50
		elif combo_step == 2:
			_atk_anim_type = "shield_bash"
			_atk_duration = 0.50
			_atk_hit_ratio = 0.54
			combo_step = 0
		else:
			_atk_anim_type = "spear_jab"
			_atk_duration = 0.44
			_atk_hit_ratio = 0.48
			combo_step += 1
	elif _use_procedural_giant():
		if combo_step == 0:
			_atk_anim_type = "giant_club"
			_atk_hit_ratio = 0.72
			combo_step = 1
		elif combo_step == 1:
			_atk_anim_type = "giant_stomp"
			_atk_hit_ratio = 0.68
			combo_step = 2
		else:
			_atk_anim_type = "corpse_slam"
			_atk_hit_ratio = 0.72
			combo_step = 0
		_atk_duration = 1.25
	elif _use_procedural_archer():
		_atk_duration = 0.72
		_atk_hit_ratio = 0.45
	elif _use_procedural_magikill():
		_atk_anim_type = "attack"
		_atk_duration = 1.15
		_atk_hit_ratio = 0.60
	elif _use_procedural_minion():
		_atk_duration = 0.42
		_atk_hit_ratio = 0.50

func _execute_attack_hit() -> void:
	if _atk_hit_fired or is_dying:
		return
	_atk_hit_fired = true
	var dmg: int = int(damage * (1.35 if _atk_bonus else 1.0))

	if unit_type == "spear" and _atk_anim_type == "spear_throw":
		has_spear = false
		spear_regen_timer = 5.0
		var p: Node2D = Node2D.new()
		p.set_script(_get_projectile_script())
		battlefield.add_child(p)
		var start_pos := position + Vector2(facing_dir * 22.0, -48.0 * unit_scale)
		var target_pos := position + Vector2(facing_dir * 420.0, -48.0 * unit_scale)
		p.setup(team, start_pos, target_pos, int(damage * 1.45), battlefield, "thrown_spear", Vector2(facing_dir * 780.0, 0.0), position.y)
		battlefield.play_sfx_at("sword", position.x)
		return

	if unit_type == "magikill" and _atk_anim_type == "summon":
		if battlefield.is_authority():
			battlefield.try_summon_minion(self)
		battlefield.play_sfx_at("magic", position.x)
		battlefield.shake_camera(3.5)
		return

	if unit_type == "archer":
		if is_instance_valid(_atk_target_unit) and not _atk_target_unit.is_dying:
			_fire_projectile(_atk_target_unit.position + Vector2(0, -34), "arrow", _atk_bonus, _atk_target_unit.position.y)
		elif _atk_target_base_x >= 0.0:
			_fire_projectile(Vector2(_atk_target_base_x, 420), "arrow", _atk_bonus, position.y)
		battlefield.play_sfx_at("arrow", position.x)
		return

	if unit_type == "magikill":
		var target_x: float = position.x + facing_dir * 270.0
		if is_instance_valid(_atk_target_unit) and not _atk_target_unit.is_dying:
			target_x = _atk_target_unit.position.x
		elif _atk_target_base_x >= 0.0:
			target_x = _atk_target_base_x
		_fire_projectile(Vector2(target_x, position.y - 24.0), "magic", _atk_bonus, position.y)
		battlefield.play_sfx_at("magic", position.x)
		return

	if unit_type == "giant":
		var impact_x: float = position.x + facing_dir * (105.0 if _atk_anim_type != "giant_stomp" else 56.0)
		var impact_pos := Vector2(impact_x, position.y)
		battlefield.spawn_ground_crack(impact_pos)
		battlefield.spawn_dust(impact_pos, 7, true)
		battlefield.shake_camera(9.0)
		battlefield.play_sfx_at("giant", impact_x)
		var aoe_r: float = 108.0
		for u in battlefield.units:
			if not is_instance_valid(u) or u.team == team or u.is_inside_fort or u.is_dying:
				continue
			if absf(u.position.x - impact_x) <= aoe_r and absf(u.position.y - position.y) <= 72.0:
				var pdir: float = signf(u.position.x - position.x)
				if absf(pdir) < 0.1: pdir = facing_dir
				u.take_damage(dmg, pdir)
				u.apply_knockdown(pdir * 240.0, 210.0)
				if u.hp <= 0:
					hit_stop_timer = 0.045
		var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
		if absf(impact_x - enemy_base_x) <= aoe_r:
			battlefield.damage_base(1 - team, dmg)
		return

	if is_instance_valid(_atk_target_unit) and not _atk_target_unit.is_dying:
		if absf(_atk_target_unit.position.x - position.x) <= attack_range + 46.0:
			var kb_force: float = 52.0
			if unit_type == "spear":
				kb_force = 85.0 if _atk_anim_type == "shield_bash" else 62.0
			_atk_target_unit.take_damage(dmg, facing_dir)
			_atk_target_unit.knockback_vx = facing_dir * kb_force
			if _atk_target_unit.hp <= 0:
				hit_stop_timer = 0.035
			battlefield.play_sfx_at("sword", position.x)
	elif _atk_target_base_x >= 0.0:
		battlefield.damage_base(1 - team, dmg)
		battlefield.play_sfx_at("sword", _atk_target_base_x)

func _spawn_blood(hit_dir: float, count: int, is_kill: bool) -> void:
	for _i in range(count):
		if _blood_drops.size() >= MAX_BLOOD_DROPS:
			_blood_drops.pop_front()
		var spd: float = randf_range(90.0, 240.0 if is_kill else 150.0)
		var ang: float = randf_range(-0.85, 0.35)
		var vx: float = hit_dir * cos(ang) * spd + randf_range(-28.0, 28.0)
		var vy: float = sin(ang) * spd - randf_range(65.0, 165.0 if is_kill else 105.0)
		_blood_drops.append({
			"pos": Vector2(randf_range(-6.0, 6.0), randf_range(-42.0, -24.0) * unit_scale),
			"vel": Vector2(vx, vy),
			"size": randf_range(2.2, 4.4 if is_kill else 3.2),
			"life": randf_range(0.45, 0.90),
			"max_life": 0.90
		})

func _spawn_sparks(hit_dir: float) -> void:
	for _i in range(3):
		if _sparks.size() >= MAX_SPARKS:
			_sparks.pop_front()
		var a: float = randf_range(-PI * 0.7, PI * 0.7)
		var spd: float = randf_range(120.0, 210.0)
		_sparks.append({
			"pos": Vector2(hit_dir * 12.0, -34.0 * unit_scale),
			"vel": Vector2(cos(a) * spd, sin(a) * spd),
			"life": 0.13
		})

func _spawn_gold_sparks(hit_dir: float) -> void:
	for _i in range(4):
		if _sparks.size() >= MAX_SPARKS:
			_sparks.pop_front()
		var a: float = randf_range(-PI * 0.85, -PI * 0.15)
		var spd: float = randf_range(90.0, 180.0)
		_sparks.append({
			"pos": Vector2(hit_dir * 46.0 * unit_scale, -20.0 * unit_scale),
			"vel": Vector2(cos(a) * spd, sin(a) * spd),
			"life": 0.22
		})

func _update_fx(delta: float) -> void:
	for i in range(_blood_drops.size() - 1, -1, -1):
		var d: Dictionary = _blood_drops[i]
		d["vel"].y += 620.0 * delta
		d["pos"] += d["vel"] * delta
		d["life"] -= delta
		if d["pos"].y >= 1.0:
			if _blood_puddles.size() >= MAX_BLOOD_PUDDLES:
				_blood_puddles.pop_front()
			_blood_puddles.append({"x": d["pos"].x, "r": d["size"] * 1.55, "alpha": 0.78})
			_blood_drops.remove_at(i)
		elif d["life"] <= 0.0:
			_blood_drops.remove_at(i)

	for i in range(_blood_puddles.size() - 1, -1, -1):
		_blood_puddles[i]["alpha"] -= delta * 0.16
		if _blood_puddles[i]["alpha"] <= 0.0:
			_blood_puddles.remove_at(i)

	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp["pos"] += sp["vel"] * delta
		sp["life"] -= delta
		if sp["life"] <= 0.0:
			_sparks.remove_at(i)

func apply_knockdown(force_x: float, lift_z: float = 200.0) -> void:
	if unit_type == "giant" or is_dying:
		return
	knockback_vx = force_x
	knock_dir = 1.0 if force_x >= 0.0 else -1.0
	z_vel = lift_z
	is_knocked_down = true
	knockdown_timer = 0.85

func _update_knockdown(delta: float) -> bool:
	if not is_knocked_down and z_height <= 0.0 and absf(knockback_vx) < 2.0:
		knock_rot = move_toward(knock_rot, 0.0, delta * 10.0)
		return false
	position.x = clampf(position.x + knockback_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
	knockback_vx = move_toward(knockback_vx, 0.0, delta * 340.0)
	z_vel -= 680.0 * delta
	z_height += z_vel * delta
	if z_height <= 0.0:
		z_height = 0.0
		z_vel = (-z_vel * 0.25) if absf(z_vel) > 90.0 else 0.0
	var target_rot: float = PI * 0.48 * knock_dir
	if z_height > 2.0:
		knock_rot = move_toward(knock_rot, target_rot, delta * 14.0)
	elif knockdown_timer > 0.0:
		knockdown_timer -= delta
		knock_rot = target_rot
	else:
		knock_rot = move_toward(knock_rot, 0.0, delta * 9.0)
		if absf(knock_rot) < 0.08:
			is_knocked_down = false
	return true

func _compute_crowd_push() -> Vector2:
	var push_x: float = 0.0
	var push_y: float = 0.0
	var neighbors: int = 0
	for other in battlefield.units:
		if not is_instance_valid(other) or other == self or other.is_dying or other.is_inside_fort:
			continue
		if other.unit_type == "miner":
			continue
		var dx: float = position.x - other.position.x
		if absf(dx) > 34.0:
			continue
		var dy: float = position.y - other.position.y
		var dist_sq: float = dx * dx + dy * dy
		if dist_sq > 0.1 and dist_sq < 960.0:
			var d: float = sqrt(dist_sq)
			var strength: float = (31.0 - d) / 31.0
			push_x += (dx / d) * strength * 28.0
			push_y += (dy / d) * strength * 36.0
			neighbors += 1
			if neighbors >= 4:
				break
	return Vector2(push_x, push_y)

func _process(delta: float) -> void:
	if not battlefield or not battlefield.match_started:
		return
	anim_time += delta
	z_index = int(position.y)
	_update_fx(delta)

	if hit_stop_timer > 0.0:
		hit_stop_timer = maxf(0.0, hit_stop_timer - delta)
		if not is_inside_fort: queue_redraw()
		return

	if is_dying:
		death_elapsed += delta
		death_timer -= delta
		modulate.a = clampf(death_timer / 1.2, 0.0, 1.0)
		queue_redraw()
		if death_timer <= 0.0:
			queue_free()
		return

	if battlefield.game_over:
		return

	attack_timer = maxf(0.0, attack_timer - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	slow_timer = maxf(0.0, slow_timer - delta)
	is_moving = false

	if swing_timer > 0.0:
		swing_timer = maxf(0.0, swing_timer - delta)
		_atk_elapsed = minf(_atk_duration, _atk_elapsed + delta)
		if not _atk_hit_fired and (_atk_elapsed / maxf(0.1, _atk_duration)) >= _atk_hit_ratio:
			_execute_attack_hit()

	if _update_knockdown(delta):
		if not is_inside_fort: queue_redraw()
		return

	if leap_timer > 0.0:
		leap_timer = maxf(0.0, leap_timer - delta)
		position.x = clampf(position.x + leap_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)

	if unit_type == "spear" and not has_spear:
		spear_regen_timer -= delta
		if spear_regen_timer <= 0.0:
			has_spear = true

	if unit_type == "magikill":
		summon_timer = maxf(0.0, summon_timer - delta)
		if summon_timer <= 0.0 and swing_timer <= 0.0 and not is_player_controlled and battlefield.is_authority():
			if battlefield.can_summon_minion(self):
				summon_timer = summon_cooldown
				_atk_anim_type = "summon"
				_atk_duration = 1.35
				_atk_elapsed = 0.0
				_atk_hit_ratio = 0.77
				_atk_hit_fired = false
				swing_timer = _atk_duration

	if absf(knockback_vx) > 2.0:
		position.x = clampf(position.x + knockback_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		knockback_vx = lerpf(knockback_vx, 0.0, delta * 9.0)

	var _moved_by_push: bool = false
	if is_player_controlled:
		_process_direct_control(delta)
	else:
		if unit_type != "miner" and swing_timer <= 0.0:
			_crowd_timer -= delta
			if _crowd_timer <= 0.0:
				_crowd_timer = 0.20
				_crowd_push = _compute_crowd_push()
			if absf(_crowd_push.x) > 1.5:
				position.x = clampf(position.x + _crowd_push.x * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
				_moved_by_push = true
			if absf(_crowd_push.y) > 1.5:
				position.y = clampf(position.y + _crowd_push.y * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
				_moved_by_push = true

		var current_cmd: String = battlefield.get_army_command(team)
		if current_cmd == "garrison":
			_process_retreat(delta)
		elif is_inside_fort or is_garrisoned:
			is_garrisoned = false
			is_inside_fort = false
			visible = true
			position.x = (battlefield.PLAYER_BASE_X + 28.0) if team == 0 else (battlefield.ENEMY_BASE_X - 28.0)
			position.y = lane_y
			queue_redraw()
		elif unit_type == "magikill" and swing_timer > 0.0:
			is_moving = false
		elif unit_type == "miner":
			_process_miner(delta)
		else:
			_process_combat(delta, current_cmd)

	if _moved_by_push and not (unit_type == "miner" and mining_state == "mining") and not (unit_type == "magikill" and swing_timer > 0.0):
		is_moving = true

	var moved_dx: float = absf(position.x - _prev_x)
	_prev_x = position.x
	if is_moving and moved_dx > 0.05:
		walk_phase = fmod(walk_phase + moved_dx / stride_len, 1.0)

	var target_run: float = 1.0 if (is_moving and swing_timer <= 0.0) else 0.0
	run_blend = move_toward(run_blend, target_run, delta * 9.0)

	if not is_inside_fort:
		queue_redraw()

func _process_direct_control(delta: float) -> void:
	shield_mode = battlefield.direct_shield_mode
	var move_spd: float = speed * 1.15
	if absf(battlefield.direct_move_x) > 0.05 and not (unit_type == "magikill" and swing_timer > 0.0):
		facing_dir = 1.0 if battlefield.direct_move_x > 0.0 else -1.0
		position.x = clampf(position.x + battlefield.direct_move_x * move_spd * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		is_moving = true
	if absf(battlefield.direct_move_y) > 0.05 and not (unit_type == "magikill" and swing_timer > 0.0):
		position.y = clampf(position.y + battlefield.direct_move_y * move_spd * 0.65 * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
		is_moving = true
	if unit_type == "miner" and battlefield.direct_mine_held:
		_process_miner(delta)
		return
	if battlefield.direct_attack_held and attack_timer <= 0.0 and swing_timer <= 0.0:
		var t = _find_nearest_enemy_unit()
		if t and absf(t.position.x - position.x) <= attack_range + 30.0:
			_try_attack_unit(t)
		else:
			_try_attack_base(battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X)

func _process_miner(delta: float) -> void:
	var home_x: float = battlefield.PLAYER_BASE_X if team == 0 else battlefield.ENEMY_BASE_X
	var stand_x: float = target_mine.x + mine_side * 54.0
	if mining_state == "to_mine":
		if absf(position.x - stand_x) <= 14.0 and absf(position.y - target_mine.y) <= 16.0:
			mining_state = "mining"
			_mine_hit_phase = 0.0
			_mine_hits_done = 0
			_mine_hit_triggered = false
			facing_dir = 1.0 if target_mine.x >= position.x else -1.0
		else:
			_move_towards(stand_x, target_mine.y, delta, 1.0)
	elif mining_state == "mining":
		facing_dir = 1.0 if target_mine.x >= position.x else -1.0
		var spd: float = float(MinerRig.CFG["mine_speed"]) * (1.0 + miner_pick_lvl * 0.14)
		_mine_hit_phase += delta * spd
		if _mine_hit_phase >= 0.68 and not _mine_hit_triggered:
			_mine_hit_triggered = true
			_mine_hits_done += 1
			_spawn_gold_sparks(facing_dir)
			battlefield.hit_mine(target_mine)
			battlefield.play_sfx_at("sword", target_mine.x)
		if _mine_hit_phase >= 1.0:
			_mine_hit_phase -= 1.0
			_mine_hit_triggered = false
			if _mine_hits_done >= 7:
				carried_gold = 70 + miner_bag_lvl * 30
				mining_state = "returning"
	elif mining_state == "returning":
		if absf(position.x - home_x) <= 32.0:
			if battlefield.is_authority():
				battlefield.add_gold(team, carried_gold)
				battlefield.play_sfx_at("coin", home_x)
			carried_gold = 0
			var slot: Dictionary = battlefield.get_mine_slot(team, self)
			target_mine = slot["mine"]
			mine_side = slot["side"]
			mining_state = "to_mine"
		else:
			_move_towards(home_x, lane_y, delta, 0.92)

func _process_retreat(delta: float) -> void:
	is_garrisoned = true
	if is_inside_fort:
		visible = false
		is_moving = false
		return
	# يتحرك كل الجنود والعمال إلى خارج الحافة خلف السياج ثم يختفون مثل اللعبة الأصلية
	var exit_x: float = -36.0 if team == 0 else (battlefield.WORLD_WIDTH + 36.0)
	var move_spd: float = speed * 1.35
	var dx: float = exit_x - position.x
	var dy: float = lane_y - position.y
	if absf(dx) <= 14.0:
		is_inside_fort = true
		visible = false
		is_moving = false
		return
	facing_dir = -1.0 if team == 0 else 1.0
	position.x += signf(dx) * minf(absf(dx), move_spd * delta)
	if absf(dy) > 4.0:
		position.y = clampf(position.y + signf(dy) * minf(absf(dy), move_spd * 0.45 * delta), battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
	is_moving = true

func _process_combat(delta: float, cmd: String) -> void:
	shield_mode = "none"

	if cmd == "garrison":
		is_garrisoned = true
		visible = true
		if absf(position.x - _shelter_x) <= 16.0 and absf(position.y - _shelter_y) <= 14.0:
			is_inside_fort = true
			facing_dir = 1.0 if team == 0 else -1.0
			is_moving = false
		else:
			is_inside_fort = false
			_move_towards(_shelter_x, _shelter_y, delta, 1.25)
		return
	elif is_inside_fort or is_garrisoned:
		is_garrisoned = false
		is_inside_fort = false
		visible = true
		position.x = (battlefield.PLAYER_BASE_X + 28.0) if team == 0 else (battlefield.ENEMY_BASE_X - 28.0)
		position.y = lane_y
		queue_redraw()

	var target_unit = _find_nearest_enemy_unit()
	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X

	if target_unit and absf(target_unit.position.x - position.x) > 170.0:
		has_used_opening_leap = false

	if unit_type == "spear":
		var archer_threat: bool = battlefield.has_enemy_archer_in_range(team, position.x, 420.0)
		if cmd == "defend" or archer_threat:
			shield_mode = "shield_wall"

	if cmd == "defend":
		var fpos: Vector2 = battlefield.get_formation_pos(self)
		if target_unit and absf(target_unit.position.x - fpos.x) <= 440.0:
			var dist_def: float = absf(target_unit.position.x - position.x)
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			if _use_procedural_sword() and not has_used_opening_leap and dist_def <= float(SwordRig.CFG["leap_trigger_range"]) and dist_def > attack_range and attack_timer <= 0.0:
				_trigger_leap_attack(target_unit)
				return
			if dist_def <= attack_range:
				_try_attack_unit(target_unit)
			else:
				_move_towards(target_unit.position.x, target_unit.position.y, delta, 1.08)
		else:
			_move_towards(fpos.x, fpos.y, delta, 1.05)
			if not is_moving:
				facing_dir = 1.0 if team == 0 else -1.0
		return

	if target_unit:
		var dist_u: float = absf(target_unit.position.x - position.x)
		if _use_procedural_sword() and not has_used_opening_leap and dist_u <= float(SwordRig.CFG["leap_trigger_range"]) and dist_u > attack_range and attack_timer <= 0.0:
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			_trigger_leap_attack(target_unit)
			return
		if dist_u <= attack_range:
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			_try_attack_unit(target_unit)
			return
		if dist_u < absf(enemy_base_x - position.x):
			_move_towards(target_unit.position.x, lane_y, delta, 1.18)
			return

	if absf(enemy_base_x - position.x) <= attack_range + 30.0:
		facing_dir = 1.0 if enemy_base_x >= position.x else -1.0
		_try_attack_base(enemy_base_x)
	else:
		_move_towards(enemy_base_x, lane_y, delta, 1.18)

func _trigger_leap_attack(target_unit) -> void:
	has_used_opening_leap = true
	var gap: float = clampf(absf(target_unit.position.x - position.x) - 24.0, 65.0, 105.0)
	leap_timer = 0.48
	leap_vx = facing_dir * (gap / leap_timer)
	_try_attack_unit(target_unit, true, true)

func _move_towards(tx: float, ty: float, delta: float, spd_mult: float = 1.0) -> void:
	var dx: float = tx - position.x
	var dy: float = ty - position.y
	if absf(dx) <= 8.0 and absf(dy) <= 6.0:
		is_moving = false
		return
	var move_spd: float = speed * spd_mult * (0.55 if slow_timer > 0.0 else 1.0)
	if absf(dx) > 8.0:
		facing_dir = 1.0 if dx > 0.0 else -1.0
		position.x = clampf(position.x + signf(dx) * minf(absf(dx), move_spd * delta), 35.0, battlefield.WORLD_WIDTH - 35.0)
		is_moving = true
	if absf(dy) > 6.0:
		position.y = clampf(position.y + signf(dy) * minf(absf(dy), move_spd * 0.45 * delta), battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
		is_moving = true

func _find_nearest_enemy_unit():
	var closest = null
	var best_dist: float = 99999.0
	for u in battlefield.units:
		if not is_instance_valid(u) or u == self or u.team == team or u.is_garrisoned or u.is_inside_fort or u.is_dying:
			continue
		var d: float = absf(u.position.x - position.x)
		if d < best_dist:
			best_dist = d
			closest = u
	return closest

func _try_attack_unit(target_unit, bonus: bool = false, is_leap: bool = false) -> void:
	if attack_timer > 0.0:
		return
	attack_timer = attack_cooldown * (0.8 if bonus else 1.0)
	_atk_target_unit = target_unit
	_atk_target_base_x = -1.0
	_atk_bonus = bonus
	_play_attack(is_leap)
	swing_timer = _atk_duration

func _try_attack_base(enemy_base_x: float, bonus: bool = false) -> void:
	if attack_timer > 0.0:
		return
	attack_timer = attack_cooldown
	_atk_target_unit = null
	_atk_target_base_x = enemy_base_x
	_atk_bonus = bonus
	_play_attack(false)
	swing_timer = _atk_duration

func _fire_projectile(target_pos: Vector2, p_type: String, bonus: bool = false, p_ground_y: float = 528.0) -> void:
	var p: Node2D = Node2D.new()
	p.set_script(_get_projectile_script())
	battlefield.add_child(p)
	p.setup(team, position + Vector2(facing_dir * 14.0, -42.0 * unit_scale), target_pos, int(damage * (1.35 if bonus else 1.0)), battlefield, p_type, Vector2.ZERO, p_ground_y)

func take_damage(amount: int, hit_dir: float = 0.0) -> void:
	if is_inside_fort or is_dying:
		return

	var d: float = hit_dir if absf(hit_dir) > 0.1 else -facing_dir

	if unit_type == "spear" and shield_mode == "shield_wall":
		var from_front: bool = (signf(hit_dir) != facing_dir) or absf(hit_dir) < 0.1
		if from_front:
			var block_chance: float = 0.25 + float(shield_lvl) * 0.08
			if randf() < block_chance:
				_spawn_gold_sparks(facing_dir)
				knockback_vx = d * 28.0
				battlefield.play_sfx_at("sword", position.x)
				return
			else:
				var dmg_mult: float = maxf(0.40, 0.70 - float(shield_lvl) * 0.08)
				amount = int(ceil(float(amount) * dmg_mult))
				_spawn_sparks(facing_dir)

	hp -= amount
	hit_flash = 0.10
	_spawn_sparks(d)
	if hp <= 0:
		_spawn_blood(d, 10, true)
		is_dying = true
		death_timer = 4.0
		death_elapsed = 0.0
		if is_player_controlled:
			battlefield.release_direct_control()
		battlefield.on_unit_died(self)
	else:
		_spawn_blood(d, 3, false)

func _draw() -> void:
	if not visible:
		return

	for pud in _blood_puddles:
		draw_set_transform(Vector2(pud["x"], 1.5), 0.0, Vector2(1.0, 0.30))
		draw_circle(Vector2.ZERO, pud["r"], Color(0.55, 0.02, 0.02, pud["alpha"]))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying:
		draw_set_transform(Vector2(0, 1.0), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 17.5 * unit_scale, Color(0, 0, 0, 0.34))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _use_procedural_sword():
		SwordRig.draw_unit(self, self)
	elif _use_procedural_miner():
		MinerRig.draw_unit(self, self)
	elif _use_procedural_spear():
		SpearRig.draw_unit(self, self)
	elif _use_procedural_archer():
		ArcherRig.draw_unit(self, self)
	elif _use_procedural_magikill():
		MagikillRig.draw_unit(self, self)
	elif _use_procedural_minion():
		MagikillRig.draw_minion(self, self)
	elif _use_procedural_giant():
		GiantRig.draw_unit(self, self)

	for sa in _stuck_arrows:
		draw_set_transform(sa["pos"], sa["angle"], Vector2.ONE)
		draw_line(Vector2(-12, 0), Vector2(4, 0), Color(0.42, 0.28, 0.14), 1.8, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for d in _blood_drops:
		var a: float = clampf(d["life"] / 0.35, 0.0, 1.0)
		var col := Color(0.75, 0.04, 0.04, a)
		var tail: Vector2 = d["pos"] - d["vel"] * 0.025
		draw_line(tail, d["pos"], col, d["size"] * 0.85, true)
		draw_circle(d["pos"], d["size"] * 0.55, col)

	for sp in _sparks:
		var a: float = clampf(sp["life"] / 0.14, 0.0, 1.0)
		draw_line(sp["pos"], sp["pos"] - sp["vel"] * 0.03, Color(1.0, 0.96, 0.78, a), 1.8, true)

	if not is_dying and (hp < max_hp or is_player_controlled):
		var ratio: float = clampf(float(hp) / float(max(1, max_hp)), 0.0, 1.0)
		var bw: float = 38.0 * unit_scale
		var by: float = -82.0 * unit_scale
		draw_rect(Rect2(-bw * 0.5, by, bw, 5.5), Color(0.05, 0.05, 0.08, 0.85))
		draw_rect(Rect2(-bw * 0.5, by, bw * ratio, 5.5), Color(0.20, 0.90, 0.36) if ratio > 0.45 else Color(0.96, 0.24, 0.24))
