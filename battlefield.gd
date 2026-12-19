extends Node2D

const WORLD_WIDTH: float = 3600.0
const VIEW_WIDTH: float = 1152.0
const VIEW_HEIGHT: float = 648.0

const LANE_MIN_Y: float = 458.0
const LANE_MAX_Y: float = 542.0
const LANE_BASE_Y: float = 492.0

const PLAYER_FORT_DOOR_X: float = 215.0
const PLAYER_BASE_X: float = 390.0
const ENEMY_BASE_X: float = 3210.0
const ENEMY_FORT_DOOR_X: float = 3385.0

const PLAYER_MINES: Array = [
	Vector2(500, 466), Vector2(560, 514), Vector2(620, 476),
	Vector2(675, 530), Vector2(730, 468), Vector2(790, 508), Vector2(850, 482)
]
const ENEMY_MINES: Array = [
	Vector2(2750, 482), Vector2(2810, 508), Vector2(2870, 468),
	Vector2(2925, 530), Vector2(2980, 476), Vector2(3040, 514), Vector2(3100, 466)
]

const MAX_POP: int = 20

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

# Direct unit control state
var controlled_unit: Node2D = null
var direct_move_x: float = 0.0
var direct_move_y: float = 0.0
var direct_attack_held: bool = false

var units: Array = []
var particles: Array = []
var float_texts: Array = []
var cloud_offset: float = 0.0
var world_time: float = 0.0

var unit_layer: Node2D = null
var camera_node: Camera2D = null
var game_over: bool = false
var match_started: bool = false
var _solo_prep_timer: float = 0.7

var passive_gold_timer: float = 1.0
var enemy_ai_timer: float = 1.8
var castle_archer_timer_p: float = 1.2
var castle_archer_timer_e: float = 1.2
var spawn_counter: int = 0

var unit_script = preload("res://unit.gd")
var camera_script = preload("res://camera_controller.gd")
var hud_script = preload("res://hud.gd")
var projectile_script = preload("res://projectile.gd")
var hud: CanvasLayer = null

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

func spawn_float_text(pos: Vector2, txt: String, col: Color) -> void:
	float_texts.append({"pos": pos, "txt": txt, "col": col, "life": 0.9})

# Tap/Click a friendly unit on the battlefield to take direct control!
func _unhandled_input(event: InputEvent) -> void:
	if game_over or not match_started: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos: Vector2 = get_global_mouse_position()
		for u in units:
			if not is_instance_valid(u) or u.team != local_team or u.is_inside_fort: continue
			if absf(world_pos.x - u.position.x) <= 28.0 and absf(world_pos.y - (u.position.y - 26.0)) <= 42.0:
				_set_direct_control(u)
				return

func _set_direct_control(u: Node2D) -> void:
	if is_instance_valid(controlled_unit): controlled_unit.is_player_controlled = false
	controlled_unit = u; controlled_unit.is_player_controlled = true
	direct_move_x = 0.0; direct_move_y = 0.0; direct_attack_held = false
	if camera_node: camera_node.follow_target = u
	if hud: hud.set_direct_control_visible(true)
	Sfx.play("horn")

func release_direct_control() -> void:
	if is_instance_valid(controlled_unit): controlled_unit.is_player_controlled = false
	controlled_unit = null; direct_move_x = 0.0; direct_move_y = 0.0; direct_attack_held = false
	if camera_node: camera_node.follow_target = null
	if hud: hud.set_direct_control_visible(false)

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
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]; pt["life"] -= delta; pt["pos"] += pt["vel"] * delta; pt["vel"].y += 220.0 * delta
		if pt["life"] <= 0.0: particles.remove_at(i)
	for i in range(float_texts.size() - 1, -1, -1):
		var ft: Dictionary = float_texts[i]; ft["life"] -= delta; ft["pos"].y -= 36.0 * delta
		if ft["life"] <= 0.0: float_texts.remove_at(i)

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
			passive_gold_timer = 1.5; add_gold(0, p0_statue["passive"]); add_gold(1, p1_statue["passive"])
			if Net.is_lan(): rpc("rpc_sync_resources", player_gold, enemy_gold, player_base_hp, enemy_base_hp)
		if not Net.is_lan():
			enemy_ai_timer -= delta
			if enemy_ai_timer <= 0.0: enemy_ai_timer = 2.0; _run_tactical_ai()

	_process_castle_archers(delta)
	queue_redraw()

