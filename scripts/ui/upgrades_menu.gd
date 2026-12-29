extends Node2D

var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var points_label: Label = null
var tab_upg: Button = null
var tab_st: Button = null
var active_tab: String = "upgrades"
var panel_content: Control = null
var anim_t: float = 0.0

var selected_part: String = "castle"
var info_panel: Panel = null
var info_title: Label = null
var info_lvl_lbl: Label = null
var info_pips: Array = []
var btn_upgrade: Button = null
var btn_refund: Button = null
var _part_buttons: Dictionary = {}
var _flash_part: String = ""
var _flash_timer: float = 0.0

const STATUE_TEX_PATHS: Array = [
	"res://assets/statue_sword.png",
	"res://assets/statue_spear.png",
	"res://assets/statue_archer.png",
	"res://assets/statue_giant.png",
]
var _statue_textures: Array = []

# عرض حي وحقيقي لشخصية Spine داخل شاشة الترقيات مع دمج Skins الترقيات الفعلية (0..3)
class UnitShowcase extends Control:
	var rig_type: String = "sword"
	var _spine: SpineSprite = null
	var _spine_scale: float = 0.21

	func _init(p_type: String, p_sc: float) -> void:
		rig_type = p_type
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_spine_scale = p_sc

	func _ready() -> void:
		if not SpineConfig.has_spine(rig_type):
			return
		var cfg: Dictionary = SpineConfig.get_cfg(rig_type)
		var data_path: String = str(cfg.get("res_path", SpineConfig.SPINE_DATA_PATH))
		var res: SpineSkeletonDataResource = load(data_path)
		if res == null:
			return
		_spine = SpineSprite.new()
		_spine.skeleton_data_res = res
		add_child(_spine)
		if "default_mix" in res:
			res.default_mix = 0.12

		var skins: Array = cfg.get("skins", ["default", "default"])
		var base_skin_name: String = str(skins[0]) if skins.size() > 0 else "default"
		var skel = _spine.get_skeleton()
		if skel != null:
			skel.set_skin_by_name(base_skin_name)
			skel.set_slots_to_setup_pose()
			add_to_group("unit_showcases")
			_apply_upgrade_skins(skel, base_skin_name)

		var cfg_scale: float = float(cfg.get("scale", SpineConfig.BASE_UNIT_SCALE))
		_spine_scale = cfg_scale * 0.95
		if rig_type == "giant":
			_spine_scale *= (1.0 + float(clampi(Net.get_part_level("giant_helm"), 0, 3)) * 0.08)
		_spine.scale = Vector2(_spine_scale, _spine_scale)
		_spine.position = Vector2(size.x * 0.5, size.y - 10.0)

		var anims: Dictionary = cfg.get("anims", {})
		var idle_anim: String = str(anims.get("idle", ""))
		if not idle_anim.is_empty():
			var state = _spine.get_animation_state()
			if state != null:
				state.set_animation(idle_anim, true, 0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and _spine != null:
			_spine.position = Vector2(size.x * 0.5, size.y - 10.0)

	func _apply_upgrade_skins(skel, _base_skin_name: String) -> void:
		if Net.selected_skin != "classic":
			var lvls: Dictionary = {
				"miner_bag": Net.get_part_level("miner_bag"),
				"miner_pickaxe": Net.get_part_level("miner_pickaxe"),
				"sword_blade": Net.get_part_level("sword_blade"),
				"sword_helm": Net.get_part_level("sword_helm"),
				"archer_quiver": Net.get_part_level("archer_quiver"),
				"spear_spear": Net.get_part_level("spear_spear"),
				"spear_helm": Net.get_part_level("spear_helm"),
				"spear_shield": Net.get_part_level("spear_shield"),
				"magikill_staff": Net.get_part_level("magikill_staff"),
				"magikill_hat": Net.get_part_level("magikill_hat"),
				"giant_club": Net.get_part_level("giant_club"),
				"giant_helm": Net.get_part_level("giant_helm"),
			}
			SkinDb.apply_unit(skel, rig_type, Net.selected_skin, lvls)
			return
		match rig_type:
			"miner":
				var b_lvl: int = clampi(Net.get_part_level("miner_bag"), 0, 3)
				var p_lvl: int = clampi(Net.get_part_level("miner_pickaxe"), 0, 3)
				if b_lvl > 0:
					skel.set_attachment("bag", "upgrades/minerbag%d" % b_lvl)
				if p_lvl > 0:
					skel.set_attachment("weapon", "upgrades/miner%d" % p_lvl)
			"sword":
				var w_lvl: int = clampi(Net.get_part_level("sword_blade"), 0, 3)
				var h_lvl: int = clampi(Net.get_part_level("sword_helm"), 0, 3)
				if w_lvl > 0:
					skel.set_attachment("weapon", "upgrades/Sword%d" % w_lvl)
				if h_lvl > 0:
					skel.set_attachment("helm", "upgrades/swordhelm%d" % h_lvl)
			"archer":
				var q_lvl: int = clampi(Net.get_part_level("archer_quiver"), 0, 3)
				if q_lvl > 0:
					skel.set_attachment("Quiver1", "upgrades/archidonquiver%d" % q_lvl)
			"spear":
				var sp_lvl: int = clampi(Net.get_part_level("spear_spear"), 0, 3)
				var sh_lvl: int = clampi(Net.get_part_level("spear_helm"), 0, 3)
				if sp_lvl == 1:
					skel.set_attachment("weapon", "upgrades/speartanspear2")
				elif sp_lvl == 2:
					skel.set_attachment("weapon", "upgrades/speartanspear3")
				elif sp_lvl >= 3:
					skel.set_attachment("weapon", "upgrades/golden-spearton-spear")
				if sh_lvl == 1:
					skel.set_attachment("helm", "upgrades/speartanhelm2")
				elif sh_lvl == 2:
					skel.set_attachment("helm", "upgrades/speartanhelm3")
				elif sh_lvl >= 3:
					skel.set_attachment("helm", "upgrades/golden-spearton-helm")
				var sd_lvl: int = clampi(Net.get_part_level("spear_shield"), 0, 3)
				if sd_lvl > 0:
					skel.set_attachment("Arrow1", "classic-spearton-shield-%d" % sd_lvl)
			"magikill":
				var st_lvl: int = clampi(Net.get_part_level("magikill_staff"), 0, 3)
				var mh_lvl: int = clampi(Net.get_part_level("magikill_hat"), 0, 3)
				if st_lvl > 0:
					skel.set_attachment("weapon", "upgrades/magikillstaff%d" % st_lvl)
				if mh_lvl > 0:
					skel.set_attachment("helm", "upgrades/magikillhat%d" % mh_lvl)


# زر مربع ترقية يمتلئ بسائل أخضر (ثلث 1/3 لكل مستوى)
class LiquidUpgradeSlot extends Button:
	var level: int = 0
	var is_selected: bool = false
	var wave_t: float = 0.0
	func _init(p_level: int, p_sel: bool) -> void:
		level = p_level
		is_selected = p_sel
		focus_mode = Control.FOCUS_NONE
		flat = true
	func _process(delta: float) -> void:
		wave_t += delta
		queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.10, 0.09, 0.07, 0.92), true)
		if level > 0:
			var frac: float = clampf(float(level) / 3.0, 0.0, 1.0)
			var fill_h: float = (size.y - 6.0) * frac
			var top_y: float = size.y - 3.0 - fill_h
			var wave_off: float = sin(wave_t * 4.0) * 1.4 if frac < 1.0 else 0.0
			var liq_pts := PackedVector2Array([
				Vector2(3.0, size.y - 3.0),
				Vector2(3.0, top_y + wave_off),
				Vector2(size.x * 0.5, top_y - wave_off),
				Vector2(size.x - 3.0, top_y + wave_off),
				Vector2(size.x - 3.0, size.y - 3.0)
			])
			draw_colored_polygon(liq_pts, Color("#16a34a"))
			draw_line(
				Vector2(4.0, top_y + wave_off + 1.5),
				Vector2(size.x - 4.0, top_y + wave_off + 1.5),
				Color("#86efac"), 2.0, true
			)
		var border_col: Color = Color.WHITE if is_selected else Color("#d6a844")
		draw_rect(r, border_col, false, 3.0 if is_selected else 2.0)
		var font: Font = ThemeDB.fallback_font
		if font:
			var txt: String = "%d/3" % level
			draw_string(font, Vector2(0, size.y * 0.5 + 5.0), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color.WHITE)

