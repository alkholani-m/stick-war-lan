extends Node2D

# UNIT_DATA: السياف (sword) والرامي (archer) مضبوطان على التوقيتات والإحصائيات المؤكدة من الملفات الأصلية
const UNIT_DATA: Dictionary = {
	"miner":    {"cost": 150,  "hp": 75,  "damage": 5,  "speed": 58.0,  "range": 38.0,  "cooldown": 1.05,   "pop": 1, "scale": 1.00,  "stride": 54.0, "train_time": 4.2,  "mass": 2.0},
	"sword":    {"cost": 125,  "hp": 120, "damage": 18, "speed": 108.0, "range": 52.0,  "cooldown": 1.3333, "pop": 1, "scale": 1.00,  "stride": 58.0, "train_time": 3.6,  "mass": 2.0},
	"archer":   {"cost": 300,  "hp": 90,  "damage": 10, "speed": 76.0,  "range": 720.0, "cooldown": 1.70,   "pop": 1, "scale": 1.00,  "stride": 36.0, "train_time": 7.0,  "mass": 2.0},
	"spear":    {"cost": 500,  "hp": 450, "damage": 25, "speed": 68.0,  "range": 56.0,  "cooldown": 1.6667, "pop": 2, "scale": 1.00,  "stride": 42.0, "train_time": 12.0, "mass": 2.0},
	"magikill": {"cost": 1200, "hp": 140, "damage": 36, "speed": 50.0,  "range": 310.0, "cooldown": 3.00,   "pop": 3, "scale": 1.00,  "stride": 52.0, "train_time": 10.5, "mass": 2.0},
	"giant":    {"cost": 1500, "hp": 1000, "damage": 25, "speed": 42.0, "range": 84.0,  "cooldown": 1.85,   "pop": 4, "scale": 2.647, "stride": 82.0, "train_time": 20.0, "mass": 20.0},
	"minion":   {"cost": 0,    "hp": 60,  "damage": 13, "speed": 82.0,  "range": 38.0,  "cooldown": 0.95,   "pop": 0, "scale": 0.824, "stride": 46.0, "train_time": 0.5,  "mass": 2.0},
}

const DEPTH_Y_DIVISOR: float = 1.5
const MAX_BLOOD_DROPS: int = 10
const MAX_BLOOD_PUDDLES: int = 6
const MAX_SPARKS: int = 6

# ثوابت Swordwrath المؤكدة من Swordwrath::.cctor
const SWORD_JUMP_COOLDOWN: float = 10.0
const SWORD_JUMP_COOLDOWN_UC: float = 5.0

# ثوابت Archidon المؤكدة من AnimationClip_Archidon-Draw و Reload
const ARCHER_DRAW_HIT_TIME: float = 0.5333
const ARCHER_RELOAD_TIME: float = 1.1667
const ARCHER_UC_DAMAGE_MULT: float = 2.0

var team: int = 0
var net_id: int = -1
var net_move_x: float = 0.0
var net_attack_held: bool = false
var net_target_pos: Vector2 = Vector2.ZERO
var net_has_target: bool = false
var unit_type: String = "sword"
var is_player_controlled: bool = false
var facing_dir: float = 1.0

var max_hp: int = 100
var hp: int = 100
var damage: int = 18
var speed: float = 64.0
var mass: float = 2.0
var stride_len: float = 56.0
var attack_range: float = 42.0
var attack_cooldown: float = 0.8
var pop_cost: int = 1
var unit_scale: float = 1.0

var is_being_reaped: bool = false
var break_out_pace: float = 1.0
var has_user_control_speed_boost: bool = true
var user_controlled_speed_mult: float = 1.15
var last_run_command: float = 0.0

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
var leap_cooldown: float = 0.0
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
var last_block_time: float = -10.0
var has_spear: bool = true
var has_released: bool = true
var spear_regen_timer: float = 0.0
var squad_sub_row: int = 0

var combo_step: int = 0
var has_used_opening_leap: bool = false
var _sword_leap_alt: bool = false
var _atk_anim_type: String = "chop"
var _atk_duration: float = 1.3333
var _atk_elapsed: float = 0.0
var _atk_hit_fired: bool = false
var _atk_hit_ratio: float = 0.75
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

