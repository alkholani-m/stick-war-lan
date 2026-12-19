extends Node2D
const VIEW_W: float = 1152.0
const VIEW_H: float = 648.0
var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var points_label: Label = null
var cards: Dictionary = {}

const UPGRADE_DEFS: Array = [
	{"key": "weapon", "title": "WEAPONS", "desc": "+22% DMG  |  BLADE TIER",  "tex": "res://assets/weapons/sword.png",       "col": Color(0.95, 0.38, 0.32)},
	{"key": "armor",  "title": "ARMOR",   "desc": "+22% HP   |  SHIELD TIER", "tex": "res://assets/weapons/shield_tower.png","col": Color(0.24, 0.72, 1.0)},
	{"key": "miner",  "title": "MINERS",  "desc": "+35 GOLD  |  BAG & SPEED", "tex": "res://assets/weapons/pickaxe.png",     "col": Color(0.96, 0.80, 0.24)},
	{"key": "castle", "title": "FORT",    "desc": "TENTS -> STONE CASTLE",    "tex": "res://assets/icons/cmd_garrison.png",  "col": Color(0.24, 0.88, 0.64)},
]

func _ready() -> void:
	ui_layer = CanvasLayer.new(); add_child(ui_layer)
	root_ctrl = Control.new(); root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.offset_right = VIEW_W; root_ctrl.offset_bottom = VIEW_H; ui_layer.add_child(root_ctrl)

	var title = _make_label(0, 30, VIEW_W, 48, "ARMORY  //  UPGRADES", 34, Color(0.96, 0.98, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root_ctrl.add_child(title)
	points_label = _make_label(0, 82, VIEW_W, 30, "POINTS: %d" % Net.upgrade_points, 20, Color(0.98, 0.82, 0.24))
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root_ctrl.add_child(points_label)

	var back_btn = Button.new(); back_btn.offset_left = 28; back_btn.offset_top = 28; back_btn.offset_right = 142; back_btn.offset_bottom = 70
	back_btn.text = "<  BACK"; back_btn.focus_mode = Control.FOCUS_NONE
	var bsb = StyleBoxFlat.new(); bsb.bg_color = Color(0.11, 0.16, 0.24); bsb.corner_radius_top_left = 8; bsb.corner_radius_top_right = 8; bsb.corner_radius_bottom_left = 8; bsb.corner_radius_bottom_right = 8
	bsb.border_width_left = 2; bsb.border_width_right = 2; bsb.border_width_top = 2; bsb.border_width_bottom = 2; bsb.border_color = Color(0.28, 0.42, 0.58)
	back_btn.add_theme_stylebox_override("normal", bsb)
	back_btn.pressed.connect(func(): Sfx.play("drum"); get_tree().change_scene_to_file("res://main_menu.tscn"))
	root_ctrl.add_child(back_btn)
	_rebuild_cards()

func _rebuild_cards() -> void:
	for k in cards.keys():
		if is_instance_valid(cards[k]): cards[k].queue_free()
	cards.clear()
	if points_label: points_label.text = "POINTS: %d" % Net.upgrade_points
	for i in range(UPGRADE_DEFS.size()):
		var d: Dictionary = UPGRADE_DEFS[i]; var key: String = d["key"]; var lvl: int = int(Net.local_upgrades[key]); var tint: Color = Net.get_tier_tint(lvl)
		var card = Panel.new(); card.offset_left = 86.0 + float(i) * 252.0; card.offset_top = 148; card.offset_right = card.offset_left + 228.0; card.offset_bottom = 528
		var sb = StyleBoxFlat.new(); sb.bg_color = Color(0.075, 0.105, 0.165, 0.96); sb.corner_radius_top_left = 14; sb.corner_radius_top_right = 14; sb.corner_radius_bottom_left = 14; sb.corner_radius_bottom_right = 14
		sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2; sb.border_color = d["col"]
		card.add_theme_stylebox_override("panel", sb); root_ctrl.add_child(card)
		var cb = Panel.new(); cb.offset_left = 64; cb.offset_top = 34; cb.offset_right = 164; cb.offset_bottom = 134
		var csb = StyleBoxFlat.new(); csb.bg_color = Color(tint.r, tint.g, tint.b, 0.14); csb.corner_radius_top_left = 50; csb.corner_radius_top_right = 50; csb.corner_radius_bottom_left = 50; csb.corner_radius_bottom_right = 50
		csb.border_width_left = 3; csb.border_width_right = 3; csb.border_width_top = 3; csb.border_width_bottom = 3; csb.border_color = Color(tint.r, tint.g, tint.b, 0.72)
		cb.add_theme_stylebox_override("panel", csb); card.add_child(cb)
		if ResourceLoader.exists(d["tex"]):
			var tr = TextureRect.new(); tr.texture = load(d["tex"]); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.self_modulate = tint; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; tr.offset_left = 16; tr.offset_top = 16; tr.offset_right = 84; tr.offset_bottom = 84; cb.add_child(tr)
		var tl = _make_label(0, 148, 228, 30, d["title"], 22, Color(0.96, 0.98, 1.0)); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(tl)
		var dl = _make_label(10, 180, 208, 28, d["desc"], 12, Color(0.66, 0.76, 0.88)); dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(dl)
		for p in range(3):
			var pip = ColorRect.new(); pip.offset_left = 48 + p * 48; pip.offset_top = 232; pip.offset_right = pip.offset_left + 36; pip.offset_bottom = 248
			pip.color = tint if p < lvl else Color(0.18, 0.22, 0.30); card.add_child(pip)
		var tier_names: Array = ["STANDARD", "STEEL", "GOLDEN", "ROYAL"]
		var lv_lbl = _make_label(0, 260, 228, 24, "TIER: %s  (%d/3)" % [tier_names[lvl], lvl], 13, tint); lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(lv_lbl)
		var up_btn = Button.new(); up_btn.offset_left = 28; up_btn.offset_top = 304; up_btn.offset_right = 200; up_btn.offset_bottom = 354; up_btn.focus_mode = Control.FOCUS_NONE
		var can_up: bool = Net.upgrade_points > 0 and lvl < Net.MAX_UPGRADE_LVL
		up_btn.text = "MAX" if lvl >= Net.MAX_UPGRADE_LVL else "UPGRADE  (-1)"; up_btn.disabled = not can_up
		var usb = StyleBoxFlat.new(); usb.bg_color = d["col"].darkened(0.25) if can_up else Color(0.16, 0.18, 0.24)
		usb.corner_radius_top_left = 9; usb.corner_radius_top_right = 9; usb.corner_radius_bottom_left = 9; usb.corner_radius_bottom_right = 9
		up_btn.add_theme_stylebox_override("normal", usb)
		var ukey: String = key
		up_btn.pressed.connect(func():
			if Net.buy_upgrade(ukey): Sfx.play("coin"); _rebuild_cards()
		)
		card.add_child(up_btn); cards[key] = card

func _make_label(x: float, y: float, w: float, h: float, txt: String, fsize: int, col: Color) -> Label:
	var lbl = Label.new(); lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize); lbl.add_theme_color_override("font_color", col)
	return lbl

func _draw() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.04, 0.055, 0.09))
	draw_rect(Rect2(0, 0, VIEW_W, 4), Color(0.18, 0.76, 0.96))
	draw_rect(Rect2(0, VIEW_H - 4, VIEW_W, 4), Color(0.95, 0.78, 0.22))
