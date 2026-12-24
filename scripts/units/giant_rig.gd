class_name GiantRig
extends RefCounted

const CFG: Dictionary = {
	"mask": "iron",
	"weapon": "iron_club",
	"leg_len": 84.0,
	"torso_len": 96.0,
	"arm_len": 55.0,
	"head_r": 32.0,
	"thick": 1.85,
	"club_len": 172.0,
	"corpse_len": 1.4,
	"corpse_thick": 1.2,
	"corpse_head": 20.0,
	"draw_scale": 0.56
}

static func _end_pt(start: Vector2, angle: float, length: float) -> Vector2:
	return start + Vector2(sin(angle) * length, cos(angle) * length)

static func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 2.0)

static func _ease_in_out(k: float) -> float:
	return 2.0 * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 2.0) * 0.5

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

static func _draw_foot_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = float(i) / 12.0 * TAU
		pts.append(xf * (pos + Vector2(10.0 + cos(a) * 24.0, 3.0 + sin(a) * 11.5)))
	ci.draw_colored_polygon(pts, col)

static func _draw_iron_helmet_t(ci: CanvasItem, xf: Transform2D, head: Vector2, r: float, lean: float, team: int, sc: float) -> void:
	var hxf := xf * Transform2D(lean * 0.24, head)
	var outline := Color(0.04, 0.04, 0.06)
	var lvl: int = Net.get_part_level("giant_helm") if team == 0 else 0
	var helm_col := Color(0.05, 0.05, 0.07) if lvl <= 0 else Net.get_tier_tint(lvl)

	var dome := PackedVector2Array()
	for i in range(16):
		var a: float = lerpf(PI * 0.68, PI * 2.15, float(i) / 15.0)
		dome.append(hxf * Vector2(cos(a) * (r + 4.5), -1.0 + sin(a) * (r + 4.5)))
	dome.append(hxf * Vector2(r + 6.5, r * 0.68))
	dome.append(hxf * Vector2(-r * 0.55, r * 0.88))
	ci.draw_colored_polygon(dome, helm_col)
	var d_loop := dome.duplicate(); d_loop.append(dome[0])
	ci.draw_polyline(d_loop, outline, 3.0 * sc, true)

	var visor := PackedVector2Array([hxf * Vector2(6.0, -6.0), hxf * Vector2(25.0, -6.0), hxf * Vector2(25.0, 0.4), hxf * Vector2(6.0, 0.4)])
	ci.draw_colored_polygon(visor, Color(0.98, 0.75, 0.14))
	var v_loop := visor.duplicate(); v_loop.append(visor[0])
	ci.draw_polyline(v_loop, outline, 2.2 * sc, true)

	if lvl > 0:
		for bpos in [Vector2(-10.0, 12.0), Vector2(-2.0, 16.0), Vector2(8.0, 17.0)]:
			ci.draw_circle(hxf * bpos, 2.2 * sc, helm_col.lightened(0.40))