class StatuePreview extends Control:
	var idx: int = 0
	var tex: Texture2D = null
	func _init(p_idx: int, p_tex: Texture2D) -> void:
		idx = p_idx
		tex = p_tex
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if tex != null:
			var w: float = size.x * 0.86
			var h: float = size.y * 0.94
			draw_texture_rect(tex, Rect2((size.x - w) * 0.5, size.y - h, w, h), false)
		else:
			StatueRig.draw_statue(self, idx, Vector2(size.x * 0.5, size.y - 8.0), 0.48, 1.0)

const STATUE_NAMES: Array = [
	"SWORDWRATH STATUE", "SPEARTON STATUE", "ARCHIDON STATUE", "GIANT STATUE"
]

const CAMP_SLOTS: Array = [
	{
		"rig": "miner", "sc": 0.96, "x_frac": 0.21,
		"parts": [
			{"key": "miner_bag",     "label": "حقيبة العامل", "dx": -56.0, "dy": -52.0},
			{"key": "miner_pickaxe", "label": "فأس العامل",   "dx":  48.0, "dy": -88.0},
		]
	},
	{
		"rig": "sword", "sc": 1.00, "x_frac": 0.34,
		"parts": [
			{"key": "sword_blade", "label": "سيف السياف",   "dx":  50.0, "dy": -62.0},
			{"key": "sword_helm",  "label": "خوذة السياف",  "dx": -12.0, "dy": -126.0},
		]
	},
	{
		"rig": "archer", "sc": 0.98, "x_frac": 0.47,
		"parts": [
			{"key": "archer_quiver", "label": "سهام وجعبة الرامي", "dx": 42.0, "dy": -84.0},
		]
	},
	{
		"rig": "spear", "sc": 1.00, "x_frac": 0.61,
		"parts": [
			{"key": "spear_shield", "label": "درع الرماح",  "dx":  56.0, "dy": -48.0},
			{"key": "spear_spear",  "label": "رمح الرماح",  "dx": -52.0, "dy": -60.0},
			{"key": "spear_helm",   "label": "خوذة الرماح", "dx":   0.0, "dy": -132.0},
		]
	},
	{
		"rig": "magikill", "sc": 0.96, "x_frac": 0.74,
		"parts": [
			{"key": "magikill_staff", "label": "عصا الساحر",  "dx":  48.0, "dy": -72.0},
			{"key": "magikill_hat",   "label": "قبعة الساحر", "dx": -12.0, "dy": -132.0},
		]
	},
	{
		"rig": "giant", "sc": 1.38, "x_frac": 0.88,
		"parts": [
			{"key": "giant_club", "label": "هراوة العملاق", "dx":  56.0, "dy": -98.0},
			{"key": "giant_helm", "label": "حجم وصحة العملاق", "dx": -48.0, "dy": -148.0},
		]
	},
]

