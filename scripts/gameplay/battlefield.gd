extends Node2D

const WORLD_WIDTH: float = 3600.0
const VIEW_WIDTH: float = 1152.0
const VIEW_HEIGHT: float = 648.0

const LANE_MIN_Y: float = 472.0
const LANE_MAX_Y: float = 588.0
const LANE_BASE_Y: float = 528.0

const PLAYER_FORT_DOOR_X: float = 215.0
const PLAYER_BASE_X: float = 355.0
const ENEMY_BASE_X: float = 3245.0
const ENEMY_FORT_DOOR_X: float = 3385.0

const PLAYER_MINES: Array = [
	Vector2(500, 505), Vector2(590, 512), Vector2(685, 518),
	Vector2(545, 566), Vector2(648, 574)
]
const ENEMY_MINES: Array = [
	Vector2(3100, 505), Vector2(3010, 512), Vector2(2915, 518),
	Vector2(3055, 566), Vector2(2952, 574)
]

const MAX_POP: int = 50

static var _env_tex_cache: Dictionary = {}

var local_team: int = 0
var p0_statue: Dictionary = {}
var p1_statue: Dictionary = {}
var p0_upgrades: Dictionary = {}
var p1_upgrades: Dictionary = {}

var player_base_hp: int = 1000
var enemy_base_hp: int = 1000
var player_gold: int = 500
var enemy_gold: int = 500
var player_cmd: String = "defend"
var enemy_cmd: String = "defend"

var train_queue: Array = []
var train_timer: float = 0.0
var train_duration: float = 1.0

var active_trappers: Dictionary = {0: null, 1: null}
var traps: Array = [] # [{team, pos, hp, triggered}]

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
var particles: Array = []
var blood_stains: Array = []
var ground_cracks: Array = []
var ground_arrows: Array = []
var mine_shakes: Dictionary = {}
var float_texts: Array = []
var grass_tufts: Array = []
var cloud_offset: float = 0.0
var world_time: float = 0.0

var unit_layer: Node2D = null
var camera_node: Camera2D = null
var game_over: bool = false
var match_started: bool = false
var _solo_prep_timer: float = 0.7

var passive_gold_timer: float = 2.8
var enemy_ai_timer: float = 5.0
var castle_archer_timer_p: float = 1.1
var castle_archer_timer_e: float = 1.1
var castle_archer_anim_p: float = 0.0
var castle_archer_anim_e: float = 0.0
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

func _get_env_tex(path: String) -> Texture2D:
	if _env_tex_cache.has(path): return _env_tex_cache[path]
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		_env_tex_cache[path] = t
		return t
	_env_tex_cache[path] = null
	return null

func _ready() -> void:
	_ensure_scripts()
	local_team = Net.local_team
	p0_statue = Net.get_team_statue_data(0); p1_statue = Net.get_team_statue_data(1)
	p0_upgrades = Net.get_team_upgrades(0); p1_upgrades = Net.get_team_upgrades(1)
	player_base_hp = p0_statue["hp"] + int(p0_upgrades.get("castle", 0)) * 220
	enemy_base_hp = p1_statue["hp"] + int(p1_upgrades.get("castle", 0)) * 220
	player_gold = p0_statue["gold"]; enemy_gold = p1_statue["gold"]
	Net.peer_left.connect(_on_peer_left)

	var gx: float = 40.0
	while gx < WORLD_WIDTH - 40.0:
		grass_tufts.append({"x": gx, "y": randf_range(LANE_MIN_Y + 6.0, LANE_MAX_Y + 24.0), "h": randf_range(5.0, 10.0), "is_pebble": (randf() < 0.28)})
		gx += randf_range(38.0, 82.0)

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

func spawn_spark(pos: Vector2, col: Color, count: int = 4) -> void:
	for i in range(count):
		particles.append({"pos": pos, "vel": Vector2(randf_range(-90, 90), randf_range(-120, -25)), "life": randf_range(0.18, 0.36), "col": col, "size": randf_range(2.0, 4.0)})

func spawn_dust(pos: Vector2, count: int = 4, big: bool = false) -> void:
	for i in range(count):
		var col := Color(0.84, 0.79, 0.68, 0.56 if big else 0.40)
		var max_l: float = randf_range(0.8, 1.35) if big else 0.65
		particles.append({
			"pos": pos + Vector2(randf_range(-42, 42) if big else randf_range(-8, 8), randf_range(-12, 8) if big else randf_range(-3, 2)),
			"vel": Vector2(randf_range(-55, 55) if big else randf_range(-28, 28), randf_range(-65, -18) if big else randf_range(-28, -8)),
			"life": max_l,
			"max_life": max_l,
			"col": col,
			"size": randf_range(16.0, 28.0) if big else randf_range(4.0, 8.5),
			"type": "dust"
		})

func spawn_blood(pos: Vector2, dir: float = 1.0, count: int = 8) -> void:
	if blood_stains.size() >= 32: blood_stains.pop_front()
	blood_stains.append({"pos": pos + Vector2(randf_range(-6, 6), 0), "life": 12.0, "r": randf_range(7.0, 13.0)})
	for i in range(count):
		particles.append({
			"pos": pos + Vector2(0, -22),
			"vel": Vector2(dir * randf_range(15, 110) + randf_range(-35, 35), randf_range(-135, -35)),
			"life": randf_range(0.28, 0.55),
			"col": Color(0.68, 0.04, 0.06),
			"size": randf_range(2.6, 5.0)
		})

func spawn_ground_arrow(pos: Vector2, angle: float, is_fire: bool = false) -> void:
	if ground_arrows.size() >= 35: ground_arrows.pop_front()
	ground_arrows.append({"pos": pos, "angle": angle, "life": 7.0, "fire": is_fire})

func spawn_ground_crack(pos: Vector2) -> void:
	if ground_cracks.size() >= 12: ground_cracks.pop_front()
	ground_cracks.append({"pos": pos, "life": 7.5, "scale": randf_range(0.85, 1.25)})

func spawn_float_text(pos: Vector2, txt: String, col: Color) -> void:
	float_texts.append({"pos": pos, "txt": txt, "col": col, "life": 0.9})

