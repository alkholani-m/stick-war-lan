class_name SpearRig
extends RefCounted

const CFG: Dictionary = {
	"is_golden": true,
	"leg_len": 27.5,
	"torso_len": 32.0,
	"arm_len": 18.5,
	"head_r": 12.5,
	"thick": 1.05,
	"draw_scale": 0.78,
	"walk_lift": 1.25,
	"leg_phase_scale": 0.88,
	"spear_len": 120.0,
	"spear_thick": 1.35,
	"spear_carry_deg": 82.0,
	"shield_r": 26.5,
	"shield_scale_x": 0.53
}

static func _end_pt(start: Vector2, angle: float, length: float) -> Vector2:
	return start + Vector2(sin(angle) * length, cos(angle) * length)

static func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * p0 + 2.0 * u * t * p1 + t * t * p2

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

static func _draw_foot_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, foot_angle: float, col: Color) -> void:
	var fxf := xf * Transform2D(foot_angle, pos + Vector2(2.0, 1.0))
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = float(i) / 12.0 * TAU
		pts.append(fxf * Vector2(2.5 + cos(a) * 7.2, sin(a) * 3.8))
	ci.draw_colored_polygon(pts, col)

static func _draw_spartan_helmet_t(ci: CanvasItem, xf: Transform2D, head: Vector2, r: float, lean: float, phase: float, team: int, sc: float) -> void:
	var lvl: int = Net.get_part_level("spear_helm") if team == 0 else 0
	var crest_col := Color(0.11, 0.31, 0.85) if team == 0 else Color(0.73, 0.11, 0.11)
	var crest_hi := Color(0.38, 0.65, 0.98) if team == 0 else Color(0.94, 0.27, 0.27)
	var helm_main := Color(0.05, 0.05, 0.07) if lvl <= 0 else Net.get_tier_tint(lvl)
	var helm_dark := Color(0.03, 0.03, 0.05) if lvl <= 0 else helm_main.darkened(0.28)
	var outline := Color(0.04, 0.04, 0.06)

	var hxf := xf * Transform2D(lean * 0.26, head)
	var wave: float = sin(phase * TAU) * 1.4

	var crest := PackedVector2Array()
	for i in range(6): crest.append(hxf * _quad_bezier(Vector2(-r * 0.35, -r * 0.90), Vector2(-r * 0.10, -r * 2.15 + wave), Vector2(r * 0.95, -r * 1.65 + wave), float(i) / 5.0))
	for i in range(6): crest.append(hxf * _quad_bezier(Vector2(r * 0.95, -r * 1.65 + wave), Vector2(r * 0.15, -r * 1.35), Vector2(-r * 0.50, -r * 1.15), float(i) / 5.0))
	for i in range(6): crest.append(hxf * _quad_bezier(Vector2(-r * 0.50, -r * 1.15), Vector2(-r * 1.30, -r * 1.05 + wave), Vector2(-r * 1.55, r * 0.35 + wave * 0.5), float(i) / 5.0))
	crest.append(hxf * Vector2(-r * 1.18, r * 0.10))
	for i in range(6): crest.append(hxf * _quad_bezier(Vector2(-r * 1.18, r * 0.10), Vector2(-r * 1.10, -r * 0.72), Vector2(-r * 0.35, -r * 0.90), float(i) / 5.0))
	if crest.size() >= 3 and not Geometry2D.triangulate_polygon(crest).is_empty():
		ci.draw_colored_polygon(crest, crest_col)
	ci.draw_polyline(crest, outline, 1.8 * sc, true)

	var crest_glint := PackedVector2Array()
	for i in range(7):
		crest_glint.append(hxf * _quad_bezier(Vector2(-r * 0.25, -r * 1.25), Vector2(r * 0.15, -r * 1.82 + wave), Vector2(r * 0.72, -r * 1.58 + wave), float(i) / 6.0))
	ci.draw_polyline(crest_glint, crest_hi, 1.8 * sc, true)

	var dome := PackedVector2Array()
	for i in range(14):
		var a: float = lerpf(PI * 0.85, PI * 2.05, float(i) / 13.0)
		dome.append(hxf * Vector2(cos(a) * (r + 1.0), -1.0 + sin(a) * (r + 1.0)))
	dome.append(hxf * Vector2(r + 1.0, r * 0.35))
	dome.append(hxf * Vector2(-r * 0.65, r * 0.78))
	dome.append(hxf * Vector2(-r * 1.22, r * 0.60))
	ci.draw_colored_polygon(dome, helm_dark)
	var dome_loop := dome.duplicate(); dome_loop.append(dome[0])
	ci.draw_polyline(dome_loop, outline, 2.0 * sc, true)

	var visor := PackedVector2Array([
		hxf * Vector2(-r * 0.12, r * 0.10), hxf * Vector2(r + 3.2, -r * 0.12),
		hxf * Vector2(r + 2.0, r * 0.85), hxf * Vector2(-r * 0.18, r * 0.62)
	])
	ci.draw_colored_polygon(visor, helm_main)
	var visor_loop := visor.duplicate(); visor_loop.append(visor[0])
	ci.draw_polyline(visor_loop, outline, 2.0 * sc, true)

	var holes: Array = [Vector2(4, 2.5), Vector2(8.5, 1.5), Vector2(5.5, 6.0), Vector2(10.0, 5.0), Vector2(2.5, 5.2)]
	for hpos in holes:
		ci.draw_circle(hxf * hpos, 1.45 * sc, Color(0.02, 0.02, 0.03) if lvl <= 0 else helm_dark)

	if lvl > 0:
		var d_hi := PackedVector2Array()
		for i in range(8):
			var a: float = lerpf(-PI * 0.75, -PI * 0.25, float(i) / 7.0)
			d_hi.append(hxf * Vector2(cos(a) * (r - 1.6), -1.0 + sin(a) * (r - 1.6)))
		ci.draw_polyline(d_hi, helm_main.lightened(0.35), 1.8 * sc, true)

