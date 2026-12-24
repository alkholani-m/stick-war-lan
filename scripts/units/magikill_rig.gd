class_name MagikillRig
extends RefCounted

const CFG: Dictionary = {
	"leg_len": 28.5,
	"torso_len": 37.5,
	"arm_len": 19.0,
	"head_r": 12.5,
	"thick": 1.1,
	"staff_len": 105.0,
	"max_minions": 4,
	"cooldown_sec": 3.0,
	"draw_scale": 0.78
}

static func _end_pt(start: Vector2, angle: float, length: float) -> Vector2:
	return start + Vector2(sin(angle) * length, cos(angle) * length)

static func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * p0 + 2.0 * u * t * p1 + t * t * p2

static func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 2.0)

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
		pts.append(xf * (pos + Vector2(3.2 + cos(a) * 7.6, 1.0 + sin(a) * 3.8)))
	ci.draw_colored_polygon(pts, col)

static func _draw_wizard_head_t(ci: CanvasItem, xf: Transform2D, head: Vector2, r: float, lean: float, team: int, sc: float) -> void:
	var lvl: int = Net.get_part_level("magikill_hat") if team == 0 else 0
	var hat_base := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl).darkened(0.45)
	var hat_stripe := (Color(0.23, 0.51, 0.96) if team == 0 else Color(0.86, 0.15, 0.15)) if lvl <= 0 else Net.get_tier_tint(lvl)
	var gold_rim := Color(0.06, 0.06, 0.08) if lvl <= 0 else Net.get_tier_tint(lvl).lightened(0.25)
	var outline := Color(0.04, 0.04, 0.06)

	var hxf := xf * Transform2D(lean * 0.40, head)

	var e1 := PackedVector2Array(); var e2 := PackedVector2Array()
	for i in range(10):
		var a: float = float(i) / 10.0 * TAU
		e1.append(hxf * Vector2(3.5 + cos(a) * 2.4, -1.0 + sin(a) * 1.5))
		e2.append(hxf * Vector2(8.2 + cos(a) * 2.0, -1.2 + sin(a) * 1.3))
	ci.draw_colored_polygon(e1, Color(1.0, 0.98, 0.76))
	ci.draw_colored_polygon(e2, Color(1.0, 0.98, 0.76))

	var beard := PackedVector2Array()
	for i in range(5): beard.append(hxf * _quad_bezier(Vector2(2.0, 3.5), Vector2(10.5, 4.5), Vector2(9.0, 13.5), float(i) / 4.0))
	beard.append(hxf * Vector2(5.8, 17.5)); beard.append(hxf * Vector2(3.2, 13.0)); beard.append(hxf * Vector2(0.8, 16.5))
	for i in range(5): beard.append(hxf * _quad_bezier(Vector2(0.8, 16.5), Vector2(-1.0, 10.0), Vector2(2.0, 3.5), float(i) / 4.0))
	ci.draw_colored_polygon(beard, Color(0.80, 0.84, 0.88))
	ci.draw_polyline(beard, outline, 1.4 * sc, true)

	var brim := PackedVector2Array()
	for i in range(16):
		var a: float = float(i) / 16.0 * TAU
		brim.append(hxf * Vector2(cos(a) * r * 2.0, -r * 0.55 + sin(a) * r * 0.50))
	ci.draw_colored_polygon(brim, hat_base)
	var brim_loop := brim.duplicate(); brim_loop.append(brim[0])
	ci.draw_polyline(brim_loop, outline, 1.8 * sc, true)

	var cone := PackedVector2Array([hxf * Vector2(-r * 0.98, -r * 0.60), hxf * Vector2(-r * 0.25, -r * 2.65), hxf * Vector2(r * 0.94, -r * 0.60)])
	ci.draw_colored_polygon(cone, hat_base)
	var cone_loop := cone.duplicate(); cone_loop.append(cone[0])
	ci.draw_polyline(cone_loop, outline, 1.8 * sc, true)

	var stripe := PackedVector2Array([
		hxf * Vector2(-r * 0.82, -r * 0.92), hxf * Vector2(r * 0.80, -r * 0.92),
		hxf * Vector2(r * 0.68, -r * 1.28), hxf * Vector2(-r * 0.70, -r * 1.28)
	])
	ci.draw_colored_polygon(stripe, hat_stripe)
	ci.draw_line(hxf * Vector2(-r * 0.84, -r * 0.92), hxf * Vector2(r * 0.80, -r * 0.92), gold_rim, 1.3 * sc, true)