func has_enemy_archer_in_range(team: int, x: float, max_dist: float) -> bool:
	for u in units:
		if is_instance_valid(u) and u.team != team and not u.is_dying and u.unit_type == "archer":
			if absf(u.position.x - x) <= max_dist: return true
	return false

func can_queue_trapper(team: int) -> bool:
	return active_trappers.get(team) == null

func spawn_spike_trap(team: int, pos: Vector2) -> void:
	traps.append({"team": team, "pos": pos, "hp": 3, "triggered": false})
	spawn_dust(pos, 6, false)
	play_sfx_at("mine", pos.x)

func on_trapper_returned(team: int, _u: Node2D) -> void:
	active_trappers[team] = null
	_sync_hud()

func _update_traps() -> void:
	for i in range(traps.size() - 1, -1, -1):
		var tr: Dictionary = traps[i]
		for u in units:
			if not is_instance_valid(u) or u.is_dying or u.is_inside_fort or u.team == tr["team"]:
				continue
			if u.position.distance_to(tr["pos"]) < 28.0:
				tr["triggered"] = true
				tr["hp"] -= 1
				u.take_damage(34)
				u.slow_timer = 2.0
				if u.has_method("apply_knockdown"):
					u.apply_knockdown((1.0 if u.facing_dir < 0.0 else -1.0) * 145.0, 155.0)
				spawn_spark(tr["pos"], Color(0.95, 0.90, 0.72), 5)
				play_sfx_at("sword", tr["pos"].x)
				if tr["hp"] <= 0:
					traps.remove_at(i)
					break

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
					controlled_unit.fire_aimed_arrow(vel)
		elif event is InputEventMouseMotion and is_aiming_archer:
			aim_drag_curr = get_global_mouse_position()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos: Vector2 = get_global_mouse_position()
		for u in units:
			if not is_instance_valid(u) or u.team != local_team or u.is_inside_fort or u.is_dying or u.unit_type == "trapper": continue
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
	_spawn_unit_internal(0, "miner", 488.0, 0.0, false)
	_spawn_unit_internal(1, "miner", 488.0, 0.0, false)
	if Net.is_lan():
		rpc("rpc_begin_match")
		rpc("rpc_spawn_unit", 0, "miner", 488.0, 0.0, false)
		rpc("rpc_spawn_unit", 1, "miner", 488.0, 0.0, false)
		rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)
	_sync_hud()

@rpc("authority", "reliable")
func rpc_begin_match() -> void:
	match_started = true
	if hud: hud.hide_loading_overlay()
	_sync_hud()

func _process(delta: float) -> void:
	world_time += delta
	cloud_offset = fmod(cloud_offset + delta * 16.0, WORLD_WIDTH)
	castle_archer_anim_p = maxf(0.0, castle_archer_anim_p - delta)
	castle_archer_anim_e = maxf(0.0, castle_archer_anim_e - delta)

	if is_following_arrow and not is_instance_valid(last_player_arrow):
		is_following_arrow = false
		if camera_node:
			camera_node.follow_target = controlled_unit if is_instance_valid(controlled_unit) else null

	for k in mine_shakes.keys():
		mine_shakes[k] = maxf(0.0, float(mine_shakes[k]) - delta * 5.0)
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]; pt["life"] -= delta; pt["pos"] += pt["vel"] * delta; pt["vel"].y += (120.0 if pt.get("type", "") == "dust" else 220.0) * delta
		if pt["life"] <= 0.0: particles.remove_at(i)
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
		if p0_collapse < 1.0 and randf() < 0.35:
			spawn_dust(Vector2(PLAYER_BASE_X, LANE_BASE_Y - 12.0), 3, true)
	if enemy_base_hp <= 0:
		p1_collapse = minf(1.0, p1_collapse + delta * 0.65)
		if p1_collapse < 1.0 and randf() < 0.35:
			spawn_dust(Vector2(ENEMY_BASE_X, LANE_BASE_Y - 12.0), 3, true)

	if hud and is_instance_valid(controlled_unit):
		hud.update_unit_cooldowns(controlled_unit)

	if game_over: queue_redraw(); return
	if not match_started:
		if not Net.is_lan():
			_solo_prep_timer -= delta
			if _solo_prep_timer <= 0.0: _host_begin_match()
		queue_redraw(); return

	_update_traps()
	_process_training_queue(delta)
	if is_authority():
		passive_gold_timer -= delta
		if passive_gold_timer <= 0.0:
			passive_gold_timer = 2.8; add_gold(0, p0_statue["passive"]); add_gold(1, p1_statue["passive"])
			if Net.is_lan(): rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)
		if not Net.is_lan():
			enemy_ai_timer -= delta
			if enemy_ai_timer <= 0.0: enemy_ai_timer = 5.0; _run_tactical_ai()

	_process_castle_archers(delta)
	queue_redraw()

func _run_tactical_ai() -> void:
	var p_sword := 0; var p_arch := 0; var p_spear := 0; var p_combat := 0; var p_near_ai_base := 0
	var e_miner := 0; var e_sword := 0; var e_arch := 0; var e_spear := 0; var e_combat := 0
	for u in units:
		if not is_instance_valid(u) or u.is_dying: continue
		if u.team == 0 and u.unit_type != "minion" and u.unit_type != "trapper":
			if u.unit_type != "miner": p_combat += 1
			if u.unit_type == "sword": p_sword += 1
			elif u.unit_type == "archer": p_arch += 1
			elif u.unit_type == "spear": p_spear += 1
			if u.position.x > 2150.0: p_near_ai_base += 1
		elif u.team == 1 and u.unit_type != "minion" and u.unit_type != "trapper":
			if u.unit_type == "miner": e_miner += 1
			else:
				e_combat += 1
				if u.unit_type == "sword": e_sword += 1
				elif u.unit_type == "archer": e_arch += 1
				elif u.unit_type == "spear": e_spear += 1

	if e_miner < 3 and enemy_gold >= 150:
		_host_handle_spawn(1, "miner", true)
	elif enemy_gold >= 1200 and world_time > 75.0 and randf() < 0.35:
		_host_handle_spawn(1, "magikill", true)
	elif enemy_gold >= 1500 and e_combat >= 5:
		_host_handle_spawn(1, "giant", true)
	elif p_arch >= 2 and e_spear < p_arch and enemy_gold >= 500:
		_host_handle_spawn(1, "spear", true)
	elif p_sword >= 2 and e_arch < 3 and enemy_gold >= 300:
		_host_handle_spawn(1, "archer", true)
	elif e_spear < 1 and enemy_gold >= 500:
		_host_handle_spawn(1, "spear", true)
	elif e_arch < 2 and enemy_gold >= 300:
		_host_handle_spawn(1, "archer", true)
	elif enemy_gold >= 125 and e_sword < 5:
		_host_handle_spawn(1, "sword", true)

	if p_near_ai_base >= 3 and e_combat < p_near_ai_base:
		request_set_command(1, "garrison")
	elif p_near_ai_base >= 1:
		request_set_command(1, "defend")
	elif world_time >= 65.0 and e_combat >= 8 and (e_spear >= 1 or e_arch >= 2) and e_combat >= p_combat:
		request_set_command(1, "attack")
	else:
		request_set_command(1, "defend")

