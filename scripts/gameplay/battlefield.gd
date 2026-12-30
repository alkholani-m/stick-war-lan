extends Node2D

const WORLD_WIDTH: float = 3600.0
const VIEW_WIDTH: float = 1152.0
const VIEW_HEIGHT: float = 648.0

const LANE_MIN_Y: float = 472.0
const LANE_MAX_Y: float = 592.0
const LANE_BASE_Y: float = 532.0

const PLAYER_FORT_DOOR_X: float = 215.0
const PLAYER_BASE_X: float = 355.0
const ENEMY_BASE_X: float = 3245.0
const ENEMY_FORT_DOOR_X: float = 3385.0

const PLAYER_MINES: Array = [
	Vector2(610, 492), Vector2(770, 502), Vector2(930, 512),
	Vector2(690, 574), Vector2(850, 582)
]
const ENEMY_MINES: Array = [
	Vector2(2990, 492), Vector2(2830, 502), Vector2(2670, 512),
	Vector2(2910, 574), Vector2(2750, 582)
]

const FORMATION_ORDER: Array = ["giant", "spear", "sword", "minion", "archer", "magikill"]
const MAX_POP: int = 50

const BG_TEX_PATH: String = "res://assets/battlefield_bg.png"
const FENCE_TEX_PATH: String = "res://assets/fence_left.png"
const MINE_TEX_PATH: String = "res://assets/gold_mine.png"
const STATUE_TEX_PATHS: Array = [
	"res://assets/statue_sword.png",
	"res://assets/statue_spear.png",
	"res://assets/statue_archer.png",
	"res://assets/statue_giant.png",
]

# حدود الجزيئات والرسوم الثابتة لضمان سلاسة عالية على هواتف Redmi
const MAX_PARTICLES: int = 52
const MAX_BLOOD_STAINS: int = 14
const MAX_GROUND_ARROWS: int = 16
const MAX_GROUND_CRACKS: int = 8

var _bg_tex: Texture2D = null
var _fence_tex: Texture2D = null
var _mine_tex: Texture2D = null
var _statue_textures: Array = []

# كاش لمضلعات التلال والطريق لتجنب حساب sin/cos في كل إطار
var _far_pts: PackedVector2Array = PackedVector2Array()
var _mid_pts: PackedVector2Array = PackedVector2Array()
var _road_pts: PackedVector2Array = PackedVector2Array()
var _road_top: PackedVector2Array = PackedVector2Array()
var _shadow_pts: PackedVector2Array = PackedVector2Array()
var _cached_bottom_y: float = -1.0

var local_team: int = 0
var p0_statue: Dictionary = {}
var p1_statue: Dictionary = {}
var p0_upgrades: Dictionary = {}
var p1_upgrades: Dictionary = {}

var player_base_hp: int = 1000
var enemy_base_hp: int = 1000
var enemy_max_hp: int = 1000
var player_gold: int = 500
var enemy_gold: int = 500
var player_cmd: String = "defend"
var enemy_cmd: String = "defend"

var train_queue: Array = []
var train_timer: float = 0.0
var train_duration: float = 1.0

var controlled_unit: Node2D = null
var direct_move_x: float = 0.0
var direct_move_y: float = 0.0
var direct_attack_held: bool = false
var direct_mine_held: bool = false
var direct_shield_mode: String = "none"
var last_player_arrow: Node2D = null
var is_following_arrow: bool = false

var is_aiming_archer: bool = false
var aim_drag_start: Vector2 = Vector2.ZERO
var aim_drag_curr: Vector2 = Vector2.ZERO

var p0_collapse: float = 0.0
var p1_collapse: float = 0.0
var winner_team: int = -1

var units: Array = []
var _next_net_id: int = 1
var _sync_timer: float = 0.0
var _ctrl_send_timer: float = 0.0
var _last_ctrl_net_id: int = -1
var particles: Array = []
var blast_rings: Array = []
var blood_stains: Array = []
var ground_cracks: Array = []
var ground_arrows: Array = []
var mine_shakes: Dictionary = {}
var float_texts: Array = []
var grass_tufts: Array = []
var desert_props: Array = []
var cloud_offset: float = 0.0
var world_time: float = 0.0

var unit_layer: Node2D = null
var camera_node: Camera2D = null
var game_over: bool = false
var match_started: bool = false
var _solo_prep_timer: float = 0.7

# رماة القلعة الأربعة (خالدون لا يموتون + أسهم نارية ضررها عالٍ)
class CastleArcherDummy extends Node2D:
	var team: int = 0
	var facing_dir: float = 1.0
	var unit_scale: float = 0.96
	var z_height: float = 0.0
	var knock_rot: float = 0.0
	var hit_flash: float = 0.0
	var is_dying: bool = false
	var death_elapsed: float = 0.0
	var swing_timer: float = 0.0
	var _atk_elapsed: float = 0.0
	var _atk_duration: float = 0.65
	var _atk_anim_type: String = ""
	var is_moving: bool = false
	var walk_phase: float = 0.0
	var run_blend: float = 0.0
	var anim_time: float = 0.0
	var shield_mode: String = "none"
	var has_spear: bool = true
	var mining_state: String = "idle"
	var carried_gold: int = 0
	var _mine_hit_phase: float = 0.0
	var battlefield: Node2D = null

var _p0_castle_archers: Array = []
var _p1_castle_archers: Array = []
var _castle_arrow_timer: float = 0.0
var _floating_texts: Array = []
const CASTLE_ARROW_DAMAGE: int = 32
const CASTLE_ARROW_RANGE: float = 780.0
const CASTLE_ARROW_COOLDOWN: float = 1.35

var passive_gold_timer: float = 2.8
var enemy_ai_timer: float = 2.6
var _ai_interval: float = 2.6
var _enemy_allowed: Array = ["miner", "sword"]
var _ai_stage: int = 1
var _ai_miner_cap: int = 4
var _ai_attack_time: float = 38.0
var _ai_attack_min_combat: int = 4
var _ai_passive_mult: float = 1.35
var _enemy_reinforcements_triggered: bool = false
var spawn_counter: int = 0

var unit_script = null
var camera_script = null
var hud_script = null
var projectile_script = null
var hud: CanvasLayer = null

func _ensure_scripts() -> void:
	if unit_script == null: unit_script = load("res://scripts/gameplay/unit.gd")
	if camera_script == null: camera_script = load("res://scripts/core/camera_controller.gd")
	if hud_script == null: hud_script = load("res://scripts/ui/hud.gd")
	if projectile_script == null: projectile_script = load("res://scripts/gameplay/projectile.gd")

func _load_env_textures() -> void:
	if ResourceLoader.exists(BG_TEX_PATH):
		_bg_tex = load(BG_TEX_PATH)
	if ResourceLoader.exists(FENCE_TEX_PATH):
		_fence_tex = load(FENCE_TEX_PATH)
	if ResourceLoader.exists(MINE_TEX_PATH):
		_mine_tex = load(MINE_TEX_PATH)
	_statue_textures.clear()
	for spath in STATUE_TEX_PATHS:
		if ResourceLoader.exists(spath):
			_statue_textures.append(load(spath))
		else:
			_statue_textures.append(null)

func _generate_desert_props() -> void:
	desert_props.clear()
	grass_tufts.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	var px: float = 190.0
	while px < WORLD_WIDTH - 190.0:
		var r: float = rng.randf()
		var kind: String = "cactus"
		if r < 0.24:
			kind = "dead_tree"
		elif r < 0.56:
			kind = "grass"
		desert_props.append({
			"x": px + rng.randf_range(-28.0, 28.0),
			"y": rng.randf_range(LANE_MIN_Y - 22.0, LANE_MAX_Y + 34.0),
			"s": rng.randf_range(0.75, 1.32),
			"kind": kind
		})
		px += rng.randf_range(165.0, 275.0)

	var gx: float = 60.0
	while gx < WORLD_WIDTH - 60.0:
		grass_tufts.append({"x": gx, "y": rng.randf_range(LANE_MIN_Y - 8.0, LANE_MAX_Y + 30.0), "h": rng.randf_range(5.0, 10.5), "is_pebble": (rng.randf() < 0.45)})
		gx += rng.randf_range(76.0, 138.0)

