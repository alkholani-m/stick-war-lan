extends Node2D

const WORLD_WIDTH: float = 3600.0
const VIEW_WIDTH: float = 1152.0
const VIEW_HEIGHT: float = 648.0

const LANE_MIN_Y: float = 458.0
const LANE_MAX_Y: float = 544.0
const LANE_BASE_Y: float = 504.0

const PLAYER_FORT_DOOR_X: float = 215.0
const PLAYER_BASE_X: float = 355.0
const ENEMY_BASE_X: float = 3245.0
const ENEMY_FORT_DOOR_X: float = 3385.0

const PLAYER_MINES: Array = [
	Vector2(475, 472), Vector2(525, 530),
	Vector2(620, 464), Vector2(670, 504), Vector2(628, 540)
]
const ENEMY_MINES: Array = [
	Vector2(3125, 472), Vector2(3075, 530),
	Vector2(2980, 464), Vector2(2930, 504), Vector2(2972, 540)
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

var controlled_unit: Node2D = null
var direct_move_x: float = 0.0
var direct_move_y: float = 0.0
var direct_attack_held: bool = false
var direct_mine_held: bool = false
var direct_shield_mode: String = "none"
var last_player_arrow: Node2D = null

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
var float_texts: Array = []
var cloud_offset: float = 0.0
var world_time: float = 0.0

var unit_layer: Node2D = null
var camera_node: Camera2D = null
var game_over: bool = false
var match_started: bool = false
var _solo_prep_timer: float = 0.7

# Balanced v1.0 pacing: slower passive gold & smarter, less-rushy AI
var passive_gold_timer: float = 2.4
var enemy_ai_timer: float = 4.5
var castle_archer_timer_p: float = 1.1
var castle_archer_timer_e: float = 1.1
var castle_archer_anim_p: float = 0.0
var castle_archer_anim_e: float = 0.0
var spawn_counter: int = 0

var unit_script = preload("res://unit.gd")
var camera_script = preload("res://camera_controller.gd")
var hud_script = preload("res://hud.gd")
var projectile_script = preload("res://projectile.gd")
var hud: CanvasLayer = null

func _get_env_tex(path: String) -> Texture2D:
	if _env_tex_cache.has(path): return _env_tex_cache[path]
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		_env_tex_cache[path] = t
		return t
	_env_tex_cache[path] = null
	return null

func _ready() -> void:
	local_team = Net.local_team
	p0_statue = Net.get_team_statue_data(0); p1_statue = Net.get_team_statue_data(1)
	p0_upgrades = Net.get_team_upgrades(0); p1_upgrades = Net.get_team_upgrades(1)
	player_base_hp = p0_statue["hp"] + int(p0_upgrades.get("castle", 0)) * 220
	enemy_base_hp = p1_statue["hp"] + int(p1_upgrades.get("castle", 0)) * 220
	player_gold = p0_statue["gold"]; enemy_gold = p1_statue["gold"]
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

func play_sfx_at(sound_name: String, world_x: float) -> void:
	var cam_x: float = camera_node.position.x if camera_node else 576.0
	Sfx.play_at(sound_name, world_x, cam_x, VIEW_WIDTH)

func shake_camera(strength: float) -> void:
	if camera_node: camera_node.add_shake(strength)

func spawn_spark(pos: Vector2, col: Color, count: int = 4) -> void:
	for i in range(count):
		particles.append({"pos": pos, "vel": Vector2(randf_range(-90, 90), randf_range(-120, -25)), "life": randf_range(0.18, 0.36), "col": col, "size": randf_range(2.0, 4.0)})

func spawn_dust(pos: Vector2) -> void:
	for i in range(2):
		particles.append({"pos": pos + Vector2(randf_range(-6, 6), 0), "vel": Vector2(randf_range(-25, 25), randf_range(-35, -10)), "life": randf_range(0.28, 0.50), "col": Color(0.75, 0.72, 0.65, 0.55), "size": randf_range(3.5, 6.5)})

func spawn_blood(pos: Vector2) -> void:
	if blood_stains.size() >= 25: blood_stains.pop_front()
	blood_stains.append({"pos": pos + Vector2(randf_range(-6, 6), 0), "life": 10.0, "r": randf_range(7.0, 12.0)})
	for i in range(5):
		particles.append({"pos": pos + Vector2(0, -18), "vel": Vector2(randf_range(-70, 70), randf_range(-110, -20)), "life": randf_range(0.25, 0.45), "col": Color(0.55, 0.04, 0.06), "size": randf_range(2.5, 4.5)})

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
			if not is_instance_valid(u) or u.team != local_team or u.is_inside_fort or u.is_dying: continue
			if absf(world_pos.x - u.position.x) <= 28.0 and absf(world_pos.y - (u.position.y - 30.0)) <= 48.0:
				_set_direct_control(u)
				return

func _set_direct_control(u: Node2D) -> void:
	if is_instance_valid(controlled_unit): controlled_unit.is_player_controlled = false
	controlled_unit = u; controlled_unit.is_player_controlled = true
	direct_move_x = 0.0; direct_move_y = 0.0; direct_attack_held = false; direct_mine_held = false; direct_shield_mode = "none"
	is_aiming_archer = false
	if camera_node: camera_node.follow_target = u
	if hud: hud.set_direct_control_visible(true, u.unit_type)
	Sfx.play("horn")

func release_direct_control() -> void:
	if is_instance_valid(controlled_unit): controlled_unit.is_player_controlled = false
	controlled_unit = null; direct_move_x = 0.0; direct_move_y = 0.0; direct_attack_held = false; direct_mine_held = false; direct_shield_mode = "none"
	is_aiming_archer = false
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
	cloud_offset = fmod(cloud_offset + delta * 14.0, WORLD_WIDTH)
	castle_archer_anim_p = maxf(0.0, castle_archer_anim_p - delta)
	castle_archer_anim_e = maxf(0.0, castle_archer_anim_e - delta)
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]; pt["life"] -= delta; pt["pos"] += pt["vel"] * delta; pt["vel"].y += 220.0 * delta
		if pt["life"] <= 0.0: particles.remove_at(i)
	for i in range(blood_stains.size() - 1, -1, -1):
		var bs: Dictionary = blood_stains[i]; bs["life"] -= delta
		if bs["life"] <= 0.0: blood_stains.remove_at(i)
	for i in range(ground_cracks.size() - 1, -1, -1):
		var gc: Dictionary = ground_cracks[i]; gc["life"] -= delta
		if gc["life"] <= 0.0: ground_cracks.remove_at(i)
	for i in range(float_texts.size() - 1, -1, -1):
		var ft: Dictionary = float_texts[i]; ft["life"] -= delta; ft["pos"].y -= 36.0 * delta
		if ft["life"] <= 0.0: float_texts.remove_at(i)

	if player_base_hp <= 0: p0_collapse = minf(1.0, p0_collapse + delta * 1.1)
	if enemy_base_hp <= 0: p1_collapse = minf(1.0, p1_collapse + delta * 1.1)

	if hud and is_instance_valid(controlled_unit):
		hud.update_unit_cooldowns(controlled_unit)

	if game_over: queue_redraw(); return
	if not match_started:
		if not Net.is_lan():
			_solo_prep_timer -= delta
			if _solo_prep_timer <= 0.0: _host_begin_match()
		queue_redraw(); return

	_process_training_queue(delta)
	if is_authority():
		passive_gold_timer -= delta
		if passive_gold_timer <= 0.0:
			passive_gold_timer = 2.4; add_gold(0, p0_statue["passive"]); add_gold(1, p1_statue["passive"])
			if Net.is_lan(): rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)
		if not Net.is_lan():
			enemy_ai_timer -= delta
			if enemy_ai_timer <= 0.0: enemy_ai_timer = 4.5; _run_tactical_ai()

	_process_castle_archers(delta)
	queue_redraw()