static func _draw_magic_staff_t(ci: CanvasItem, xf: Transform2D, hand_pos: Vector2, angle: float, length: float, is_glowing: bool, team: int, anim_time: float, sc: float) -> void:
	var sxf := xf * Transform2D(angle, hand_pos)
	var half: float = length * 0.5
	var lvl: int = Net.get_part_level("magikill_staff") if team == 0 else 0
	var rim_col := Color(0.06, 0.06, 0.08) if lvl <= 0 else Net.get_tier_tint(lvl)
	var glow_col := Color(0.38, 0.65, 0.98, 0.78) if team == 0 else Color(0.97, 0.44, 0.44, 0.78)
	var head_fill := (Color(0.38, 0.65, 0.98) if team == 0 else Color(0.97, 0.44, 0.44)) if is_glowing else Color(0.04, 0.04, 0.06)

	if is_glowing:
		var pulse_r: float = (17.0 + sin(anim_time * 30.0) * 5.0) * sc
		ci.draw_circle(sxf * Vector2(0.0, -half - 8.0), pulse_r, glow_col)

	var shaft := PackedVector2Array([sxf * Vector2(-2.6, -half), sxf * Vector2(2.6, -half), sxf * Vector2(2.6, half), sxf * Vector2(-2.6, half)])
	ci.draw_colored_polygon(shaft, Color(0.04, 0.04, 0.06) if lvl <= 0 else rim_col.darkened(0.35))
	var sh_loop := shaft.duplicate(); sh_loop.append(shaft[0])
	ci.draw_polyline(sh_loop, Color(0.01, 0.02, 0.09), 1.4 * sc, true)

	var head := PackedVector2Array([
		sxf * Vector2(0.0, -half - 18.0), sxf * Vector2(10.5, -half - 10.0),
		sxf * Vector2(6.8, -half - 1.0), sxf * Vector2(-6.8, -half - 1.0),
		sxf * Vector2(-10.5, -half - 10.0)
	])
	ci.draw_colored_polygon(head, head_fill)
	var h_loop := head.duplicate(); h_loop.append(head[0])
	ci.draw_polyline(h_loop, rim_col, 1.8 * sc, true)

static func _draw_savage_mask_t(ci: CanvasItem, xf: Transform2D, head: Vector2, team: int, sc: float) -> void:
	var mask_col := Color(0.84, 0.80, 0.72) if team == 0 else Color(0.89, 0.83, 0.72)
	var war_paint := Color(0.11, 0.31, 0.85) if team == 0 else Color(0.73, 0.11, 0.11)
	var eye_glow := Color(0.22, 0.74, 0.97) if team == 0 else Color(0.98, 0.57, 0.24)
	var outline := Color(0.04, 0.04, 0.06)

	var mxf := xf * Transform2D(0.0, head + Vector2(2.5, 0.0))
	var mask := PackedVector2Array([
		mxf * Vector2(-5.0, -10.0), mxf * Vector2(9.0, -12.0), mxf * Vector2(12.0, -2.0),
		mxf * Vector2(9.0, 10.0), mxf * Vector2(0.0, 12.0), mxf * Vector2(-5.0, 6.0)
	])
	ci.draw_colored_polygon(mask, mask_col)
	var m_loop := mask.duplicate(); m_loop.append(mask[0])
	ci.draw_polyline(m_loop, outline, 1.4 * sc, true)
	var h1 := PackedVector2Array([mxf * Vector2(-2.0, -10.0), mxf * Vector2(-6.0, -18.0), mxf * Vector2(2.0, -11.0)])
	var h2 := PackedVector2Array([mxf * Vector2(5.0, -11.0), mxf * Vector2(8.0, -19.0), mxf * Vector2(9.0, -10.0)])
	ci.draw_colored_polygon(h1, Color(1.0, 0.95, 0.78))
	ci.draw_colored_polygon(h2, Color(1.0, 0.95, 0.78))
	ci.draw_line(mxf * Vector2(2.0, -9.0), mxf * Vector2(2.0, -4.0), war_paint, 2.0 * sc, true)
	ci.draw_circle(mxf * Vector2(5.5, -2.5), 1.8 * sc, eye_glow)