func _rebuild_terrain_cache(ground_bottom_y: float) -> void:
	_cached_bottom_y = ground_bottom_y
	_far_pts = PackedVector2Array([Vector2(0, ground_bottom_y)])
	for i in range(0, int(WORLD_WIDTH) + 60, 60):
		var fx: float = float(i)
		_far_pts.append(Vector2(fx, _hill_y(fx, LANE_MIN_Y - 38.0, 42.0, 0.0022, 18.0, 0.0054, 0.4)))
	_far_pts.append(Vector2(WORLD_WIDTH, ground_bottom_y))

	_mid_pts = PackedVector2Array([Vector2(0, ground_bottom_y)])
	for i in range(0, int(WORLD_WIDTH) + 48, 48):
		var mx: float = float(i)
		_mid_pts.append(Vector2(mx, _hill_y(mx, LANE_MIN_Y - 12.0, 24.0, 0.0036, 12.0, 0.0088, 1.9)))
	_mid_pts.append(Vector2(WORLD_WIDTH, ground_bottom_y))

	_road_pts = PackedVector2Array([Vector2(0, ground_bottom_y)])
	_road_top = PackedVector2Array()
	for i in range(0, int(WORLD_WIDTH) + 44, 44):
		var rx: float = float(i)
		var ry: float = _hill_y(rx, LANE_MIN_Y + 6.0, 9.0, 0.0040, 4.0, 0.0105, 3.1)
		var pt := Vector2(rx, ry)
		_road_pts.append(pt)
		_road_top.append(pt)
	_road_pts.append(Vector2(WORLD_WIDTH, ground_bottom_y))

	_shadow_pts = PackedVector2Array()
	for i in range(12):
		var a: float = float(i) / 12.0 * TAU
		_shadow_pts.append(Vector2(cos(a) * 48.0, sin(a) * 10.0))

func _ready() -> void:
	_ensure_scripts()
	_load_env_textures()
	_generate_desert_props()
	var vp_h: float = get_viewport_rect().size.y
	_rebuild_terrain_cache(maxf(VIEW_HEIGHT, vp_h) + 220.0)

	local_team = Net.local_team
	p0_statue = Net.get_team_statue_data(0); p1_statue = Net.get_team_statue_data(1)
	p0_upgrades = Net.get_team_upgrades(0); p1_upgrades = Net.get_team_upgrades(1)
	player_base_hp = p0_statue["hp"] + int(p0_upgrades.get("castle", 0)) * 220
	enemy_base_hp = p1_statue["hp"] + int(p1_upgrades.get("castle", 0)) * 220
	player_gold = p0_statue["gold"]; enemy_gold = p1_statue["gold"]

	if not Net.is_lan():
		var sdata: Dictionary = Campaign.get_stage_data()
		var ddata: Dictionary = Campaign.get_difficulty_data()
		_ai_stage = int(sdata.get("id", 1))
		_enemy_allowed = sdata.get("enemy_allowed", ["miner", "sword"])

		var hp_mult: float = float(ddata.get("hp_mult", 1.0)) * (1.15 + float(_ai_stage - 1) * 0.18)
		var gold_mult: float = float(ddata.get("gold_mult", 1.0)) * (1.20 + float(_ai_stage - 1) * 0.22)

		enemy_max_hp = int(float(sdata.get("enemy_hp", 800)) * hp_mult)
		enemy_base_hp = enemy_max_hp
		enemy_gold = int(float(sdata.get("enemy_gold", 400)) * gold_mult) + 150

		var e_lvl: int = clampi(int(ceil(float(_ai_stage) * 0.55)), 0, Net.MAX_UPGRADE_LVL)
		p1_upgrades = {
			"weapon": e_lvl,
			"armor": clampi(e_lvl - (1 if _ai_stage <= 2 else 0), 0, Net.MAX_UPGRADE_LVL),
			"miner": clampi(int(ceil(float(_ai_stage) * 0.5)), 0, Net.MAX_UPGRADE_LVL),
			"castle": clampi(int(floor(float(_ai_stage) * 0.5)), 0, Net.MAX_UPGRADE_LVL)
		}

		var base_interval: float = float(ddata.get("ai_interval", 4.5))
		_ai_interval = maxf(0.85, base_interval * 0.62 - float(_ai_stage - 1) * 0.30)
		enemy_ai_timer = _ai_interval

		_ai_miner_cap = mini(7, 3 + int(ceil(float(_ai_stage) * 0.65)))
		_ai_attack_time = maxf(16.0, 42.0 - float(_ai_stage - 1) * 5.0)
		_ai_attack_min_combat = maxi(3, 6 - int(_ai_stage / 2))
		_ai_passive_mult = (1.25 + float(_ai_stage - 1) * 0.25) * float(ddata.get("gold_mult", 1.0))
	else:
		enemy_max_hp = enemy_base_hp

	var ca_pos0: Array = _get_castle_archer_positions(0)
	var ca_pos1: Array = _get_castle_archer_positions(1)
	for i in range(4):
		var a0 := CastleArcherDummy.new(); a0.team = 0; a0.facing_dir = 1.0; a0.battlefield = self
		a0.position = Vector2(-50.0, ca_pos0[i].y); add_child(a0); _p0_castle_archers.append(a0)
		var a1 := CastleArcherDummy.new(); a1.team = 1; a1.facing_dir = -1.0; a1.battlefield = self
		a1.position = Vector2(WORLD_WIDTH + 50.0, ca_pos1[i].y); add_child(a1); _p1_castle_archers.append(a1)

	Net.peer_left.connect(_on_peer_left)

	camera_node = Camera2D.new(); camera_node.set_script(camera_script)
	camera_node.world_width = WORLD_WIDTH; camera_node.view_width = VIEW_WIDTH; camera_node.view_height = VIEW_HEIGHT
	camera_node.start_x = 576.0 if local_team == 0 else WORLD_WIDTH - 576.0; add_child(camera_node)

	unit_layer = Node2D.new(); unit_layer.name = "UnitLayer"; unit_layer.y_sort_enabled = true; add_child(unit_layer)
	hud = CanvasLayer.new(); hud.set_script(hud_script); add_child(hud); hud.setup(self, local_team); _sync_hud()

	if Net.is_lan() and Net.mode == "client":
		await get_tree().process_frame
		rpc_id(1, "rpc_client_ready")

func is_authority() -> bool:
	return not Net.is_lan() or Net.mode == "host"

func can_queue_trapper(_team: int) -> bool:
	return false

func play_sfx_at(sound_name: String, world_x: float) -> void:
	var cam_x: float = camera_node.position.x if camera_node else 576.0
	Sfx.play_at(sound_name, world_x, cam_x, VIEW_WIDTH)

func shake_camera(strength: float) -> void:
	if camera_node: camera_node.add_shake(strength)

func hit_mine(pos: Vector2) -> void:
	var best_idx: int = -1
	var best_dist: float = 85.0
	var all_mines: Array = PLAYER_MINES + ENEMY_MINES
	for i in range(all_mines.size()):
		var d: float = pos.distance_to(all_mines[i])
		if d < best_dist:
			best_dist = d
			best_idx = i
	if best_idx != -1:
		mine_shakes[best_idx] = 1.0

func spawn_blast_ring(pos: Vector2, radius: float, col: Color) -> void:
	if blast_rings.size() >= 6: blast_rings.pop_front()
	blast_rings.append({"pos": pos, "max_r": radius, "life": 0.45, "max_life": 0.45, "col": col})

func spawn_spark(pos: Vector2, col: Color, count: int = 3) -> void:
	for _i in range(count):
		if particles.size() >= MAX_PARTICLES: particles.pop_front()
		particles.append({"pos": pos, "vel": Vector2(randf_range(-90, 90), randf_range(-120, -25)), "life": randf_range(0.16, 0.30), "col": col, "size": randf_range(2.0, 3.6)})

func spawn_dust(pos: Vector2, count: int = 3, big: bool = false) -> void:
	for _i in range(count):
		if particles.size() >= MAX_PARTICLES: particles.pop_front()
		var col := Color(0.84, 0.76, 0.60, 0.52 if big else 0.38)
		var max_l: float = randf_range(0.65, 1.05) if big else 0.55
		particles.append({
			"pos": pos + Vector2(randf_range(-40, 40) if big else randf_range(-8, 8), randf_range(-10, 8) if big else randf_range(-3, 2)),
			"vel": Vector2(randf_range(-50, 50) if big else randf_range(-25, 25), randf_range(-60, -18) if big else randf_range(-24, -8)),
			"life": max_l,
			"max_life": max_l,
			"col": col,
			"size": randf_range(14.0, 24.0) if big else randf_range(4.0, 7.5),
			"type": "dust"
		})

func spawn_blood(pos: Vector2, dir: float = 1.0, count: int = 5) -> void:
	if blood_stains.size() >= MAX_BLOOD_STAINS: blood_stains.pop_front()
	blood_stains.append({"pos": pos + Vector2(randf_range(-6, 6), 0), "life": 9.0, "r": randf_range(6.5, 11.5)})
	for _i in range(count):
		if particles.size() >= MAX_PARTICLES: particles.pop_front()
		particles.append({
			"pos": pos + Vector2(0, -22),
			"vel": Vector2(dir * randf_range(15, 100) + randf_range(-30, 30), randf_range(-125, -35)),
			"life": randf_range(0.24, 0.45),
			"col": Color(0.68, 0.04, 0.06),
			"size": randf_range(2.4, 4.4)
		})

func spawn_ground_arrow(pos: Vector2, angle: float, is_fire: bool = false) -> void:
	if ground_arrows.size() >= MAX_GROUND_ARROWS: ground_arrows.pop_front()
	ground_arrows.append({"pos": pos, "angle": angle, "life": 5.5, "fire": is_fire})