# Balanced, thoughtful AI: builds economy first, never rushes before 65s or 8 balanced units
func _run_tactical_ai() -> void:
	var p_sword := 0; var p_arch := 0; var p_spear := 0; var p_combat := 0; var p_near_ai_base := 0
	var e_miner := 0; var e_sword := 0; var e_arch := 0; var e_spear := 0; var e_combat := 0
	for u in units:
		if not is_instance_valid(u) or u.is_dying: continue
		if u.team == 0 and u.unit_type != "minion":
			if u.unit_type != "miner": p_combat += 1
			if u.unit_type == "sword": p_sword += 1
			elif u.unit_type == "archer": p_arch += 1
			elif u.unit_type == "spear": p_spear += 1
			if u.position.x > 2150.0: p_near_ai_base += 1
		elif u.team == 1 and u.unit_type != "minion":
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
	return [Vector2(64, 480), Vector2(118, 492), Vector2(168, 484)] if team == 0 else [Vector2(3432, 484), Vector2(3482, 492), Vector2(3536, 480)]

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
			_fire_castle_arrow(0, 265.0, 680.0, 28 + int(p0_upgrades.get("castle", 0)) * 7)
	var e_a: int = get_castle_archer_count(1)
	if e_a > 0:
		castle_archer_timer_e -= delta
		if castle_archer_timer_e <= 0.0:
			castle_archer_timer_e = maxf(0.45, 1.25 - e_a * 0.16)
			castle_archer_anim_e = 0.35
			_fire_castle_arrow(1, 3335.0, 680.0, 28 + int(p1_upgrades.get("castle", 0)) * 7)