# Smart Tactical AI: economy first, reads player's army, builds counters, defends/garrisons under pressure!
func _run_tactical_ai() -> void:
	var p_sword := 0; var p_arch := 0; var p_spear := 0; var p_combat := 0; var p_near_ai_base := 0
	var e_miner := 0; var e_sword := 0; var e_arch := 0; var e_spear := 0; var e_combat := 0
	for u in units:
		if not is_instance_valid(u): continue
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

	# 1. Economy first (3 miners before heavy army spending)
	if e_miner < 3 and enemy_gold >= 150:
		_host_handle_spawn(1, "miner", true)
	# 2. Counter-picking based on player's composition
	elif enemy_gold >= 1200 and world_time > 55.0 and randf() < 0.35:
		_host_handle_spawn(1, "magikill", true)
	elif enemy_gold >= 1500 and e_combat >= 4:
		_host_handle_spawn(1, "giant", true)
	elif p_arch >= 2 and e_spear < p_arch and enemy_gold >= 500:
		_host_handle_spawn(1, "spear", true)
	elif p_sword >= 2 and e_arch < 3 and enemy_gold >= 300:
		_host_handle_spawn(1, "archer", true)
	elif e_spear < 1 and enemy_gold >= 500:
		_host_handle_spawn(1, "spear", true)
	elif e_arch < 2 and enemy_gold >= 300:
		_host_handle_spawn(1, "archer", true)
	elif enemy_gold >= 125 and e_sword < 4:
		_host_handle_spawn(1, "sword", true)

	# 3. Tactical command decision
	if p_near_ai_base >= 3 and e_combat < p_near_ai_base:
		request_set_command(1, "garrison") # Fall back inside fort & let wall archers shred them
	elif p_near_ai_base >= 1:
		request_set_command(1, "defend")
	elif e_combat >= 5 and (e_combat >= p_combat + 1 or e_arch >= 2):
		request_set_command(1, "attack") # Push only with balanced / stronger army
	else:
		request_set_command(1, "defend")

func get_shelter_positions(team: int) -> Array:
	return [Vector2(64, 480), Vector2(118, 492), Vector2(168, 484)] if team == 0 else [Vector2(3432, 484), Vector2(3482, 492), Vector2(3536, 480)]

func get_castle_archer_count(team: int) -> int:
	var garrisoned: int = 0
	for u in units:
		if is_instance_valid(u) and u.team == team and (u.is_garrisoned or u.is_inside_fort): garrisoned += 1
	return mini(4 + int((p0_upgrades if team == 0 else p1_upgrades).get("castle", 0)), int(garrisoned / 3))

func _process_castle_archers(delta: float) -> void:
	var p_a: int = get_castle_archer_count(0)
	if p_a > 0:
		castle_archer_timer_p -= delta
		if castle_archer_timer_p <= 0.0: castle_archer_timer_p = maxf(0.42, 1.30 - p_a * 0.16); _fire_castle_arrow(0, 232.0, 560.0, 18 + int(p0_upgrades.get("castle", 0)) * 5)
	var e_a: int = get_castle_archer_count(1)
	if e_a > 0:
		castle_archer_timer_e -= delta
		if castle_archer_timer_e <= 0.0: castle_archer_timer_e = maxf(0.42, 1.30 - e_a * 0.16); _fire_castle_arrow(1, 3368.0, 560.0, 18 + int(p1_upgrades.get("castle", 0)) * 5)

