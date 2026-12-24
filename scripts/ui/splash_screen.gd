extends Node2D

var elapsed: float = 0.0
var duration: float = 2.8
var transitioned: bool = false

const STATUE_TEX_PATHS: Array = [
	"res://assets/statue_sword.png",
	"res://assets/statue_spear.png",
	"res://assets/statue_archer.png",
	"res://assets/statue_giant.png",
]
var _statue_textures: Array = []

class SplashDummy extends Node2D:
	var team: int = 0
	var facing_dir: float = 1.0
	var unit_scale: float = 1.0
	var z_height: float = 0.0
	var knock_rot: float = 0.0
	var hit_flash: float = 0.0
	var is_dying: bool = false
	var death_elapsed: float = 0.0
	var swing_timer: float = 0.0
	var _atk_elapsed: float = 0.0
	var _atk_duration: float = 0.5
	var _atk_anim_type: String = ""
	var is_moving: bool = true
	var walk_phase: float = 0.0
	var run_blend: float = 1.0
	var anim_time: float = 0.0
	var shield_mode: String = "none"
	var has_spear: bool = true
	var mining_state: String = "to_mine"
	var carried_gold: int = 0
	var _mine_hit_phase: float = 0.0
	var battlefield: Node2D = null

var d_miner: SplashDummy
var d_sword: SplashDummy
var d_archer: SplashDummy
var d_spear: SplashDummy

func _ready() -> void:
	_statue_textures.clear()
	for spath in STATUE_TEX_PATHS:
		if ResourceLoader.exists(spath):
			_statue_textures.append(load(spath))
		else:
			_statue_textures.append(null)

	d_miner = SplashDummy.new(); d_miner.unit_scale = 0.85; add_child(d_miner)
	d_sword = SplashDummy.new(); d_sword.unit_scale = 0.88; add_child(d_sword)
	d_archer = SplashDummy.new(); d_archer.unit_scale = 0.85; add_child(d_archer)
	d_spear = SplashDummy.new(); d_spear.unit_scale = 0.90; add_child(d_spear)