func _get_part_label(part_key: String) -> String:
	if part_key == "castle":
		return "حجم وقوة التمثال"
	for s in CAMP_SLOTS:
		for p in s["parts"]:
			if p["key"] == part_key:
				return p["label"]
	return part_key

func _get_castle_lvl() -> int:
	return clampi(int(Net.get_team_upgrades(0).get("castle", 0)), 0, Net.MAX_UPGRADE_LVL)

func _ready() -> void:
	var skin_panel := PanelContainer.new()
	skin_panel.name = "SkinPickerPanel"
	skin_panel.visible = false
	skin_panel.position = Vector2(20, 130)
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color(0.08, 0.08, 0.12, 0.92)
	sp_sb.border_color = Color(0.85, 0.72, 0.35, 0.9)
	sp_sb.set_border_width_all(2)
	sp_sb.set_corner_radius_all(10)
	sp_sb.set_content_margin_all(10)
	skin_panel.add_theme_stylebox_override("panel", sp_sb)
	var skin_grid := GridContainer.new()
	skin_grid.columns = 5
	skin_grid.add_theme_constant_override("h_separation", 8)
	skin_grid.add_theme_constant_override("v_separation", 8)
	skin_panel.add_child(skin_grid)
	var skin_btn := Button.new()
	skin_btn.name = "SkinCycleButton"
	skin_btn.text = "SKINS: %s ▾" % str(SkinDb.SKIN_LABELS.get(Net.selected_skin, "Classic"))
	skin_btn.custom_minimum_size = Vector2(180, 42)
	skin_btn.position = Vector2(20, 80)
	skin_btn.pressed.connect(func(): skin_panel.visible = not skin_panel.visible)
	for sid in SkinDb.SKIN_ORDER:
		var item_btn := Button.new()
		item_btn.text = str(SkinDb.SKIN_LABELS.get(sid, sid.capitalize()))
		item_btn.custom_minimum_size = Vector2(96, 48)
		var ib_sb := StyleBoxFlat.new()
		ib_sb.bg_color = SkinDb.SKIN_COLORS.get(sid, Color(0.3, 0.3, 0.3))
		ib_sb.set_corner_radius_all(6)
		ib_sb.border_color = Color.WHITE if sid == Net.selected_skin else Color(0, 0, 0, 0.5)
		ib_sb.set_border_width_all(3 if sid == Net.selected_skin else 1)
		item_btn.add_theme_stylebox_override("normal", ib_sb)
		item_btn.add_theme_color_override("font_color", Color.BLACK if sid in ["classic", "bone", "ice", "voltaic"] else Color.WHITE)
		item_btn.pressed.connect(func():
			Net.selected_skin = sid
			skin_panel.visible = false
			get_tree().reload_current_scene()
		)
		skin_grid.add_child(item_btn)

	_statue_textures.clear()
	for spath in STATUE_TEX_PATHS:
		if ResourceLoader.exists(spath):
			_statue_textures.append(load(spath))
		else:
			_statue_textures.append(null)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_ctrl)

	var back_btn = _make_wood_btn(24, 18, 126, 46, "<  BACK", 17)
	back_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	root_ctrl.add_child(back_btn)

	tab_upg = _make_wood_btn(0, 18, 180, 46, "UPGRADES", 19, Color(0.86, 0.42, 0.10))
	tab_upg.pressed.connect(func():
		active_tab = "upgrades"
		Sfx.play("coin")
		_rebuild_panel()
	)
	root_ctrl.add_child(tab_upg)

	tab_st = _make_wood_btn(0, 18, 180, 46, "STATUES", 19, Color(0.88, 0.68, 0.12))
	tab_st.pressed.connect(func():
		active_tab = "statues"
		Sfx.play("horn")
		_rebuild_panel()
	)
	root_ctrl.add_child(tab_st)

	points_label = _make_label(0, 18, 220, 46, "PTS: %d" % Net.upgrade_points, 24, Color(1.0, 0.90, 0.25))
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root_ctrl.add_child(points_label)

	panel_content = Control.new()
	panel_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(panel_content)
	root_ctrl.add_child(skin_btn)
	root_ctrl.add_child(skin_panel)

	_build_info_panel()

	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	_rebuild_panel()