func get_shelter_positions(team: int) -> Array:
	return [Vector2(64, 504), Vector2(118, 516), Vector2(168, 508)] if team == 0 else [Vector2(3432, 508), Vector2(3482, 516), Vector2(3536, 504)]

func get_castle_archer_count(team: int) -> int:
	var garrisoned: int = 0
	for u in units:
		if is_instance_valid(u) and not u.is_dying and u.team == team and (u.is_garrisoned or u.is_inside_fort): garrisoned += 1
	return mini(3 + int((p0_upgrades if team == 0 else p1_upgrades).get("castle", 0)), int(garrisoned / 2))

func _process_castle_archers(delta: float) -> void:
	var p_a: int = get_castle_archer_count(0)
	if p_a > 0:
		castle_archer_timer_p -= delta
		if castle_archer_timer_p <= 0.0:
			castle_archer_timer_p = maxf(0.45, 1.25 - p_a * 0.16)
			castle_archer_anim_p = 0.35
			_fire_castle_arrow(0, 265.0, 680.0, 34 + int(p0_upgrades.get("castle", 0)) * 8)
	var e_a: int = get_castle_archer_count(1)
	if e_a > 0:
		castle_archer_timer_e -= delta
		if castle_archer_timer_e <= 0.0:
			castle_archer_timer_e = maxf(0.45, 1.25 - e_a * 0.16)
			castle_archer_anim_e = 0.35
			_fire_castle_arrow(1, 3335.0, 680.0, 34 + int(p1_upgrades.get("castle", 0)) * 8)

func _fire_castle_arrow(team: int, fort_edge_x: float, max_range: float, dmg: int) -> void:
	_ensure_scripts()
	var closest = null; var best_dist: float = max_range
	for u in units:
		if is_instance_valid(u) and not u.is_dying and u.team != team and not u.is_inside_fort:
			var d: float = absf(u.position.x - fort_edge_x)
			if d < best_dist: best_dist = d; closest = u
	if not closest: return
	var p: Node2D = Node2D.new(); p.set_script(projectile_script); add_child(p)
	p.setup(team, Vector2(fort_edge_x, 466.0), closest.position + Vector2(0, -28.0), dmg, self, "fire_arrow")
	play_sfx_at("arrow", fort_edge_x)

func request_queue_unit(team: int, unit_type: String) -> void:
	if game_over or not match_started: return
	_ensure_scripts()
	if unit_type == "trapper":
		if not can_queue_trapper(team) or train_queue.has("trapper"):
			return
	var data: Dictionary = unit_script.UNIT_DATA[unit_type]; var cost: int = data["cost"]
	var cur_gold: int = player_gold if team == 0 else enemy_gold; var queued_pop: int = 0
	for qt in train_queue: queued_pop += int(unit_script.UNIT_DATA[qt]["pop"])
	if get_team_pop(team) + queued_pop + int(data["pop"]) > MAX_POP or cur_gold < cost: return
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
	if game_over or not match_started: return
	if Net.is_lan() and Net.mode == "client": rpc_id(1, "rpc_request_spawn", team, unit_type); return
	_host_handle_spawn(team, unit_type, true)

@rpc("any_peer", "reliable")
func rpc_request_spawn(team: int, unit_type: String) -> void:
	if is_authority(): _host_handle_spawn(team, unit_type, true)

func _host_handle_spawn(team: int, unit_type: String, pay_cost: bool) -> void:
	_ensure_scripts()
	var data: Dictionary = unit_script.UNIT_DATA[unit_type]
	if unit_type == "trapper" and not can_queue_trapper(team): return
	if data["pop"] > 0 and get_team_pop(team) + data["pop"] > MAX_POP: return
	if pay_cost and ((team == 0 and player_gold < data["cost"]) or (team == 1 and enemy_gold < data["cost"])): return
	spawn_counter += 1
	var lane_slots: Array = [496.0, 518.0, 540.0, 562.0]
	var lane_y: float = LANE_BASE_Y if unit_type == "trapper" else lane_slots[spawn_counter % lane_slots.size()]
	var slot_x: float = float((spawn_counter % 3) - 1) * 32.0
	_spawn_unit_internal(team, unit_type, lane_y, slot_x, pay_cost)
	if Net.is_lan():
		rpc("rpc_spawn_unit", team, unit_type, lane_y, slot_x, pay_cost)
		rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)

@rpc("authority", "reliable")
func rpc_spawn_unit(team: int, unit_type: String, lane_y: float, slot_x: float, pay_cost: bool) -> void:
	_spawn_unit_internal(team, unit_type, lane_y, slot_x, pay_cost)