static func _draw_iron_club_t(ci: CanvasItem, xf: Transform2D, hand_pos: Vector2, angle: float, length: float, team: int, sc: float) -> void:
	var cxf := xf * Transform2D(angle, hand_pos)
	var outline := Color(0.04, 0.04, 0.06)
	var lvl: int = Net.get_part_level("giant_club") if team == 0 else 0
	var club_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl)
	var trim_col := Color(0.08, 0.08, 0.10) if lvl <= 0 else club_col.lightened(0.35)

	var body := PackedVector2Array([
		cxf * Vector2(-7.0, 26.0), cxf * Vector2(7.0, 26.0),
		cxf * Vector2(13.0, -length * 0.35), cxf * Vector2(26.0, -length * 0.82),
		cxf * Vector2(12.0, -length - 5.0), cxf * Vector2(0.0, -length - 8.0),
		cxf * Vector2(-12.0, -length - 5.0), cxf * Vector2(-26.0, -length * 0.82),
		cxf * Vector2(-13.0, -length * 0.35)
	])
	ci.draw_colored_polygon(body, club_col)
	var b_loop := body.duplicate(); b_loop.append(body[0])
	ci.draw_polyline(b_loop, outline, 2.8 * sc, true)

	if lvl > 0:
		ci.draw_line(cxf * Vector2(-14.0, -length * 0.38), cxf * Vector2(14.0, -length * 0.38), trim_col, 3.2 * sc, true)
		ci.draw_line(cxf * Vector2(-21.0, -length * 0.65), cxf * Vector2(21.0, -length * 0.65), trim_col, 3.2 * sc, true)

	var spikes: Array = [
		[Vector2(-19.0, -length * 0.45), Vector2(-34.0, -length * 0.48), Vector2(-17.0, -length * 0.56)],
		[Vector2(19.0, -length * 0.52),  Vector2(34.0, -length * 0.56),  Vector2(20.0, -length * 0.64)],
		[Vector2(-22.0, -length * 0.72), Vector2(-39.0, -length * 0.76), Vector2(-22.0, -length * 0.82)],
		[Vector2(22.0, -length * 0.75),  Vector2(39.0, -length * 0.78),  Vector2(24.0, -length * 0.85)],
		[Vector2(-7.0, -length * 0.90),  Vector2(0.0, -length * 1.05),   Vector2(8.0, -length * 0.90)]
	]
	for sp in spikes:
		var sp_pts := PackedVector2Array([cxf * sp[0], cxf * sp[1], cxf * sp[2]])
		ci.draw_colored_polygon(sp_pts, trim_col)
		var sl := sp_pts.duplicate(); sl.append(sp_pts[0])
		ci.draw_polyline(sl, outline, 2.0 * sc, true)

static func _draw_corpse_t(ci: CanvasItem, xf: Transform2D, hand_pt: Vector2, is_slamming: bool, slam_dir_angle: float, sc: float) -> void:
	var c_len: float = float(CFG["corpse_len"])
	var c_th: float = float(CFG["corpse_thick"])
	var c_head: float = float(CFG["corpse_head"])
	var col := Color(0.05, 0.05, 0.07)
	var outline := Color(0.02, 0.02, 0.03)
	var p0: Vector2 = hand_pt; var p1: Vector2; var p2: Vector2; var p3: Vector2; var p4: Vector2
	if is_slamming:
		var seg_dir := Vector2(sin(slam_dir_angle), cos(slam_dir_angle))
		var perp := Vector2(-seg_dir.y, seg_dir.x)
		p1 = p0 + seg_dir * (34.0 * c_len) + perp * (4.0 * c_len)
		p2 = p1 + seg_dir * (34.0 * c_len) + perp * (6.0 * c_len)
		p3 = p2 + seg_dir * (44.0 * c_len) + perp * (4.0 * c_len)
		p4 = p3 + seg_dir * (30.0 * c_len)
	else:
		var floor_y: float = -(c_th * 5.0)
		p1 = Vector2(p0.x - 34.0 * c_len * 0.85, lerpf(p0.y, floor_y, 0.45))
		p2 = Vector2(p1.x - 34.0 * c_len * 0.95, lerpf(p1.y, floor_y, 0.85))
		p3 = Vector2(p2.x - 44.0 * c_len, floor_y)
		p4 = Vector2(p3.x - 30.0 * c_len, floor_y - 2.0)
	ci.draw_line(xf * p0, xf * p1, col, 14.0 * c_th * sc, true)
	ci.draw_line(xf * p1, xf * p2, col, 16.0 * c_th * sc, true)
	ci.draw_line(xf * p2, xf * p3, col, 20.0 * c_th * sc, true)
	ci.draw_circle(xf * p4, c_head * sc, col)
	ci.draw_arc(xf * p4, c_head * sc, 0.0, TAU, 18, outline, 2.4 * sc, true)