static func _draw_shield_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, angle: float, r: float, team: int, sc: float, is_side_view: bool = true) -> void:
	var lvl: int = Net.get_part_level("spear_shield") if team == 0 else 0
	var sh_scale_x: float = float(CFG["shield_scale_x"])
	var rim_col := Color(0.11, 0.31, 0.85) if team == 0 else Color(0.73, 0.11, 0.11)
	var face_col := Color(0.06, 0.06, 0.08) if lvl <= 0 else Net.get_tier_tint(lvl)
	var lambda_col := Color(0.18, 0.18, 0.22) if lvl <= 0 else face_col.lightened(0.35)
	var outline := Color(0.04, 0.04, 0.06)
	var sxf := xf * Transform2D(angle, pos)
	if is_side_view:
		sxf = sxf.scaled_local(Vector2(sh_scale_x, 1.12))

	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in range(20):
		var a: float = float(i) / 20.0 * TAU
		outer.append(sxf * Vector2(cos(a) * r, sin(a) * r))
		inner.append(sxf * Vector2(cos(a) * (r - 3.6), sin(a) * (r - 3.6)))
	ci.draw_colored_polygon(outer, rim_col)
	var o_loop := outer.duplicate(); o_loop.append(outer[0])
	ci.draw_polyline(o_loop, outline, 2.4 * sc, true)

	ci.draw_colored_polygon(inner, face_col)
	var i_loop := inner.duplicate(); i_loop.append(inner[0])
	ci.draw_polyline(i_loop, outline, 2.0 * sc, true)

	var lambda_pts := PackedVector2Array([
		sxf * Vector2(-r * 0.62, r * 0.28), sxf * Vector2(0.0, -r * 0.22), sxf * Vector2(r * 0.62, r * 0.28)
	])
	ci.draw_polyline(lambda_pts, lambda_col, 4.6 * sc, true)