func _build_info_panel() -> void:
	info_panel = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.17, 0.08, 0.95)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.86, 0.68, 0.26)
	info_panel.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(info_panel)

	info_title = _make_label(14, 10, 290, 28, "", 19, Color(1.0, 0.94, 0.72))
	info_panel.add_child(info_title)

	info_lvl_lbl = _make_label(14, 38, 180, 22, "LEVEL 0 / 3", 13, Color(0.90, 0.88, 0.80))
	info_panel.add_child(info_lvl_lbl)

	info_pips.clear()
	for i in range(4):
		var pip := ColorRect.new()
		pip.offset_left = 14.0 + float(i) * 32.0
		pip.offset_top = 66.0
		pip.offset_right = pip.offset_left + 26.0
		pip.offset_bottom = 80.0
		info_panel.add_child(pip)
		info_pips.append(pip)

	btn_upgrade = _make_wood_btn(14, 92, 138, 38, "ترقية (+1)", 15, Color(0.16, 0.62, 0.28))
	btn_upgrade.pressed.connect(func():
		var ok: bool = false
		if selected_part == "castle":
			ok = Net.buy_upgrade("castle")
		else:
			ok = Net.buy_part_upgrade(selected_part)
		if ok:
			_flash_part = selected_part
			_flash_timer = 0.65
			Sfx.play("coin")
			_rebuild_panel()
	)
	info_panel.add_child(btn_upgrade)

	btn_refund = _make_wood_btn(164, 92, 138, 38, "حذف (-1)", 15, Color(0.76, 0.20, 0.16))
	btn_refund.pressed.connect(func():
		var ok: bool = false
		if selected_part == "castle":
			ok = Net.refund_upgrade("castle")
		else:
			ok = Net.refund_part_upgrade(selected_part)
		if ok:
			Sfx.play("drum")
			_rebuild_panel()
	)
	info_panel.add_child(btn_refund)