func spawn_ground_crack(pos: Vector2) -> void:
	if ground_cracks.size() >= MAX_GROUND_CRACKS: ground_cracks.pop_front()
	ground_cracks.append({"pos": pos, "life": 7.5, "scale": randf_range(0.95, 1.30)})

func spawn_float_text(pos: Vector2, txt: String, col: Color) -> void:
	if float_texts.size() >= 10: float_texts.pop_front()
	float_texts.append({"pos": pos, "txt": txt, "col": col, "life": 0.8})

func has_enemy_archer_in_range(team: int, x: float, max_dist: float) -> bool:
	for u in units:
		if is_instance_valid(u) and u.team != team and not u.is_dying and u.unit_type == "archer":
			if absf(u.position.x - x) <= max_dist: return true
	return false

func set_follow_arrow_held(held: bool) -> void:
	is_following_arrow = held
	if camera_node:
		if held and is_instance_valid(last_player_arrow):
			camera_node.follow_target = last_player_arrow
		else:
			camera_node.follow_target = controlled_unit if is_instance_valid(controlled_unit) else null

func follow_last_arrow() -> void:
	if is_instance_valid(last_player_arrow) and camera_node:
		camera_node.jump_to_x(last_player_arrow.position.x)

func _unhandled_input(event: InputEvent) -> void:
	if game_over or not match_started: return
	if is_instance_valid(controlled_unit) and controlled_unit.unit_type == "archer":
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_aiming_archer = true
				aim_drag_start = get_global_mouse_position()
				aim_drag_curr = aim_drag_start
			elif is_aiming_archer:
				is_aiming_archer = false
				var pull: Vector2 = aim_drag_start - aim_drag_curr
				if pull.length() > 14.0:
					var vel: Vector2 = pull * 4.2
					vel.x = clampf(vel.x, -760.0, 760.0)
					vel.y = clampf(vel.y, -620.0, 200.0)
					if Net.is_lan() and not is_authority():
						rpc_id(1, "rpc_client_fire_arrow", controlled_unit.net_id, vel)
					else:
						controlled_unit.fire_aimed_arrow(vel)
		elif event is InputEventMouseMotion and is_aiming_archer:
			aim_drag_curr = get_global_mouse_position()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos: Vector2 = get_global_mouse_position()
		for u in units:
			if not is_instance_valid(u) or u.team != local_team or u.is_inside_fort or u.is_dying: continue
			if absf(world_pos.x - u.position.x) <= 28.0 and absf(world_pos.y - (u.position.y - 30.0)) <= 48.0:
				_set_direct_control(u)
				return

func _set_direct_control(u: Node2D) -> void:
	if is_instance_valid(controlled_unit): controlled_unit.is_player_controlled = false
	controlled_unit = u; controlled_unit.is_player_controlled = true
	direct_move_x = 0.0; direct_move_y = 0.0; direct_attack_held = false; direct_mine_held = false; direct_shield_mode = "none"
	is_aiming_archer = false; is_following_arrow = false
	if camera_node: camera_node.follow_target = u
	if hud: hud.set_direct_control_visible(true, u.unit_type)
	Sfx.play("horn")

func release_direct_control() -> void:
	if is_instance_valid(controlled_unit): controlled_unit.is_player_controlled = false
	controlled_unit = null; direct_move_x = 0.0; direct_move_y = 0.0; direct_attack_held = false; direct_mine_held = false; direct_shield_mode = "none"
	is_aiming_archer = false; is_following_arrow = false
	if camera_node: camera_node.follow_target = null
	if hud: hud.set_direct_control_visible(false, "")

@rpc("any_peer", "reliable")
func rpc_client_ready() -> void:
	if Net.mode == "host" and not match_started: _host_begin_match()

func _host_begin_match() -> void:
	match_started = true; hud.hide_loading_overlay()
	var m0_id: int = _next_net_id; _next_net_id += 1
	var m1_id: int = _next_net_id; _next_net_id += 1
	_spawn_unit_internal(0, "miner", 488.0, 0.0, false, m0_id)
	_spawn_unit_internal(1, "miner", 488.0, 0.0, false, m1_id)
	if Net.is_lan():
		rpc("rpc_begin_match")
		rpc("rpc_spawn_unit", 0, "miner", 488.0, 0.0, false, m0_id)
		rpc("rpc_spawn_unit", 1, "miner", 488.0, 0.0, false, m1_id)
		rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)
	_sync_hud()

@rpc("authority", "reliable")
func rpc_begin_match() -> void:
	match_started = true
	if hud: hud.hide_loading_overlay()
	_sync_hud()

func _process(delta: float) -> void:
	_lan_tick_sync(delta)
	world_time += delta
	cloud_offset = fmod(cloud_offset + delta * 14.0, WORLD_WIDTH)

	if is_following_arrow and not is_instance_valid(last_player_arrow):
		is_following_arrow = false
		if camera_node:
			camera_node.follow_target = controlled_unit if is_instance_valid(controlled_unit) else null

	for k in mine_shakes.keys():
		var val: float = float(mine_shakes[k])
		if val > 0.0:
			mine_shakes[k] = maxf(0.0, val - delta * 5.0)
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]; pt["life"] -= delta; pt["pos"] += pt["vel"] * delta; pt["vel"].y += (120.0 if pt.get("type", "") == "dust" else 220.0) * delta
		if pt["life"] <= 0.0: particles.remove_at(i)
	for i in range(blast_rings.size() - 1, -1, -1):
		blast_rings[i]["life"] -= delta
		if blast_rings[i]["life"] <= 0.0: blast_rings.remove_at(i)
	for i in range(blood_stains.size() - 1, -1, -1):
		var bs: Dictionary = blood_stains[i]; bs["life"] -= delta
		if bs["life"] <= 0.0: blood_stains.remove_at(i)
	for i in range(ground_arrows.size() - 1, -1, -1):
		var ga: Dictionary = ground_arrows[i]; ga["life"] -= delta
		if ga["life"] <= 0.0: ground_arrows.remove_at(i)
	for i in range(ground_cracks.size() - 1, -1, -1):
		var gc: Dictionary = ground_cracks[i]; gc["life"] -= delta
		if gc["life"] <= 0.0: ground_cracks.remove_at(i)
	for i in range(float_texts.size() - 1, -1, -1):
		var ft: Dictionary = float_texts[i]; ft["life"] -= delta; ft["pos"].y -= 36.0 * delta
		if ft["life"] <= 0.0: float_texts.remove_at(i)

	if player_base_hp <= 0:
		p0_collapse = minf(1.0, p0_collapse + delta * 0.65)
		if p0_collapse < 1.0 and randf() < 0.25:
			spawn_dust(Vector2(PLAYER_BASE_X, LANE_BASE_Y - 12.0), 2, true)
	if enemy_base_hp <= 0:
		p1_collapse = minf(1.0, p1_collapse + delta * 0.65)
		if p1_collapse < 1.0 and randf() < 0.25:
			spawn_dust(Vector2(ENEMY_BASE_X, LANE_BASE_Y - 12.0), 2, true)

	if hud and is_instance_valid(controlled_unit):
		hud.update_unit_cooldowns(controlled_unit)

	if game_over: queue_redraw(); return
	if not match_started:
		if not Net.is_lan():
			_solo_prep_timer -= delta
			if _solo_prep_timer <= 0.0: _host_begin_match()
		queue_redraw(); return

	for i in range(_floating_texts.size() - 1, -1, -1):
		_floating_texts[i]["life"] -= delta
		_floating_texts[i]["pos"].y -= 36.0 * delta
		if _floating_texts[i]["life"] <= 0.0:
			_floating_texts.remove_at(i)


	_process_training_queue(delta)
	_update_castle_archers(0, delta)
	_update_castle_archers(1, delta)

	_castle_arrow_timer -= delta
	if _castle_arrow_timer <= 0.0:
		_castle_arrow_timer = CASTLE_ARROW_COOLDOWN
		_fire_castle_archers(0)
		_fire_castle_archers(1)
	if is_authority():
		passive_gold_timer -= delta
		if passive_gold_timer <= 0.0:
			passive_gold_timer = 2.8
			add_gold(0, p0_statue["passive"])
			add_gold(1, int(float(p1_statue["passive"]) * _ai_passive_mult))
			if Net.is_lan(): rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)
		if not Net.is_lan():
			enemy_ai_timer -= delta
			if enemy_ai_timer <= 0.0:
				enemy_ai_timer = _ai_interval
				_run_tactical_ai()

	queue_redraw()

func _ai_can_train(ut: String) -> bool:
	return _enemy_allowed.has(ut)