static func _draw_spear_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, angle: float, length: float, team: int, sc: float) -> void:
	var lvl: int = Net.get_part_level("spear_spear") if team == 0 else 0
	var sp_half_w: float = float(CFG["spear_thick"])
	var sxf := xf * Transform2D(angle, pos)
	var butt: float = length * 0.36
	var tip: float = length * 0.64
	var outline := Color(0.04, 0.04, 0.06)

	var shaft_col := Color(0.05, 0.05, 0.07) if lvl <= 0 else Net.get_tier_tint(lvl).darkened(0.25)
	var tip_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl)

	var shaft := PackedVector2Array([
		sxf * Vector2(-sp_half_w, -tip), sxf * Vector2(sp_half_w, -tip),
		sxf * Vector2(sp_half_w, butt), sxf * Vector2(-sp_half_w, butt)
	])
	ci.draw_colored_polygon(shaft, shaft_col)
	var sh_loop := shaft.duplicate(); sh_loop.append(shaft[0])
	ci.draw_polyline(sh_loop, outline, 1.2 * sc, true)

	var cap := PackedVector2Array([
		sxf * Vector2(-3.0, butt - 5.0), sxf * Vector2(3.0, butt - 5.0),
		sxf * Vector2(2.0, butt), sxf * Vector2(0.0, butt + 10.0), sxf * Vector2(-2.0, butt)
	])
	ci.draw_colored_polygon(cap, tip_col)
	var c_loop := cap.duplicate(); c_loop.append(cap[0])
	ci.draw_polyline(c_loop, outline, 1.2 * sc, true)

	var head := PackedVector2Array([
		sxf * Vector2(0.0, -tip - 28.0), sxf * Vector2(4.8, -tip - 11.0),
		sxf * Vector2(8.2, -tip - 18.0), sxf * Vector2(7.6, -tip - 5.0),
		sxf * Vector2(3.2, -tip - 1.5), sxf * Vector2(-3.2, -tip - 1.5),
		sxf * Vector2(-7.6, -tip - 5.0), sxf * Vector2(-8.2, -tip - 18.0),
		sxf * Vector2(-4.8, -tip - 11.0)
	])
	ci.draw_colored_polygon(head, tip_col)
	var h_loop := head.duplicate(); h_loop.append(head[0])
	ci.draw_polyline(h_loop, outline, 1.2 * sc, true)
	if lvl > 0:
		ci.draw_line(sxf * Vector2(0.0, -tip - 25.0), sxf * Vector2(0.0, -tip - 3.0), tip_col.lightened(0.35), 1.1 * sc, true)

static func _draw_longer_dagger_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, angle: float, team: int, sc: float) -> void:
	var lvl: int = Net.get_part_level("spear_spear") if team == 0 else 0
	var dxf := xf * Transform2D(angle, pos)
	var outline := Color(0.04, 0.04, 0.06)
	var blade_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl)

	var handle := PackedVector2Array([dxf * Vector2(-2.2, 0.0), dxf * Vector2(2.2, 0.0), dxf * Vector2(2.2, 12.0), dxf * Vector2(-2.2, 12.0)])
	ci.draw_colored_polygon(handle, Color(0.06, 0.06, 0.08) if lvl <= 0 else Color(0.28, 0.33, 0.41))
	var guard := PackedVector2Array([dxf * Vector2(-6.0, -2.5), dxf * Vector2(6.0, -2.5), dxf * Vector2(6.0, 0.7), dxf * Vector2(-6.0, 0.7)])
	ci.draw_colored_polygon(guard, Color(0.04, 0.04, 0.06) if lvl <= 0 else blade_col.darkened(0.20))
	var blade := PackedVector2Array([dxf * Vector2(0.0, -34.0), dxf * Vector2(4.4, -3.0), dxf * Vector2(-4.4, -3.0)])
	ci.draw_colored_polygon(blade, blade_col)
	var bl := blade.duplicate(); bl.append(blade[0])
	ci.draw_polyline(bl, outline, 1.5 * sc, true)