func _refresh_info_panel() -> void:
	if not info_panel:
		return
	info_panel.visible = (active_tab == "upgrades")
	if active_tab != "upgrades":
		return
	var lvl: int = _get_castle_lvl() if selected_part == "castle" else Net.get_part_level(selected_part)
	info_title.text = _get_part_label(selected_part)
	info_lvl_lbl.text = "المستوى: %d / %d" % [lvl, Net.MAX_UPGRADE_LVL]
	for i in range(4):
		info_pips[i].color = Color("#16a34a") if i <= lvl and i > 0 else (Color("#475569") if i == 0 else Color(0.10, 0.10, 0.12, 0.78))
	btn_upgrade.disabled = (Net.upgrade_points <= 0 or lvl >= Net.MAX_UPGRADE_LVL)
	btn_refund.disabled = (lvl <= 0)

func _layout_ui() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y
	if tab_upg:
		tab_upg.offset_left = w * 0.5 - 190.0
		tab_upg.offset_right = tab_upg.offset_left + 180.0
	if tab_st:
		tab_st.offset_left = w * 0.5 + 10.0
		tab_st.offset_right = tab_st.offset_left + 180.0
	if points_label:
		points_label.offset_left = w - 246.0
		points_label.offset_right = w - 24.0
	if info_panel:
		info_panel.offset_left = w - 340.0
		info_panel.offset_top = 74.0
		info_panel.offset_right = w - 22.0
		info_panel.offset_bottom = 216.0
	if panel_content:
		panel_content.offset_left = 0; panel_content.offset_right = w
		panel_content.offset_top = 0; panel_content.offset_bottom = h

func _process(delta: float) -> void:
	anim_t += delta
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	queue_redraw()