func _fire_castle_arrow(team: int, fort_edge_x: float, max_range: float, dmg: int) -> void:
	var closest = null; var best_dist: float = max_range
	for u in units:
		if is_instance_valid(u) and u.team != team and not u.is_inside_fort:
			var d: float = absf(u.position.x - fort_edge_x)
			if d < best_dist: best_dist = d; closest = u
	if not closest: return
	var p: Node2D = Node2D.new(); p.set_script(projectile_script); add_child(p)
	p.setup(team, Vector2(fort_edge_x, 318.0), closest.position + Vector2(0, -28.0), dmg, self, "arrow")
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
	var lane_slots: Array = [466.0, 488.0, 510.0, 532.0]
	var lane_y: float = lane_slots[spawn_counter % lane_slots.size()]
	var slot_x: float = float((spawn_counter % 3) - 1) * 30.0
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
		if is_instance_valid(ex) and ex.team == team and ex.is_leader: has_leader = true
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

func try_summon_minion(caster: Node2D) -> void:
	var count: int = 0
	for u in units:
		if is_instance_valid(u) and u.team == caster.team and u.unit_type == "minion": count += 1
	if count >= 4: return
	var sx: float = caster.position.x + (38.0 if caster.team == 0 else -38.0)
	var ly: float = clampf(caster.position.y + randf_range(-16.0, 16.0), LANE_MIN_Y, LANE_MAX_Y)
	_spawn_minion_at(caster.team, sx, ly)
	if Net.is_lan() and is_authority(): rpc("rpc_spawn_minion", caster.team, sx, ly)

@rpc("authority", "reliable")
func rpc_spawn_minion(team: int, x: float, lane_y: float) -> void: _spawn_minion_at(team, x, lane_y)
func _spawn_minion_at(team: int, x: float, lane_y: float) -> void:
	var m = Node2D.new(); m.set_script(unit_script); m.position = Vector2(x, lane_y); unit_layer.add_child(m)
	m.setup(team, "minion", self, lane_y, 0.0, p0_upgrades if team == 0 else p1_upgrades, false); units.append(m)

func on_unit_died(u: Node2D) -> void: units.erase(u); _sync_hud()
func get_team_pop(team: int) -> int:
	var total: int = 0
	for u in units:
		if is_instance_valid(u) and u.team == team: total += u.pop_cost
	return total
func add_gold(team: int, amount: int) -> void:
	if team == 0: player_gold += amount
	else: enemy_gold += amount
	_sync_hud()
func get_random_mine_pos(team: int) -> Vector2:
	var arr: Array = PLAYER_MINES if team == 0 else ENEMY_MINES
	return arr[randi() % arr.size()]
func get_army_command(team: int) -> String: return player_cmd if team == 0 else enemy_cmd

# Leader stands ALONE in the front center; squad forms cleanly behind!
func get_defend_x(team: int, row_role: String, is_leader_unit: bool = false) -> float:
	if team == 0:
		if is_leader_unit: return 1110.0
		match row_role:
			"front": return 1015.0
			"mid":   return 940.0
			"back":  return 835.0
			_:       return 900.0
	else:
		if is_leader_unit: return 2490.0
		match row_role:
			"front": return 2585.0
			"mid":   return 2660.0
			"back":  return 2765.0
			_:       return 2700.0

func damage_base(team: int, amount: int) -> void:
	if game_over: return
	if team == 0:
		player_base_hp = maxi(0, player_base_hp - amount)
		if player_base_hp <= 0: _finish_match(local_team == 1)
	else:
		enemy_base_hp = maxi(0, enemy_base_hp - amount)
		if enemy_base_hp <= 0: _finish_match(local_team == 0)
	queue_redraw()

func _finish_match(local_won: bool) -> void:
	release_direct_control(); game_over = true; Net.award_match_points(2)
	if hud: hud.show_game_over(local_won)