static func draw_unit(ci: CanvasItem, u: Node2D) -> void:
	var leg_l: float = float(CFG["leg_len"])
	var tor_l: float = float(CFG["torso_len"])
	var arm_l: float = float(CFG["arm_len"])
	var head_r: float = float(CFG["head_r"])
	var th: float = float(CFG["thick"])
	var lift: float = float(CFG["walk_lift"])
	var leg_phase_scale: float = float(CFG["leg_phase_scale"])
	var spear_len: float = float(CFG["spear_len"])
	var spear_carry_rad: float = deg_to_rad(float(CFG["spear_carry_deg"]))
	var shield_r: float = float(CFG["shield_r"])
	var sc: float = float(CFG["draw_scale"]) * u.unit_scale

	var base_hip_y: float = -(leg_l * 1.92)
	var hip_y: float = base_hip_y
	var root_rot: float = u.knock_rot
	var torso_lean: float = 0.14
	var head_tilt: float = 0.0
	var l_thigh: float = -0.34; var l_knee: float = -0.06; var l_foot_ang: float = 0.0
	var r_thigh: float = 0.32;  var r_knee: float = -0.14; var r_foot_ang: float = 0.0
	var l_upper: float = 0.56;  var l_elbow: float = 0.60
	var r_upper: float = 0.42;  var r_elbow: float = 0.62
	var spear_angle: float = spear_carry_rad
	var spear_grounded_natural: bool = false
	var shield_angle: float = 0.0
	var shield_offset := Vector2.ZERO
	var weapon_mode: String = "spear" if u.has_spear else "dagger"
	var dagger_angle: float = 1.38
	var drop_gear: bool = false
	var drop_prog: float = 0.0

	var leg_phase: float = fmod(u.walk_phase * leg_phase_scale, 1.0)

	if u.is_dying:
		var p: float = clampf(u.death_elapsed / 1.45, 0.0, 1.0)
		drop_gear = (p >= 0.20)
		drop_prog = clampf((p - 0.20) / 0.35, 0.0, 1.0)
		if p < 0.48:
			var k: float = _ease_in_out(p / 0.48)
			hip_y = lerpf(base_hip_y, -leg_l * 0.88, k)
			torso_lean = lerpf(0.14, 0.42, k)
			l_thigh = -0.38; l_knee = lerpf(-0.06, -1.65, k)
			r_thigh = 0.85;  r_knee = lerpf(-0.14, -1.45, k)
			r_upper = lerpf(0.42, -0.04, k); r_elbow = 0.18
			l_upper = lerpf(0.56, -0.12, k); l_elbow = 0.18
		else:
			var k: float = _ease_in_out(clampf((p - 0.48) / 0.36, 0.0, 1.0))
			hip_y = lerpf(-leg_l * 0.88, -6.5, k)
			root_rot = lerpf(0.0, PI * 0.47, k)
			torso_lean = 0.04
			l_thigh = 0.05; l_knee = -0.15
			r_thigh = 0.18; r_knee = -0.12
			r_upper = 0.08; r_elbow = 0.12
			l_upper = 0.04; l_elbow = 0.10
	elif u.swing_timer > 0.0:
		var p: float = clampf(u._atk_elapsed / maxf(0.1, u._atk_duration), 0.0, 1.0)
		l_upper = 0.92; l_elbow = 0.48
		if u._atk_anim_type == "spear_throw":
			if p < 0.26:
				var k: float = _ease_out(p / 0.26)
				torso_lean = lerpf(0.14, -0.26, k)
				r_upper = lerpf(0.42, PI - 0.25, k); r_elbow = lerpf(0.62, 0.25, k)
				spear_angle = PI * 0.5; weapon_mode = "spear"
			elif p < 0.38:
				var k: float = (p - 0.26) / 0.12
				torso_lean = lerpf(-0.26, 0.38, k)
				r_upper = lerpf(PI - 0.25, 1.50, k); r_elbow = lerpf(0.25, 0.08, k)
				spear_angle = PI * 0.5; weapon_mode = "spear"
			else:
				var tp: float = (p - 0.38) / 0.62
				if tp < 0.35:
					var rk: float = _ease_in_out(tp / 0.35)
					weapon_mode = "none"; torso_lean = lerpf(0.38, 0.14, rk)
					r_upper = lerpf(1.50, -0.40, rk); r_elbow = lerpf(0.08, 0.85, rk)
				else:
					var pk: float = clampf((tp - 0.35) / 0.65, 0.0, 1.0)
					weapon_mode = "dagger"; torso_lean = lerpf(0.14, 0.24, minf(1.0, pk * 2.5))
					r_upper = lerpf(-0.40, 0.72, _ease_out(minf(1.0, pk * 2.2))); r_elbow = lerpf(0.85, 0.45, _ease_out(minf(1.0, pk * 2.2)))
					dagger_angle = 1.48
		elif not u.has_spear:
			var slash: float = sin(p * PI * 2.0)
			torso_lean = 0.20 + slash * 0.14; r_upper = 0.55 + slash * 0.50; r_elbow = 0.60
			dagger_angle = 1.45 + slash * 0.30
		elif u._atk_anim_type == "guard_poke":
			hip_y = base_hip_y + 3.5; torso_lean = 0.26 + sin(p * PI) * 0.08; head_tilt = 0.08
			l_thigh = -0.40; l_knee = -0.40; r_thigh = 0.42; r_knee = -0.38
			l_upper = 1.08; l_elbow = 0.46; shield_offset = Vector2(2.0, -2.0)
			var thrust: float = sin(p * PI)
			r_upper = lerpf(0.28, 1.38, thrust); r_elbow = lerpf(0.95, 0.14, thrust)
			spear_angle = spear_carry_rad
		elif u._atk_anim_type == "shield_bash":
			var k: float = _ease_out(p / 0.42) if p < 0.42 else _ease_in_out((1.0 - p) / 0.58)
			torso_lean = lerpf(0.16, 0.42, k); head_tilt = lerpf(0.0, 0.18, k)
			l_upper = lerpf(0.88, 1.38, k); l_elbow = lerpf(0.50, 0.25, k)
			shield_offset = Vector2(8.0 * k, -1.0 * k); shield_angle = 0.12 * k
			r_upper = 0.34; r_elbow = 0.68; spear_angle = spear_carry_rad
		else:
			if p < 0.38:
				var k: float = _ease_out(p / 0.38)
				torso_lean = lerpf(0.14, -0.08, k); r_upper = lerpf(0.42, -0.32, k); r_elbow = lerpf(0.62, 1.18, k)
			elif p < 0.66:
				var k: float = _ease_out((p - 0.38) / 0.28)
				torso_lean = lerpf(-0.08, 0.34, k); r_upper = lerpf(-0.32, 1.44, k); r_elbow = lerpf(1.18, 0.12, k)
			else:
				var k: float = _ease_in_out((p - 0.66) / 0.34)
				torso_lean = lerpf(0.34, 0.14, k); r_upper = lerpf(1.44, 0.42, k); r_elbow = lerpf(0.12, 0.62, k)
			spear_angle = spear_carry_rad
	elif u.is_moving:
		var is_running: bool = (u.battlefield != null and u.battlefield.get_army_command(u.team) == "attack")
		var s: float = sin(leg_phase * TAU)
		var l_lift: float = maxf(0.0, cos(leg_phase * TAU))
		var r_lift: float = maxf(0.0, cos(leg_phase * TAU + PI))
		var tiny_bob: float = deg_to_rad(sin(leg_phase * TAU * 2.0) * 2.2)
		if is_running:
			hip_y = base_hip_y - absf(s) * 4.2; torso_lean = 0.32 + absf(s) * 0.04; head_tilt = -0.16
			l_thigh = s * 0.72 + l_lift * 0.28; l_knee = -(0.12 + l_lift * 1.05)
			r_thigh = -s * 0.72 + r_lift * 0.28; r_knee = -(0.12 + r_lift * 1.05)
			l_foot_ang = -l_lift * 0.30 + maxf(0.0, -s) * 0.20; r_foot_ang = -r_lift * 0.30 + maxf(0.0, s) * 0.20
			l_upper = 0.88 + s * 0.04; l_elbow = 0.48
			shield_offset = Vector2(2.0, absf(s) * 1.0); shield_angle = 0.04
			r_upper = 0.34 - s * 0.06; r_elbow = 0.60; spear_angle = spear_carry_rad + tiny_bob
		else:
			hip_y = base_hip_y - absf(s) * 2.0; torso_lean = 0.20 + absf(s) * 0.03; head_tilt = -0.08
			l_thigh = s * 0.50 + l_lift * 0.34 * lift; l_knee = -(0.06 + pow(l_lift, 0.85) * 0.95 * lift)
			r_thigh = -s * 0.50 + r_lift * 0.34 * lift; r_knee = -(0.06 + pow(r_lift, 0.85) * 0.95 * lift)
			l_foot_ang = -l_lift * 0.22 + maxf(0.0, -s) * 0.14; r_foot_ang = -r_lift * 0.22 + maxf(0.0, s) * 0.14
			l_upper = 0.86 + s * 0.04; l_elbow = 0.50
			shield_offset = Vector2(1.0, absf(s) * 0.8); shield_angle = 0.04
			r_upper = 0.36 - s * 0.05; r_elbow = 0.58; spear_angle = spear_carry_rad + tiny_bob * 0.7
	elif u.shield_mode == "shield_wall":
		hip_y = base_hip_y + 3.5; torso_lean = 0.26; head_tilt = 0.08
		l_thigh = -0.40; l_knee = -0.40; r_thigh = 0.42; r_knee = -0.38
		l_upper = 1.08; l_elbow = 0.46; shield_offset = Vector2(2.0, -2.0); shield_angle = 0.02
		r_upper = 0.30; r_elbow = 0.78; spear_angle = spear_carry_rad
	else:
		var b: float = sin(u.walk_phase * TAU)
		hip_y = base_hip_y + b * 1.0; torso_lean = 0.14 + b * 0.02
		l_thigh = -0.34; l_knee = -0.06; r_thigh = 0.32; r_knee = -0.14
		l_upper = 0.56; l_elbow = 0.60; shield_offset = Vector2(-5.0, 3.0); shield_angle = 0.0
		r_upper = 0.84; r_elbow = 0.52; spear_grounded_natural = true; spear_angle = 0.0

	var body_col: Color = (Color(1.0, 1.0, 1.0) if (u.hit_flash > 0.0 and not u.is_dying) else (Color(0.03, 0.04, 0.06) if u.team == 0 else Color(0.53, 0.07, 0.07)))
	var xf := Transform2D(0.0, Vector2(0.0, -u.z_height)).scaled_local(Vector2(u.facing_dir * sc, sc))
	var hip := Vector2(0.0, hip_y)
	if absf(root_rot) > 0.01:
		xf = xf * Transform2D(0.0, hip) * Transform2D(root_rot, Vector2.ZERO) * Transform2D(0.0, -hip)

	var shoulder: Vector2 = _end_pt(hip, PI - torso_lean, tor_l)
	var head: Vector2 = _end_pt(shoulder, PI - (torso_lean + head_tilt), 4.5 + head_r * 0.85)
	var l_knee_pt: Vector2 = _end_pt(hip, l_thigh, leg_l)
	var l_foot_pt: Vector2 = _end_pt(l_knee_pt, l_thigh + l_knee, leg_l)
	var r_knee_pt: Vector2 = _end_pt(hip, r_thigh, leg_l)
	var r_foot_pt: Vector2 = _end_pt(r_knee_pt, r_thigh + r_knee, leg_l)
	var l_elbow_pt: Vector2 = _end_pt(shoulder, l_upper, arm_l)
	var l_hand_pt: Vector2 = _end_pt(l_elbow_pt, l_upper + l_elbow, arm_l)
	var r_elbow_pt: Vector2 = _end_pt(shoulder, r_upper, arm_l)
	var r_hand_pt: Vector2 = _end_pt(r_elbow_pt, r_upper + r_elbow, arm_l)

	_draw_limb_t(ci, xf, hip, l_knee_pt, l_foot_pt, 10.2 * th, 8.4 * th, sc, body_col)
	_draw_foot_t(ci, xf, l_foot_pt, l_foot_ang, body_col)
	_draw_limb_t(ci, xf, hip, (hip + shoulder) * 0.5, shoulder, 11.4 * th, 12.2 * th, sc, body_col)
	ci.draw_circle(xf * head, head_r * sc, body_col)
	_draw_spartan_helmet_t(ci, xf, head, head_r, torso_lean + head_tilt, leg_phase, u.team, sc)
	_draw_limb_t(ci, xf, hip, r_knee_pt, r_foot_pt, 10.2 * th, 8.4 * th, sc, body_col)
	_draw_foot_t(ci, xf, r_foot_pt, r_foot_ang, body_col)

	_draw_limb_t(ci, xf, shoulder, r_elbow_pt, r_hand_pt, 8.6 * th, 7.2 * th, sc, body_col)
	_draw_limb_t(ci, xf, shoulder, l_elbow_pt, l_hand_pt, 8.4 * th, 7.0 * th, sc, body_col)

	if not drop_gear:
		_draw_shield_t(ci, xf, l_hand_pt + shield_offset, shield_angle, shield_r, u.team, sc, true)
		if weapon_mode == "spear":
			if spear_grounded_natural:
				var butt_local: float = spear_len * 0.36 + 10.0
				_draw_spear_t(ci, xf, Vector2(r_hand_pt.x + 6.0, -butt_local), 0.0, spear_len, u.team, sc)
			else:
				_draw_spear_t(ci, xf, r_hand_pt, spear_angle, spear_len, u.team, sc)
		elif weapon_mode == "dagger":
			_draw_longer_dagger_t(ci, xf, r_hand_pt, dagger_angle, u.team, sc)
	else:
		var sp_x: float = u.facing_dir * (24.0 + drop_prog * 16.0) * sc
		var sp_y: float = lerpf(-40.0 * sc, -4.0, drop_prog)
		var sp_rot: float = lerpf(0.2, u.facing_dir * 1.56, drop_prog)
		_draw_spear_t(ci, Transform2D(0.0, Vector2(sp_x, sp_y)).scaled_local(Vector2(sc, sc)), Vector2.ZERO, sp_rot, spear_len, u.team, sc)

		var sh_x: float = -u.facing_dir * (12.0 + drop_prog * 12.0) * sc
		var sh_y: float = lerpf(-30.0 * sc, -8.0, drop_prog)
		_draw_shield_t(ci, Transform2D(0.0, Vector2(sh_x, sh_y)).scaled_local(Vector2(sc, sc)), Vector2.ZERO, drop_prog * 1.2, shield_r, u.team, sc, false)
