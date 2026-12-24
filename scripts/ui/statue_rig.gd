class_name StatueRig
extends RefCounted

# إعداداتك المعتمدة من المختبر (التمثال 2 ذهبي ملكي + نقوش قوية 1.6 + قاعدة مفعّلة)
const DEFAULT_BASE: Color = Color("#d69e24")
const DEFAULT_DARK: Color = Color("#8c5c0c")
const DEFAULT_HI:   Color = Color("#ffe070")
const CARVE_STRENGTH: float = 1.6
const DEFAULT_SCALE: float = 1.65 # حجم كبير جداً ومهيب

static func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * p0 + 2.0 * u * t * p1 + t * t * p2

static func _add_quad(pts: PackedVector2Array, xf: Transform2D, p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 8) -> void:
	for i in range(1, steps + 1):
		pts.append(xf * _quad_bezier(p0, p1, p2, float(i) / float(steps)))

static func _col(base: Color, tint: Color) -> Color:
	if tint.a > 0.01:
		return base.lerp(tint, 0.55)
	return base

static func draw_statue(ci: CanvasItem, idx: int, base_pos: Vector2, sc: float = 1.0, facing: float = 1.0, tint_override: Color = Color.TRANSPARENT, show_pedestal: bool = true) -> void:
	var final_sc: float = sc * DEFAULT_SCALE
	var xf := Transform2D(0.0, base_pos).scaled_local(Vector2(facing * final_sc, final_sc))

	var col_base: Color = _col(DEFAULT_BASE, tint_override)
	var col_dark: Color = _col(DEFAULT_DARK, tint_override.darkened(0.28) if tint_override.a > 0.01 else Color.TRANSPARENT)
	var col_hi:   Color = _col(DEFAULT_HI, tint_override.lightened(0.28) if tint_override.a > 0.01 else Color.TRANSPARENT)

	if show_pedestal:
		_draw_pedestal(ci, xf, col_base, col_dark, col_hi)

	match idx:
		0: _draw_king(ci, xf, col_base, col_dark, col_hi)
		1: _draw_spearton(ci, xf, col_base, col_dark, col_hi)
		2: _draw_swordwrath(ci, xf, col_base, col_dark, col_hi)
		3: _draw_archidon(ci, xf, col_base, col_dark, col_hi)
		_: _draw_swordwrath(ci, xf, col_base, col_dark, col_hi)

static func _draw_pedestal(ci: CanvasItem, xf: Transform2D, col_base: Color, col_dark: Color, col_hi: Color) -> void:
	var base := PackedVector2Array([
		xf * Vector2(-64, 0), xf * Vector2(64, 0),
		xf * Vector2(50, -18), xf * Vector2(-50, -18)
	])
	ci.draw_colored_polygon(base, col_dark)

	var ledge := PackedVector2Array([
		xf * Vector2(-50, -18), xf * Vector2(50, -18),
		xf * Vector2(44, -22), xf * Vector2(-44, -22)
	])
	ci.draw_colored_polygon(ledge, col_hi.lerp(col_base, 0.45))

	var top := PackedVector2Array([
		xf * Vector2(-42, -18), xf * Vector2(42, -18),
		xf * Vector2(36, -32), xf * Vector2(-36, -32)
	])
	ci.draw_colored_polygon(top, col_base)