func _fire_castle_arrow(team: int, fort_edge_x: float, max_range: float, dmg: int) -> void:
	var closest = null; var best_dist: float = max_range
	for u in units:
		if is_instance_valid(u) and not u.is_dying and u.team != team and not u.is_inside_fort:
			var d: float = absf(u.position.x - fort_edge_x)
			if d < best_dist: best_dist = d; closest = u
	if not closest: return
	var p: Node2D = Node2D.new(); p.set_script(projectile_script); add_child(p)
	p.setup(team, Vector2(fort_edge_x, 456.0), closest.position + Vector2(0, -28.0), dmg, self, "fire_arrow")
	play_sfx_at("arrow", fort_edge_x)

func request_queue_unit(team: int, unit_type: String) -> void:
	if game_over or not match_started: return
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
	var data: Dictionary = unit_script.UNIT_DATA[unit_type]
	if data["pop"] > 0 and get_team_pop(team) + data["pop"] > MAX_POP: return
	if pay_cost and ((team == 0 and player_gold < data["cost"]) or (team == 1 and enemy_gold < data["cost"])): return
	spawn_counter += 1
	var lane_slots: Array = [462.0, 488.0, 514.0, 538.0]
	var lane_y: float = lane_slots[spawn_counter % lane_slots.size()]
	var slot_x: float = float((spawn_counter % 3) - 1) * 32.0
	_spawn_unit_internal(team, unit_type, lane_y, slot_x, pay_cost)
	if Net.is_lan():
		rpc("rpc_spawn_unit", team, unit_type, lane_y, slot_x, pay_cost)
		rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)

@rpc("authority", "reliable")
func rpc_spawn_unit(team: int, unit_type: String, lane_y: float, slot_x: float, pay_cost: bool) -> void:
	_spawn_unit_internal(team, unit_type, lane_y, slot_x, pay_cost)

func _spawn_unit_internal(team: int, unit_type: String, lane_y: float, slot_x: float, pay_cost: bool) -> void:
	if pay_cost:
		var cost: int = unit_script.UNIT_DATA[unit_type]["cost"]
		if team == 0: player_gold = maxi(0, player_gold - cost)
		else: enemy_gold = maxi(0, enemy_gold - cost)
	var has_leader: bool = false
	for ex in units:
		if is_instance_valid(ex) and not ex.is_dying and ex.team == team and ex.is_leader: has_leader = true
	var make_leader: bool = (unit_type != "miner" and unit_type != "minion" and not has_leader)
	var u = Node2D.new(); u.set_script(unit_script)
	u.position = Vector2(PLAYER_BASE_X + 35.0 if team == 0 else ENEMY_BASE_X - 35.0, 498.0 if make_leader else lane_y)
	unit_layer.add_child(u)
	u.setup(team, unit_type, self, 498.0 if make_leader else lane_y, 0.0 if make_leader else slot_x, p0_upgrades if team == 0 else p1_upgrades, make_leader)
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
	var m = Node2D.new(); m.set_script(unit_script); m.position = Vector2(x, lane_y); unit_layer.add_child(m)
	m.setup(team, "minion", self, lane_y, 0.0, p0_upgrades if team == 0 else p1_upgrades, false); units.append(m)