func _process(delta: float) -> void:
	elapsed += delta
	for i in range(4):
		var d: SplashDummy = [d_miner, d_sword, d_archer, d_spear][i]
		d.anim_time = elapsed
		d.walk_phase = fmod(elapsed * 1.45 + float(i) * 0.25, 1.0)
	if elapsed >= duration and not transitioned:
		transitioned = true
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		return
	queue_redraw()

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y
	var horizon_y: float = h * 0.72

	var t: float = clampf(elapsed / duration, 0.0, 1.0)
	var fade: float = clampf(elapsed / 0.40, 0.0, 1.0)

	# 1. سماء سينمائية متدرجة
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, horizon_y), Vector2(0, horizon_y)])
	var sky_cols := PackedColorArray([
		Color(0.08, 0.24, 0.54), Color(0.10, 0.28, 0.60),
		Color(0.92, 0.72, 0.44), Color(0.76, 0.84, 0.96)
	])
	draw_polygon(sky_pts, sky_cols)

	# شمس متوهجة
	var sun_pos := Vector2(w * 0.5, h * 0.48)
	draw_circle(sun_pos, 160.0, Color(1.0, 0.88, 0.46, 0.12))
	draw_circle(sun_pos, 96.0, Color(1.0, 0.90, 0.50, 0.22))
	draw_circle(sun_pos, 52.0, Color(1.0, 0.94, 0.65, 0.88))

	# جبال متدرجة
	draw_colored_polygon(PackedVector2Array([Vector2(-40, horizon_y), Vector2(w * 0.18, h * 0.38), Vector2(w * 0.40, horizon_y)]), Color(0.20, 0.34, 0.42))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.24, horizon_y), Vector2(w * 0.50, h * 0.32), Vector2(w * 0.78, horizon_y)]), Color(0.16, 0.28, 0.34))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.62, horizon_y), Vector2(w * 0.84, h * 0.39), Vector2(w + 60, horizon_y)]), Color(0.18, 0.32, 0.38))

	# تلة العشب
	var hill_pts := PackedVector2Array([Vector2(0, h)])
	var hill_cols := PackedColorArray([Color(0.05, 0.20, 0.08)])
	for i in range(25):
		var frac: float = float(i) / 24.0
		hill_pts.append(Vector2(frac * w, h * 0.70 - sin(frac * PI) * (h * 0.06)))
		hill_cols.append(Color(0.18, 0.56, 0.20))
	hill_pts.append(Vector2(w, h)); hill_cols.append(Color(0.05, 0.20, 0.08))
	draw_polygon(hill_pts, hill_cols)

	# عرض التمثال المختار في شاشة التحميل بنفس حجمه المرقّى (+12% لكل مستوى، بدون تغيير لونه)
	var st_idx: int = clampi(Net.local_statue, 0, 3)
	var castle_lvl: int = clampi(int(Net.get_team_upgrades(0).get("castle", 0)), 0, Net.MAX_UPGRADE_LVL)
	var size_mult: float = 1.0 + float(castle_lvl) * 0.12
	var st_tex: Texture2D = _statue_textures[st_idx] if st_idx < _statue_textures.size() else null
	var st_base_y: float = h * 0.74
	if st_tex != null:
		var sw: float = 152.0 * size_mult
		var sh: float = 204.0 * size_mult
		draw_texture_rect(st_tex, Rect2(w * 0.12 - sw * 0.5, st_base_y - sh, sw, sh), false)
	else:
		StatueRig.draw_statue(self, st_idx, Vector2(w * 0.12, st_base_y), 0.65 * size_mult, 1.0)

	# العنوان الرئيسي
	var font: Font = ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(0, h * 0.285), "STICK WAR", HORIZONTAL_ALIGNMENT_CENTER, w, 68, Color(0.04, 0.03, 0.02, fade * 0.85))
		draw_string(font, Vector2(0, h * 0.275), "STICK WAR", HORIZONTAL_ALIGNMENT_CENTER, w, 68, Color(1.0, 0.96, 0.86, fade))
		draw_string(font, Vector2(0, h * 0.348), "L  E  G  A  C  Y   //   LAN", HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color("#eab308"))

	# شريط التحميل الذهبي الفخم
	var bar_w: float = clampf(w * 0.58, 340.0, 760.0)
	var bar_h: float = 28.0
	var bx: float = (w - bar_w) * 0.5
	var by: float = h * 0.78

	draw_rect(Rect2(bx - 5, by - 5, bar_w + 10, bar_h + 10), Color(0.10, 0.07, 0.04, 0.96))
	draw_rect(Rect2(bx - 2, by - 2, bar_w + 4, bar_h + 4), Color("#d6a844"))
	draw_rect(Rect2(bx, by, bar_w, bar_h), Color(0.18, 0.14, 0.10, 0.95))
	draw_rect(Rect2(bx, by, bar_w * t, bar_h), Color("#eab308"))
	draw_rect(Rect2(bx, by, bar_w * t, 9.0), Color(1.0, 0.94, 0.58, 0.78))

	# عرض الوحدات الحقيقية من الـ Rigs تسير فوق شريط التحميل
	var saved_parts: Dictionary = Net.part_upgrades.duplicate()
	for k in Net.part_upgrades.keys():
		Net.part_upgrades[k] = 3

	var walk_y: float = by - 6.0
	var dummies: Array = [d_spear, d_sword, d_archer, d_miner]
	var types: Array = ["spear", "sword", "archer", "miner"]
	for i in range(4):
		var cx: float = bx + bar_w * t - float(i) * 64.0
		if cx >= bx - 10.0:
			draw_set_transform(Vector2(cx, walk_y), 0.0, Vector2.ONE)
			match types[i]:
				"miner":  MinerRig.draw_unit(self, dummies[i])
				"sword":  SwordRig.draw_unit(self, dummies[i])
				"archer": ArcherRig.draw_unit(self, dummies[i])
				"spear":  SpearRig.draw_unit(self, dummies[i])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Net.part_upgrades = saved_parts

	if font:
		draw_string(font, Vector2(0, by + 56), "LOADING  %d%%" % int(t * 100.0), HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(1.0, 0.98, 0.92, 0.95))