# 0. الملك المنحوت ككتلة واحدة متصلة
static func _draw_king(ci: CanvasItem, xf: Transform2D, col_base: Color, col_dark: Color, col_hi: Color) -> void:
	var carve_a: float = clampf(0.50 * CARVE_STRENGTH, 0.0, 0.92)

	# العباءة المنسدلة بانحناء طبيعي
	var cape := PackedVector2Array([xf * Vector2(-14, -142)])
	_add_quad(cape, xf, Vector2(-14, -142), Vector2(-62, -92), Vector2(-94, -30), 10)
	cape.append(xf * Vector2(-8, -30))
	_add_quad(cape, xf, Vector2(-8, -30), Vector2(0, -78), Vector2(8, -124), 8)
	ci.draw_colored_polygon(cape, col_base)

	# نقوش وطيّات العباءة
	var fold_col := Color(col_dark.r, col_dark.g, col_dark.b, carve_a)
	var hi_col := Color(col_hi.r, col_hi.g, col_hi.b, carve_a * 0.65)
	var f1 := PackedVector2Array([xf * Vector2(-22, -128)]); _add_quad(f1, xf, Vector2(-22, -128), Vector2(-48, -82), Vector2(-72, -32))
	var f2 := PackedVector2Array([xf * Vector2(-16, -122)]); _add_quad(f2, xf, Vector2(-16, -122), Vector2(-36, -78), Vector2(-50, -32))
	var f3 := PackedVector2Array([xf * Vector2(-10, -116)]); _add_quad(f3, xf, Vector2(-10, -116), Vector2(-20, -74), Vector2(-28, -32))
	var fh := PackedVector2Array([xf * Vector2(-18, -128)]); _add_quad(fh, xf, Vector2(-18, -128), Vector2(-42, -80), Vector2(-64, -34))
	ci.draw_polyline(f1, fold_col, 4.2, true)
	ci.draw_polyline(f2, fold_col, 3.2, true)
	ci.draw_polyline(f3, fold_col, 2.6, true)
	ci.draw_polyline(fh, hi_col, 2.2, true)

	# الذراع الممتدة للأمام
	var arm := PackedVector2Array([xf * Vector2(4, -146)])
	_add_quad(arm, xf, Vector2(4, -146), Vector2(44, -162), Vector2(84, -172), 6)
	arm.append(xf * Vector2(80, -162))
	_add_quad(arm, xf, Vector2(80, -162), Vector2(42, -148), Vector2(8, -132), 6)
	ci.draw_colored_polygon(arm, col_base)

	# الصولجان الملكي
	ci.draw_line(xf * Vector2(44, -30), xf * Vector2(59, -152), col_dark, 6.5, true)
	ci.draw_line(xf * Vector2(45, -34), xf * Vector2(60, -150), col_hi, 2.2, true)
	ci.draw_circle(xf * Vector2(60, -152), 12.5, col_base)
	ci.draw_arc(xf * Vector2(60, -152), 12.0, 0.2, PI - 0.2, 16, col_dark, 2.6)
	ci.draw_circle(xf * Vector2(64, -156), 4.5, hi_col)

	# الذراع الحاملة للصولجان
	var sarm := PackedVector2Array([xf * Vector2(8, -126)])
	_add_quad(sarm, xf, Vector2(8, -126), Vector2(22, -104), Vector2(34, -98), 5)
	sarm.append(xf * Vector2(58, -108)); sarm.append(xf * Vector2(56, -118)); sarm.append(xf * Vector2(36, -108))
	_add_quad(sarm, xf, Vector2(36, -108), Vector2(22, -116), Vector2(12, -134), 5)
	ci.draw_colored_polygon(sarm, col_base)

	# الكتف المنحوت (Pauldron)
	ci.draw_circle(xf * Vector2(-6, -132), 20.0, col_base)
	ci.draw_arc(xf * Vector2(-6, -132), 18.0, 0.3, PI * 0.9, 16, fold_col, 2.6)
	ci.draw_circle(xf * Vector2(-2, -142), 8.0, hi_col)

	# الرأس والتاج الملكي
	ci.draw_circle(xf * Vector2(0, -168), 18.0, col_base)
	var crown := PackedVector2Array([xf * Vector2(-22, -172)])
	_add_quad(crown, xf, Vector2(-22, -172), Vector2(-30, -198), Vector2(-10, -210), 6)
	_add_quad(crown, xf, Vector2(-10, -210), Vector2(4, -214), Vector2(18, -198), 6)
	_add_quad(crown, xf, Vector2(18, -198), Vector2(24, -186), Vector2(16, -172), 5)
	ci.draw_colored_polygon(crown, col_base)

	var c_band := PackedVector2Array([
		xf * Vector2(-22, -172), xf * Vector2(16, -178),
		xf * Vector2(18, -166), xf * Vector2(-18, -160)
	])
	ci.draw_colored_polygon(c_band, col_dark)
	for jp in [Vector2(-12, -167), Vector2(-2, -169), Vector2(8, -171)]:
		ci.draw_circle(xf * jp, 2.8, col_hi)

# 1. الرماح المنحوت ككتلة واحدة
static func _draw_spearton(ci: CanvasItem, xf: Transform2D, col_base: Color, col_dark: Color, col_hi: Color) -> void:
	var carve_a: float = clampf(0.50 * CARVE_STRENGTH, 0.0, 0.92)
	var fold_col := Color(col_dark.r, col_dark.g, col_dark.b, carve_a)

	ci.draw_line(xf * Vector2(-64, -96), xf * Vector2(84, -154), col_dark, 6.0, true)
	ci.draw_colored_polygon(PackedVector2Array([
		xf * Vector2(96, -159), xf * Vector2(72, -158), xf * Vector2(76, -144)
	]), col_hi)

	var body := PackedVector2Array([
		xf * Vector2(-34, -30), xf * Vector2(-22, -30), xf * Vector2(-4, -76),
		xf * Vector2(14, -30), xf * Vector2(26, -30), xf * Vector2(8, -86),
		xf * Vector2(18, -138), xf * Vector2(-6, -138), xf * Vector2(-12, -88)
	])
	ci.draw_colored_polygon(body, col_base)

	ci.draw_circle(xf * Vector2(8, -160), 17.0, col_base)
	var crest := PackedVector2Array([xf * Vector2(-18, -166)])
	_add_quad(crest, xf, Vector2(-18, -166), Vector2(-18, -214), Vector2(8, -212), 8)
	_add_quad(crest, xf, Vector2(8, -212), Vector2(34, -214), Vector2(34, -170), 8)
	_add_quad(crest, xf, Vector2(34, -170), Vector2(10, -182), Vector2(-18, -166), 6)
	ci.draw_colored_polygon(crest, col_base)
	ci.draw_arc(xf * Vector2(8, -174), 24.0, PI * 1.15, PI * 1.85, 14, fold_col, 2.6)

	var sxf := xf * Transform2D(-0.16, Vector2(28, -110)).scaled_local(Vector2(0.56, 1.0))
	ci.draw_circle(sxf * Vector2.ZERO, 38.0, col_base)
	ci.draw_arc(sxf * Vector2.ZERO, 30.0, 0, TAU, 24, fold_col, 4.2)
	ci.draw_arc(sxf * Vector2.ZERO, 18.0, 0, TAU, 20, fold_col, 3.4)

