class_name MinerRig
extends RefCounted

const CFG: Dictionary = {
	"leg_len": 31.5,
	"torso_len": 33.5,
	"arm_len": 20.0,
	"head_r": 12.2,
	"thick": 1.05,
	"bag_size": 1.15,
	"bag_gap": 26.0,
	"ore_dist": 74.0,
	"mine_speed": 0.83,
	"pick_scale": 0.88,
	"draw_scale": 0.74,
	"show_eyes": false
}

static func _get_part_col(part_key: String, team: int, base_black: Color, fallback: Color = Color.TRANSPARENT) -> Color:
	if team != 0:
		return fallback if fallback.a > 0.01 else Color(0.55, 0.10, 0.10)
	var lvl: int = Net.get_part_level(part_key)
	if lvl <= 0:
		return base_black
	return Net.get_tier_tint(lvl)

static func _end_pt(start: Vector2, angle: float, length: float) -> Vector2:
	return start + Vector2(sin(angle) * length, cos(angle) * length)

static func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * p0 + 2.0 * u * t * p1 + t * t * p2

static func _draw_limb_t(ci: CanvasItem, xf: Transform2D, a: Vector2, b: Vector2, c: Vector2, w1: float, w2: float, sc: float, col: Color) -> void:
	var pa: Vector2 = xf * a
	var pb: Vector2 = xf * b
	var pc: Vector2 = xf * c
	var rw1: float = w1 * sc
	var rw2: float = w2 * sc
	ci.draw_line(pa, pb, col, rw1, true)
	ci.draw_circle(pa, rw1 * 0.5, col)
	ci.draw_circle(pb, rw1 * 0.5, col)
	ci.draw_line(pb, pc, col, rw2, true)
	ci.draw_circle(pb, rw2 * 0.5, col)
	ci.draw_circle(pc, rw2 * 0.5, col)

static func _draw_foot_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, foot_angle: float, col: Color) -> void:
	var fxf := xf * Transform2D(foot_angle, pos + Vector2(2.0, 1.0))
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = float(i) / 12.0 * TAU
		pts.append(fxf * Vector2(2.5 + cos(a) * 7.2, sin(a) * 3.8))
	ci.draw_colored_polygon(pts, col)

static func _draw_static_bag_and_rope(ci: CanvasItem, u: Node2D, sc: float, back_world: Vector2, is_full: bool, is_dragging: bool) -> void:
	var bag_size: float = float(CFG["bag_size"])
	var bag_gap: float = float(CFG["bag_gap"])
	var bag_sc: float = sc * bag_size * (1.18 if is_full else 1.06)
	var bx: float = -u.facing_dir * (bag_gap + 22.0 * bag_size) * sc

	var rope_start := Vector2(bx + u.facing_dir * 14.0 * bag_sc, -38.0 * bag_sc)
	var mid := (rope_start + back_world) * 0.5
	var sag: float = (3.0 if is_dragging else 14.0) * sc
	mid.y += sag
	var rope_pts := PackedVector2Array()
	for i in range(9):
		rope_pts.append(_quad_bezier(rope_start, mid, back_world, float(i) / 8.0))
	var bag_lvl: int = Net.get_part_level("miner_bag") if u.team == 0 else 0
	var rope_col := Color(0.08, 0.08, 0.10) if bag_lvl <= 0 else Net.get_tier_tint(bag_lvl).darkened(0.35)
	ci.draw_polyline(rope_pts, rope_col, 2.4 * (sc / 0.74), true)

	var shadow_pts := PackedVector2Array()
	for i in range(14):
		var a: float = float(i) / 14.0 * TAU
		shadow_pts.append(Vector2(bx + cos(a) * 24.0 * bag_sc, 2.0 + sin(a) * 5.5 * bag_sc))
	ci.draw_colored_polygon(shadow_pts, Color(0.0, 0.0, 0.0, 0.40))

	var bxf := Transform2D(0.0, Vector2(bx, 0.0)).scaled_local(Vector2(u.facing_dir * bag_sc, bag_sc))
	var bag_col := _get_part_col("miner_bag", u.team, Color(0.03, 0.04, 0.06), Color(0.55, 0.10, 0.10))

	var loop_pts := PackedVector2Array()
	for i in range(7):
		loop_pts.append(bxf * _quad_bezier(Vector2(14, -42), Vector2(22, -52), Vector2(24, -40), float(i) / 6.0))
	for i in range(7):
		loop_pts.append(bxf * _quad_bezier(Vector2(24, -40), Vector2(22, -32), Vector2(14, -34), float(i) / 6.0))
	ci.draw_polyline(loop_pts, bag_col, 3.0 * bag_sc, true)

	var body := PackedVector2Array()
	var segs: int = 6
	for i in range(segs): body.append(bxf * _quad_bezier(Vector2(14, -42), Vector2(2, -30), Vector2(-18, -28), float(i) / segs))
	for i in range(segs): body.append(bxf * _quad_bezier(Vector2(-18, -28), Vector2(-36, -24), Vector2(-36, -8), float(i) / segs))
	for i in range(segs): body.append(bxf * _quad_bezier(Vector2(-36, -8), Vector2(-34, 2), Vector2(-12, 2), float(i) / segs))
	for i in range(segs): body.append(bxf * _quad_bezier(Vector2(-12, 2), Vector2(10, 2), Vector2(18, -14), float(i) / segs))
	for i in range(segs + 1): body.append(bxf * _quad_bezier(Vector2(18, -14), Vector2(22, -28), Vector2(14, -42), float(i) / segs))
	ci.draw_colored_polygon(body, bag_col)
	ci.draw_polyline(body, Color(0.03, 0.04, 0.06), 1.5 * bag_sc, true)

	if is_full:
		var nuggets: Array = [
			[Vector2(-4, -32), 6.2],
			[Vector2(5, -36), 6.8],
			[Vector2(12, -31), 5.8],
			[Vector2(-12, -29), 5.2],
		]
		for ng in nuggets:
			var gp: Vector2 = bxf * ng[0]
			var gr: float = float(ng[1]) * bag_sc
			ci.draw_circle(gp, gr + 1.2 * bag_sc, Color(0.03, 0.04, 0.06))
			ci.draw_circle(gp, gr, Color(0.98, 0.80, 0.08))