func _run_tactical_ai() -> void:
	var p_sword := 0; var p_arch := 0; var p_spear := 0; var p_giant := 0; var p_combat := 0; var p_near_ai_base := 0
	var e_miner := 0; var e_sword := 0; var e_arch := 0; var e_spear := 0; var e_magic := 0; var e_giant := 0; var e_combat := 0
	for u in units:
		if not is_instance_valid(u) or u.is_dying: continue
		if u.team == 0 and u.unit_type != "minion":
			if u.unit_type != "miner": p_combat += 1
			if u.unit_type == "sword": p_sword += 1
			elif u.unit_type == "archer": p_arch += 1
			elif u.unit_type == "spear": p_spear += 1
			elif u.unit_type == "giant": p_giant += 1
			if u.position.x > 2000.0: p_near_ai_base += 1
		elif u.team == 1 and u.unit_type != "minion":
			if u.unit_type == "miner": e_miner += 1
			else:
				e_combat += 1
				if u.unit_type == "sword": e_sword += 1
				elif u.unit_type == "archer": e_arch += 1
				elif u.unit_type == "spear": e_spear += 1
				elif u.unit_type == "magikill": e_magic += 1
				elif u.unit_type == "giant": e_giant += 1

	var spawn_actions: int = 1 if _ai_stage <= 2 else (2 if _ai_stage <= 4 else 3)
	for _s in range(spawn_actions):
		if _ai_can_train("miner") and e_miner < _ai_miner_cap and enemy_gold >= 150:
			_host_handle_spawn(1, "miner", true)
			e_miner += 1
		elif _ai_can_train("giant") and enemy_gold >= 1500 and e_giant < maxi(1, _ai_stage - 3) and (e_combat >= 3 or p_giant >= 1):
			_host_handle_spawn(1, "giant", true)
			e_giant += 1; e_combat += 1
		elif _ai_can_train("magikill") and enemy_gold >= 1200 and e_magic < maxi(1, _ai_stage - 3) and world_time > maxf(18.0, 50.0 - _ai_stage * 6.0):
			_host_handle_spawn(1, "magikill", true)
			e_magic += 1; e_combat += 1
		elif _ai_can_train("spear") and (p_arch >= 1 or p_giant >= 1) and e_spear < maxi(2, p_arch + p_giant) and enemy_gold >= 500:
			_host_handle_spawn(1, "spear", true)
			e_spear += 1; e_combat += 1
		elif _ai_can_train("archer") and (p_sword >= 1 or p_spear >= 1) and e_arch < (2 + _ai_stage * 2) and enemy_gold >= 300:
			_host_handle_spawn(1, "archer", true)
			e_arch += 1; e_combat += 1
		elif _ai_can_train("spear") and e_spear < maxi(2, _ai_stage) and enemy_gold >= 500:
			_host_handle_spawn(1, "spear", true)
			e_spear += 1; e_combat += 1
		elif _ai_can_train("archer") and e_arch < (2 + _ai_stage) and enemy_gold >= 300:
			_host_handle_spawn(1, "archer", true)
			e_arch += 1; e_combat += 1
		elif _ai_can_train("sword") and enemy_gold >= 125 and e_sword < (5 + _ai_stage * 3):
			_host_handle_spawn(1, "sword", true)
			e_sword += 1; e_combat += 1
		else:
			break

	var hp_ratio: float = clampf(float(enemy_base_hp) / maxf(1.0, float(enemy_max_hp)), 0.0, 1.0)

	if not _enemy_reinforcements_triggered and hp_ratio < 0.50:
		_enemy_reinforcements_triggered = true
		_trigger_enemy_reinforcements()
		return

	var ai_in_danger: bool = (p_near_ai_base >= 1 and (e_combat == 0 or e_combat < maxi(2, int(p_near_ai_base * 0.75))))
	if ai_in_danger and not _enemy_reinforcements_triggered:
		request_set_command(1, "garrison")
	elif enemy_cmd == "garrison":
		if p_near_ai_base == 0 or e_combat >= maxi(3, p_near_ai_base):
			request_set_command(1, "defend")
	elif p_near_ai_base >= 2 and e_combat < p_near_ai_base:
		request_set_command(1, "defend")
	elif world_time >= _ai_attack_time and e_combat >= _ai_attack_min_combat:
		request_set_command(1, "attack")
	elif e_combat >= _ai_attack_min_combat + 2 and (e_giant >= 1 or e_magic >= 1 or e_spear >= 2 or e_combat >= p_combat + 1):
		request_set_command(1, "attack")
	else:
		request_set_command(1, "defend")

func _trigger_enemy_reinforcements() -> void:
	request_set_command(1, "defend")
	shake_camera(7.0)
	play_sfx_at("horn", ENEMY_BASE_X)
	spawn_floating_text(Vector2(ENEMY_BASE_X, 260.0), "ENEMY REINFORCEMENTS!", Color(1.0, 0.32, 0.28))

	var wave: Array = ["sword", "sword", "sword"]
	match _ai_stage:
		2: wave = ["sword", "archer", "archer", "archer"]
		3: wave = ["spear", "spear", "archer", "archer"]
		4: wave = ["spear", "magikill", "archer", "sword"]
		5: wave = ["giant", "spear", "archer"]
		6: wave = ["giant", "magikill", "spear", "archer"]

	for ut in wave:
		_host_handle_spawn(1, ut, false)

func get_shelter_positions(team: int) -> Array:
	return [
		Vector2(56, 496), Vector2(88, 516), Vector2(120, 536), Vector2(150, 558),
		Vector2(72, 566), Vector2(104, 490), Vector2(138, 512)
	] if team == 0 else [
		Vector2(3544, 496), Vector2(3512, 516), Vector2(3480, 536), Vector2(3450, 558),
		Vector2(3528, 566), Vector2(3496, 490), Vector2(3462, 512)
	]

func get_castle_archer_count(team: int) -> int:
	# عند أمر الانسحاب يظهر الرماة الأربعة فوراً خلف السياج بأسهم نارية
	if get_army_command(team) == "garrison":
		return 4
	return 0

func _get_castle_archer_positions(team: int) -> Array:
	return [
		Vector2(150, 480),
		Vector2(118, 516),
		Vector2(86, 552),
		Vector2(54, 588),
	] if team == 0 else [
		Vector2(3450, 480),
		Vector2(3482, 516),
		Vector2(3514, 552),
		Vector2(3546, 588),
	]

func _update_castle_archers(team: int, delta: float) -> void:
	var positions: Array = _get_castle_archer_positions(team)
	var archers: Array = _p0_castle_archers if team == 0 else _p1_castle_archers
	var want_out: bool = (get_army_command(team) == "garrison")
	var hide_x: float = -50.0 if team == 0 else (WORLD_WIDTH + 50.0)
	var move_spd: float = 135.0
	for i in range(4):
		var a = archers[i]
		a.anim_time = world_time
		if a.swing_timer > 0.0:
			a.swing_timer = maxf(0.0, a.swing_timer - delta)
			a._atk_elapsed = minf(a._atk_duration, a._atk_elapsed + delta)
		var target_x: float = positions[i].x if want_out else hide_x
		var target_y: float = positions[i].y
		var dx: float = target_x - a.position.x
		a.position.y = target_y
		if absf(dx) > 3.0:
			a.is_moving = true
			a.facing_dir = 1.0 if dx > 0.0 else -1.0
			a.position.x += signf(dx) * minf(absf(dx), move_spd * delta)
			a.walk_phase = fmod(a.walk_phase + (move_spd * delta) / 38.0, 1.0)
			a.run_blend = move_toward(a.run_blend, 1.0, delta * 9.0)
		else:
			a.position.x = target_x
			a.is_moving = false
			a.facing_dir = 1.0 if team == 0 else -1.0
			a.run_blend = move_toward(a.run_blend, 0.0, delta * 9.0)

func _fire_castle_archers(team: int) -> void:
	if get_castle_archer_count(team) <= 0:
		return
	var positions: Array = _get_castle_archer_positions(team)
	var archers: Array = _p0_castle_archers if team == 0 else _p1_castle_archers
	var origin_x: float = PLAYER_FORT_DOOR_X if team == 0 else ENEMY_FORT_DOOR_X
	var target = null
	var best_d: float = CASTLE_ARROW_RANGE
	for u in units:
		if not is_instance_valid(u) or u.team == team or u.is_dying or u.is_inside_fort:
			continue
		var d: float = absf(u.position.x - origin_x)
		if d < best_d:
			best_d = d
			target = u
	if target == null:
		return
	_ensure_scripts()
	for i in range(4):
		var dummy = archers[i]
		if absf(dummy.position.x - positions[i].x) > 12.0:
			continue
		var a_pos: Vector2 = dummy.position
		dummy.swing_timer = dummy._atk_duration
		dummy._atk_elapsed = 0.0
		var p: Node2D = Node2D.new()
		p.set_script(projectile_script)
		add_child(p)
		var start_p := a_pos + Vector2((14.0 if team == 0 else -14.0), -40.0)
		var end_p: Vector2 = target.position + Vector2(randf_range(-18.0, 18.0), -28.0)
		p.setup(team, start_p, end_p, CASTLE_ARROW_DAMAGE, self, "fire_arrow", Vector2.ZERO, target.position.y)
	play_sfx_at("arrow", origin_x)