static func draw_unit(ci: CanvasItem, u: Node2D) -> void:
	var leg_l: float = float(CFG["leg_len"])
	var tor_l: float = float(CFG["torso_len"])
	var arm_l: float = float(CFG["arm_len"])
	var head_r: float = float(CFG["head_r"])
	var th: float = float(CFG["thick"])
	var staff_len: float = float(CFG["staff_len"])
	var sc: float = float(CFG["draw_scale"]) * u.unit_scale

	var breath: float = sin(u.anim_time * 2.8)
	var torso_lean: float = 0.38 + breath * 0.025
	var breath_lift_y: float = -breath * 1.0
	var l_thigh: float = -0.22; var l_knee: float = -0.10
	var r_thigh: float = 0.24;  var r_knee: float = -0.12
	var r_upper: float = 0.42;  var r_elbow: float = 0.58
	var l_upper: float = 0.30;  var l_elbow: float = 0.45
	var staff_angle: float = 0.08
	var is_glowing: bool = false
	var root_rot: float = u.knock_rot

	if u.is_dying:
		var p: float = clampf(u.death_elapsed / 1.45, 0.0, 1.0)
		breath_lift_y = 0.0; root_rot = _ease_out(p) * PI * 0.47; staff_angle = 1.4
	elif u.swing_timer > 0.0:
		var p: float = clampf(u._atk_elapsed / maxf(0.1, u._atk_duration), 0.0, 1.0)
		is_glowing = true; breath_lift_y = 0.0
		if u._atk_anim_type == "summon":
			if p < 0.65:
				var k: float = p / 0.65; torso_lean = lerpf(0.38, 0.24, minf(1.0, k * 2.0)); r_upper = 1.65; r_elbow = 0.42; staff_angle = k * PI * 6.0
			elif p < 0.80:
				var k: float = (p - 0.65) / 0.15; var slam: float = k * k
				torso_lean = lerpf(0.24, 0.58, slam); r_upper = lerpf(1.65, 0.68, slam); r_elbow = lerpf(0.42, 0.28, slam); staff_angle = lerpf(0.0, 0.12, slam)
			else:
				var k: float = (p - 0.80) / 0.20; torso_lean = lerpf(0.58, 0.38, k); r_upper = lerpf(0.68, 0.42, k); r_elbow = lerpf(0.28, 0.58, k); staff_angle = 0.10
		else:
			if p < 0.45:
				var k: float = _ease_out(p / 0.45); torso_lean = lerpf(0.38, -0.10, k); r_upper = lerpf(0.42, 2.85, k); r_elbow = lerpf(0.58, 0.18, k); staff_angle = lerpf(0.08, -0.25, k)
			elif p < 0.64:
				var k: float = (p - 0.45) / 0.19; var slam: float = k * k
				torso_lean = lerpf(-0.10, 0.64, slam); r_upper = lerpf(2.85, 1.38, slam); r_elbow = lerpf(0.18, 0.12, slam); staff_angle = lerpf(-0.25, 1.45, slam)
			else:
				var k: float = (p - 0.64) / 0.36; torso_lean = lerpf(0.64, 0.38, k); r_upper = lerpf(1.38, 0.42, k); r_elbow = lerpf(0.12, 0.58, k); staff_angle = lerpf(1.45, 0.08, k)
	elif u.is_moving:
		var s: float = sin(u.walk_phase * TAU)
		var l_lift: float = maxf(0.0, cos(u.walk_phase * TAU))
		var r_lift: float = maxf(0.0, cos(u.walk_phase * TAU + PI))
		torso_lean = 0.48; breath_lift_y = 0.0
		l_thigh = s * 0.38 + l_lift * 0.16; l_knee = -(0.12 + l_lift * 0.48)
		r_thigh = -s * 0.38 + r_lift * 0.16; r_knee = -(0.12 + r_lift * 0.48)
		r_upper = 0.46 - s * 0.24; r_elbow = 0.48; staff_angle = 0.18

	var tmp_lk: Vector2 = _end_pt(Vector2.ZERO, l_thigh, leg_l)
	var tmp_lf: Vector2 = _end_pt(tmp_lk, l_thigh + l_knee, leg_l)
	var tmp_rk: Vector2 = _end_pt(Vector2.ZERO, r_thigh, leg_l)
	var tmp_rf: Vector2 = _end_pt(tmp_rk, r_thigh + r_knee, leg_l)
	var hip_y: float = -(maxf(tmp_lf.y, tmp_rf.y) + 4.0)
	if u.is_dying: hip_y = lerpf(hip_y, -6.0, _ease_out(clampf(u.death_elapsed / 1.45, 0.0, 1.0)))

	var body_col: Color = (Color(1.0, 1.0, 1.0) if (u.hit_flash > 0.0 and not u.is_dying) else (Color(0.02, 0.02, 0.03) if u.team == 0 else Color(0.53, 0.07, 0.07)))
	var xf := Transform2D(0.0, Vector2(0.0, -u.z_height)).scaled_local(Vector2(u.facing_dir * sc, sc))
	var hip := Vector2(0.0, hip_y)
	if absf(root_rot) > 0.01:
		xf = xf * Transform2D(0.0, hip) * Transform2D(root_rot, Vector2.ZERO) * Transform2D(0.0, -hip)

	var shoulder: Vector2 = _end_pt(hip, PI - torso_lean, tor_l); shoulder.y += breath_lift_y
	var head: Vector2 = _end_pt(shoulder, PI - (torso_lean * 0.7), 4.0 + head_r * 0.85)
	var l_knee_pt: Vector2 = _end_pt(hip, l_thigh, leg_l); var l_foot_pt: Vector2 = _end_pt(l_knee_pt, l_thigh + l_knee, leg_l)
	var r_knee_pt: Vector2 = _end_pt(hip, r_thigh, leg_l); var r_foot_pt: Vector2 = _end_pt(r_knee_pt, r_thigh + r_knee, leg_l)
	var l_elbow_pt: Vector2 = _end_pt(shoulder, l_upper, arm_l); var l_hand_pt: Vector2 = _end_pt(l_elbow_pt, l_upper + l_elbow, arm_l)
	var r_elbow_pt: Vector2 = _end_pt(shoulder, r_upper, arm_l); var r_hand_pt: Vector2 = _end_pt(r_elbow_pt, r_upper + r_elbow, arm_l)

	_draw_limb_t(ci, xf, hip, l_knee_pt, l_foot_pt, 9.6 * th, 8.0 * th, sc, body_col)
	_draw_foot_t(ci, xf, l_foot_pt, body_col)
	_draw_limb_t(ci, xf, hip, (hip + shoulder) * 0.5, shoulder, 11.2 * th, 11.8 * th, sc, body_col)
	_draw_limb_t(ci, xf, shoulder, l_elbow_pt, l_hand_pt, 8.2 * th, 7.0 * th, sc, body_col)
	ci.draw_circle(xf * head, head_r * sc, body_col)
	_draw_wizard_head_t(ci, xf, head, head_r, torso_lean, u.team, sc)
	_draw_limb_t(ci, xf, hip, r_knee_pt, r_foot_pt, 9.6 * th, 8.0 * th, sc, body_col)
	_draw_foot_t(ci, xf, r_foot_pt, body_col)
	_draw_limb_t(ci, xf, shoulder, r_elbow_pt, r_hand_pt, 8.2 * th, 7.0 * th, sc, body_col)
	_draw_magic_staff_t(ci, xf, r_hand_pt, staff_angle, staff_len, is_glowing, u.team, u.anim_time, sc)

