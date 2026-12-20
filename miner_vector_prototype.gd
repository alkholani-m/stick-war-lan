extends Node2D

# Standalone Stick War: Legacy Vector Miner Prototype (100% pure code vector shapes!)
# Replaces static PNG parts with smooth tapered polygons, rounded joints, IK-style leg bending,
# wide athletic stride, real curving shoulder straps, and a heavy dragging gold sack.

const UNIT_DATA: Dictionary = {
	"miner":    {"cost": 150,  "hp": 70,  "damage": 5,  "speed": 48.0,  "range": 38.0,  "cooldown": 1.10, "pop": 1, "scale": 1.0,  "row": "mine",  "train_time": 2.8},
	"sword":    {"cost": 125,  "hp": 115, "damage": 18, "speed": 74.0,  "range": 44.0,  "cooldown": 0.78, "pop": 1, "scale": 1.02, "row": "mid",   "train_time": 2.5},
	"archer":   {"cost": 300,  "hp": 75,  "damage": 16, "speed": 60.0,  "range": 365.0, "cooldown": 1.35, "pop": 1, "scale": 1.00, "row": "back",  "train_time": 3.5},
	"spear":    {"cost": 500,  "hp": 265, "damage": 28, "speed": 52.0,  "range": 54.0,  "cooldown": 1.12, "pop": 2, "scale": 1.14, "row": "front", "train_time": 5.0},
	"magikill": {"cost": 1200, "hp": 135, "damage": 32, "speed": 44.0,  "range": 310.0, "cooldown": 2.6,  "pop": 3, "scale": 1.10, "row": "back",  "train_time": 7.5},
	"giant":    {"cost": 1500, "hp": 800, "damage": 66, "speed": 36.0,  "range": 70.0,  "cooldown": 1.85, "pop": 4, "scale": 1.78, "row": "front", "train_time": 9.0},
	"minion":   {"cost": 0,    "hp": 55,  "damage": 12, "speed": 68.0,  "range": 36.0,  "cooldown": 0.95, "pop": 0, "scale": 0.74, "row": "front", "train_time": 0.5},
}

var team: int = 0
var unit_type: String = "miner"
var is_leader: bool = false
var is_player_controlled: bool = false
var facing_dir: float = 1.0

var max_hp: int = 70
var hp: int = 70
var damage: int = 5
var speed: float = 48.0
var attack_range: float = 38.0
var attack_cooldown: float = 1.10
var pop_cost: int = 1
var unit_scale: float = 1.0
var row_role: String = "mine"

var weapon_lvl: int = 0
var armor_lvl: int = 0
var miner_lvl: int = 0

var attack_timer: float = 0.0
var summon_timer: float = 4.5
var summon_cooldown: float = 7.5
var anim_time: float = 0.0
var swing_timer: float = 0.0
var hit_flash: float = 0.0
var knockback_vx: float = 0.0
var battlefield: Node2D = null

var is_dying: bool = false
var death_timer: float = 5.0
var squad_sub_row: int = 0

var lane_y: float = 498.0
var slot_offset_x: float = 0.0
var is_moving: bool = false
var _dust_timer: float = 0.0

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

# Smoothed kinematics for fluid Stick War motion
var _cycle: float = 0.0
var _smooth_lean: float = 0.0
var _smooth_swing: float = 0.0