func _on_peer_left() -> void:
	if not game_over: _finish_match(true)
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
	_draw_fort_and_bridge(0, int(p0_upgrades.get("castle", 0)), get_castle_archer_count(0))
	_draw_fort_and_bridge(1, int(p1_upgrades.get("castle", 0)), get_castle_archer_count(1))
	for mp in PLAYER_MINES: _draw_gold_mine(mp.x, mp.y)
	for mp in ENEMY_MINES: _draw_gold_mine(mp.x, mp.y)
	_draw_statue(PLAYER_BASE_X, LANE_BASE_Y, p0_statue, player_base_hp, p0_statue["hp"] + int(p0_upgrades.get("castle", 0)) * 220, true)
	_draw_statue(ENEMY_BASE_X, LANE_BASE_Y, p1_statue, enemy_base_hp, p1_statue["hp"] + int(p1_upgrades.get("castle", 0)) * 220, false)
	for pt in particles: draw_circle(pt["pos"], pt["size"] * clampf(pt["life"] * 2.5, 0.2, 1.0), pt["col"])
	var font: Font = ThemeDB.fallback_font
	if font:
		for ft in float_texts:
			var col: Color = ft["col"]; col.a = clampf(ft["life"] * 1.4, 0.0, 1.0)
			draw_string(font, ft["pos"], ft["txt"], HORIZONTAL_ALIGNMENT_CENTER, 60, 16, col)

func _draw_fort_and_bridge(team: int, fort_lvl: int, archers: int) -> void:
	var is_p0: bool = (team == 0); var start_x: float = 0.0 if is_p0 else 3340.0; var width: float = 260.0
	var gate_x: float = PLAYER_FORT_DOOR_X if is_p0 else ENEMY_FORT_DOOR_X
	var bridge_x0: float = 228.0 if is_p0 else 3238.0; var bridge_w: float = 128.0
	draw_rect(Rect2(bridge_x0 + 10, 496, bridge_w - 20, 18), Color(0.10, 0.28, 0.42, 0.65))
	var b_col: Color = Color(0.46, 0.31, 0.17) if fort_lvl < 2 else Color(0.44, 0.48, 0.54)
	draw_rect(Rect2(bridge_x0, 474, bridge_w, 22), b_col)
	draw_line(Vector2(bridge_x0, 474), Vector2(bridge_x0 + bridge_w, 474), b_col.lightened(0.22), 2.5)
	draw_line(Vector2(bridge_x0, 496), Vector2(bridge_x0 + bridge_w, 496), b_col.darkened(0.32), 2.5)
	for px in range(8, int(bridge_w), 24): draw_line(Vector2(bridge_x0 + px, 464), Vector2(bridge_x0 + px, 476), b_col.darkened(0.20), 2.5)
	var wall_col: Color = Color(0.40, 0.26, 0.14); var trim_col: Color = Color(0.62, 0.42, 0.22)
	if fort_lvl == 1: wall_col = Color(0.48, 0.32, 0.16); trim_col = Color(0.76, 0.58, 0.28)
	elif fort_lvl == 2: wall_col = Color(0.38, 0.42, 0.48); trim_col = Color(0.68, 0.72, 0.78)
	elif fort_lvl >= 3: wall_col = Color(0.30, 0.35, 0.45); trim_col = Color(0.96, 0.80, 0.24)
	draw_rect(Rect2(start_x, 346, width, 122), wall_col)
	draw_rect(Rect2(start_x, 336, width, 12), trim_col)
	for bx in range(int(start_x) + 8, int(start_x + width) - 12, 34): draw_rect(Rect2(bx, 322, 18, 16), trim_col)
	draw_rect(Rect2(gate_x - 24, 412, 48, 60), Color(0.08, 0.08, 0.11)); draw_rect(Rect2(gate_x - 28, 404, 56, 10), trim_col)
	var shelter_xs: Array = [44.0, 102.0, 156.0] if is_p0 else [3444.0, 3498.0, 3552.0]
	var banner_col: Color = Color(0.18, 0.56, 0.96) if is_p0 else Color(0.92, 0.26, 0.26)
	for sx in shelter_xs:
		if fort_lvl < 2:
			var tent = PackedVector2Array([Vector2(sx - 22, 468), Vector2(sx + 22, 468), Vector2(sx, 418)])
			draw_colored_polygon(tent, banner_col.darkened(0.18)); draw_polyline(tent, Color(0.92, 0.88, 0.78), 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(sx - 6, 468), Vector2(sx + 6, 468), Vector2(sx, 444)]), Color(0.08, 0.08, 0.12))
		else:
			draw_rect(Rect2(sx - 20, 424, 40, 44), Color(0.50, 0.54, 0.60))
			draw_colored_polygon(PackedVector2Array([Vector2(sx - 24, 424), Vector2(sx + 24, 424), Vector2(sx, 396)]), banner_col)
			draw_rect(Rect2(sx - 6, 444, 12, 24), Color(0.18, 0.14, 0.10))
	for i in range(archers):
		var ax: float = (232.0 - float(i) * 30.0) if is_p0 else (3368.0 + float(i) * 30.0); var ay: float = 318.0
		draw_circle(Vector2(ax, ay - 6.0), 4.8, Color(0.96, 0.98, 1.0))
		draw_line(Vector2(ax, ay - 2.0), Vector2(ax, ay + 10.0), banner_col.lightened(0.28), 2.8)
		var bdir: float = 1.0 if is_p0 else -1.0
		draw_arc(Vector2(ax + 6.0 * bdir, ay + 2.0), 7.0, -1.1 if is_p0 else PI - 1.1, 1.1 if is_p0 else PI + 1.1, 8, Color(0.85, 0.62, 0.30), 2.0)