func _rebuild_panel() -> void:
	if points_label:
		points_label.text = "PTS: %d" % Net.upgrade_points
	for ch in panel_content.get_children():
		ch.queue_free()
	_part_buttons.clear()

	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	if active_tab == "upgrades":
		var ground_y: float = h * 0.78

		var c_lvl: int = _get_castle_lvl()
		var c_btn := LiquidUpgradeSlot.new(c_lvl, selected_part == "castle")
		c_btn.offset_left = w * 0.095 - 18.0
		c_btn.offset_top = ground_y + 12.0
		c_btn.offset_right = c_btn.offset_left + 36.0
		c_btn.offset_bottom = c_btn.offset_top + 36.0
		c_btn.pressed.connect(func():
			selected_part = "castle"
			Sfx.play("coin")
			_rebuild_panel()
		)
		panel_content.add_child(c_btn)
		_part_buttons["castle"] = c_btn

		for slot in CAMP_SLOTS:
			var cx: float = w * float(slot["x_frac"])
			var sc_box := UnitShowcase.new(slot["rig"], float(slot["sc"]))
			sc_box.offset_left = cx - 72.0
			sc_box.offset_top = ground_y - 178.0
			sc_box.offset_right = cx + 72.0
			sc_box.offset_bottom = ground_y + 2.0
			panel_content.add_child(sc_box)

			for p in slot["parts"]:
				var pkey: String = p["key"]
				var plvl: int = Net.get_part_level(pkey)
				var is_sel: bool = (pkey == selected_part)
				var btn := LiquidUpgradeSlot.new(plvl, is_sel)
				btn.offset_left = cx + float(p["dx"]) - 18.0
				btn.offset_top = ground_y + float(p["dy"]) - 18.0
				btn.offset_right = btn.offset_left + 36.0
				btn.offset_bottom = btn.offset_top + 36.0
				btn.pressed.connect(func():
					selected_part = pkey
					Sfx.play("coin")
					_rebuild_panel()
				)
				panel_content.add_child(btn)
				_part_buttons[pkey] = btn
	else:
		var count: int = STATUE_NAMES.size()
		var card_w: float = 216.0; var gap: float = 22.0
		var total_w: float = float(count) * card_w + float(count - 1) * gap
		var start_x: float = (w - total_w) * 0.5; var card_y: float = h * 0.34
		for i in range(count):
			var is_sel: bool = (Net.local_statue == i)
			var card = Button.new()
			card.offset_left = start_x + float(i) * (card_w + gap); card.offset_top = card_y
			card.offset_right = card.offset_left + card_w; card.offset_bottom = card_y + 278.0
			card.focus_mode = Control.FOCUS_NONE
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.24, 0.15, 0.08, 0.94) if is_sel else Color(0.14, 0.09, 0.05, 0.86)
			sb.set_corner_radius_all(14); sb.set_border_width_all(4 if is_sel else 2)
			sb.border_color = Color(0.98, 0.82, 0.24) if is_sel else Color(0.56, 0.42, 0.24)
			card.add_theme_stylebox_override("normal", sb); card.add_theme_stylebox_override("hover", sb); card.add_theme_stylebox_override("pressed", sb)
			var idx: int = i
			card.pressed.connect(func(): Net.local_statue = idx; Sfx.play("horn"); _rebuild_panel())
			panel_content.add_child(card)
			var tex: Texture2D = _statue_textures[i] if i < _statue_textures.size() else null
			var prev = StatuePreview.new(i, tex)
			prev.offset_left = 10; prev.offset_top = 12; prev.offset_right = card_w - 10; prev.offset_bottom = 182
			card.add_child(prev)
			var nl = _make_label(6, 186, card_w - 12, 28, STATUE_NAMES[i], 15, Color(1.0, 0.90, 0.32) if is_sel else Color(0.95, 0.90, 0.80))
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(nl)
			var eq = _make_label(0, 222, card_w, 28, "✓ EQUIPPED" if is_sel else "SELECT", 15, Color(0.32, 0.96, 0.45) if is_sel else Color(0.84, 0.78, 0.66))
			eq.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(eq)
	_refresh_info_panel()

func _make_wood_btn(x: float, y: float, w: float, h: float, txt: String, fsize: int, bg: Color = Color(0.46, 0.28, 0.12)) -> Button:
	var btn = Button.new()
	btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h
	btn.text = txt; btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", fsize); btn.add_theme_color_override("font_color", Color.WHITE)
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg; sb.set_corner_radius_all(10); sb.set_border_width_all(3); sb.border_color = Color(0.82, 0.64, 0.28)
	btn.add_theme_stylebox_override("normal", sb); btn.add_theme_stylebox_override("hover", sb); btn.add_theme_stylebox_override("pressed", sb)
	return btn

func _make_label(x: float, y: float, w: float, h: float, txt: String, fsize: int, col: Color) -> Label:
	var lbl = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize); lbl.add_theme_color_override("font_color", col)
	return lbl

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x; var h: float = vp.y

	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.65), Vector2(0, h * 0.65)])
	var sky_cols := PackedColorArray([Color(0.20, 0.48, 0.84), Color(0.20, 0.48, 0.84), Color(0.68, 0.86, 0.99), Color(0.68, 0.86, 0.99)])
	draw_polygon(sky_pts, sky_cols)

	var horizon_y: float = h * 0.56
	for tx_frac in [0.06, 0.14, 0.22, 0.78, 0.86, 0.94]:
		_draw_small_tent(w * tx_frac, horizon_y)

	var hill_pts := PackedVector2Array([Vector2(0, h)])
	var hill_cols := PackedColorArray([Color(0.08, 0.52, 0.10)])
	for i in range(25):
		var t: float = float(i) / 24.0
		hill_pts.append(Vector2(t * w, h * 0.58 - sin(t * PI) * (h * 0.12)))
		hill_cols.append(Color(0.18, 0.76, 0.20))
	hill_pts.append(Vector2(w, h)); hill_cols.append(Color(0.08, 0.52, 0.10))
	draw_polygon(hill_pts, hill_cols)

	if active_tab != "upgrades":
		return

	_draw_main_tent(w * 0.50, h * 0.52)

	var ground_y: float = h * 0.78
	var st_idx: int = clampi(Net.local_statue, 0, 3)
	var st_tex: Texture2D = _statue_textures[st_idx] if st_idx < _statue_textures.size() else null

	var size_mult: float = 1.0 + float(_get_castle_lvl()) * 0.12
	if st_tex != null:
		var sw: float = 148.0 * size_mult
		var sh: float = 198.0 * size_mult
		draw_texture_rect(st_tex, Rect2(w * 0.095 - sw * 0.5, ground_y - sh + 4.0, sw, sh), false)
	else:
		StatueRig.draw_statue(self, st_idx, Vector2(w * 0.095, ground_y - 16.0), 0.72 * size_mult, 1.0)

	for slot in CAMP_SLOTS:
		var cx: float = w * float(slot["x_frac"])
		_draw_sculpted_rock(cx, ground_y)