func _spawn_unit_internal(team: int, unit_type: String, lane_y: float, slot_x: float, pay_cost: bool) -> void:
	_ensure_scripts()
	if pay_cost:
		var cost: int = unit_script.UNIT_DATA[unit_type]["cost"]
		if team == 0: player_gold = maxi(0, player_gold - cost)
		else: enemy_gold = maxi(0, enemy_gold - cost)
	var has_leader: bool = false
	for ex in units:
		if is_instance_valid(ex) and not ex.is_dying and ex.team == team and ex.is_leader: has_leader = true
	var make_leader: bool = (unit_type != "miner" and unit_type != "minion" and unit_type != "trapper" and not has_leader)
	var u = Node2D.new(); u.set_script(unit_script)
	u.position = Vector2(PLAYER_BASE_X + 35.0 if team == 0 else ENEMY_BASE_X - 35.0, LANE_BASE_Y if (make_leader or unit_type == "trapper") else lane_y)
	unit_layer.add_child(u)
	u.setup(team, unit_type, self, LANE_BASE_Y if (make_leader or unit_type == "trapper") else lane_y, 0.0 if make_leader else slot_x, p0_upgrades if team == 0 else p1_upgrades, make_leader)
	if unit_type == "trapper":
		active_trappers[team] = u
		u.trap_target_x = 1320.0 if team == 0 else (WORLD_WIDTH - 1320.0)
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

@rpc("authority", "reliable")
func rpc_sync_resources(p0_gold: int, p1_gold: int, p0_hp: int, p1_hp: int) -> void:
	player_gold = p0_gold; enemy_gold = p1_gold; player_base_hp = p0_hp; enemy_base_hp = p1_hp; _sync_hud()

func try_summon_minion(caster: Node2D) -> bool:
	var count: int = 0
	for u in units:
		if is_instance_valid(u) and not u.is_dying and u.team == caster.team and u.unit_type == "minion": count += 1
	if count >= 4: return false
	var sx: float = caster.position.x + (38.0 if caster.team == 0 else -38.0)
	var ly: float = clampf(caster.position.y + randf_range(-16.0, 16.0), LANE_MIN_Y, LANE_MAX_Y)
	_spawn_minion_at(caster.team, sx, ly)
	if Net.is_lan() and is_authority(): rpc("rpc_spawn_minion", caster.team, sx, ly)
	return true

@rpc("authority", "reliable")
func rpc_spawn_minion(team: int, x: float, lane_y: float) -> void: _spawn_minion_at(team, x, lane_y)
func _spawn_minion_at(team: int, x: float, lane_y: float) -> void:
	_ensure_scripts()
	var m = Node2D.new(); m.set_script(unit_script); m.position = Vector2(x, lane_y); unit_layer.add_child(m)
	m.setup(team, "minion", self, lane_y, 0.0, p0_upgrades if team == 0 else p1_upgrades, false); units.append(m)

func on_unit_died(u: Node2D) -> void:
	if active_trappers.get(u.team) == u:
		active_trappers[u.team] = null
	units.erase(u); _sync_hud()

func get_team_pop(team: int) -> int:
	var total: int = 0
	for u in units:
		if is_instance_valid(u) and not u.is_dying and u.team == team: total += u.pop_cost
	return total
func add_gold(team: int, amount: int) -> void:
	if team == 0: player_gold += amount
	else: enemy_gold += amount
	_sync_hud()
func get_random_mine_pos(team: int) -> Vector2:
	var arr: Array = PLAYER_MINES if team == 0 else ENEMY_MINES
	return arr[randi() % arr.size()]

func get_mine_slot(team: int, miner: Node2D) -> Dictionary:
	var arr: Array = PLAYER_MINES if team == 0 else ENEMY_MINES
	var best_mine: Vector2 = arr[0]
	var best_side: float = -1.0
	var best_score: int = 999

	for mp in arr:
		var left_used: int = 0
		var right_used: int = 0
		for u in units:
			if not is_instance_valid(u) or u == miner or u.is_dying or u.team != team or u.unit_type != "miner":
				continue
			if u.target_mine.distance_to(mp) < 10.0:
				if u.mine_side < 0.0: left_used += 1
				else: right_used += 1
		var total_used: int = left_used + right_used
		if total_used < best_score:
			best_score = total_used
			best_mine = mp
			best_side = -1.0 if left_used <= right_used else 1.0

	return {"mine": best_mine, "side": best_side}

func get_army_command(team: int) -> String: return player_cmd if team == 0 else enemy_cmd

# الترتيب التلقائي للرصة: واحد بالمنتصف، اثنان يتوزعان أعلى/أسفل... وهكذا
func get_formation_pos(u: Node2D) -> Vector2:
	var is_p0: bool = (u.team == 0)
	var dir_back: float = -1.0 if is_p0 else 1.0
	if u.is_leader:
		u.squad_sub_row = 0
		return Vector2(1060.0 if is_p0 else 2540.0, LANE_BASE_Y)

	var group: Array = []
	for other in units:
		if not is_instance_valid(other) or other.is_dying or other.team != u.team or other.unit_type == "miner" or other.unit_type == "trapper" or other.is_leader:
			continue
		if other.row_role == u.row_role:
			group.append(other)

	var idx: int = group.find(u)
	var count: int = maxi(1, group.size())
	var row_x_base: float = 985.0 if is_p0 else 2615.0
	if u.row_role == "mid": row_x_base = 885.0 if is_p0 else 2715.0
	elif u.row_role == "back": row_x_base = 775.0 if is_p0 else 2825.0

	var sub_row: int = int(idx / 4)
	u.squad_sub_row = sub_row
	var col_in_row: int = idx % 4
	var cols_in_this_row: int = mini(4, count - sub_row * 4)
	var center_offset: float = float(col_in_row) - float(cols_in_this_row - 1) * 0.5
	var y_spacing: float = 28.0
	var fx: float = row_x_base + float(sub_row) * 48.0 * dir_back
	var fy: float = clampf(LANE_BASE_Y + center_offset * y_spacing, LANE_MIN_Y, LANE_MAX_Y)
	return Vector2(fx, fy)

func damage_base(team: int, amount: int) -> void:
	if game_over: return
	if team == 0:
		player_base_hp = maxi(0, player_base_hp - amount)
		if player_base_hp <= 0:
			winner_team = 1; spawn_dust(Vector2(PLAYER_BASE_X, 460), 14, true); shake_camera(11.0); _finish_match(local_team == 1)
	else:
		enemy_base_hp = maxi(0, enemy_base_hp - amount)
		if enemy_base_hp <= 0:
			winner_team = 0; spawn_dust(Vector2(ENEMY_BASE_X, 460), 14, true); shake_camera(11.0); _finish_match(local_team == 0)
	queue_redraw()