func _draw_castle_archers(team: int) -> void:
	var archers: Array = _p0_castle_archers if team == 0 else _p1_castle_archers
	for i in range(4):
		var dummy = archers[i]
		var a_pos: Vector2 = dummy.position
		if a_pos.x < -38.0 or a_pos.x > WORLD_WIDTH + 38.0:
			continue
		draw_set_transform(a_pos + Vector2(0, 1.0), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.34))
		draw_set_transform(a_pos, 0.0, Vector2.ONE)
		ArcherRig.draw_unit(self, dummy)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func request_queue_unit(team: int, unit_type: String) -> void:
	if game_over or not match_started or unit_type == "trapper": return
	#if not Net.is_lan() and team == local_team and not Campaign.is_unit_unlocked(unit_type):
	#	return
	_ensure_scripts()
	if not unit_script.UNIT_DATA.has(unit_type): return
	var data: Dictionary = unit_script.UNIT_DATA[unit_type]; var cost: int = data["cost"]
	var cur_gold: int = player_gold if team == 0 else enemy_gold; var queued_pop: int = 0
	for qt in train_queue: queued_pop += int(unit_script.UNIT_DATA[qt]["pop"])
	if cur_gold < cost:
		if hud and team == local_team: hud.shake_gold_insufficient()
		return
	if get_team_pop(team) + queued_pop + int(data["pop"]) > MAX_POP: return
	if train_queue.size() == 0: train_duration = float(data["train_time"]); train_timer = 0.0
	train_queue.append(unit_type)
	if not Net.is_lan():
		if team == 0: player_gold -= cost
		else: enemy_gold -= cost
	Sfx.play("horn"); _sync_hud()

func cancel_queued_unit(team: int, unit_type: String) -> void:
	var idx: int = train_queue.rfind(unit_type)
	if idx == -1: return
	_ensure_scripts()
	train_queue.remove_at(idx)
	if train_queue.size() == 0: train_timer = 0.0
	elif idx == 0: train_duration = float(unit_script.UNIT_DATA[train_queue[0]]["train_time"]); train_timer = 0.0
	if not Net.is_lan():
		var refund: int = unit_script.UNIT_DATA[unit_type]["cost"]
		if team == 0: player_gold += refund
		else: enemy_gold += refund
	_sync_hud()

func _process_training_queue(delta: float) -> void:
	if train_queue.size() == 0:
		if hud: hud.update_training_queue({}, "", 0.0)
		return
	var active_type: String = train_queue[0]; train_timer += delta
	var prog: float = clampf(train_timer / maxf(0.1, train_duration), 0.0, 1.0)
	if train_timer >= train_duration:
		train_queue.pop_front()
		if Net.is_lan(): request_spawn_unit(local_team, active_type)
		else: _host_handle_spawn(local_team, active_type, false)
		if train_queue.size() > 0: train_duration = float(unit_script.UNIT_DATA[train_queue[0]]["train_time"]); train_timer = 0.0
	var counts: Dictionary = {}
	for qt in train_queue: counts[qt] = int(counts.get(qt, 0)) + 1
	if hud: hud.update_training_queue(counts, train_queue[0] if train_queue.size() > 0 else "", prog)

func request_spawn_unit(team: int, unit_type: String) -> void:
	if game_over or not match_started or unit_type == "trapper": return
	if not Net.is_lan() and team == local_team and not Campaign.is_unit_unlocked(unit_type): return
	if Net.is_lan() and Net.mode == "client": rpc_id(1, "rpc_request_spawn", team, unit_type); return
	_host_handle_spawn(team, unit_type, true)

@rpc("any_peer", "reliable")
func rpc_request_spawn(team: int, unit_type: String) -> void:
	if is_authority(): _host_handle_spawn(team, unit_type, true)

func _host_handle_spawn(team: int, unit_type: String, pay_cost: bool) -> void:
	_ensure_scripts()
	if unit_type == "trapper" or not unit_script.UNIT_DATA.has(unit_type): return
	var data: Dictionary = unit_script.UNIT_DATA[unit_type]
	if data["pop"] > 0 and get_team_pop(team) + data["pop"] > MAX_POP: return
	if pay_cost and ((team == 0 and player_gold < data["cost"]) or (team == 1 and enemy_gold < data["cost"])): return
	spawn_counter += 1
	var lane_slots: Array = [496.0, 518.0, 540.0, 562.0]
	var lane_y: float = lane_slots[spawn_counter % lane_slots.size()]
	var slot_x: float = float((spawn_counter % 3) - 1) * 32.0
	var nid: int = _next_net_id; _next_net_id += 1
	_spawn_unit_internal(team, unit_type, lane_y, slot_x, pay_cost, nid)
	if Net.is_lan():
		rpc("rpc_spawn_unit", team, unit_type, lane_y, slot_x, pay_cost, nid)
		rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)

@rpc("authority", "reliable")
func rpc_spawn_unit(team: int, unit_type: String, lane_y: float, slot_x: float, pay_cost: bool, p_net_id: int = -1) -> void:
	_spawn_unit_internal(team, unit_type, lane_y, slot_x, pay_cost, p_net_id)

func _spawn_unit_internal(team: int, unit_type: String, lane_y: float, slot_x: float, pay_cost: bool, p_net_id: int = -1) -> void:
	_ensure_scripts()
	if pay_cost:
		var cost: int = unit_script.UNIT_DATA[unit_type]["cost"]
		if team == 0: player_gold = maxi(0, player_gold - cost)
		else: enemy_gold = maxi(0, enemy_gold - cost)
	var u = Node2D.new(); u.set_script(unit_script)
	u.net_id = p_net_id
	var spawn_x: float = -36.0 if team == 0 else (WORLD_WIDTH + 36.0)
	u.position = Vector2(spawn_x, lane_y)
	unit_layer.add_child(u)
	u.setup(team, unit_type, self, lane_y, slot_x, p0_upgrades if team == 0 else p1_upgrades)
	if get_army_command(team) == "garrison":
		u.is_garrisoned = true
		u.is_inside_fort = true
		u.visible = false
		u.is_moving = false
	units.append(u); _sync_hud()

func request_set_command(team: int, cmd: String) -> void:
	if not match_started: return
	if Net.is_lan() and Net.mode == "client": rpc_id(1, "rpc_request_command", team, cmd); return
	_apply_command(team, cmd)
	if Net.is_lan(): rpc("rpc_set_command", team, cmd)

@rpc("any_peer", "reliable")
func rpc_request_command(team: int, cmd: String) -> void:
	if is_authority(): _apply_command(team, cmd); rpc("rpc_set_command", team, cmd)

@rpc("authority", "reliable")
func rpc_set_command(team: int, cmd: String) -> void: _apply_command(team, cmd)
func _apply_command(team: int, cmd: String) -> void:
	if team == 0: player_cmd = cmd
	else: enemy_cmd = cmd
	_sync_hud()

@rpc("authority", "reliable")
func rpc_sync_resources(p0_gold: int, p1_gold: int, p0_hp: int, p1_hp: int) -> void:
	player_gold = p0_gold; enemy_gold = p1_gold; player_base_hp = p0_hp; enemy_base_hp = p1_hp; _sync_hud()

func can_summon_minion(caster: Node2D) -> bool:
	var count: int = 0
	for u in units:
		if is_instance_valid(u) and not u.is_dying and u.team == caster.team and u.unit_type == "minion":
			count += 1
	return count < 4

func try_summon_minion(caster: Node2D) -> bool:
	if not can_summon_minion(caster): return false
	var sx: float = caster.position.x + (44.0 if caster.team == 0 else -44.0)
	var ly: float = clampf(caster.position.y + randf_range(-16.0, 16.0), LANE_MIN_Y, LANE_MAX_Y)
	_spawn_minion_at(caster.team, sx, ly)
	spawn_dust(Vector2(sx, ly), 4, false)
	if Net.is_lan() and is_authority(): rpc("rpc_spawn_minion", caster.team, sx, ly)
	return true

@rpc("authority", "reliable")
func rpc_spawn_minion(team: int, x: float, lane_y: float) -> void: _spawn_minion_at(team, x, lane_y)
func _spawn_minion_at(team: int, x: float, lane_y: float) -> void:
	_ensure_scripts()
	var m = Node2D.new(); m.set_script(unit_script); m.position = Vector2(x, lane_y); unit_layer.add_child(m)
	m.setup(team, "minion", self, lane_y, 0.0, p0_upgrades if team == 0 else p1_upgrades); units.append(m)

func on_unit_died(u: Node2D) -> void:
	units.erase(u); _sync_hud()

func get_team_pop(team: int) -> int:
	var total: int = 0
	for u in units:
		if is_instance_valid(u) and not u.is_dying and u.team == team: total += u.pop_cost
	return total