func on_unit_died(u: Node2D) -> void: units.erase(u); _sync_hud()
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
func get_army_command(team: int) -> String: return player_cmd if team == 0 else enemy_cmd

func get_formation_pos(u: Node2D) -> Vector2:
	var is_p0: bool = (u.team == 0)
	var dir_back: float = -1.0 if is_p0 else 1.0
	if u.is_leader:
		u.squad_sub_row = 0
		return Vector2(1060.0 if is_p0 else 2540.0, 498.0)

	var idx: int = 0
	for other in units:
		if not is_instance_valid(other) or other.is_dying or other.team != u.team or other.unit_type == "miner" or other.is_leader:
			continue
		if other == u: break
		if other.row_role == u.row_role: idx += 1

	var row_x_base: float = 985.0 if is_p0 else 2615.0
	if u.row_role == "mid": row_x_base = 885.0 if is_p0 else 2715.0
	elif u.row_role == "back": row_x_base = 775.0 if is_p0 else 2825.0

	var sub_row: int = int(idx / 4)
	u.squad_sub_row = sub_row
	var col_in_row: int = idx % 4
	var lane_ys: Array = [462.0, 488.0, 514.0, 538.0]
	var fx: float = row_x_base + float(sub_row) * 48.0 * dir_back
	return Vector2(fx, lane_ys[col_in_row])