func _finish_match(local_won: bool) -> void:
	release_direct_control(); game_over = true; Net.award_match_points(2)
	if hud: hud.show_game_over(local_won)
func _on_peer_left() -> void:
	if not game_over: winner_team = local_team; _finish_match(true)
func _sync_hud() -> void:
	if not hud: return
	hud.update_resources(player_gold if local_team == 0 else enemy_gold, get_team_pop(local_team), MAX_POP, get_castle_archer_count(local_team))

func _draw() -> void:
	var vp_h: float = get_viewport_rect().size.y
	var ground_bottom_y: float = maxf(VIEW_HEIGHT, vp_h) + 220.0

	var sky_pts := PackedVector2Array([
		Vector2(0, 0), Vector2(WORLD_WIDTH, 0),
		Vector2(WORLD_WIDTH, LANE_MIN_Y + 30.0), Vector2(0, LANE_MIN_Y + 30.0)
	])
	var sky_cols := PackedColorArray([
		Color(0.18, 0.50, 0.88), Color(0.18, 0.50, 0.88),
		Color(0.68, 0.88, 0.99), Color(0.68, 0.88, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	var sun_pos: Vector2 = Vector2(1800.0, 145.0)
	draw_circle(sun_pos, 128.0, Color(1.0, 0.96, 0.62, 0.14))
	draw_circle(sun_pos, 86.0, Color(1.0, 0.97, 0.68, 0.25))
	draw_circle(sun_pos, 50.0, Color(1.0, 0.94, 0.42))
	draw_circle(sun_pos + Vector2(-8, -8), 30.0, Color(1.0, 0.99, 0.86, 0.65))

	for ci in range(9):
		var cx: float = fmod(float(ci) * 430.0 + cloud_offset, WORLD_WIDTH)
		var cy: float = 115.0 + float(ci % 3) * 42.0
		var c_pts := PackedVector2Array([
			Vector2(cx - 52, cy + 14), Vector2(cx - 46, cy - 4), Vector2(cx - 26, cy - 12),
			Vector2(cx - 10, cy - 28), Vector2(cx + 14, cy - 30), Vector2(cx + 30, cy - 14),
			Vector2(cx + 50, cy - 6), Vector2(cx + 56, cy + 14)
		])
		draw_colored_polygon(c_pts, Color(0.98, 0.99, 1.0, 0.92))

	var mx: float = -120.0
	while mx < WORLD_WIDTH + 200.0:
		draw_colored_polygon(PackedVector2Array([
			Vector2(mx, LANE_MIN_Y + 20), Vector2(mx + 135, 290),
			Vector2(mx + 205, 255), Vector2(mx + 390, LANE_MIN_Y + 20)
		]), Color(0.30, 0.54, 0.44))
		draw_colored_polygon(PackedVector2Array([
			Vector2(mx + 180, LANE_MIN_Y + 20), Vector2(mx + 340, 325),
			Vector2(mx + 460, 350), Vector2(mx + 610, LANE_MIN_Y + 20)
		]), Color(0.24, 0.52, 0.30))
		mx += 480.0

	var g_pts := PackedVector2Array()
	var g_cols := PackedColorArray()
	var step_x: float = 0.0
	while step_x <= WORLD_WIDTH + 80.0:
		var hill_y: float = LANE_MIN_Y - 6.0 + sin(step_x * 0.0045) * 10.0 + cos(step_x * 0.002) * 6.0
		g_pts.append(Vector2(step_x, hill_y))
		g_cols.append(Color(0.24, 0.64, 0.25))
		step_x += 90.0
	g_pts.append(Vector2(WORLD_WIDTH + 80.0, ground_bottom_y))
	g_cols.append(Color(0.11, 0.38, 0.15))
	g_pts.append(Vector2(0, ground_bottom_y))
	g_cols.append(Color(0.11, 0.38, 0.15))
	draw_polygon(g_pts, g_cols)

	# الطريق الترابي الموسّع
	draw_rect(Rect2(-120, LANE_MIN_Y, WORLD_WIDTH + 240, LANE_MAX_Y - LANE_MIN_Y), Color(0.56, 0.44, 0.26, 0.30))
	draw_rect(Rect2(-120, LANE_MIN_Y, WORLD_WIDTH + 240, 4), Color(0.42, 0.32, 0.18, 0.28))
	draw_rect(Rect2(-120, LANE_MAX_Y - 4, WORLD_WIDTH + 240, 4), Color(0.42, 0.32, 0.18, 0.28))

	for g in grass_tufts:
		var gp: Vector2 = Vector2(g["x"], g["y"])
		if g["is_pebble"]:
			draw_set_transform(gp, 0.0, Vector2(1.0, 0.55))
			draw_circle(Vector2.ZERO, 4.5, Color(0.42, 0.44, 0.40, 0.50))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			var gh: float = g["h"]
			draw_line(gp, gp + Vector2(-4, -gh), Color(0.10, 0.36, 0.14, 0.62), 1.8, true)
			draw_line(gp, gp + Vector2(3, -gh * 0.85), Color(0.28, 0.70, 0.26, 0.62), 1.8, true)

	for gc in ground_cracks:
		var a: float = clampf(gc["life"] / 1.8, 0.0, 0.85)
		var p: Vector2 = gc["pos"]
		var sc: float = gc["scale"]
		var col: Color = Color(0.08, 0.09, 0.06, a)
		draw_line(p + Vector2(-28 * sc, 2), p + Vector2(-6 * sc, -4), col, 2.8)
		draw_line(p + Vector2(-6 * sc, -4), p + Vector2(18 * sc, 3), col, 2.4)
		draw_line(p + Vector2(18 * sc, 3), p + Vector2(36 * sc, -2), col, 1.8)
		draw_line(p + Vector2(0, 0), p + Vector2(-14 * sc, 10 * sc), col, 2.0)
		draw_line(p + Vector2(6 * sc, -1), p + Vector2(22 * sc, 11 * sc), col, 1.8)

	# رسم الفخاخ (تظهر بوضوح لصاحبها، وشبه مخفية للخصم حتى تتفعل)
	for tr in traps:
		var is_mine: bool = (tr["team"] == local_team)
		var alpha: float = 0.95 if (is_mine or tr["triggered"]) else 0.18
		var p: Vector2 = tr["pos"]
		for k in range(-2, 3):
			var sx: float = p.x + float(k) * 8.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(sx - 4, p.y + 4),
				Vector2(sx, p.y - (14.0 if tr["triggered"] else 8.0)),
				Vector2(sx + 4, p.y + 4)
			]), Color(0.75, 0.78, 0.82, alpha))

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

	_draw_fort_and_bridge(0, int(p0_upgrades.get("castle", 0)), get_castle_archer_count(0))
	_draw_fort_and_bridge(1, int(p1_upgrades.get("castle", 0)), get_castle_archer_count(1))

	_draw_village_and_villagers(0)
	_draw_village_and_villagers(1)

	for i in range(PLAYER_MINES.size()):
		_draw_gold_mine(PLAYER_MINES[i].x, PLAYER_MINES[i].y, float(mine_shakes.get(i, 0.0)))
	for i in range(ENEMY_MINES.size()):
		_draw_gold_mine(ENEMY_MINES[i].x, ENEMY_MINES[i].y, float(mine_shakes.get(PLAYER_MINES.size() + i, 0.0)))

	_draw_statue(PLAYER_BASE_X, LANE_BASE_Y, p0_statue, player_base_hp, p0_statue["hp"] + int(p0_upgrades.get("castle", 0)) * 220, true, p0_collapse)
	_draw_statue(ENEMY_BASE_X, LANE_BASE_Y, p1_statue, enemy_base_hp, p1_statue["hp"] + int(p1_upgrades.get("castle", 0)) * 220, false, p1_collapse)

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
			for step in range(1, 16):
				var t: float = float(step) * 0.065
				var pt_pos: Vector2 = start_p + vel * t + Vector2(0.0, 0.5 * 480.0 * t * t)
				if pt_pos.y > LANE_MAX_Y: break
				draw_circle(pt_pos, 3.6 - float(step) * 0.14, Color(1.0, 0.88, 0.25, 0.90 - float(step) * 0.045))

	var font: Font = ThemeDB.fallback_font
	if font:
		for ft in float_texts:
			var col: Color = ft["col"]; col.a = clampf(ft["life"] * 1.4, 0.0, 1.0)
			draw_string(font, ft["pos"], ft["txt"], HORIZONTAL_ALIGNMENT_CENTER, 60, 16, col)