func _draw_small_tent(cx: float, base_y: float) -> void:
	var outline := Color(0.10, 0.12, 0.14)
	var tent := PackedVector2Array([Vector2(cx - 34, base_y), Vector2(cx, base_y - 64), Vector2(cx + 34, base_y)])
	draw_colored_polygon(tent, Color(0.30, 0.36, 0.38))
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 10, base_y), Vector2(cx, base_y - 44), Vector2(cx + 10, base_y)]), Color(0.95, 0.80, 0.22))
	draw_polyline(PackedVector2Array([tent[0], tent[1], tent[2]]), outline, 2.0, true)

func _draw_main_tent(cx: float, base_y: float) -> void:
	var outline := Color(0.12, 0.08, 0.06)
	var body := PackedVector2Array([
		Vector2(cx - 98, base_y + 20), Vector2(cx - 64, base_y - 54),
		Vector2(cx, base_y - 118), Vector2(cx + 64, base_y - 54), Vector2(cx + 98, base_y + 20)
	])
	draw_colored_polygon(body, Color(0.32, 0.42, 0.44))
	draw_polyline(PackedVector2Array([body[0], body[1], body[2], body[3], body[4], body[0]]), outline, 2.6, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 62, base_y - 52), Vector2(cx + 62, base_y - 52), Vector2(cx + 48, base_y - 34),
		Vector2(cx + 24, base_y - 46), Vector2(cx, base_y - 30), Vector2(cx - 24, base_y - 46), Vector2(cx - 48, base_y - 34)
	]), Color(0.84, 0.24, 0.14))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 26, base_y + 18), Vector2(cx - 22, base_y - 36),
		Vector2(cx + 22, base_y - 36), Vector2(cx + 26, base_y + 18)
	]), Color(0.96, 0.72, 0.24))
	var wave: float = sin(anim_t * 4.5) * 4.0
	draw_line(Vector2(cx, base_y - 118), Vector2(cx, base_y - 148), outline, 3.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx, base_y - 148), Vector2(cx - 28, base_y - 140 + wave), Vector2(cx, base_y - 130)
	]), Color(0.88, 0.26, 0.14))

func _draw_sculpted_rock(cx: float, cy: float) -> void:
	var outline := Color(0.24, 0.26, 0.28)
	var rock := PackedVector2Array([
		Vector2(cx - 44, cy + 14), Vector2(cx - 38, cy - 6),
		Vector2(cx - 12, cy - 12), Vector2(cx + 18, cy - 10),
		Vector2(cx + 42, cy - 2),  Vector2(cx + 46, cy + 14)
	])
	draw_colored_polygon(rock, Color(0.56, 0.58, 0.60))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 38, cy - 6), Vector2(cx - 12, cy - 12),
		Vector2(cx + 18, cy - 10), Vector2(cx + 42, cy - 2),
		Vector2(cx + 10, cy + 2), Vector2(cx - 22, cy + 2)
	]), Color(0.72, 0.74, 0.76))
	draw_polyline(PackedVector2Array([rock[0], rock[1], rock[2], rock[3], rock[4], rock[5], rock[0]]), outline, 2.0, true)

func _refresh_all_showcases() -> void:
	for sc in get_tree().get_nodes_in_group("unit_showcases"):
		if sc.has_method("_apply_upgrade_skins") and sc.get("_spine") != null:
			var sk = sc._spine.get_skeleton()
			if sk != null:
				sc._apply_upgrade_skins(sk, "")