static func draw_minion(ci: CanvasItem, u: Node2D) -> void:
	var sc: float = 0.78 * u.unit_scale
	var body_col: Color = (Color(1.0, 1.0, 1.0) if (u.hit_flash > 0.0 and not u.is_dying) else (Color(0.02, 0.02, 0.03) if u.team == 0 else Color(0.50, 0.11, 0.11)))
	var xf := Transform2D(0.0, Vector2(0.0, -u.z_height)).scaled_local(Vector2(u.facing_dir * sc, sc))
	var s: float = sin(u.walk_phase * TAU) if u.is_moving else sin(u.anim_time * 3.8) * 0.35
	var hip := Vector2(0.0, -38.0)
	if u.is_dying:
		var p: float = clampf(u.death_elapsed / 1.2, 0.0, 1.0)
		var rot: float = _ease_out(p) * PI * 0.47
		hip.y = lerpf(-38.0, -6.0, _ease_out(p))
		xf = xf * Transform2D(0.0, hip) * Transform2D(rot, Vector2.ZERO) * Transform2D(0.0, -hip)
	var shoulder := Vector2(4.0, -64.0 - s * 1.2)
	var head := Vector2(6.0, -76.0 - s * 1.2)
	_draw_limb_t(ci, xf, hip, Vector2(-6.0 + s * 6.0, -19.0), Vector2(-10.0 + s * 12.0, -2.0), 7.5, 6.2, sc, body_col)
	_draw_limb_t(ci, xf, hip, Vector2(8.0 - s * 6.0, -19.0), Vector2(12.0 - s * 12.0, -2.0), 7.5, 6.2, sc, body_col)
	_draw_limb_t(ci, xf, hip, Vector2(2.0, -51.0), shoulder, 8.8, 9.4, sc, body_col)
	ci.draw_circle(xf * head, 10.5 * sc, body_col)
	_draw_savage_mask_t(ci, xf, head, u.team, sc)
	var atk_swing: float = sin(clampf(u._atk_elapsed / maxf(0.1, u._atk_duration), 0.0, 1.0) * PI) * 0.85 if u.swing_timer > 0.0 else 0.0
	var hand := shoulder + Vector2(18.0, 8.0 + s * 2.5 - atk_swing * 8.0)
	_draw_limb_t(ci, xf, shoulder, shoulder + Vector2(9.0, 6.0), hand, 6.5, 5.5, sc, body_col)
	var sxf := xf * Transform2D(0.55 + s * 0.10 + atk_swing, hand)
	var blade := PackedVector2Array([sxf * Vector2(0.0, -42.0), sxf * Vector2(2.4, -3.5), sxf * Vector2(-2.4, -3.5)])
	ci.draw_colored_polygon(blade, Color(0.89, 0.91, 0.94))