func _draw_village_and_villagers(team: int) -> void:
	var is_p0: bool = (team == 0)
	var dir: float = 1.0 if is_p0 else -1.0
	var team_col: Color = Color(0.20, 0.62, 1.0) if is_p0 else Color(0.96, 0.24, 0.24)
	var out_col: Color = Color(0.06, 0.06, 0.08)
	var fill: Color = Color(0.11, 0.12, 0.16) if is_p0 else Color(0.44, 0.08, 0.10)
	var hi: Color = Color(0.32, 0.36, 0.44) if is_p0 else Color(0.76, 0.24, 0.26)

	var tent_offsets: Array = [
		Vector2(430.0, 456.0),
		Vector2(560.0, 444.0),
		Vector2(695.0, 458.0),
		Vector2(835.0, 446.0),
		Vector2(965.0, 456.0),
	]

	for ti in range(tent_offsets.size()):
		var off: Vector2 = tent_offsets[ti]
		var tx: float = off.x if is_p0 else (WORLD_WIDTH - off.x)
		var ty: float = off.y
		var sc: float = 1.05 if (ti % 2 == 0) else 0.92

		draw_set_transform(Vector2(tx, ty + 3.0), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 44.0 * sc, Color(0, 0, 0, 0.28))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		draw_line(Vector2(tx - 38 * sc, ty - 2 * sc), Vector2(tx - 52 * sc, ty + 4 * sc), Color(0.26, 0.18, 0.10), 1.6, true)
		draw_line(Vector2(tx + 38 * sc, ty - 2 * sc), Vector2(tx + 52 * sc, ty + 4 * sc), Color(0.26, 0.18, 0.10), 1.6, true)

		var tent_pts := PackedVector2Array([
			Vector2(tx - 42 * sc, ty), Vector2(tx, ty - 56 * sc), Vector2(tx + 42 * sc, ty)
		])
		draw_colored_polygon(tent_pts, Color(0.88, 0.82, 0.68))
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx, ty - 56 * sc), Vector2(tx + 42 * sc, ty), Vector2(tx + 10 * sc, ty)
		]), Color(0.70, 0.62, 0.48))
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx - 16 * sc, ty - 34 * sc), Vector2(tx, ty - 56 * sc), Vector2(tx + 16 * sc, ty - 34 * sc)
		]), team_col.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx - 11 * sc, ty), Vector2(tx, ty - 22 * sc), Vector2(tx + 11 * sc, ty)
		]), Color(0.15, 0.12, 0.09))
		draw_polyline(PackedVector2Array([tent_pts[0], tent_pts[1], tent_pts[2], tent_pts[0]]), out_col, 2.2, true)

		draw_line(Vector2(tx, ty - 56 * sc), Vector2(tx, ty - 74 * sc), Color(0.32, 0.22, 0.12), 2.4)
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx, ty - 74 * sc),
			Vector2(tx + 18 * dir * sc, ty - 67 * sc + sin(world_time * 5.0 + float(ti)) * 1.8),
			Vector2(tx, ty - 60 * sc)
		]), team_col)

	if get_army_command(team) == "garrison":
		return

	var villager_defs: Array = [
		{"cx": 495.0, "y": 462.0, "s": 0.92, "spd": 0.55, "range": 52.0},
		{"cx": 625.0, "y": 456.0, "s": 0.62, "spd": 0.85, "range": 44.0},
		{"cx": 765.0, "y": 464.0, "s": 0.94, "spd": 0.48, "range": 58.0},
		{"cx": 885.0, "y": 458.0, "s": 0.60, "spd": 0.90, "range": 42.0},
		{"cx": 935.0, "y": 466.0, "s": 0.90, "spd": 0.52, "range": 46.0},
	]

	for vi in range(villager_defs.size()):
		var vd: Dictionary = villager_defs[vi]
		var s: float = vd["s"]
		var phase: float = world_time * float(vd["spd"]) + float(vi) * 1.7
		var base_x: float = float(vd["cx"]) + sin(phase) * float(vd["range"])
		var vx: float = base_x if is_p0 else (WORLD_WIDTH - base_x)
		var vy: float = float(vd["y"])
		var v_dir: float = (1.0 if cos(phase) >= 0.0 else -1.0) * (1.0 if is_p0 else -1.0)

		var cyc: float = world_time * (6.2 if s < 0.7 else 4.6) + float(vi)
		var wp: float = sin(cyc)
		var bob: float = absf(wp) * 2.4 * s

		var hip := Vector2(vx, vy - 28.0 * s - bob)
		var sh := hip + Vector2(1.8 * v_dir * s, -20.0 * s)
		var hd := sh + Vector2(2.0 * v_dir * s, -9.5 * s)

		draw_set_transform(Vector2(vx, vy + 1.0), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 12.0 * s, Color(0, 0, 0, 0.28))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var bf := Vector2(vx - wp * 11.0 * v_dir * s, vy)
		draw_line(hip, bf, out_col, 7.6 * s, true)
		draw_line(hip, bf, fill.darkened(0.25), 4.8 * s, true)
		var ff := Vector2(vx + wp * 11.0 * v_dir * s, vy)
		draw_line(hip, ff, out_col, 7.8 * s, true)
		draw_line(hip, ff, fill, 5.0 * s, true)
		draw_line(hip, sh, out_col, 10.6 * s, true)
		draw_line(hip, sh, fill, 7.4 * s, true)
		draw_line(hip + Vector2(-4.5 * s, -2.0 * s), hip + Vector2(4.5 * s, -2.0 * s), team_col, 3.0 * s, true)
		var fa := sh + Vector2(wp * 8.0 * v_dir * s, 14.0 * s)
		var ba := sh + Vector2(-wp * 8.0 * v_dir * s, 14.0 * s)
		draw_line(sh, ba, out_col, 6.0 * s, true)
		draw_line(sh, ba, fill.darkened(0.25), 3.6 * s, true)
		draw_line(sh, fa, out_col, 6.2 * s, true)
		draw_line(sh, fa, fill, 3.8 * s, true)
		draw_circle(hd, 9.2 * s, out_col)
		draw_circle(hd, 7.8 * s, fill)
		draw_circle(hd + Vector2(2.0 * v_dir * s, -2.2 * s), 3.2 * s, Color(hi.r, hi.g, hi.b, 0.38))