# Multi-faceted layered Gold Mine rocks with irregular shimmering gold veins
func _draw_gold_mine(x: float, y: float) -> void:
	draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.30)); draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.28)); draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var rock_main = PackedVector2Array([Vector2(x - 24, y), Vector2(x - 20, y - 18), Vector2(x - 6, y - 34), Vector2(x + 12, y - 28), Vector2(x + 24, y - 12), Vector2(x + 22, y)])
	var rock_lit = PackedVector2Array([Vector2(x - 20, y - 18), Vector2(x - 6, y - 34), Vector2(x + 2, y - 14), Vector2(x - 10, y - 2)])
	var rock_shade = PackedVector2Array([Vector2(x + 2, y - 14), Vector2(x + 12, y - 28), Vector2(x + 24, y - 12), Vector2(x + 22, y)])
	draw_colored_polygon(rock_main, Color(0.27, 0.26, 0.28))
	draw_colored_polygon(rock_lit, Color(0.39, 0.38, 0.40))
	draw_colored_polygon(rock_shade, Color(0.18, 0.17, 0.20))
	draw_polyline(rock_main, Color(0.12, 0.11, 0.13), 1.8)
	# Irregular gold ore facets
	var glow: float = 0.5 + 0.5 * sin(world_time * 3.8 + x * 0.06)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 11, y - 10), Vector2(x - 5, y - 19), Vector2(x + 1, y - 12), Vector2(x - 4, y - 6)]), Color(0.96, 0.78, 0.16))
	draw_colored_polygon(PackedVector2Array([Vector2(x + 5, y - 8), Vector2(x + 13, y - 14), Vector2(x + 16, y - 6), Vector2(x + 8, y - 3)]), Color(0.92, 0.72, 0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 2, y - 26), Vector2(x + 6, y - 23), Vector2(x + 2, y - 16)]), Color(1.0, 0.92, 0.38, 0.72 + 0.28 * glow))