var _spine: SpineSprite = null
var _spine_cfg: Dictionary = {}
var _spine_scale: float = 0.21
var _current_spine_anim: String = ""
var _current_spine_upper_anim: String = ""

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
	elif Net.is_lan():
		miner_bag_lvl = Net.get_remote_part_level("miner_bag")
		miner_pick_lvl = Net.get_remote_part_level("miner_pickaxe")
		miner_lvl = maxi(miner_bag_lvl, miner_pick_lvl)
		match p_type:
			"sword":
				weapon_lvl = Net.get_remote_part_level("sword_blade")
				armor_lvl = Net.get_remote_part_level("sword_helm")
			"archer":
				weapon_lvl = Net.get_remote_part_level("archer_bow")
				armor_lvl = Net.get_remote_part_level("archer_quiver")
			"spear":
				weapon_lvl = Net.get_remote_part_level("spear_spear")
				shield_lvl = Net.get_remote_part_level("spear_shield")
				armor_lvl = maxi(Net.get_remote_part_level("spear_helm"), shield_lvl)
			"magikill":
				weapon_lvl = Net.get_remote_part_level("magikill_staff")
				armor_lvl = Net.get_remote_part_level("magikill_hat")
			"giant":
				weapon_lvl = Net.get_remote_part_level("giant_club")
				armor_lvl = Net.get_remote_part_level("giant_helm")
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
	var dmg_pct: float = 0.20 if p_type == "archer" else 0.22
	damage = int(float(data["damage"]) * (1.0 + weapon_lvl * dmg_pct))
	speed = float(data["speed"]) * (1.0 + miner_bag_lvl * 0.08 if p_type == "miner" else 1.0)
	mass = float(data.get("mass", 2.0))
	stride_len = float(data["stride"])
	attack_range = float(data["range"])
	attack_cooldown = float(data["cooldown"])
	if p_type == "archer":
		has_user_control_speed_boost = false
		user_controlled_speed_mult = 1.15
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

	if SpineConfig.has_spine(unit_type) and unit_type != "minion" :
		_init_unit_spine()

func _init_unit_spine() -> void:
	if _spine != null:
		return
	_spine_cfg = SpineConfig.get_cfg(unit_type)
	var data_path: String = str(_spine_cfg.get("res_path", SpineConfig.SPINE_DATA_PATH))
	var res: SpineSkeletonDataResource = load(data_path)
	if unit_type == "giant":
		var _f = FileAccess.open("res://giant_debug.txt", FileAccess.WRITE)
		if _f:
			_f.store_string("ENTER data_path=" + str(data_path) + "\nres_null=" + str(res == null) + "\n")
			_f.close()
	if res == null:
		push_error("Failed to load Spine data: " + data_path)
		return
	_spine = SpineSprite.new()
	_spine.skeleton_data_res = res
	add_child(_spine)
	if "default_mix" in res:
		res.default_mix = 0.12

	var skins: Array = _spine_cfg.get("skins", ["default", "default"])
	var skin_name: String = skins[team] if team < skins.size() else skins[0]
	if unit_type == "giant":
		var f = FileAccess.open("res://giant_debug.txt", FileAccess.WRITE)
		if f:
			f.store_string("loaded=" + str(data_path) + "\nskin=" + str(skin_name) + "\nres_null=" + str(res == null) + "\n")
			f.close()
	_spine.get_skeleton().set_skin_by_name(skin_name)
	_spine.get_skeleton().set_slots_to_setup_pose()
	_apply_upgrade_attachments()
	_spine_scale = float(_spine_cfg.get("scale", SpineConfig.BASE_UNIT_SCALE))
	_spine.scale = Vector2(_spine_scale * facing_dir, _spine_scale)
	var anims: Dictionary = _spine_cfg.get("anims", {})
	_play_spine_anim(anims.get("idle", ""), true, 1.0)

func _play_spine_anim(anim_name: String, loop: bool = true, speed_mult: float = 1.0) -> void:
	if _spine == null or anim_name.is_empty():
		return
	var state = _spine.get_animation_state()
	if _current_spine_anim == anim_name:
		var cur = state.get_current(0)
		if cur != null:
			cur.set_time_scale(speed_mult)
		return
	_current_spine_anim = anim_name
	var entry = state.set_animation(anim_name, loop, 0)
	if entry != null:
		entry.set_time_scale(speed_mult)

func _play_spine_upper(anim_name: String, loop: bool = false, speed_mult: float = 1.0) -> void:
	if _spine == null or anim_name.is_empty():
		return
	var state = _spine.get_animation_state()
	if _current_spine_upper_anim == anim_name:
		var cur = state.get_current(1)
		if cur != null:
			cur.set_time_scale(speed_mult)
		return
	_current_spine_upper_anim = anim_name
	var entry = state.set_animation(anim_name, loop, 1)
	if entry != null:
		entry.set_time_scale(speed_mult)

func _clear_spine_upper() -> void:
	if _spine == null or _current_spine_upper_anim.is_empty():
		return
	_current_spine_upper_anim = ""
	_spine.get_animation_state().clear_track(1)