func setup(p_team: int, p_type: String, p_bf: Node2D, p_lane_y: float = 498.0, p_slot_x: float = 0.0, p_upgrades: Dictionary = {}, p_leader: bool = false) -> void:
	team = p_team; unit_type = p_type; battlefield = p_bf; lane_y = p_lane_y; slot_offset_x = p_slot_x; is_leader = p_leader
	facing_dir = 1.0 if team == 0 else -1.0
	weapon_lvl = int(p_upgrades.get("weapon", 0)); armor_lvl = int(p_upgrades.get("armor", 0)); miner_lvl = int(p_upgrades.get("miner", 0))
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
		queue_redraw(); return

	attack_timer = maxf(0.0, attack_timer - delta)
	swing_timer = maxf(0.0, swing_timer - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	is_moving = false

	if absf(knockback_vx) > 2.0:
		position.x = clampf(position.x + knockback_vx * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		knockback_vx = lerpf(knockback_vx, 0.0, delta * 9.0)

	if is_player_controlled:
		visible = true; is_inside_fort = false; is_garrisoned = false
		_process_direct_control(delta)
	else:
		var cmd: String = battlefield.get_army_command(team)
		if cmd == "garrison":
			_process_garrison(delta)
			visible = not is_inside_fort
		else:
			if is_inside_fort or is_garrisoned:
				is_inside_fort = false; is_garrisoned = false; _garrison_stage = 0; visible = true; position.x = _door_x
			_process_miner(delta)

	# Smooth walk cycle speed matches actual hauling weight
	var cycle_spd: float = (6.8 if carried_gold == 0 else 5.2) if is_moving else 0.0
	_cycle += delta * cycle_spd
	var target_lean: float = 0.0
	if mining_state == "mining" and not is_moving:
		target_lean = 0.28 + sin(anim_time * 9.0) * 0.14
	elif carried_gold > 0 and is_moving:
		target_lean = 0.36 # Heavy forward lean pulling full gold sack!
	elif is_moving:
		target_lean = 0.18
	_smooth_lean = lerpf(_smooth_lean, target_lean, clampf(delta * 10.0, 0.0, 1.0))

	var target_swing: float = (0.5 + 0.5 * sin(anim_time * 9.0)) if mining_state == "mining" else 0.0
	_smooth_swing = lerpf(_smooth_swing, target_swing, clampf(delta * 14.0, 0.0, 1.0))

	if is_moving:
		_dust_timer -= delta
		if _dust_timer <= 0.0: _dust_timer = 0.42; battlefield.spawn_dust(position + Vector2(0, 1))
	if visible: queue_redraw()

func _process_direct_control(delta: float) -> void:
	var mv_x: float = battlefield.direct_move_x
	var mv_y: float = battlefield.direct_move_y
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv_x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv_x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv_y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv_y -= 1.0
	var move_spd: float = speed * (0.68 if carried_gold > 0 else 1.15)
	if absf(mv_x) > 0.08:
		position.x = clampf(position.x + mv_x * move_spd * delta, 35.0, battlefield.WORLD_WIDTH - 35.0)
		facing_dir = 1.0 if mv_x > 0.0 else -1.0; is_moving = true
	if absf(mv_y) > 0.08:
		position.y = clampf(position.y + mv_y * move_spd * 0.55 * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
		is_moving = true
	if battlefield.direct_mine_held and attack_timer <= 0.0:
		attack_timer = 0.60; swing_timer = 0.28
		carried_gold += 25 + miner_lvl * 10
		battlefield.play_sfx_at("mine", position.x)
		battlefield.spawn_spark(position + Vector2(facing_dir * 20.0, -22.0), Color(1.0, 0.88, 0.25), 4)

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
		if fmod(anim_time, 0.70) < 0.04:
			battlefield.play_sfx_at("mine", position.x)
			battlefield.spawn_spark(position + Vector2(facing_dir * 22.0, -18.0), Color(1.0, 0.86, 0.22), 3)
		if mining_timer <= 0.0: carried_gold = 70 + miner_lvl * 25; mining_state = "returning"
	elif mining_state == "returning":
		if absf(position.x - home_x) <= 32.0:
			if battlefield.is_authority():
				battlefield.add_gold(team, carried_gold)
				battlefield.spawn_float_text(Vector2(home_x, 420.0), "+%d" % carried_gold, Color(0.98, 0.86, 0.24))
				battlefield.play_sfx_at("coin", home_x)
			carried_gold = 0; target_mine = battlefield.get_random_mine_pos(team); mining_state = "to_mine"
		else: _move_towards(home_x, lane_y, delta)

func _move_towards(tx: float, ty: float, delta: float) -> void:
	var dx: float = tx - position.x; var dy: float = ty - position.y
	var move_spd: float = speed * (0.65 if carried_gold > 0 else 1.0)
	if absf(dx) > 4.0:
		facing_dir = 1.0 if dx > 0.0 else -1.0
		position.x = clampf(position.x + signf(dx) * move_spd * delta, 35.0, battlefield.WORLD_WIDTH - 35.0); is_moving = true
	if absf(dy) > 2.0:
		position.y = clampf(position.y + signf(dy) * move_spd * 0.45 * delta, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y); is_moving = true

func take_damage(amount: int) -> void:
	if is_inside_fort or is_dying: return
	hp -= amount; hit_flash = 0.12
	battlefield.spawn_float_text(position + Vector2(randf_range(-8, 8), -66), "-%d" % amount, Color(1.0, 0.42, 0.42))
	if hp <= 0:
		is_dying = true; death_timer = 5.0
		if is_player_controlled: battlefield.release_direct_control()
		battlefield.spawn_blood(position); battlefield.spawn_dust(position); battlefield.on_unit_died(self)

# --- PURE VECTOR HELPERS ---
func _draw_tapered_limb(a: Vector2, mid: Vector2, b: Vector2, fill: Color, out_col: Color, w1: float, w2: float, w3: float) -> void:
	# Rounded vector limb with bold outline and smooth knee/elbow joint
	draw_line(a, mid, out_col, w1 + 3.0)
	draw_circle(mid, (w2 + 3.0) * 0.5, out_col)
	draw_line(mid, b, out_col, w2 + 3.0)
	draw_circle(b, (w3 + 2.5) * 0.5, out_col)

	draw_line(a, mid, fill, w1)
	draw_circle(mid, w2 * 0.5, fill)
	draw_line(mid, b, fill, w2)
	draw_circle(b, w3 * 0.5, fill)

func _draw_vector_pickaxe(hand: Vector2, angle: float, s: float, out_col: Color) -> void:
	draw_set_transform(hand, angle, Vector2.ONE)
	# Curved wooden shaft
	var wood: Color = Color(0.54, 0.34, 0.16)
	draw_line(Vector2(-8 * s, 0), Vector2(26 * s, 0), out_col, 6.2 * s)
	draw_line(Vector2(-8 * s, 0), Vector2(26 * s, 0), wood, 3.6 * s)
	# Curved forged steel / gold pickaxe head
	var head_col: Color = Color(0.76, 0.80, 0.86) if miner_lvl < 2 else Color(0.98, 0.80, 0.22)
	var head_pts: PackedVector2Array = PackedVector2Array([
		Vector2(20 * s, -2 * s),
		Vector2(28 * s, -15 * s),
		Vector2(31 * s, -12 * s),
		Vector2(25 * s, 0),
		Vector2(31 * s, 12 * s),
		Vector2(28 * s, 15 * s),
		Vector2(20 * s, 2 * s),
	])
	draw_colored_polygon(head_pts, head_col)
	draw_polyline(head_pts, out_col, 1.9 * s, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_vector_gold_sack(sack_pos: Vector2, s: float, out_col: Color) -> void:
	var has_gold: bool = (carried_gold > 0)
	var bag_col: Color = Color(0.62, 0.44, 0.24) if not has_gold else Color(0.94, 0.78, 0.18)
	var bag_shade: Color = Color(0.42, 0.28, 0.14) if not has_gold else Color(0.74, 0.56, 0.08)
	# Plump organic bulging sack shape
	var pts: PackedVector2Array = PackedVector2Array([
		sack_pos + Vector2(-14 * s, 6 * s),
		sack_pos + Vector2(-18 * s, -4 * s),
		sack_pos + Vector2(-12 * s, -13 * s),
		sack_pos + Vector2(2 * s, -14 * s),
		sack_pos + Vector2(12 * s, -6 * s),
		sack_pos + Vector2(14 * s, 6 * s),
		sack_pos + Vector2(0, 10 * s),
	])
	draw_colored_polygon(pts, bag_col)
	# Lower shadow fold
	draw_colored_polygon(PackedVector2Array([pts[0], pts[6], pts[5], sack_pos + Vector2(10 * s, 0), sack_pos + Vector2(-8 * s, 1 * s)]), bag_shade)
	if has_gold:
		# Glowing gold ore facets peeking out the top of the sack
		draw_colored_polygon(PackedVector2Array([
			sack_pos + Vector2(-9 * s, -11 * s),
			sack_pos + Vector2(-3 * s, -19 * s),
			sack_pos + Vector2(3 * s, -12 * s),
		]), Color(1.0, 0.94, 0.42))
		draw_colored_polygon(PackedVector2Array([
			sack_pos + Vector2(1 * s, -12 * s),
			sack_pos + Vector2(8 * s, -17 * s),
			sack_pos + Vector2(10 * s, -9 * s),
		]), Color(1.0, 0.86, 0.24))
	draw_polyline(pts, out_col, 2.0 * s, true)

func _draw() -> void:
	var dir: float = facing_dir
	var s: float = unit_scale
	var fill: Color = Color.WHITE if hit_flash > 0.0 else (Color(0.11, 0.12, 0.15) if team == 0 else Color(0.42, 0.08, 0.09))
	var back: Color = Color.WHITE if hit_flash > 0.0 else (Color(0.06, 0.07, 0.09) if team == 0 else Color(0.28, 0.04, 0.05))
	var out_col: Color = Color(0.03, 0.03, 0.04)
	var team_col: Color = Color(0.18, 0.58, 0.98) if team == 0 else Color(0.95, 0.24, 0.24)

	if is_dying:
		var fp: float = clampf((5.0 - death_timer) / 0.35, 0.0, 1.0)
		draw_set_transform(Vector2(0, -6 * s), -dir * fp * 1.48, Vector2.ONE)

	# Ground contact shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.30))
	draw_circle(Vector2.ZERO, 14 * s, Color(0, 0, 0, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Athletic Stick War: Legacy Miner Proportions (tall, slim, curved knees & wide dynamic stride!)
	var wp: float = sin(_cycle) if is_moving else 0.0
	var wp_lift: float = maxf(0.0, cos(_cycle)) if is_moving else 0.0
	var wp_lift2: float = maxf(0.0, -cos(_cycle)) if is_moving else 0.0
	var bob: float = absf(wp) * 3.8 * s if is_moving else sin(anim_time * 2.5) * 0.9 * s

	var hip: Vector2 = Vector2(0, -27.0 * s - bob)
	var lean_x: float = sin(_smooth_lean) * 18.0 * dir * s
	var sh: Vector2 = hip + Vector2(lean_x, -21.0 * s)

	# 1. Back leg (wide stride + high lifted knee!)
	var b_foot: Vector2 = Vector2(-wp * 16.0 * dir * s, -wp_lift2 * 6.5 * s)
	var b_knee: Vector2 = (hip + b_foot) * 0.5 + Vector2(6.5 * dir * s, -3.5 * s)
	_draw_tapered_limb(hip, b_knee, b_foot, back, out_col, 5.2 * s, 4.2 * s, 3.8 * s)

	# 2. Front leg (wide stride + bent knee!)
	var f_foot: Vector2 = Vector2(wp * 16.0 * dir * s, -wp_lift * 6.5 * s)
	var f_knee: Vector2 = (hip + f_foot) * 0.5 + Vector2(6.5 * dir * s, -3.5 * s)
	_draw_tapered_limb(hip, f_knee, f_foot, fill, out_col, 5.4 * s, 4.4 * s, 4.0 * s)

	# 3. Dragging leather sack behind miner with taut leather harness straps
	var sack_dist: float = 28.0 if carried_gold > 0 else 21.0
	var sack_pos: Vector2 = Vector2(-sack_dist * dir * s, -8.5 * s + absf(wp) * 2.5 * s)
	draw_line(sh + Vector2(-2 * dir * s, 2 * s), sack_pos + Vector2(6 * dir * s, -6 * s), out_col, 3.6 * s)
	draw_line(sh + Vector2(-2 * dir * s, 2 * s), sack_pos + Vector2(6 * dir * s, -6 * s), Color(0.46, 0.28, 0.12), 1.8 * s)
	_draw_vector_gold_sack(sack_pos, s, out_col)

	# 4. Curved, slim, strong vector torso
	draw_line(hip, sh, out_col, 8.2 * s)
	draw_line(hip, sh, fill, 5.6 * s)
	# Belt accent
	draw_line(hip + Vector2(-3.5 * s, -1.5 * s), hip + Vector2(3.5 * s, -1.5 * s), team_col, 2.8 * s)

	# 5. Head + angled vector miner helmet + glowing headlamp beam
	var head: Vector2 = sh + Vector2(2.2 * dir * s, -9.2 * s)
	draw_circle(head, 8.4 * s, fill)
	draw_arc(head, 8.4 * s, 0, TAU, 18, out_col, 2.2 * s)
	# Fierce angled eyes
	draw_line(head + Vector2(2.0 * dir * s, -1.5 * s), head + Vector2(5.4 * dir * s, -0.4 * s), Color.WHITE if team == 0 else Color(1.0, 0.5, 0.5), 1.8 * s)

	# Vector mining helmet dome
	var h_col: Color = Color(0.86, 0.68, 0.16) if miner_lvl < 2 else Color(0.98, 0.84, 0.24)
	draw_arc(head + Vector2(0, -1.8 * s), 9.0 * s, PI, TAU, 16, h_col, 5.5 * s)
	draw_arc(head + Vector2(0, -1.8 * s), 11.2 * s, PI, TAU, 16, out_col, 1.8 * s)
	# Headlamp
	var lamp_pos: Vector2 = head + Vector2(7.6 * dir * s, -6.5 * s)
	draw_circle(lamp_pos, 3.0 * s, Color(1.0, 0.96, 0.62))
	draw_colored_polygon(PackedVector2Array([
		lamp_pos,
		lamp_pos + Vector2(24 * dir * s, -6 * s),
		lamp_pos + Vector2(24 * dir * s, 10 * s),
	]), Color(1.0, 0.96, 0.55, 0.14))

	# 6. Front arm holding curved vector pickaxe — smooth pendulum while walking OR overhead chop while mining!
	var arm_ang: float = 0.0
	var pick_ang: float = 0.0
	if mining_state == "mining":
		arm_ang = lerpf(-1.25, 0.65, _smooth_swing)
		pick_ang = (arm_ang - 0.35) * dir
	else:
		arm_ang = 1.57 - wp * 0.65 # Lower semicircle pendulum swing!
		pick_ang = (arm_ang - 0.50) * dir

	var elbow: Vector2 = sh + Vector2(cos(arm_ang) * 10.5 * dir * s, sin(arm_ang) * 10.5 * s)
	var hand: Vector2 = sh + Vector2(cos(arm_ang) * 20.0 * dir * s, sin(arm_ang) * 20.0 * s)
	_draw_tapered_limb(sh, elbow, hand, fill, out_col, 4.6 * s, 3.8 * s, 3.4 * s)
	_draw_vector_pickaxe(hand, pick_ang, s, out_col)

	if is_dying:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_dying and hp < max_hp:
		var bw: float = 34.0 * s; var bh: float = 4.5; var by: float = -76.0 * s - bob
		draw_rect(Rect2(-bw * 0.5, by, bw, bh), Color(0.08, 0.08, 0.12, 0.88))
		draw_rect(Rect2(-bw * 0.5, by, bw * clampf(float(hp) / float(max_hp), 0.0, 1.0), bh), Color(0.18, 0.90, 0.40) if team == 0 else Color(0.96, 0.28, 0.28))