# Sculpted heroic procedural statue (marble pedestal, cape, armored pauldrons, detailed weapon/shield, cracks)
func _draw_statue(x: float, y: float, st: Dictionary, hp: int, max_hp: int, is_p0: bool) -> void:
	var col: Color = st["color"] if is_p0 else Color(0.90, 0.24, 0.24).lerp(st["color"], 0.25)
	var accent: Color = st["accent"]; var sid: int = int(st.get("id", 0))
	var ratio: float = clampf(float(hp) / float(max(1, max_hp)), 0.0, 1.0)
	draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.28)); draw_circle(Vector2.ZERO, 58.0, Color(0, 0, 0, 0.36)); draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(x - 54, y - 14, 108, 14), Color(0.20, 0.23, 0.30))
	draw_rect(Rect2(x - 42, y - 30, 84, 16), Color(0.32, 0.36, 0.44))
	# Flowing stone cape
	draw_colored_polygon(PackedVector2Array([Vector2(x - 28, y - 142), Vector2(x + 28, y - 142), Vector2(x + 42, y - 30), Vector2(x - 40, y - 30)]), col.darkened(0.45))
	# Sculpted torso with light/shadow faces
	draw_colored_polygon(PackedVector2Array([Vector2(x - 30, y - 142), Vector2(x + 30, y - 142), Vector2(x + 22, y - 30), Vector2(x - 22, y - 30)]), col)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 30, y - 142), Vector2(x, y - 142), Vector2(x, y - 30), Vector2(x - 22, y - 30)]), col.lightened(0.22))
	draw_circle(Vector2(x - 32, y - 134), 14.0, col.lightened(0.25))
	draw_circle(Vector2(x + 32, y - 134), 14.0, col.darkened(0.15))
	draw_line(Vector2(x, y - 132), Vector2(x, y - 34), accent, 4.5)
	var sdir: float = 1.0 if is_p0 else -1.0
	if sid == 0:
		draw_line(Vector2(x + 40 * sdir, y - 34), Vector2(x + 40 * sdir, y - 196), Color(0.92, 0.96, 1.0), 6.5)
		draw_line(Vector2(x + 24 * sdir, y - 62), Vector2(x + 56 * sdir, y - 62), accent, 5.5)
	elif sid == 1:
		draw_line(Vector2(x + 42 * sdir, y - 34), Vector2(x + 42 * sdir, y - 140), accent, 5.5)
		draw_circle(Vector2(x + 42 * sdir, y - 144), 16.0, accent); draw_circle(Vector2(x + 42 * sdir, y - 144), 8.0, Color(1, 0.98, 0.8))
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 118), Vector2(x + 26, y - 104), Vector2(x + 20, y - 66), Vector2(x, y - 48), Vector2(x - 20, y - 66), Vector2(x - 26, y - 104)]), accent)
	draw_circle(Vector2(x, y - 168), 25, col.lightened(0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 22, y - 184), Vector2(x - 12, y - 210), Vector2(x, y - 192), Vector2(x + 12, y - 210), Vector2(x + 22, y - 184)]), accent)
	if ratio < 0.7: draw_line(Vector2(x - 12, y - 118), Vector2(x + 2, y - 82), Color(0.08, 0.08, 0.12), 2.5)
	if ratio < 0.4:
		draw_line(Vector2(x + 12, y - 96), Vector2(x - 6, y - 54), Color(0.08, 0.08, 0.12), 3.0)
		draw_line(Vector2(x - 16, y - 62), Vector2(x + 8, y - 36), Color(0.08, 0.08, 0.12), 2.5)
	var bw: float = 118.0; var bh: float = 12.0; var bx: float = x - bw * 0.5; var by: float = y - 234.0
	draw_rect(Rect2(bx, by, bw, bh), Color(0.06, 0.07, 0.10, 0.92))
	draw_rect(Rect2(bx + 2, by + 2, (bw - 4) * ratio, bh - 4), Color(0.18, 0.90, 0.40) if is_p0 else Color(0.96, 0.28, 0.28))