func _update_unit_spine() -> void:
	if _spine == null:
		return
	if unit_type == "archer":
		var _askel = _spine.get_skeleton()
		if _askel != null:
			var _wslot = _askel.find_slot("weapon")
			if _wslot != null and _wslot.get_attachment() == null:
				var _data = _askel.get_data()
				var _sidx = _wslot.get_data().get_index()
				var _cur_skin = _askel.get_skin()
				var _def_skin = _data.find_skin("default") if _data != null else null
				var _bow_att = _cur_skin.get_attachment(_sidx, "Bow_Full1") if _cur_skin != null else null
				if _bow_att == null and _def_skin != null:
					_bow_att = _def_skin.get_attachment(_sidx, "Bow_Full1")
				if _bow_att != null:
					_wslot.set_attachment(_bow_att)

	_spine.scale = Vector2(_spine_scale * facing_dir, _spine_scale)
	_spine.position.y = -z_height
	_spine.rotation = knock_rot
	_spine.modulate = Color(1.0, 1.0, 1.0, modulate.a) if hit_flash <= 0.0 else Color(2.5, 2.5, 2.5, modulate.a)

	var anims: Dictionary = _spine_cfg.get("anims", {})
	var speeds: Dictionary = _spine_cfg.get("speed", {})
	if is_dying:
		_clear_spine_upper()
		_play_spine_anim(anims.get("death", "Death1"), false, float(speeds.get("death", 1.0)))
		return

	match unit_type:
		"miner":    MinerBehavior.update_spine(self, anims, speeds)
		"archer":   ArcherBehavior.update_spine(self, anims, speeds)
		"sword":    SwordBehavior.update_spine(self, anims, speeds)
		"spear":    SpearBehavior.update_spine(self, anims, speeds)
		"magikill": MagikillBehavior.update_spine(self, anims, speeds)
		"giant":    GiantBehavior.update_spine(self, anims, speeds)
		"minion":   MinionBehavior.update_spine(self, anims, speeds)

func add_stuck_arrow(rel_pos: Vector2, angle: float, hit_shield: bool, is_fire: bool) -> void:
	if _stuck_arrows.size() >= 4:
		_stuck_arrows.pop_front()
	_stuck_arrows.append({"pos": rel_pos, "angle": angle, "shield": hit_shield, "fire": is_fire})

func _get_arrow_spawn_pos() -> Vector2:
	# إحداثيات ثابتة ودقيقة من أمام القوس مباشرةً بدون انحراف عالمي من Spine
	return position + Vector2(facing_dir * 26.0 * unit_scale, -44.0 * unit_scale - z_height)

func fire_aimed_arrow(vel: Vector2) -> void:
	if unit_type != "archer" or is_dying:
		return
	facing_dir = 1.0 if vel.x >= 0.0 else -1.0
	_atk_duration = ARCHER_DRAW_HIT_TIME + ARCHER_RELOAD_TIME
	_atk_elapsed = ARCHER_DRAW_HIT_TIME
	_atk_hit_fired = true
	has_released = true
	swing_timer = ARCHER_RELOAD_TIME
	var final_dmg: int = int(float(damage) * (ARCHER_UC_DAMAGE_MULT if is_player_controlled else 1.0))
	var p: Node2D = Node2D.new()
	p.set_script(_get_projectile_script())
	battlefield.add_child(p)
	p.setup(team, _get_arrow_spawn_pos(), position + vel, final_dmg, battlefield, "arrow", vel, position.y)
	if Net.is_lan() and battlefield.is_authority(): battlefield.rpc("rpc_spawn_projectile", team, _get_arrow_spawn_pos(), position + vel, final_dmg, "arrow", vel, position.y)
	battlefield.last_player_arrow = p
	battlefield.play_sfx_at("arrow", position.x)