static func draw_unit(ci: CanvasItem, u: Node2D) -> void:
	var leg_l: float = float(CFG["leg_len"])
	var tor_l: float = float(CFG["torso_len"])
	var arm_l: float = float(CFG["arm_len"])
	var head_r: float = float(CFG["head_r"])
	var th: float = float(CFG["thick"])
	var club_len: float = float(CFG["club_len"])
	var sc: float = float(CFG["draw_scale"]) * (u.unit_scale / 1.78)

	var breath: float = sin(u.anim_time * 2.0)
	var torso_lean: float = 0.40 + breath * 0.03
	var breath_lift_y: float = -breath * 2.4
	var l_thigh: float = -0.22; var l_knee: float = -0.10
	var r_thigh: float = 0.24;  var r_knee: float = -0.10
	var r_upper: float = 0.46;  var r_elbow: float = 1.15
	var l_upper: float = -0.48; var l_elbow: float = 0.20
	var club_angle: float = -0.95
	var root_rot: float = u.knock_rot
	var drop_club: bool = false
	var is_slamming_corpse: bool = false
	var corpse_slam_angle: float = -PI * 0.5

	if u.is_dying:
		var p: float = clampf(u.death_elapsed / 1.65, 0.0, 1.0)
		breath_lift_y = 0.0; drop_club = (p >= 0.22); root_rot = _ease_out(p) * PI * 0.47
	elif u.swing_timer > 0.0:
		var p: float = clampf(u._atk_elapsed / maxf(0.1, u._atk_duration), 0.0, 1.0)
		breath_lift_y = 0.0
		if u._atk_anim_type == "giant_stomp":
			r_upper = 0.55; r_elbow = 1.05; club_angle = -0.85
			if p < 0.48:
				var a: float = _ease_out(p / 0.48); torso_lean = lerpf(0.38, 0.22, a); r_thigh = lerpf(0.24, 0.95, a); r_knee = lerpf(-0.10, -0.85, a)
			else:
				var a: float = (p - 0.48) / 0.52; var stomp: float = a * a
				torso_lean = lerpf(0.22, 0.52, stomp); r_thigh = lerpf(0.95, 0.28, stomp); r_knee = lerpf(-0.85, -0.05, stomp)
		elif u._atk_anim_type == "corpse_slam":
			is_slamming_corpse = true; r_upper = 0.48; r_elbow = 1.15; club_angle = -0.95
			if p < 0.48:
				var a: float = _ease_out(p / 0.48); torso_lean = lerpf(0.40, -0.14, a); l_upper = lerpf(-0.48, -PI, a); l_elbow = lerpf(0.20, 0.14, a); corpse_slam_angle = lerpf(-PI * 0.55, -PI * 0.95, a)
			elif p < 0.78:
				var a: float = (p - 0.48) / 0.30; var slam: float = a * a
				torso_lean = lerpf(-0.14, 0.90, slam); l_upper = lerpf(-PI, -5.73, slam); l_elbow = lerpf(0.14, 0.10, slam); corpse_slam_angle = lerpf(-PI * 0.95, -5.35, slam)
			else:
				var a: float = _ease_in_out((p - 0.78) / 0.22); torso_lean = lerpf(0.90, 0.40, a); l_upper = lerpf(0.55, -0.48, a); l_elbow = lerpf(0.10, 0.20, a); is_slamming_corpse = false
		else:
			if p < 0.48:
				var a: float = _ease_out(p / 0.48); torso_lean = lerpf(0.40, -0.05, a); r_upper = lerpf(0.46, 2.75, a); r_elbow = lerpf(1.15, 0.30, a); club_angle = lerpf(-0.95, -0.15, a)
			else:
				var a: float = (p - 0.48) / 0.52; var slam: float = a * a
				torso_lean = lerpf(-0.05, 0.88, slam); r_upper = lerpf(2.75, 0.48, slam); r_elbow = lerpf(0.30, 0.12, slam); club_angle = lerpf(-0.15, 2.08, slam)
	elif u.is_moving:
		var s: float = sin(u.walk_phase * TAU)
		var l_lift: float = maxf(0.0, cos(u.walk_phase * TAU))
		var r_lift: float = maxf(0.0, cos(u.walk_phase * TAU + PI))
		torso_lean = 0.46 + absf(s) * 0.05; breath_lift_y = 0.0
		l_thigh = s * 0.38 + l_lift * 0.14; l_knee = -(0.12 + l_lift * 0.46)
		r_thigh = -s * 0.38 + r_lift * 0.14; r_knee = -(0.12 + r_lift * 0.46)
		r_upper = 0.48 - s * 0.12; r_elbow = 1.12; club_angle = -0.92
		l_upper = -0.50 + s * 0.16; l_elbow = 0.18

	var tmp_lk: Vector2 = _end_pt(Vector2.ZERO, l_thigh, leg_l); var tmp_lf: Vector2 = _end_pt(tmp_lk, l_thigh + l_knee, leg_l)
	var tmp_rk: Vector2 = _end_pt(Vector2.ZERO, r_thigh, leg_l); var tmp_rf: Vector2 = _end_pt(tmp_rk, r_thigh + r_knee, leg_l)
	var hip_y: float = -(maxf(tmp_lf.y, tmp_rf.y) + 11.0)
	if u.is_dying: hip_y = lerpf(hip_y, -18.0, _ease_out(clampf(u.death_elapsed / 1.65, 0.0, 1.0)))

	var body_col: Color = (Color(1.0, 1.0, 1.0) if (u.hit_flash > 0.0 and not u.is_dying) else (Color(0.02, 0.02, 0.03) if u.team == 0 else Color(0.50, 0.11, 0.11)))
	var xf := Transform2D(0.0, Vector2(0.0, -u.z_height)).scaled_local(Vector2(u.facing_dir * sc, sc))
	var hip := Vector2(0.0, hip_y)
	if absf(root_rot) > 0.01:
		xf = xf * Transform2D(0.0, hip) * Transform2D(root_rot, Vector2.ZERO) * Transform2D(0.0, -hip)

	var shoulder: Vector2 = _end_pt(hip, PI - torso_lean, tor_l); shoulder.y += breath_lift_y
	var head: Vector2 = _end_pt(shoulder, PI - (torso_lean * 0.55), 8.5 + head_r * 0.85)
	var l_knee_pt: Vector2 = _end_pt(hip, l_thigh, leg_l); var l_foot_pt: Vector2 = _end_pt(l_knee_pt, l_thigh + l_knee, leg_l)
	var r_knee_pt: Vector2 = _end_pt(hip, r_thigh, leg_l); var r_foot_pt: Vector2 = _end_pt(r_knee_pt, r_thigh + r_knee, leg_l)
	var l_elbow_pt: Vector2 = _end_pt(shoulder, l_upper, arm_l); var l_hand_pt: Vector2 = _end_pt(l_elbow_pt, l_upper + l_elbow, arm_l)
	var r_elbow_pt: Vector2 = _end_pt(shoulder, r_upper, arm_l); var r_hand_pt: Vector2 = _end_pt(r_elbow_pt, r_upper + r_elbow, arm_l)

	_draw_corpse_t(ci, xf, l_hand_pt, is_slamming_corpse, corpse_slam_angle, sc)
	_draw_limb_t(ci, xf, hip, l_knee_pt, l_foot_pt, 14.5 * th, 12.0 * th, sc, body_col)
	_draw_foot_t(ci, xf, l_foot_pt, body_col)
	_draw_limb_t(ci, xf, hip, (hip + shoulder) * 0.5, shoulder, 17.5 * th, 19.0 * th, sc, body_col)
	_draw_limb_t(ci, xf, shoulder, l_elbow_pt, l_hand_pt, 12.0 * th, 10.2 * th, sc, body_col)
	ci.draw_circle(xf * head, head_r * sc, body_col)
	_draw_iron_helmet_t(ci, xf, head, head_r, torso_lean, u.team, sc)
	_draw_limb_t(ci, xf, hip, r_knee_pt, r_foot_pt, 14.5 * th, 12.0 * th, sc, body_col)
	_draw_foot_t(ci, xf, r_foot_pt, body_col)
	_draw_limb_t(ci, xf, shoulder, r_elbow_pt, r_hand_pt, 12.0 * th, 10.2 * th, sc, body_col)

	if not drop_club:
		_draw_iron_club_t(ci, xf, r_hand_pt, club_angle, club_len, u.team, sc)
	else:
		var dp: float = clampf((clampf(u.death_elapsed / 1.65, 0.0, 1.0) - 0.22) / 0.35, 0.0, 1.0)
		var g: float = dp * dp
		var cx_drop: float = u.facing_dir * (55.0 + dp * 40.0) * sc
		var cy_drop: float = lerpf(-95.0 * sc, -6.0, g)
		_draw_iron_club_t(ci, Transform2D(0.0, Vector2(cx_drop, cy_drop)).scaled_local(Vector2(sc, sc)), Vector2.ZERO, lerpf(-0.5, u.facing_dir * 1.56, g), club_len, u.team, sc)