func spawn_floating_text(pos: Vector2, txt: String, col: Color = Color(1.0, 0.88, 0.22)) -> void:
	_floating_texts.append({"pos": pos, "text": txt, "color": col, "life": 1.15, "max_life": 1.15})

func add_gold(team: int, amount: int) -> void:
	if team == 0: player_gold += amount
	else: enemy_gold += amount
	_sync_hud()

func get_mine_slot(team: int, miner: Node2D) -> Dictionary:
	var arr: Array = PLAYER_MINES if team == 0 else ENEMY_MINES
	var best_mine: Vector2 = arr[0]
	var best_side: float = -1.0
	var best_score: int = 999
	for mp in arr:
		var left_used: int = 0; var right_used: int = 0
		for u in units:
			if not is_instance_valid(u) or u == miner or u.is_dying or u.team != team or u.unit_type != "miner": continue
			if u.target_mine.distance_to(mp) < 10.0:
				if u.mine_side < 0.0: left_used += 1
				else: right_used += 1
		var total_used: int = left_used + right_used
		if total_used < best_score:
			best_score = total_used; best_mine = mp
			best_side = -1.0 if left_used <= right_used else 1.0
	return {"mine": best_mine, "side": best_side}

func get_army_command(team: int) -> String: return player_cmd if team == 0 else enemy_cmd

func get_formation_pos(u: Node2D) -> Vector2:
	var is_p0: bool = (u.team == 0)
	var dir_back: float = -1.0 if is_p0 else 1.0
	var front_x: float = 1080.0 if is_p0 else 2520.0

	var tier_groups: Dictionary = {}
	for t in FORMATION_ORDER:
		tier_groups[t] = []

	for other in units:
		if not is_instance_valid(other) or other.is_dying or other.team != u.team or other.unit_type == "miner":
			continue
		if tier_groups.has(other.unit_type):
			tier_groups[other.unit_type].append(other)

	var current_x: float = front_x
	var my_x: float = front_x
	var my_group: Array = []

	for t in FORMATION_ORDER:
		var grp: Array = tier_groups[t]
		if grp.is_empty():
			continue
		var sub_rows: int = int(ceil(float(grp.size()) / 4.0))
		if t == u.unit_type:
			my_x = current_x
			my_group = grp
			break
		current_x += float(sub_rows) * 58.0 * dir_back + 42.0 * dir_back

	var idx: int = maxi(0, my_group.find(u))
	var count: int = maxi(1, my_group.size())
	var sub_row: int = int(idx / 4)
	u.squad_sub_row = sub_row
	var col_in_row: int = idx % 4
	var cols_in_this_row: int = mini(4, count - sub_row * 4)
	var center_offset: float = float(col_in_row) - float(cols_in_this_row - 1) * 0.5
	var y_spacing: float = 34.0 if u.unit_type == "giant" else 28.0
	var fx: float = my_x + float(sub_row) * 48.0 * dir_back
	var fy: float = clampf(LANE_BASE_Y + center_offset * y_spacing, LANE_MIN_Y, LANE_MAX_Y)
	return Vector2(fx, fy)

func damage_base(team: int, amount: int) -> void:
	if game_over: return
	if team == 0:
		player_base_hp = maxi(0, player_base_hp - amount)
		if player_base_hp <= 0:
			winner_team = 1; spawn_dust(Vector2(PLAYER_BASE_X, 460), 10, true); shake_camera(10.0); _finish_match(local_team == 1)
	else:
		enemy_base_hp = maxi(0, enemy_base_hp - amount)
		if enemy_base_hp <= 0:
			winner_team = 0; spawn_dust(Vector2(ENEMY_BASE_X, 460), 10, true); shake_camera(10.0); _finish_match(local_team == 0)
	queue_redraw()

func _finish_match(local_won: bool) -> void:
	release_direct_control()
	game_over = true
	if Net.is_lan() and is_authority(): rpc("rpc_finish_match", winner_team)
	var reward_pts: int = 2
	var unlock_text: String = ""
	if not Net.is_lan():
		if local_won:
			var sdata: Dictionary = Campaign.get_stage_data()
			reward_pts = Campaign.complete_current_stage()
			unlock_text = str(sdata.get("unlock_text", ""))
		else:
			reward_pts = 0
	if reward_pts > 0:
		Net.award_match_points(reward_pts)
	if hud:
		hud.show_game_over(local_won, reward_pts, unlock_text)

func _on_peer_left() -> void:
	if not game_over: winner_team = local_team; _finish_match(true)
func _sync_hud() -> void:
	if not hud: return
	hud.update_resources(player_gold if local_team == 0 else enemy_gold, get_team_pop(local_team), MAX_POP, get_castle_archer_count(local_team))

func _hill_y(x: float, base_y: float, amp1: float, f1: float, amp2: float, f2: float, phase: float) -> float:
	return base_y - sin(x * f1 + phase) * amp1 - sin(x * f2 + phase * 1.7) * amp2

func _draw_cactus(p: Vector2, s: float) -> void:
	var c := Color(0.32, 0.42, 0.14)
	var o := Color(0.10, 0.12, 0.04)
	draw_line(p, p + Vector2(0, -34 * s), c, 6.0 * s, true)
	draw_line(p + Vector2(0, -14 * s), p + Vector2(-9 * s, -14 * s), c, 4.2 * s, true)
	draw_line(p + Vector2(-9 * s, -14 * s), p + Vector2(-9 * s, -24 * s), c, 4.2 * s, true)
	draw_line(p + Vector2(0, -20 * s), p + Vector2(9 * s, -20 * s), c, 4.2 * s, true)
	draw_line(p + Vector2(9 * s, -20 * s), p + Vector2(9 * s, -30 * s), c, 4.2 * s, true)
	draw_line(p, p + Vector2(0, -34 * s), o, 1.0, true)

func _draw_dead_tree(p: Vector2, s: float) -> void:
	var c := Color(0.16, 0.09, 0.04)
	draw_line(p, p + Vector2(-2 * s, -40 * s), c, 5.0 * s, true)
	draw_line(p + Vector2(-1 * s, -22 * s), p + Vector2(-15 * s, -36 * s), c, 2.8 * s, true)
	draw_line(p + Vector2(-1 * s, -28 * s), p + Vector2(14 * s, -42 * s), c, 2.5 * s, true)
	draw_line(p + Vector2(-8 * s, -29 * s), p + Vector2(-14 * s, -40 * s), c, 1.8 * s, true)

func _draw_grass_tuft(p: Vector2, s: float) -> void:
	var c := Color(0.38, 0.36, 0.14)
	draw_line(p, p + Vector2(-5 * s, -11 * s), c, 2.0 * s, true)
	draw_line(p, p + Vector2(0, -14 * s), c, 2.2 * s, true)
	draw_line(p, p + Vector2(6 * s, -10 * s), c, 2.0 * s, true)