func _draw_vector_castle_archer(pos: Vector2, is_p0: bool, anim_t: float) -> void:
	var dir: float = 1.0 if is_p0 else -1.0
	var fill: Color = Color(0.11, 0.12, 0.16) if is_p0 else Color(0.44, 0.08, 0.10)
	var team_col: Color = Color(0.20, 0.62, 1.0) if is_p0 else Color(0.96, 0.24, 0.24)
	var out_col: Color = Color(0.04, 0.04, 0.06)
	var recoil: float = -sin((anim_t / 0.35) * PI) * 4.0 * dir if anim_t > 0.0 else 0.0
	var bob: float = sin(world_time * 3.0) * 1.2
	var base: Vector2 = pos + Vector2(recoil, bob)

	draw_line(base + Vector2(-4 * dir, 0), base + Vector2(-2 * dir, -22), out_col, 6.2, true)
	draw_line(base + Vector2(-4 * dir, 0), base + Vector2(-2 * dir, -22), fill, 4.0, true)
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-9 * dir, -22), base + Vector2(5 * dir, -22),
		base + Vector2(8 * dir, -12), base + Vector2(-12 * dir, -12)
	]), Color(0.42, 0.30, 0.18))
	draw_line(base + Vector2(-9 * dir, -22), base + Vector2(5 * dir, -22), team_col, 2.5, true)
	var hd: Vector2 = base + Vector2(0, -29)
	draw_circle(hd, 7.6, out_col); draw_circle(hd, 6.2, fill)
	draw_arc(hd, 6.8, PI, TAU, 14, Color(0.46, 0.34, 0.20), 4.0, true)
	var bh: Vector2 = base + Vector2(12 * dir, -18)
	draw_set_transform(bh, 0.0, Vector2(dir, 1.0))
	draw_arc(Vector2(-7, 0), 14.0, -1.2, 1.2, 14, out_col, 4.2, true)
	draw_arc(Vector2(-7, 0), 14.0, -1.2, 1.2, 14, Color(0.56, 0.34, 0.14), 2.4, true)
	draw_line(Vector2(-2, -13), Vector2(-4, 0), Color(0.92, 0.90, 0.82), 1.2, true)
	draw_line(Vector2(-4, 0), Vector2(-2, 13), Color(0.92, 0.90, 0.82), 1.2, true)
	draw_line(Vector2(-4, 0), Vector2(14, 0), Color(1.0, 0.72, 0.22), 2.0, true)
	draw_circle(Vector2(14, 0), 4.2, Color(1.0, 0.45, 0.10, 0.75))
	draw_circle(Vector2(14, 0), 2.2, Color(1.0, 0.95, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_fort_and_bridge(team: int, fort_lvl: int, archers: int) -> void:
	var is_p0: bool = (team == 0)
	var bridge_x0: float = 195.0 if is_p0 else 3255.0
	var bridge_w: float = 150.0

	var fort_tex: Texture2D = _get_env_tex("res://assets/env/fort_blue.png" if is_p0 else "res://assets/env/fort_red.png")
	if fort_tex:
		var fw: float = 290.0; var fh: float = 156.0
		var fx: float = -8.0 if is_p0 else WORLD_WIDTH - fw + 8.0
		var fy: float = 492.0 - fh
		draw_texture_rect(fort_tex, Rect2(fx, fy, fw, fh), false, Color.WHITE)

	var bridge_tex: Texture2D = _get_env_tex("res://assets/env/bridge_wood.png")
	if bridge_tex:
		draw_texture_rect(bridge_tex, Rect2(bridge_x0, 456.0, bridge_w, 60.0), false, Color.WHITE)
	else:
		var b_col: Color = Color(0.46, 0.31, 0.17) if fort_lvl < 2 else Color(0.44, 0.48, 0.54)
		draw_rect(Rect2(bridge_x0, 480, bridge_w, 26), b_col)

	var archer_slots_x: Array = [248.0, 286.0, 322.0] if is_p0 else [3352.0, 3314.0, 3278.0]
	var archer_slots_y: Array = [468.0, 488.0, 474.0]
	var anim_t: float = castle_archer_anim_p if is_p0 else castle_archer_anim_e
	for i in range(mini(archers, 3)):
		_draw_vector_castle_archer(Vector2(archer_slots_x[i], archer_slots_y[i]), is_p0, anim_t)

func _draw_gold_mine(x: float, y: float, shake: float = 0.0) -> void:
	var sx: float = x + sin(world_time * 65.0) * shake * 4.2
	var sy: float = y + cos(world_time * 55.0) * shake * 1.6
	var out_col: Color = Color(0.10, 0.10, 0.12)

	draw_set_transform(Vector2(x, y + 6.0), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var rock_pts := PackedVector2Array([
		Vector2(sx - 34, sy + 6), Vector2(sx - 31, sy - 10),
		Vector2(sx - 18, sy - 24), Vector2(sx + 0, sy - 28),
		Vector2(sx + 20, sy - 22), Vector2(sx + 32, sy - 8),
		Vector2(sx + 36, sy + 6),
	])
	draw_colored_polygon(rock_pts, Color(0.32, 0.34, 0.37))
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 31, sy - 10), Vector2(sx - 18, sy - 24),
		Vector2(sx + 0, sy - 28), Vector2(sx - 6, sy + 6),
	]), Color(0.45, 0.48, 0.52))
	var r_loop := rock_pts.duplicate(); r_loop.append(rock_pts[0])
	draw_polyline(r_loop, out_col, 2.2, true)

	var glow: float = 0.90 + 0.10 * sin(world_time * 3.2 + x) + shake * 0.28
	var g_dark := Color(0.76, 0.54, 0.06)
	var g_mid := Color(clampf(0.98 * glow, 0.0, 1.0), clampf(0.80 * glow, 0.0, 1.0), 0.16)
	var g_hi := Color(1.0, 0.96, 0.62)

	var chunks: Array = [
		[Vector2(sx - 15, sy - 10), Vector2(9.5, 7.2)],
		[Vector2(sx + 2, sy - 18), Vector2(11.0, 8.5)],
		[Vector2(sx + 16, sy - 8), Vector2(8.5, 6.8)],
		[Vector2(sx - 2, sy - 4), Vector2(10.0, 7.0)],
		[Vector2(sx + 12, sy + 0), Vector2(7.0, 5.5)],
	]
	for ch in chunks:
		var cp: Vector2 = ch[0]
		var cs: Vector2 = ch[1]
		draw_set_transform(cp, 0.0, Vector2(1.0, cs.y / cs.x))
		draw_circle(Vector2.ZERO, cs.x + 1.5, out_col)
		draw_circle(Vector2.ZERO, cs.x, g_dark)
		draw_circle(Vector2(-1.4, -1.2), cs.x * 0.80, g_mid)
		draw_circle(Vector2(-3.0, -3.0), cs.x * 0.34, g_hi)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_statue(x: float, y: float, st: Dictionary, hp: int, max_hp: int, is_p0: bool, collapse: float) -> void:
	var ratio: float = clampf(float(hp) / float(max(1, max_hp)), 0.0, 1.0)
	var st_tex: Texture2D = _get_env_tex("res://assets/env/statue_blue.png" if is_p0 else "res://assets/env/statue_red.png")
	if st_tex:
		var sw: float = 114.0; var sh: float = 232.0
		var tint: Color = Color.WHITE if ratio > 0.35 else Color(1.0, 0.78, 0.78)
		if collapse > 0.0:
			var shake_x: float = sin(world_time * 55.0) * 6.0 * (1.0 - collapse * 0.5)
			var sink_y: float = collapse * 210.0
			var visible_h: float = maxf(0.0, sh - sink_y)
			if visible_h > 4.0:
				var src_rect := Rect2(0, 0, st_tex.get_width(), st_tex.get_height() * (visible_h / sh))
				draw_texture_rect_region(st_tex, Rect2(x - sw * 0.5 + shake_x, y - visible_h + 22.0, sw, visible_h), src_rect, tint)
			for di in range(8):
				var dx: float = (float(di) - 3.5) * 20.0
				var dr: float = (22.0 + sin(world_time * 8.0 + float(di)) * 6.0) * (0.4 + collapse * 0.8)
				draw_circle(Vector2(x + dx, y + 6.0 - float(di % 2) * 10.0), dr, Color(0.76, 0.72, 0.62, clampf(1.0 - collapse * 0.35, 0.2, 0.85)))
			return
		draw_texture_rect(st_tex, Rect2(x - sw * 0.5, y - sh + 22.0, sw, sh), false, tint)
	if ratio < 0.7: draw_line(Vector2(x - 12, y - 118), Vector2(x + 2, y - 82), Color(0.08, 0.08, 0.12), 2.5)
	if ratio < 0.4: draw_line(Vector2(x + 12, y - 96), Vector2(x - 6, y - 54), Color(0.08, 0.08, 0.12), 3.0)
	if hp > 0:
		var bw: float = 118.0; var bh: float = 12.0; var bx: float = x - bw * 0.5; var by: float = y - 224.0
		draw_rect(Rect2(bx, by, bw, bh), Color(0.06, 0.07, 0.10, 0.92))
		draw_rect(Rect2(bx + 2, by + 2, (bw - 4) * ratio, bh - 4), Color(0.18, 0.90, 0.40) if is_p0 else Color(0.96, 0.28, 0.28))