static func _draw_pickaxe_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, angle: float, team: int) -> void:
	var ps: float = float(CFG["pick_scale"])
	var pxf := xf * Transform2D(angle, pos).scaled_local(Vector2(ps, ps))
	var lvl: int = Net.get_part_level("miner_pickaxe") if team == 0 else 0
	var handle_col := Color(0.06, 0.06, 0.08) if lvl <= 0 else Color(0.55, 0.29, 0.12)
	var blade_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl)

	ci.draw_colored_polygon(PackedVector2Array([
		pxf * Vector2(-3.2, -48), pxf * Vector2(3.2, -48),
		pxf * Vector2(3.2, 14), pxf * Vector2(-3.2, 14)
	]), handle_col)

	var blade := PackedVector2Array()
	for i in range(6): blade.append(pxf * _quad_bezier(Vector2(0, -50), Vector2(18, -48), Vector2(34, -22), float(i) / 5.0))
	for i in range(6): blade.append(pxf * _quad_bezier(Vector2(34, -22), Vector2(18, -36), Vector2(4, -38), float(i) / 5.0))
	blade.append(pxf * Vector2(-4, -38))
	for i in range(6): blade.append(pxf * _quad_bezier(Vector2(-4, -38), Vector2(-18, -36), Vector2(-34, -22), float(i) / 5.0))
	for i in range(7): blade.append(pxf * _quad_bezier(Vector2(-34, -22), Vector2(-18, -48), Vector2(0, -50), float(i) / 6.0))
	ci.draw_colored_polygon(blade, blade_col)
	ci.draw_polyline(blade, Color(0.03, 0.04, 0.06), 1.6, true)

	if lvl > 0:
		var glint := PackedVector2Array()
		for i in range(6): glint.append(pxf * _quad_bezier(Vector2(6, -44), Vector2(19, -40), Vector2(30, -26), float(i) / 5.0))
		ci.draw_polyline(glint, blade_col.lightened(0.35), 1.3, true)

	ci.draw_colored_polygon(PackedVector2Array([
		pxf * Vector2(-6.5, -51), pxf * Vector2(6.5, -51),
		pxf * Vector2(6.5, -37), pxf * Vector2(-6.5, -37)
	]), blade_col.darkened(0.25) if lvl > 0 else Color(0.04, 0.04, 0.06))