func _draw() -> void:
	var vp_h: float = get_viewport_rect().size.y
	var ground_bottom_y: float = maxf(VIEW_HEIGHT, vp_h) + 220.0
	if absf(ground_bottom_y - _cached_bottom_y) > 4.0:
		_rebuild_terrain_cache(ground_bottom_y)

	if _bg_tex != null:
		draw_texture_rect(_bg_tex, Rect2(0, 0, WORLD_WIDTH, ground_bottom_y), false)
	else:
		var sky_pts := PackedVector2Array([
			Vector2(0, 0), Vector2(WORLD_WIDTH, 0),
			Vector2(WORLD_WIDTH, LANE_MIN_Y + 30.0), Vector2(0, LANE_MIN_Y + 30.0)
		])
		var sky_cols := PackedColorArray([
			Color(0.16, 0.24, 0.50), Color(0.16, 0.24, 0.50),
			Color(0.90, 0.44, 0.18), Color(0.90, 0.44, 0.18)
		])
		draw_polygon(sky_pts, sky_cols)

	# الشمس المتوهجة
	var sun_pos := Vector2(1800.0, 225.0)
	draw_circle(sun_pos, 170.0, Color(1.0, 0.88, 0.32, 0.14))
	draw_circle(sun_pos, 114.0, Color(1.0, 0.92, 0.40, 0.24))
	draw_circle(sun_pos, 72.0, Color(1.0, 0.96, 0.36, 0.92))

	# رسم التلال والطريق من الكاش مباشرةً (سريع جداً على الجوال)
	draw_colored_polygon(_far_pts, Color(0.46, 0.13, 0.06))
	draw_colored_polygon(_mid_pts, Color(0.72, 0.34, 0.09))
	draw_colored_polygon(_road_pts, Color(0.76, 0.50, 0.22))
	draw_polyline(_road_top, Color(0.58, 0.32, 0.10), 4.0, true)

	for gt in grass_tufts:
		var gp := Vector2(float(gt["x"]), float(gt["y"]))
		if bool(gt["is_pebble"]):
			draw_circle(gp, float(gt["h"]) * 0.42, Color(0.52, 0.32, 0.14, 0.45))
		else:
			draw_line(gp, gp + Vector2(0, -float(gt["h"])), Color(0.46, 0.34, 0.12, 0.40), 1.6, true)

	for item in desert_props:
		var ip := Vector2(float(item["x"]), float(item["y"]))
		var isc: float = float(item["s"])
		var kind: String = item["kind"]
		if kind == "cactus":
			_draw_cactus(ip, isc)
		elif kind == "dead_tree":
			_draw_dead_tree(ip, isc)
		else:
			_draw_grass_tuft(ip, isc)

	if _fence_tex != null:
		var fw: float = 165.0
		var fh: float = 205.0
		var fy: float = LANE_BASE_Y - fh + 26.0
		draw_texture_rect(_fence_tex, Rect2(14.0, fy, fw, fh), false)
		draw_set_transform(Vector2(WORLD_WIDTH - 14.0, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(_fence_tex, Rect2(0.0, fy, fw, fh), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for gc in ground_cracks:
		var a: float = clampf(gc["life"] / 2.2, 0.0, 0.90)
		var p: Vector2 = gc["pos"]
		var sc: float = gc["scale"]
		var col: Color = Color(0.14, 0.08, 0.04, a)
		draw_line(p + Vector2(-32 * sc, 2), p + Vector2(-6 * sc, -5), col, 3.2)
		draw_line(p + Vector2(-6 * sc, -5), p + Vector2(20 * sc, 4), col, 2.8)
		draw_line(p + Vector2(20 * sc, 4), p + Vector2(40 * sc, -2), col, 2.0)

	for br in blast_rings:
		var prog: float = 1.0 - clampf(br["life"] / float(br["max_life"]), 0.0, 1.0)
		var r: float = lerpf(12.0, float(br["max_r"]), 1.0 - pow(1.0 - prog, 2.0))
		var c: Color = br["col"]
		draw_set_transform(br["pos"], 0.0, Vector2(1.0, 0.36))
		draw_circle(Vector2.ZERO, r, Color(c.r, c.g, c.b, (1.0 - prog) * 0.42))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 22, Color(1.0, 0.94, 0.54, (1.0 - prog) * 0.92), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for bs in blood_stains:
		var a: float = clampf(bs["life"] / 2.0, 0.0, 0.85)
		draw_set_transform(bs["pos"], 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, bs["r"], Color(0.55, 0.02, 0.04, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for ga in ground_arrows:
		var alpha: float = clampf(ga["life"] / 1.5, 0.0, 1.0)
		draw_set_transform(ga["pos"], ga["angle"], Vector2.ONE)
		draw_line(Vector2(-18, 0), Vector2(4, 0), Color(0.28, 0.20, 0.10, alpha), 2.2, true)
		draw_line(Vector2(-18, -2), Vector2(-14, 0), Color(0.95, 0.95, 0.95, alpha), 1.6, true)
		draw_line(Vector2(-18, 2), Vector2(-14, 0), Color(0.95, 0.95, 0.95, alpha), 1.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for i in range(PLAYER_MINES.size()):
		_draw_gold_mine(PLAYER_MINES[i].x, PLAYER_MINES[i].y, float(mine_shakes.get(i, 0.0)))
	for i in range(ENEMY_MINES.size()):
		_draw_gold_mine(ENEMY_MINES[i].x, ENEMY_MINES[i].y, float(mine_shakes.get(PLAYER_MINES.size() + i, 0.0)))

	_draw_statue(PLAYER_BASE_X, LANE_BASE_Y, p0_statue, player_base_hp, p0_statue["hp"] + int(p0_upgrades.get("castle", 0)) * 220, true, p0_collapse, int(p0_upgrades.get("castle", 0)))
	_draw_statue(ENEMY_BASE_X, LANE_BASE_Y, p1_statue, enemy_base_hp, enemy_max_hp, false, p1_collapse, int(p1_upgrades.get("castle", 0)))
	_draw_castle_archers(0)
	_draw_castle_archers(1)
	var ft_font: Font = ThemeDB.fallback_font
	if ft_font:
		for ft in _floating_texts:
			var alpha: float = clampf(float(ft["life"]) / float(ft["max_life"]), 0.0, 1.0)
			var c: Color = ft["color"]; c.a = alpha
			draw_string(ft_font, ft["pos"], str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 22, c)

	for pt in particles:
		var is_dust: bool = pt.get("type", "") == "dust"
		if is_dust:
			var prog: float = 1.0 - clampf(pt["life"] / float(pt.get("max_life", 0.5)), 0.0, 1.0)
			var r: float = pt["size"] * (1.0 + prog * 1.45)
			var c: Color = pt["col"]
			c.a = c.a * (1.0 - prog)
			draw_circle(pt["pos"], r, c)
		else:
			draw_circle(pt["pos"], pt["size"] * clampf(pt["life"] * 2.5, 0.2, 1.0), pt["col"])

	if is_aiming_archer and is_instance_valid(controlled_unit):
		var pull: Vector2 = aim_drag_start - aim_drag_curr
		if pull.length() > 14.0:
			var vel: Vector2 = pull * 4.2
			vel.x = clampf(vel.x, -760.0, 760.0)
			vel.y = clampf(vel.y, -620.0, 200.0)
			var start_p: Vector2 = controlled_unit.position + Vector2(0, -40.0)
			for step in range(1, 14):
				var t: float = float(step) * 0.075
				var pt_pos: Vector2 = start_p + vel * t + Vector2(0.0, 0.5 * 480.0 * t * t)
				if pt_pos.y > LANE_MAX_Y: break
				draw_circle(pt_pos, 3.6 - float(step) * 0.16, Color(1.0, 0.88, 0.25, 0.90 - float(step) * 0.05))

	var font: Font = ThemeDB.fallback_font
	if font:
		for ft in float_texts:
			var col: Color = ft["col"]; col.a = clampf(ft["life"] * 1.4, 0.0, 1.0)
			draw_string(font, ft["pos"], ft["txt"], HORIZONTAL_ALIGNMENT_CENTER, 60, 16, col)

func _draw_gold_mine(x: float, y: float, shake: float = 0.0) -> void:
	var sx: float = x + (sin(world_time * 65.0) * shake * 4.2 if shake > 0.01 else 0.0)
	var sy: float = y + (cos(world_time * 55.0) * shake * 1.6 if shake > 0.01 else 0.0)

	draw_set_transform(Vector2(x, y + 4.0), 0.0, Vector2.ONE)
	draw_colored_polygon(_shadow_pts, Color(0.0, 0.0, 0.0, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _mine_tex != null:
		var mw: float = 104.0
		var mh: float = 104.0
		draw_texture_rect(_mine_tex, Rect2(sx - mw * 0.5, sy - mh + 18.0, mw, mh), false)

func _draw_statue(x: float, y: float, st: Dictionary, hp: int, max_hp: int, is_p0: bool, collapse: float, statue_lvl: int = 0) -> void:
	var ratio: float = clampf(float(hp) / float(max(1, max_hp)), 0.0, 1.0)
	var st_idx: int = clampi(int(st.get("id", 0)), 0, 3)
	var facing: float = 1.0 if is_p0 else -1.0
	var tex: Texture2D = _statue_textures[st_idx] if st_idx < _statue_textures.size() else null

	var size_mult: float = 1.0 + float(clampi(statue_lvl, 0, 3)) * 0.12
	var sw: float = 224.0 * size_mult
	var sh: float = 298.0 * size_mult

	var draw_x: float = x
	var draw_y: float = y + 22.0
	if collapse > 0.0:
		draw_x += sin(world_time * 55.0) * 6.0 * (1.0 - collapse * 0.5)
		draw_y += collapse * 180.0

	if tex != null:
		if is_p0:
			draw_texture_rect(tex, Rect2(draw_x - sw * 0.5, draw_y - sh, sw, sh), false)
		else:
			draw_set_transform(Vector2(draw_x, 0.0), 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect(tex, Rect2(-sw * 0.5, draw_y - sh, sw, sh), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		StatueRig.draw_statue(self, st_idx, Vector2(draw_x, draw_y), 0.85 * size_mult, facing)

	if hp > 0:
		var bw: float = 126.0; var bh: float = 12.0; var bx: float = x - bw * 0.5; var by: float = draw_y - sh - 16.0
		draw_rect(Rect2(bx, by, bw, bh), Color(0.06, 0.07, 0.10, 0.92))
		draw_rect(Rect2(bx + 2, by + 2, (bw - 4) * ratio, bh - 4), Color(0.18, 0.90, 0.40) if is_p0 else Color(0.96, 0.28, 0.28))


# === LAN FULL SYNC (Host-Authoritative) ===

@rpc("any_peer", "unreliable")
func rpc_client_control(unit_net_id: int, move_x: float, atk_held: bool) -> void:
	if not is_authority():
		return
	for u in units:
		if not is_instance_valid(u) or u.team != 1:
			continue
		if u.net_id == unit_net_id and unit_net_id > 0:
			u.is_player_controlled = true
			u.net_move_x = move_x
			u.net_attack_held = atk_held
			if absf(move_x) > 0.05:
				u.facing_dir = 1.0 if move_x > 0.0 else -1.0
				# removed duplicate move
		else:
			u.is_player_controlled = false
			u.net_move_x = 0.0
			u.net_attack_held = false




@rpc("any_peer", "reliable")
func rpc_client_fire_arrow(unit_net_id: int, vel: Vector2) -> void:
	if not is_authority():
		return
	for u in units:
		if is_instance_valid(u) and u.team == 1 and u.net_id == unit_net_id and u.has_method("fire_aimed_arrow"):
			u.fire_aimed_arrow(vel)
			break

@rpc("authority", "reliable")
func rpc_finish_match(w_team: int) -> void:
	if game_over:
		return
	winner_team = w_team
	_finish_match(w_team == Net.local_team)

func _lan_tick_sync(delta: float) -> void:
	if not Net.is_lan():
		return
	if is_authority():
		_sync_timer += delta
		if _sync_timer >= 0.05:
			_sync_timer = 0.0
			var snap: Array = []
			for u in units:
				if not is_instance_valid(u):
					continue
				if u.net_id <= 0:
					u.net_id = _next_net_id
					_next_net_id += 1
				var anim0: String = str(u._current_spine_anim) if "_current_spine_anim" in u else ""
				var anim1: String = str(u._current_spine_upper_anim) if "_current_spine_upper_anim" in u else ""
				snap.append([
					u.net_id,
					u.team,
					u.unit_type,
					u.position.x,
					u.position.y,
					u.facing_dir,
					u.hp,
					u.is_player_controlled,
					anim0,
					anim1
				])
			rpc("rpc_sync_snapshot", snap, player_base_hp, enemy_base_hp)
	else:
		_ctrl_send_timer += delta
		var cur_id: int = controlled_unit.net_id if is_instance_valid(controlled_unit) else -1
		if _ctrl_send_timer >= 0.03 or cur_id != _last_ctrl_net_id:
			_ctrl_send_timer = 0.0
			_last_ctrl_net_id = cur_id
			rpc_id(1, "rpc_client_control", cur_id, direct_move_x, direct_attack_held)

@rpc("authority", "unreliable_ordered")
func rpc_sync_snapshot(snap: Array, p_hp: int, e_hp: int) -> void:
	if is_authority():
		return
	player_base_hp = p_hp
	enemy_base_hp = e_hp
	var alive_ids: Dictionary = {}
	var by_id: Dictionary = {}
	for u in units:
		if is_instance_valid(u) and u.net_id > 0:
			by_id[u.net_id] = u

	for item in snap:
		var nid: int = int(item[0])
		var uteam: int = int(item[1])
		var utype: String = str(item[2])
		var ux: float = float(item[3])
		var uy: float = float(item[4])
		var uface: float = float(item[5])
		var uhp: int = int(item[6])
		var uctrl: bool = bool(item[7])
		var anim0: String = str(item[8]) if item.size() > 8 else ""
		var anim1: String = str(item[9]) if item.size() > 9 else ""
		alive_ids[nid] = true

		var u = by_id.get(nid, null)
		if u == null or not is_instance_valid(u):
			for cand in units:
				if is_instance_valid(cand) and cand.net_id <= 0 and cand.team == uteam and cand.unit_type == utype:
					cand.net_id = nid
					u = cand
					by_id[nid] = u
					break
		if u != null and is_instance_valid(u):
			u.net_target_pos = Vector2(ux, uy)
			if not u.net_has_target or u.position.distance_to(u.net_target_pos) > 600.0:
				u.position = u.net_target_pos
			u.net_has_target = true
			if "is_moving" in u:
				u.is_moving = anim0.contains("Run") or anim0.contains("Walk")
			u.facing_dir = uface
			u.hp = uhp
			if u != controlled_unit:
				u.is_player_controlled = uctrl
			if not anim0.is_empty() and u.has_method("_play_spine_anim") and (not "_current_spine_anim" in u or str(u._current_spine_anim) != anim0):
				var is_oneshot: bool = anim0.contains("Attack") or anim0.contains("Jump") or anim0.contains("Spell") or anim0.contains("Throw") or anim0.contains("Stomp") or anim0.contains("Death") or anim0.contains("Overhead")
				u._play_spine_anim(anim0, not is_oneshot, 1.0)
			if not anim1.is_empty() and u.has_method("_play_spine_upper") and (not "_current_spine_upper_anim" in u or str(u._current_spine_upper_anim) != anim1):
				u._play_spine_upper(anim1, anim1.contains("Draw") or anim1.contains("Hold") or anim1.contains("Mine"), 1.0)
			elif anim1.is_empty() and u.has_method("_clear_spine_upper") and ("_current_spine_upper_anim" in u and not str(u._current_spine_upper_anim).is_empty()):
				u._clear_spine_upper()

	for u in units.duplicate():
		if is_instance_valid(u) and u.net_id > 0 and not u.is_dying and not alive_ids.has(u.net_id):
			units.erase(u)
			u.queue_free()


@rpc("authority", "reliable")
func rpc_unit_attack(unit_net_id: int, anim_name: String, is_upper: bool = false) -> void:
	if is_authority():
		return
	for u in units:
		if is_instance_valid(u) and u.net_id == unit_net_id and "_spine" in u and u._spine != null:
			var st = u._spine.get_animation_state()
			if st != null:
				if is_upper:
					u._current_spine_upper_anim = anim_name
					st.set_animation(anim_name, false, 1)
				else:
					u._current_spine_anim = anim_name
					st.set_animation(anim_name, false, 0)
			break


@rpc("authority", "reliable")
func rpc_unit_hit(unit_net_id: int, amount: int, hit_dir: float) -> void:
	if is_authority():
		return
	for u in units:
		if is_instance_valid(u) and u.net_id == unit_net_id and not u.is_dying:
			u.hit_flash = 0.10
			if u.has_method("_spawn_sparks"):
				u._spawn_sparks(hit_dir)
			if u.has_method("_spawn_blood"):
				u._spawn_blood(hit_dir, 3, false)
			spawn_float_text(u.position + Vector2(randf_range(-10.0, 10.0), -64.0 * u.unit_scale), "-%d" % amount, Color(0.95, 0.20, 0.20))
			break

@rpc("authority", "reliable")
func rpc_unit_died(unit_net_id: int, hit_dir: float) -> void:
	if is_authority():
		return
	for u in units:
		if is_instance_valid(u) and u.net_id == unit_net_id and not u.is_dying:
			u.is_dying = true
			u.death_timer = 4.0
			u.death_elapsed = 0.0
			u.hp = 0
			u.is_moving = false
			if u.has_method("_spawn_blood"):
				u._spawn_blood(hit_dir, 10, true)
			if u.has_method("_clear_spine_upper"):
				u._clear_spine_upper()
			if "_spine" in u and u._spine != null and u.has_method("_play_spine_anim"):
				var anims: Dictionary = u._spine_cfg.get("anims", {})
				u._play_spine_anim(anims.get("death", "Death1"), false, 1.0)
			if u.is_player_controlled:
				release_direct_control()
			units.erase(u)
			_sync_hud()
			break

@rpc("authority", "reliable")
func rpc_spawn_projectile(p_team: int, start_pos: Vector2, end_pos: Vector2, p_damage: int, p_type: String, p_custom_vel: Vector2, p_ground_y: float) -> void:
	if is_authority():
		return
	_ensure_scripts()
	var p: Node2D = Node2D.new()
	p.set_script(projectile_script)
	add_child(p)
	p.setup(p_team, start_pos, end_pos, p_damage, self, p_type, p_custom_vel, p_ground_y)
	if p_type == "magic":
		play_sfx_at("magic", start_pos.x)
	elif p_type == "thrown_spear":
		play_sfx_at("sword", start_pos.x)
	else:
		play_sfx_at("arrow", start_pos.x)

@rpc("authority", "reliable")
func rpc_world_fx(fx_type: String, pos: Vector2, strength: float = 0.0) -> void:
	if is_authority():
		return
	match fx_type:
		"giant_slam":
			spawn_ground_crack(pos)
			spawn_dust(pos, 7, true)
			shake_camera(strength if strength > 0.0 else 9.0)
			play_sfx_at("giant", pos.x)
		"magic_summon":
			spawn_dust(pos, 4, false)
			shake_camera(strength if strength > 0.0 else 3.5)
			play_sfx_at("magic", pos.x)
		"sfx_sword":
			play_sfx_at("sword", pos.x)

@rpc("authority", "reliable")
func rpc_unit_knockdown(unit_net_id: int, force_x: float, lift_z: float) -> void:
	if is_authority():
		return
	for u in units:
		if is_instance_valid(u) and u.net_id == unit_net_id and not u.is_dying:
			u.apply_knockdown(force_x, lift_z)
			break