func trigger_spear_throw() -> void:
	if unit_type != "spear" or not has_spear or is_dying or is_knocked_down or swing_timer > 0.0:
		return
	_atk_anim_type = "spear_throw"
	_atk_duration = 1.7333
	_atk_elapsed = 0.0
	_atk_hit_ratio = 0.8333 / 1.7333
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
	_current_spine_anim = ""
	match unit_type:
		"sword":    SwordBehavior.play_attack(self, is_opening_leap)
		"spear":    SpearBehavior.play_attack(self)
		"giant":    GiantBehavior.play_attack(self)
		"archer":   ArcherBehavior.play_attack(self)
		"magikill": MagikillBehavior.play_attack(self)
		"minion":   MinionBehavior.play_attack(self)
	if Net.is_lan() and battlefield.is_authority() and net_id > 0:
		var _an: String = _atk_anim_type
		if unit_type == "sword": _an = "Swordwrath-Jump2" if _atk_anim_type == "leap2" else ("Swordwrath-Jump" if _atk_anim_type == "leap" else ("Swordwrath-Attack2" if _atk_anim_type == "thrust" else "Swordwrath-Attack1"))
		elif unit_type == "archer": _an = "Archidon-Draw"
		elif unit_type == "giant": _an = "Giant-Stomp" if _atk_anim_type == "giant_stomp" else ("Giant-Attack2" if _atk_anim_type == "corpse_slam" else "Giant-Attack")
		elif unit_type == "magikill": _an = "Magikill-Spell2" if _atk_anim_type == "summon" else "Magikill-Spell1"
		elif unit_type == "spear": _an = "Spearton-Throw" if _atk_anim_type == "spear_throw" else ("Spearton-Overhead" if _atk_anim_type == "overhead" else ("Spearton-Attack2" if _atk_anim_type == "attack2" else ("Spearton-Attack3" if _atk_anim_type == "attack3" else "Spearton-Attack1")))
		battlefield.rpc("rpc_unit_attack", net_id, _an, unit_type == "archer")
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
		p.setup(team, start_pos, target_pos, 200, battlefield, "thrown_spear", Vector2(facing_dir * 780.0, 0.0), position.y)
		if Net.is_lan() and battlefield.is_authority(): battlefield.rpc("rpc_spawn_projectile", team, start_pos, target_pos, 200, "thrown_spear", Vector2(facing_dir * 780.0, 0.0), position.y)
		battlefield.play_sfx_at("sword", position.x)
		return

	if unit_type == "magikill" and _atk_anim_type == "summon":
		if battlefield.is_authority():
			battlefield.try_summon_minion(self)
		battlefield.play_sfx_at("magic", position.x)
		battlefield.shake_camera(3.5)
		if Net.is_lan() and battlefield.is_authority(): battlefield.rpc("rpc_world_fx", "magic_summon", position, 3.5)
		return

	if unit_type == "archer":
		has_released = true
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
		if Net.is_lan() and battlefield.is_authority(): battlefield.rpc("rpc_world_fx", "giant_slam", impact_pos, 9.0)
		var aoe_r: float = 108.0
		for u in battlefield.units:
			if not is_instance_valid(u) or u.team == team or u.is_inside_fort or u.is_dying:
				continue
			if absf(u.position.x - impact_x) <= aoe_r and absf(u.position.y - position.y) <= 72.0:
				var pdir: float = signf(u.position.x - position.x)
				if absf(pdir) < 0.1: pdir = facing_dir
				u.take_damage(dmg, pdir)
				u.apply_knockdown(pdir * 240.0, 210.0)
				if Net.is_lan() and battlefield.is_authority() and u.net_id > 0: battlefield.rpc("rpc_unit_knockdown", u.net_id, pdir * 240.0, 210.0)
				if u.hp <= 0:
					hit_stop_timer = 0.045
		var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
		if absf(impact_x - enemy_base_x) <= aoe_r:
			battlefield.damage_base(1 - team, dmg)
		return

	var hit_target = _atk_target_unit
	if not is_instance_valid(hit_target) or hit_target.is_dying:
		hit_target = _find_nearest_enemy_unit()

	var reach: float = attack_range + (68.0 if unit_type == "sword" else 46.0)
	if is_instance_valid(hit_target) and not hit_target.is_dying and absf(hit_target.position.x - position.x) <= reach:
		var kb_force: float = 52.0
		if unit_type == "spear":
			kb_force = 85.0 if _atk_anim_type == "shield_bash" else 62.0
		var target_mass_factor: float = 2.0 / maxf(1.0, hit_target.mass)
		hit_target.take_damage(dmg, facing_dir)
		hit_target.knockback_vx = facing_dir * kb_force * target_mass_factor
		if hit_target.hp <= 0:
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
	if unit_type == "giant" or mass >= 20.0 or is_dying:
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
		if _spine != null: _update_unit_spine()
		if not is_inside_fort: queue_redraw()
		return

	if is_dying:
		death_elapsed += delta
		death_timer -= delta
		modulate.a = clampf(death_timer / 1.2, 0.0, 1.0)
		if _spine != null: _update_unit_spine()
		queue_redraw()
		if death_timer <= 0.0:
			queue_free()
		return

	if battlefield.game_over:
		return

	attack_timer = maxf(0.0, attack_timer - delta)
	leap_cooldown = maxf(0.0, leap_cooldown - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	slow_timer = maxf(0.0, slow_timer - delta)
	if not (Net.is_lan() and not battlefield.is_authority()):
		is_moving = false

	if swing_timer > 0.0:
		swing_timer = maxf(0.0, swing_timer - delta)
		_atk_elapsed = minf(_atk_duration, _atk_elapsed + delta)
		if not _atk_hit_fired and (_atk_elapsed / maxf(0.1, _atk_duration)) >= _atk_hit_ratio:
			_execute_attack_hit()

	if _update_knockdown(delta):
		if _spine != null: _update_unit_spine()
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
		if not (Net.is_lan() and not battlefield.is_authority()) and unit_type != "miner" and swing_timer <= 0.0:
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
			var was_inside: bool = is_inside_fort
			is_garrisoned = false
			is_inside_fort = false
			visible = true
			if was_inside:
						position.x = 35.0 if team == 0 else (battlefield.WORLD_WIDTH - 35.0)
						position.y = lane_y
			queue_redraw()
		elif unit_type == "magikill" and swing_timer > 0.0:
			is_moving = false
		elif unit_type == "miner":
			if not Net.is_lan() or battlefield.is_authority():
				MinerBehavior.process_miner(self, delta)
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

	if Net.is_lan() and not battlefield.is_authority():
		if net_has_target:
			if position.distance_to(net_target_pos) > 0.5: position = position.lerp(net_target_pos, clampf(delta * 10.0, 0.0, 1.0))
		if _spine != null:
			_spine.scale = Vector2(_spine_scale * facing_dir, _spine_scale)
			_spine.position.y = -z_height
			_spine.rotation = knock_rot
			_spine.modulate = Color(1.0, 1.0, 1.0, modulate.a) if hit_flash <= 0.0 else Color(2.5, 2.5, 2.5, modulate.a)
	elif _spine != null:
		_update_unit_spine()

	if not is_inside_fort:
		queue_redraw()

func run_movement(x: float, y: float, delta: float, spd_mult: float = 1.0, should_face_direction: bool = true) -> void:
	if unit_type == "archer" and not has_released:
		return
	if is_being_reaped or (absf(x) < 0.001 and absf(y) < 0.001):
		return

	var pace: float = break_out_pace * (0.55 if slow_timer > 0.0 else 1.0)
	var max_speed: float = speed * spd_mult * pace
	var move_vec := Vector2(x, y).limit_length(max_speed)

	if move_vec.y > 0.0 and position.y >= battlefield.LANE_MAX_Y:
		move_vec.y = 0.0
	elif move_vec.y < 0.0 and position.y <= battlefield.LANE_MIN_Y:
		move_vec.y = 0.0

	if should_face_direction and absf(move_vec.x) > 1.5:
		facing_dir = -1.0 if move_vec.x < 0.0 else 1.0

	move_vec.y /= DEPTH_Y_DIVISOR

	position.x = clampf(position.x + move_vec.x * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
	position.y = clampf(position.y + move_vec.y * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
	is_moving = true
	last_run_command = Time.get_ticks_msec() / 1000.0

func _process_direct_control(delta: float) -> void:
	shield_mode = battlefield.direct_shield_mode
	var is_remote_ctrl: bool = (Net.is_lan() and battlefield.is_authority() and team == 1)
	var input_x: float = net_move_x if is_remote_ctrl else battlefield.direct_move_x
	var input_y: float = battlefield.direct_move_y
	var want_atk: bool = net_attack_held if is_remote_ctrl else battlefield.direct_attack_held
	var nearest_enemy = _find_nearest_enemy_unit()
	var enemy_in_range: bool = (nearest_enemy != null and absf(nearest_enemy.position.x - position.x) <= attack_range + 30.0)
	if (absf(input_x) > 0.05 or absf(input_y) > 0.05) and not (unit_type == "magikill" and swing_timer > 0.0):
		var boost: float = user_controlled_speed_mult if has_user_control_speed_boost else 1.0
		var move_mult: float = 1.0
		if nearest_enemy != null and (want_atk or swing_timer > 0.0):
			var dir_to_enemy: float = signf(nearest_enemy.position.x - position.x)
			var pushing_toward: bool = (dir_to_enemy != 0.0 and signf(input_x) == dir_to_enemy)
			var dist_x: float = absf(nearest_enemy.position.x - position.x)
			if pushing_toward and dist_x <= attack_range * 0.65:
				move_mult = 0.0
			elif pushing_toward and dist_x <= attack_range + 30.0:
				move_mult = 0.35
		if move_mult > 0.0 or absf(input_y) > 0.05:
			run_movement(input_x * speed * boost * move_mult, input_y * speed * boost, delta, boost, true)
	if unit_type == "miner" and battlefield.direct_mine_held:
		MinerBehavior.process_miner(self, delta)
		return
	if want_atk and attack_timer <= 0.0 and swing_timer <= 0.0:
		if enemy_in_range:
			_try_attack_unit(nearest_enemy)
		else:
			_try_attack_base(battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X)

func _process_retreat(delta: float) -> void:
	is_garrisoned = true
	if is_inside_fort:
		visible = false
		is_moving = false
		return
	if unit_type == "miner":
		if mining_state == "mining": mining_state = "to_mine"
	if unit_type == "miner" and carried_gold > 0:
		var fence_x: float = battlefield.PLAYER_FORT_DOOR_X if team == 0 else battlefield.ENEMY_FORT_DOOR_X
		if (team == 0 and position.x <= fence_x + 12.0) or (team == 1 and position.x >= fence_x - 12.0):
			var deposited: int = carried_gold
			battlefield.add_gold(team, deposited)
			if battlefield.has_method("spawn_floating_text"):
				battlefield.spawn_floating_text(position + Vector2(0, -56), "+%d" % deposited, Color(1.0, 0.88, 0.22))
			carried_gold = 0
	var exit_x: float = 35.0 if team == 0 else (battlefield.WORLD_WIDTH - 35.0)
	var dx: float = exit_x - position.x
	var dy: float = lane_y - position.y
	if absf(dx) <= 18.0:
		is_inside_fort = true
		visible = false
		is_moving = false
		return
	facing_dir = -1.0 if team == 0 else 1.0
	run_movement(dx, dy, delta, 1.35, false)

func _process_combat(delta: float, cmd: String) -> void:
	if Net.is_lan() and not battlefield.is_authority():
		return
	shield_mode = "none"

	if cmd == "garrison":
		_process_retreat(delta)
		return
	elif is_inside_fort or is_garrisoned:
		var was_inside: bool = is_inside_fort
		is_garrisoned = false
		is_inside_fort = false
		visible = true
		if was_inside:
				position.x = 35.0 if team == 0 else (battlefield.WORLD_WIDTH - 35.0)
				position.y = lane_y
		queue_redraw()

	var target_unit = _find_nearest_enemy_unit()
	var enemy_base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X

	if target_unit and absf(target_unit.position.x - position.x) > 170.0:
		has_used_opening_leap = false

	if unit_type == "spear":
		var archer_threat: bool = battlefield.has_enemy_archer_in_range(team, position.x, 420.0)
		if archer_threat:
			shield_mode = "shield_wall"
			last_block_time = anim_time


	if cmd == "defend":
		var fpos: Vector2 = battlefield.get_formation_pos(self)
		if target_unit and absf(target_unit.position.x - fpos.x) <= 440.0:
			var dist_def: float = absf(target_unit.position.x - position.x)
			facing_dir = 1.0 if target_unit.position.x >= position.x else -1.0
			if _use_procedural_sword() and (not has_used_opening_leap or leap_cooldown <= 0.0) and dist_def <= float(SwordRig.CFG["leap_trigger_range"]) and dist_def > attack_range and attack_timer <= 0.0 and swing_timer <= 0.0:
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
		if _use_procedural_sword() and (not has_used_opening_leap or leap_cooldown <= 0.0) and dist_u <= float(SwordRig.CFG["leap_trigger_range"]) and dist_u > attack_range and attack_timer <= 0.0 and swing_timer <= 0.0:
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
	leap_cooldown = SWORD_JUMP_COOLDOWN_UC if is_player_controlled else SWORD_JUMP_COOLDOWN
	var gap: float = clampf(absf(target_unit.position.x - position.x) - 24.0, 65.0, 105.0)
	leap_timer = 0.85
	leap_vx = facing_dir * (gap / leap_timer)
	_try_attack_unit(target_unit, true, true)

func _move_towards(tx: float, ty: float, delta: float, spd_mult: float = 1.0) -> void:
	var dx: float = tx - position.x
	var dy: float = ty - position.y
	if absf(dx) <= 8.0 and absf(dy) <= 6.0:
		is_moving = false
		return
	run_movement(dx, dy, delta, spd_mult, true)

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
	if attack_timer > 0.0 or swing_timer > 0.0:
		return
	_atk_target_unit = target_unit
	_atk_target_base_x = -1.0
	_atk_bonus = bonus
	_play_attack(is_leap)
	swing_timer = _atk_duration
	attack_timer = maxf(attack_cooldown, _atk_duration) * (0.8 if bonus else 1.0)

func _try_attack_base(enemy_base_x: float, bonus: bool = false) -> void:
	if attack_timer > 0.0 or swing_timer > 0.0:
		return
	_atk_target_unit = null
	_atk_target_base_x = enemy_base_x
	_atk_bonus = bonus
	_play_attack(false)
	swing_timer = _atk_duration
	attack_timer = maxf(attack_cooldown, _atk_duration)

func _fire_projectile(target_pos: Vector2, p_type: String, bonus: bool = false, p_ground_y: float = 528.0) -> void:
	var p: Node2D = Node2D.new()
	p.set_script(_get_projectile_script())
	battlefield.add_child(p)
	var uc_mult: float = ARCHER_UC_DAMAGE_MULT if (unit_type == "archer" and is_player_controlled) else 1.0
	var final_dmg: int = int(float(damage) * uc_mult * (1.35 if bonus else 1.0))
	p.setup(team, _get_arrow_spawn_pos(), target_pos, final_dmg, battlefield, p_type, Vector2.ZERO, p_ground_y)
	if Net.is_lan() and battlefield.is_authority(): battlefield.rpc("rpc_spawn_projectile", team, _get_arrow_spawn_pos(), target_pos, final_dmg, p_type, Vector2.ZERO, p_ground_y)

func take_damage(amount: int, hit_dir: float = 0.0) -> void:
	if is_inside_fort or is_dying:
		return

	var d: float = hit_dir if absf(hit_dir) > 0.1 else -facing_dir

	if unit_type == "spear":
		var from_front: bool = (signf(hit_dir) != facing_dir) or absf(hit_dir) < 0.1
		if from_front:
			var block_chance: float = 0.10 + float(shield_lvl) * 0.10
			if randf() < block_chance:
				last_block_time = anim_time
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
	if battlefield and battlefield.has_method("spawn_float_text"):
		battlefield.spawn_float_text(position + Vector2(randf_range(-10.0, 10.0), -64.0 * unit_scale), "-%d" % amount, Color(0.95, 0.20, 0.20))

	if hp <= 0:
		_spawn_blood(d, 10, true)
		is_dying = true
		death_timer = 4.0
		death_elapsed = 0.0
		if is_player_controlled:
			battlefield.release_direct_control()
		if Net.is_lan() and battlefield.is_authority() and net_id > 0:
			battlefield.rpc("rpc_unit_died", net_id, d)
		battlefield.on_unit_died(self)
	else:
		_spawn_blood(d, 3, false)
		if Net.is_lan() and battlefield.is_authority() and net_id > 0:
			battlefield.rpc("rpc_unit_hit", net_id, amount, d)

var _bow_tex: Texture2D = null
func _draw_archer_bow_fallback() -> void:
	if unit_type != "archer" or is_dying:
		return
	if _bow_tex == null and ResourceLoader.exists("res://assets/bow_full1.png"):
		_bow_tex = load("res://assets/bow_full1.png")
	if _bow_tex == null:
		return
	var draw_pull: float = 0.0
	if swing_timer > 0.0 and not has_released:
		draw_pull = clampf(1.0 - (swing_timer / maxf(0.1, _atk_duration)), 0.0, 1.0)
	var bow_pos := Vector2(facing_dir * (12.0 - draw_pull * 4.0), -38.0 * unit_scale - z_height)
	var bow_w: float = 12.0 * unit_scale
	var bow_h: float = 54.0 * unit_scale
	draw_set_transform(bow_pos, knock_rot, Vector2(facing_dir, 1.0))
	draw_texture_rect(_bow_tex, Rect2(-bow_w * 0.5, -bow_h * 0.5, bow_w, bow_h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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
		if is_player_controlled:
			var star_pts := PackedVector2Array()
			var outer_r: float = 28.0 * unit_scale
			var inner_r: float = 12.0 * unit_scale
			for si in range(11):
				var ang: float = -PI * 0.5 + float(si % 10) * PI / 5.0
				var rr: float = outer_r if ((si % 10) % 2 == 0) else inner_r
				star_pts.append(Vector2(cos(ang) * rr, sin(ang) * rr))
			draw_polyline(star_pts, Color(1.0, 0.14, 0.14, 0.95), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _spine == null:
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
		elif false and _use_procedural_giant():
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


func _apply_upgrade_attachments() -> void:
	if _spine == null:
		return
	var skel = _spine.get_skeleton()
	if skel == null:
		return
	var active_skin: String = Net.selected_skin if team == Net.local_team else Net.remote_skin
	if active_skin != "classic":
		var lvls: Dictionary = {
			"miner_bag": miner_bag_lvl,
			"miner_pickaxe": miner_pick_lvl,
			"sword_blade": weapon_lvl,
			"sword_helm": armor_lvl,
			"archer_quiver": armor_lvl,
			"spear_spear": weapon_lvl,
			"spear_helm": armor_lvl,
			"spear_shield": shield_lvl,
			"magikill_staff": weapon_lvl,
			"magikill_hat": armor_lvl,
			"giant_club": weapon_lvl,
			"giant_helm": armor_lvl,
		}
		SkinDb.apply_unit(skel, unit_type, active_skin, lvls)
		return
	match unit_type:
		"miner":
			var b_lvl: int = clampi(miner_bag_lvl, 0, 3)
			var p_lvl: int = clampi(miner_pick_lvl, 0, 3)
			if b_lvl > 0:
				skel.set_attachment("bag", "upgrades/minerbag%d" % b_lvl)
			if p_lvl > 0:
				skel.set_attachment("weapon", "upgrades/miner%d" % p_lvl)
		"sword":
			var w_lvl: int = clampi(weapon_lvl, 0, 3)
			var h_lvl: int = clampi(armor_lvl, 0, 3)
			if w_lvl > 0:
				skel.set_attachment("weapon", "upgrades/Sword%d" % w_lvl)
			if h_lvl > 0:
				skel.set_attachment("helm", "upgrades/swordhelm%d" % h_lvl)
		"archer":
			var q_lvl: int = clampi(armor_lvl, 0, 3)
			if q_lvl > 0:
				skel.set_attachment("Quiver1", "upgrades/archidonquiver%d" % q_lvl)
		"spear":
			var sp_lvl: int = clampi(weapon_lvl, 0, 3)
			var sh_lvl: int = clampi(armor_lvl, 0, 3)
			if sp_lvl == 1:
				skel.set_attachment("weapon", "upgrades/speartanspear2")
			elif sp_lvl == 2:
				skel.set_attachment("weapon", "upgrades/speartanspear3")
			elif sp_lvl >= 3:
				skel.set_attachment("weapon", "upgrades/golden-spearton-spear")
			if sh_lvl == 1:
				skel.set_attachment("helm", "upgrades/speartanhelm2")
			elif sh_lvl == 2:
				skel.set_attachment("helm", "upgrades/speartanhelm3")
			elif sh_lvl >= 3:
				skel.set_attachment("helm", "upgrades/golden-spearton-helm")
			var sd_lvl: int = clampi(shield_lvl, 0, 3)
			if sd_lvl > 0:
				skel.set_attachment("Arrow1", "classic-spearton-shield-%d" % sd_lvl)
		"magikill":
			var st_lvl: int = clampi(weapon_lvl, 0, 3)
			var mh_lvl: int = clampi(armor_lvl, 0, 3)
			if st_lvl > 0:
				skel.set_attachment("weapon", "upgrades/magikillstaff%d" % st_lvl)
			if mh_lvl > 0:
				skel.set_attachment("helm", "upgrades/magikillhat%d" % mh_lvl)


func trigger_leap_attack_manual() -> void:
	if unit_type != "sword" or is_dying or is_knocked_down or swing_timer > 0.0 or leap_cooldown > 0.0:
		return
	leap_cooldown = SWORD_JUMP_COOLDOWN_UC if is_player_controlled else SWORD_JUMP_COOLDOWN
	var t = _find_nearest_enemy_unit()
	if t != null and absf(t.position.x - position.x) <= 220.0:
		facing_dir = 1.0 if t.position.x >= position.x else -1.0
		var gap: float = clampf(absf(t.position.x - position.x) - 24.0, 65.0, 120.0)
		leap_timer = 0.85
		leap_vx = facing_dir * (gap / leap_timer)
		_try_attack_unit(t, true, true)
	else:
		leap_timer = 0.85
		leap_vx = facing_dir * (105.0 / leap_timer)
		var base_x: float = battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X
		_atk_target_unit = null
		_atk_target_base_x = base_x
		_atk_bonus = true
		_play_attack(true)
		swing_timer = _atk_duration
		attack_timer = maxf(attack_cooldown, _atk_duration) * 0.8

func trigger_block_attack_manual() -> void:
	if unit_type != "spear" or is_dying or is_knocked_down or swing_timer > 0.0:
		return
	shield_mode = "shield_wall"
	last_block_time = anim_time
	var t = _find_nearest_enemy_unit()
	if t != null and absf(t.position.x - position.x) <= attack_range + 40.0:
		facing_dir = 1.0 if t.position.x >= position.x else -1.0
		_try_attack_unit(t, false, false)
	else:
		_try_attack_base(battlefield.ENEMY_BASE_X if team == 0 else battlefield.PLAYER_BASE_X, false)