static func draw_unit(ci: CanvasItem, u: Node2D) -> void:
	var leg_l: float = float(CFG["leg_len"])
	var tor_l: float = float(CFG["torso_len"])
	var arm_l: float = float(CFG["arm_len"])
	var head_r: float = float(CFG["head_r"])
	var th: float = float(CFG["thick"])
	var sc: float = float(CFG["draw_scale"]) * u.unit_scale

	var base_hip_y: float = -(leg_l * 1.92)
	var hip_y: float = base_hip_y
	var root_rot: float = u.knock_rot
	var torso_lean: float = 0.24
	var head_tilt: float = 0.0
	var l_thigh: float = -0.26; var l_knee: float = -0.14; var l_foot_ang: float = 0.0
	var r_thigh: float = 0.26;  var r_knee: float = -0.16; var r_foot_ang: float = 0.0
	var l_upper: float = 0.30;  var l_elbow: float = 0.55
	var r_upper: float = 0.45;  var r_elbow: float = 0.65
	var axe_rot: float = 0.15
	var drop_axe: bool = false
	var drop_prog: float = 0.0

	var is_full_bag: bool = (u.mining_state == "returning" or u.carried_gold > 0)
	var is_dragging: bool = (u.is_moving and (u.mining_state == "to_mine" or u.mining_state == "returning"))

	if u.is_dying:
		var p: float = clampf(u.death_elapsed / 1.45, 0.0, 1.0)
		drop_axe = (p >= 0.20)
		drop_prog = clampf((p - 0.20) / 0.35, 0.0, 1.0)
		if p < 0.50:
			var k: float = p / 0.50
			hip_y = lerpf(base_hip_y, -leg_l * 0.88, k)
			torso_lean = lerpf(0.24, 0.44, k)
			l_thigh = -0.28; l_knee = lerpf(-0.14, -1.65, k)
			r_thigh = 0.82;  r_knee = lerpf(-0.16, -1.45, k)
			r_upper = lerpf(0.45, -0.05, k); r_elbow = 0.20
			l_upper = lerpf(0.30, -0.10, k); l_elbow = 0.20
		else:
			var k: float = clampf((p - 0.50) / 0.36, 0.0, 1.0)
			hip_y = lerpf(-leg_l * 0.88, -6.5, k)
			root_rot = lerpf(0.0, PI * 0.47, k)
			torso_lean = 0.05
			l_thigh = 0.05; l_knee = -0.15
			r_thigh = 0.18; r_knee = -0.12
			r_upper = 0.06; r_elbow = 0.12
			l_upper = 0.04; l_elbow = 0.10
	elif u.mining_state == "mining" and not u.is_moving:
		var m: float = fmod(u._mine_hit_phase, 1.0)
		l_thigh = -0.34; l_knee = -0.22
		r_thigh = 0.36;  r_knee = -0.28
		if m < 0.54:
			var k: float = m / 0.54
			hip_y = lerpf(base_hip_y + 4.0, base_hip_y - 1.0, k)
			torso_lean = lerpf(0.32, -0.22, k)
			head_tilt = lerpf(0.14, -0.14, k)
			r_upper = lerpf(0.65, PI - 0.10, k); r_elbow = lerpf(0.45, 0.18, k)
			l_upper = lerpf(0.50, PI - 0.22, k); l_elbow = lerpf(0.52, 0.25, k)
			axe_rot = lerpf(0.10, -0.95, k)
		elif m < 0.72:
			var k: float = (m - 0.54) / 0.18
			hip_y = lerpf(base_hip_y - 1.0, base_hip_y + 7.0, k)
			torso_lean = lerpf(-0.22, 0.70, k)
			head_tilt = lerpf(-0.14, 0.26, k)
			r_upper = lerpf(PI - 0.10, 1.08, k); r_elbow = lerpf(0.18, 0.16, k)
			l_upper = lerpf(PI - 0.22, 0.90, k); l_elbow = lerpf(0.25, 0.22, k)
			axe_rot = lerpf(-0.95, 0.65, k)
		else:
			var k: float = (m - 0.72) / 0.28
			hip_y = lerpf(base_hip_y + 7.0, base_hip_y + 4.0, k)
			torso_lean = lerpf(0.70, 0.32, k)
			head_tilt = lerpf(0.26, 0.14, k)
			r_upper = lerpf(1.08, 0.65, k); r_elbow = lerpf(0.16, 0.45, k)
			l_upper = lerpf(0.90, 0.50, k); l_elbow = lerpf(0.22, 0.52, k)
			axe_rot = lerpf(0.65, 0.10, k)
	elif u.is_moving:
		var s: float = sin(u.walk_phase * TAU)
		var l_lift: float = maxf(0.0, cos(u.walk_phase * TAU))
		var r_lift: float = maxf(0.0, cos(u.walk_phase * TAU + PI))
		hip_y = base_hip_y - absf(s) * 2.2 + (5.0 if is_full_bag else 3.0)
		torso_lean = (0.58 if is_full_bag else 0.44) + absf(s) * 0.05
		head_tilt = -0.16
		l_thigh = s * 0.50 + l_lift * 0.26; l_knee = -(0.14 + l_lift * 0.72)
		r_thigh = -s * 0.50 + r_lift * 0.26; r_knee = -(0.14 + r_lift * 0.72)
		r_upper = 0.38 - s * 0.22; r_elbow = 0.58
		l_upper = 0.22 + s * 0.22; l_elbow = 0.55
		axe_rot = 0.28
	else:
		var b: float = sin(u.walk_phase * TAU)
		hip_y = base_hip_y + b * 1.1
		torso_lean = 0.24 + b * 0.02

	var body_col: Color = (Color(1.0, 1.0, 1.0) if (u.hit_flash > 0.0 and not u.is_dying) else (Color(0.03, 0.04, 0.06) if u.team == 0 else Color(0.84, 0.16, 0.16)))

	var hip := Vector2(0.0, hip_y)
	var shoulder: Vector2 = _end_pt(hip, PI - torso_lean, tor_l)
	var xf := Transform2D(0.0, Vector2(0.0, -u.z_height)).scaled_local(Vector2(u.facing_dir * sc, sc))
	var back_world: Vector2 = xf * ((hip + shoulder) * 0.55 + Vector2(-2.0, -2.0))

	if not u.is_dying:
		_draw_static_bag_and_rope(ci, u, sc, back_world, is_full_bag, is_dragging)

	if absf(root_rot) > 0.01:
		xf = xf * Transform2D(0.0, hip) * Transform2D(root_rot, Vector2.ZERO) * Transform2D(0.0, -hip)

	var head: Vector2 = _end_pt(shoulder, PI - (torso_lean + head_tilt), 4.2 + head_r * 0.85)
	var l_knee_pt: Vector2 = _end_pt(hip, l_thigh, leg_l)
	var l_foot_pt: Vector2 = _end_pt(l_knee_pt, l_thigh + l_knee, leg_l)
	var r_knee_pt: Vector2 = _end_pt(hip, r_thigh, leg_l)
	var r_foot_pt: Vector2 = _end_pt(r_knee_pt, r_thigh + r_knee, leg_l)
	var l_elbow_pt: Vector2 = _end_pt(shoulder, l_upper, arm_l)
	var l_hand_pt: Vector2 = _end_pt(l_elbow_pt, l_upper + l_elbow, arm_l)
	var r_elbow_pt: Vector2 = _end_pt(shoulder, r_upper, arm_l)
	var r_hand_pt: Vector2 = _end_pt(r_elbow_pt, r_upper + r_elbow, arm_l)

	_draw_limb_t(ci, xf, hip, l_knee_pt, l_foot_pt, 10.0 * th, 8.2 * th, sc, body_col)
	_draw_foot_t(ci, xf, l_foot_pt, l_foot_ang, body_col)
	_draw_limb_t(ci, xf, shoulder, l_elbow_pt, l_hand_pt, 8.2 * th, 6.8 * th, sc, body_col)

	_draw_limb_t(ci, xf, hip, (hip + shoulder) * 0.5, shoulder, 11.4 * th, 12.2 * th, sc, body_col)
	ci.draw_circle(xf * head, head_r * sc, body_col)

	_draw_limb_t(ci, xf, hip, r_knee_pt, r_foot_pt, 10.0 * th, 8.2 * th, sc, body_col)
	_draw_foot_t(ci, xf, r_foot_pt, r_foot_ang, body_col)

	if not drop_axe:
		var axe_ang: float = -(r_upper + r_elbow) + PI * 0.5 + axe_rot
		_draw_pickaxe_t(ci, xf, r_hand_pt, axe_ang, u.team)

	_draw_limb_t(ci, xf, shoulder, r_elbow_pt, r_hand_pt, 8.4 * th, 7.0 * th, sc, body_col)

	if drop_axe:
		var ax_x: float = u.facing_dir * (18.0 + drop_prog * 16.0) * sc
		var ax_y: float = lerpf(-36.0 * sc, -4.0, drop_prog)
		var ax_rot: float = lerpf(0.2, u.facing_dir * 1.5, drop_prog)
		var dxf := Transform2D(0.0, Vector2(ax_x, ax_y)).scaled_local(Vector2(sc, sc))
		_draw_pickaxe_t(ci, dxf, Vector2.ZERO, ax_rot, u.team)