func damage_base(team: int, amount: int) -> void:
	if game_over: return
	if team == 0:
		player_base_hp = maxi(0, player_base_hp - amount)
		if player_base_hp <= 0:
			winner_team = 1; spawn_dust(Vector2(PLAYER_BASE_X, 460)); shake_camera(9.0); _finish_match(local_team == 1)
	else:
		enemy_base_hp = maxi(0, enemy_base_hp - amount)
		if enemy_base_hp <= 0:
			winner_team = 0; spawn_dust(Vector2(ENEMY_BASE_X, 460)); shake_camera(9.0); _finish_match(local_team == 0)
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
	draw_rect(Rect2(0, 0, WORLD_WIDTH, 220), Color(0.06, 0.09, 0.16))
	draw_rect(Rect2(0, 220, WORLD_WIDTH, 140), Color(0.09, 0.13, 0.22))
	draw_rect(Rect2(0, 360, WORLD_WIDTH, LANE_MIN_Y - 360), Color(0.13, 0.18, 0.28))
	for ci in range(8):
		var cx: float = fmod(float(ci) * 480.0 + cloud_offset, WORLD_WIDTH)
		draw_circle(Vector2(cx, 165.0 + float(ci % 3) * 32.0), 36.0, Color(0.22, 0.28, 0.42, 0.14))
		draw_circle(Vector2(cx + 34.0, 172.0 + float(ci % 3) * 32.0), 28.0, Color(0.22, 0.28, 0.42, 0.12))
	var mx: float = 0.0
	while mx < WORLD_WIDTH:
		draw_colored_polygon(PackedVector2Array([Vector2(mx, LANE_MIN_Y), Vector2(mx + 140, 280), Vector2(mx + 300, LANE_MIN_Y)]), Color(0.08, 0.11, 0.19, 0.92))
		draw_colored_polygon(PackedVector2Array([Vector2(mx + 180, LANE_MIN_Y), Vector2(mx + 310, 325), Vector2(mx + 460, LANE_MIN_Y)]), Color(0.10, 0.14, 0.22, 0.90))
		mx += 440.0
	draw_rect(Rect2(0, LANE_MIN_Y, WORLD_WIDTH, VIEW_HEIGHT - LANE_MIN_Y), Color(0.13, 0.30, 0.17))
	draw_rect(Rect2(0, LANE_MIN_Y, WORLD_WIDTH, 10), Color(0.22, 0.48, 0.25))
	draw_rect(Rect2(0, LANE_MAX_Y + 6, WORLD_WIDTH, VIEW_HEIGHT - LANE_MAX_Y), Color(0.10, 0.22, 0.13))
	for ly in [476.0, 498.0, 520.0]: draw_line(Vector2(0, ly), Vector2(WORLD_WIDTH, ly), Color(1, 1, 1, 0.04), 1.0)

	for gc in ground_cracks:
		var a: float = clampf(gc["life"] / 1.8, 0.0, 0.85)
		var p: Vector2 = gc["pos"]
		var sc: float = gc["scale"]
		var col: Color = Color(0.05, 0.05, 0.06, a)
		draw_line(p + Vector2(-28 * sc, 2), p + Vector2(-6 * sc, -4), col, 2.8)
		draw_line(p + Vector2(-6 * sc, -4), p + Vector2(18 * sc, 3), col, 2.4)
		draw_line(p + Vector2(18 * sc, 3), p + Vector2(36 * sc, -2), col, 1.8)
		draw_line(p + Vector2(0, 0), p + Vector2(-14 * sc, 10 * sc), col, 2.0)
		draw_line(p + Vector2(6 * sc, -1), p + Vector2(22 * sc, 11 * sc), col, 1.8)

	for bs in blood_stains:
		var a: float = clampf(bs["life"] / 2.0, 0.0, 0.85)
		draw_set_transform(bs["pos"], 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, bs["r"], Color(0.45, 0.02, 0.04, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	_draw_fort_and_bridge(0, int(p0_upgrades.get("castle", 0)), get_castle_archer_count(0))
	_draw_fort_and_bridge(1, int(p1_upgrades.get("castle", 0)), get_castle_archer_count(1))
	for mp in PLAYER_MINES: _draw_gold_mine(mp.x, mp.y)
	for mp in ENEMY_MINES: _draw_gold_mine(mp.x, mp.y)
	_draw_statue(PLAYER_BASE_X, LANE_BASE_Y, p0_statue, player_base_hp, p0_statue["hp"] + int(p0_upgrades.get("castle", 0)) * 220, true, p0_collapse)
	_draw_statue(ENEMY_BASE_X, LANE_BASE_Y, p1_statue, enemy_base_hp, p1_statue["hp"] + int(p1_upgrades.get("castle", 0)) * 220, false, p1_collapse)
	for pt in particles: draw_circle(pt["pos"], pt["size"] * clampf(pt["life"] * 2.5, 0.2, 1.0), pt["col"])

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
				if pt_pos.y > 544.0: break
				draw_circle(pt_pos, 3.6 - float(step) * 0.14, Color(1.0, 0.88, 0.25, 0.90 - float(step) * 0.045))

	var font: Font = ThemeDB.fallback_font
	if font:
		for ft in float_texts:
			var col: Color = ft["col"]; col.a = clampf(ft["life"] * 1.4, 0.0, 1.0)
			draw_string(font, ft["pos"], ft["txt"], HORIZONTAL_ALIGNMENT_CENTER, 60, 16, col)

func _draw_fort_and_bridge(team: int, fort_lvl: int, archers: int) -> void:
	var is_p0: bool = (team == 0)
	var bridge_x0: float = 200.0 if is_p0 else 3260.0
	var bridge_w: float = 140.0

	var fort_tex: Texture2D = _get_env_tex("res://assets/env/fort_blue.png" if is_p0 else "res://assets/env/fort_red.png")
	if fort_tex:
		var fw: float = 290.0; var fh: float = 156.0
		var fx: float = -8.0 if is_p0 else WORLD_WIDTH - fw + 8.0
		var fy: float = 486.0 - fh
		draw_texture_rect(fort_tex, Rect2(fx, fy, fw, fh), false, Color.WHITE)

	var bridge_tex: Texture2D = _get_env_tex("res://assets/env/bridge_wood.png")
	if bridge_tex:
		draw_texture_rect(bridge_tex, Rect2(bridge_x0, 444.0, bridge_w, 54.0), false, Color.WHITE)
	else:
		var b_col: Color = Color(0.46, 0.31, 0.17) if fort_lvl < 2 else Color(0.44, 0.48, 0.54)
		draw_rect(Rect2(bridge_x0, 474, bridge_w, 22), b_col)

	var archer_slots_x: Array = [252.0, 286.0, 318.0] if is_p0 else [3348.0, 3314.0, 3282.0]
	var archer_slots_y: Array = [468.0, 492.0, 474.0]
	var ca_tex: Texture2D = _get_env_tex("res://assets/env/castle_archer.png")
	var anim_t: float = castle_archer_anim_p if is_p0 else castle_archer_anim_e
	var recoil: float = -sin((anim_t / 0.35) * PI) * 5.0 if anim_t > 0.0 else 0.0
	var bob: float = sin(world_time * 3.2) * 1.4
	for i in range(mini(archers, 3)):
		var ax: float = archer_slots_x[i] + (recoil if is_p0 else -recoil)
		var ay: float = archer_slots_y[i] + bob
		if ca_tex:
			draw_set_transform(Vector2(ax, ay), 0.0, Vector2(-1.0 if not is_p0 else 1.0, 1.0))
			draw_texture_rect(ca_tex, Rect2(-32.0, -56.0, 64.0, 68.0), false, Color.WHITE if is_p0 else Color(1.0, 0.78, 0.78))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_gold_mine(x: float, y: float) -> void:
	var mine_tex: Texture2D = _get_env_tex("res://assets/env/gold_mine_full.png")
	if mine_tex:
		var mw: float = 64.0; var mh: float = 64.0
		draw_texture_rect(mine_tex, Rect2(x - mw * 0.5, y - mh + 12.0, mw, mh), false, Color.WHITE)

func _draw_statue(x: float, y: float, st: Dictionary, hp: int, max_hp: int, is_p0: bool, collapse: float) -> void:
	var ratio: float = clampf(float(hp) / float(max(1, max_hp)), 0.0, 1.0)
	var st_tex: Texture2D = _get_env_tex("res://assets/env/statue_blue.png" if is_p0 else "res://assets/env/statue_red.png")
	if st_tex:
		var sw: float = 114.0; var sh: float = 232.0
		var tint: Color = Color.WHITE if ratio > 0.35 else Color(1.0, 0.78, 0.78)
		if collapse > 0.0:
			var rot: float = (-1.0 if is_p0 else 1.0) * collapse * 1.48
			var sink_y: float = collapse * 56.0
			draw_set_transform(Vector2(x, y + sink_y), rot, Vector2(1.0, 1.0 - collapse * 0.18))
			draw_texture_rect(st_tex, Rect2(-sw * 0.5, -sh + 18.0, sw, sh), false, Color(0.55, 0.52, 0.50, 1.0 - collapse * 0.45))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_circle(Vector2(x - 22, y + 6), 14.0 * collapse, Color(0.35, 0.34, 0.36))
			draw_circle(Vector2(x + 18, y + 8), 16.0 * collapse, Color(0.28, 0.27, 0.30))
			return
		draw_texture_rect(st_tex, Rect2(x - sw * 0.5, y - sh + 22.0, sw, sh), false, tint)
	if ratio < 0.7: draw_line(Vector2(x - 12, y - 118), Vector2(x + 2, y - 82), Color(0.08, 0.08, 0.12), 2.5)
	if ratio < 0.4: draw_line(Vector2(x + 12, y - 96), Vector2(x - 6, y - 54), Color(0.08, 0.08, 0.12), 3.0)
	if hp > 0:
		var bw: float = 118.0; var bh: float = 12.0; var bx: float = x - bw * 0.5; var by: float = y - 224.0
		draw_rect(Rect2(bx, by, bw, bh), Color(0.06, 0.07, 0.10, 0.92))
		draw_rect(Rect2(bx + 2, by + 2, (bw - 4) * ratio, bh - 4), Color(0.18, 0.90, 0.40) if is_p0 else Color(0.96, 0.28, 0.28))