# 2. السياف المنحوت ككتلة واحدة (التمثال المعتمد لك)
static func _draw_swordwrath(ci: CanvasItem, xf: Transform2D, col_base: Color, col_dark: Color, col_hi: Color) -> void:
	var carve_a: float = clampf(0.55 * CARVE_STRENGTH, 0.0, 0.95)
	var fold_col := Color(col_dark.r, col_dark.g, col_dark.b, carve_a)
	var hi_col := Color(col_hi.r, col_hi.g, col_hi.b, carve_a * 0.72)

	# الجسد متصل بانسيابية كاملة
	var body := PackedVector2Array([
		xf * Vector2(-34, -30), xf * Vector2(-20, -30), xf * Vector2(-4, -76),
		xf * Vector2(12, -30), xf * Vector2(24, -30), xf * Vector2(8, -86)
	])
	_add_quad(body, xf, Vector2(8, -86), Vector2(2, -118), Vector2(10, -142), 6)
	body.append(xf * Vector2(-10, -138))
	_add_quad(body, xf, Vector2(-10, -138), Vector2(-14, -108), Vector2(-12, -84), 6)
	ci.draw_colored_polygon(body, col_base)

	# ظل النحت الداخلي للجسد
	ci.draw_line(xf * Vector2(-22, -34), xf * Vector2(-6, -78), fold_col, 3.4, true)
	ci.draw_line(xf * Vector2(6, -136), xf * Vector2(4, -92), hi_col, 2.4, true)

	# الرأس المنحوت + نقش الظل
	ci.draw_circle(xf * Vector2(-2, -162), 19.0, col_base)
	ci.draw_arc(xf * Vector2(-4, -162), 16.0, 0.2, PI * 0.85, 16, fold_col, 3.0)
	ci.draw_circle(xf * Vector2(4, -170), 5.5, hi_col)

	# السيف الحجري العريض + النقش اللامع
	var blade := PackedVector2Array([
		xf * Vector2(6, -106), xf * Vector2(78, -188),
		xf * Vector2(72, -194), xf * Vector2(-2, -112)
	])
	ci.draw_colored_polygon(blade, col_base)
	ci.draw_line(xf * Vector2(10, -112), xf * Vector2(74, -186), hi_col, 2.6, true)

	# مقبض وحارس السيف
	var guard := PackedVector2Array([
		xf * Vector2(-12, -122), xf * Vector2(24, -92),
		xf * Vector2(18, -86), xf * Vector2(-18, -116)
	])
	ci.draw_colored_polygon(guard, col_dark)

# 3. الرامي المنحوت ككتلة واحدة
static func _draw_archidon(ci: CanvasItem, xf: Transform2D, col_base: Color, col_dark: Color, col_hi: Color) -> void:
	var quiver := PackedVector2Array([
		xf * Vector2(-28, -142), xf * Vector2(-16, -146),
		xf * Vector2(-6, -98), xf * Vector2(-18, -94)
	])
	ci.draw_colored_polygon(quiver, col_dark)

	var body := PackedVector2Array([
		xf * Vector2(-28, -30), xf * Vector2(-16, -30), xf * Vector2(-2, -74),
		xf * Vector2(18, -30), xf * Vector2(30, -30), xf * Vector2(10, -82),
		xf * Vector2(2, -138), xf * Vector2(-14, -136), xf * Vector2(-8, -84)
	])
	ci.draw_colored_polygon(body, col_base)
	ci.draw_circle(xf * Vector2(-10, -156), 16.5, col_base)

	var bow := PackedVector2Array([xf * Vector2(12, -188)])
	_add_quad(bow, xf, Vector2(12, -188), Vector2(56, -136), Vector2(30, -78), 14)
	ci.draw_polyline(bow, col_dark, 9.0, true)
	ci.draw_polyline(bow, col_hi, 3.2, true)

	ci.draw_line(xf * Vector2(12, -188), xf * Vector2(-18, -128), col_dark, 2.0, true)
	ci.draw_line(xf * Vector2(-18, -128), xf * Vector2(30, -78), col_dark, 2.0, true)
	ci.draw_line(xf * Vector2(-18, -128), xf * Vector2(68, -156), col_hi, 3.4, true)