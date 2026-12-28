class_name SkinDb
extends RefCounted

const SKIN_ORDER: Array[String] = ["classic", "leaf", "ice", "lava", "bone", "purple", "voltaic", "pyro", "fur", "salvage"]
const SKIN_LABELS: Dictionary = {
	"classic": "Classic",
	"leaf": "Leaf",
	"ice": "Ice",
	"lava": "Lava",
	"bone": "Bone",
	"purple": "Vamp",
	"voltaic": "Voltaic",
	"pyro": "Pyro",
	"fur": "Fur",
	"salvage": "Salvage",
}
const SKIN_COLORS: Dictionary = {
	"classic": Color(0.82, 0.68, 0.30),
	"leaf": Color(0.32, 0.72, 0.25),
	"ice": Color(0.40, 0.80, 0.98),
	"lava": Color(0.95, 0.32, 0.12),
	"bone": Color(0.86, 0.82, 0.70),
	"purple": Color(0.62, 0.24, 0.88),
	"voltaic": Color(0.18, 0.85, 0.95),
	"pyro": Color(1.00, 0.55, 0.10),
	"fur": Color(0.72, 0.45, 0.20),
	"salvage": Color(0.55, 0.48, 0.40),
}

const PREFIXES: Dictionary = {
	"leaf": {
		"archer_quiver": "skins/leaf/archidon-leaf/archidon-quiver-leaf",
		"magi_helm": "skins/leaf/magikill-leaf/magikill-hat-leaf",
		"magi_weapon": "skins/leaf/magikill-leaf/magikill-staff-leaf",
		"miner_bag": "skins/leaf/miner-leaf/miner-bag-leaf",
		"miner_pick": "skins/leaf/miner-leaf/miner-pickaxe-leaf",
		"spear_helm": "skins/leaf/spearton-leaf/spearton-helm-leaf",
		"spear_shield": "skins/leaf/spearton-leaf/spearton-shield-leaf",
		"spear_weapon": "skins/leaf/spearton-leaf/spearton-spear-leaf",
		"sword_helm": "skins/leaf/swordwrath-leaf/swordwrath-helm-leaf",
		"sword_weapon": "skins/leaf/swordwrath-leaf/swordwrath-sword-leaf",
	},
	"ice": {
		"archer_quiver": "skins/ice/archidon-ice/archidon-quiver-ice",
		"magi_helm": "skins/ice/magikill-ice/magikill-hat-ice",
		"magi_weapon": "skins/ice/magikill-ice/magikill-staff-ice",
		"miner_bag": "skins/ice/miner-ice/miner-bag-ice",
		"miner_pick": "skins/ice/miner-ice/miner-pickaxe-ice",
		"spear_helm": "skins/ice/spearton-ice/spearton-helmet-ice",
		"spear_shield": "skins/ice/spearton-ice/spearton-shield-ice",
		"spear_weapon": "skins/ice/spearton-ice/spearton-spear-ice",
		"sword_helm": "skins/ice/swordwrath-ice/swordwrath-helm-ice",
		"sword_weapon": "skins/ice/swordwrath-ice/swordwrath-sword-ice",
	},
	"lava": {
		"archer_quiver": "skins/lava/archidon-lava/archidon-quiver-lava",
		"magi_helm": "skins/lava/magikill-lava/magikill-hat-lava",
		"magi_weapon": "skins/lava/magikill-lava/magikill-staff-lava",
		"miner_bag": "skins/lava/miner-lava/miner-bag-lava",
		"miner_pick": "skins/lava/miner-lava/miner-pickaxe-lava",
		"spear_helm": "skins/lava/spearton-lava/spearton-helm-lava",
		"spear_shield": "skins/lava/spearton-lava/spearton-shield-lava",
		"spear_weapon": "skins/lava/spearton-lava/spearton-spear-lava",
		"sword_helm": "skins/lava/swordwrath-lava/swordwrath-helm-lava",
		"sword_weapon": "skins/lava/swordwrath-lava/swordwrath-sword-lava",
	},
	"bone": {
		"archer_quiver": "skins/bone/archidon/archidon-quiver-bone",
		"magi_helm": "skins/bone/magikill/magikill-hat-bone",
		"magi_weapon": "skins/bone/magikill/magikill-staff-bone",
		"miner_bag": "skins/bone/miner/miner-bag-bone",
		"miner_pick": "skins/bone/miner/miner-pickaxe-bone",
		"spear_helm": "skins/bone/spearton/spearton-helm-bone",
		"spear_shield": "skins/bone/spearton/spearton-shield-bone",
		"spear_weapon": "skins/bone/spearton/spearton-spear-bone",
		"sword_helm": "skins/bone/swordwrath/swordwrath-helm-bone",
		"sword_weapon": "skins/bone/swordwrath/swordwrath-sword-bone",
	},
	"purple": {
		"archer_quiver": "skins/purple/archidon-purple/archidon-quiver-purple",
		"magi_helm": "skins/purple/magikill-purple/magikill-hat-purple",
		"magi_weapon": "skins/purple/magikill-purple/magikill-staff-purple",
		"miner_bag": "skins/purple/miner-purple/miner-bag-purple",
		"miner_pick": "skins/purple/miner-purple/miner-pickaxe-purple",
		"spear_helm": "skins/purple/spearton-purple/spearton-helm-purple",
		"spear_shield": "skins/purple/spearton-purple/spearton-shield-purple",
		"spear_weapon": "skins/purple/spearton-purple/spearton-spear-purple",
		"sword_helm": "skins/purple/swordwrath-purple/swordwrath-helm-purple",
		"sword_weapon": "skins/purple/swordwrath-purple/swordwrath-sword-purple",
	},
	"voltaic": {
		"archer_quiver": "skins/voltaic/archidon-voltaic/archidon-quiver-volt",
		"magi_helm": "skins/voltaic/magikill-voltaic/magikill-hat-volt",
		"magi_weapon": "skins/voltaic/magikill-voltaic/magikill-staff-volt",
		"miner_bag": "skins/voltaic/miner-voltaic/miner-bag-volt",
		"miner_pick": "skins/voltaic/miner-voltaic/miner-pickaxe-volt",
		"spear_helm": "skins/voltaic/spearton-voltaic/spearton-helm-volt",
		"spear_shield": "skins/voltaic/spearton-voltaic/spearton-shield-volt",
		"spear_weapon": "skins/voltaic/spearton-voltaic/spearton-spear-volt",
		"sword_helm": "skins/voltaic/swordwrath-voltaic/swordwrath-hat-volt",
		"sword_weapon": "skins/voltaic/swordwrath-voltaic/swordwrath-sword-volt",
	},
	"pyro": {
		"archer_quiver": "skins/pyro/archidon/archidon-quiver-pyro",
		"magi_helm": "skins/pyro/magikill/magikill-hat-pyro",
		"magi_weapon": "skins/pyro/magikill/magikill-staff-pyro",
		"miner_bag": "skins/pyro/miner/miner-bag-pyro",
		"miner_pick": "skins/pyro/miner/miner-pickaxe-pyro",
		"spear_helm": "skins/pyro/spearton/spearton-helm-pyro",
		"spear_shield": "skins/pyro/spearton/spearton-shield-pyro",
		"spear_weapon": "skins/pyro/spearton/spearton-spear-pyro",
		"sword_helm": "skins/pyro/swordwrath/swordwrath-hat-pyro",
		"sword_weapon": "skins/pyro/swordwrath/swordwrath-sword-pyro",
	},
	"fur": {
		"archer_quiver": "skins/fur/archidon-fur/archidon-quiver-fur",
		"magi_helm": "skins/fur/magikill-fur/magikill-hat-fur",
		"magi_weapon": "skins/fur/magikill-fur/magikill-staff-fur",
		"miner_bag": "skins/fur/miner-fur/miner-bag-fur",
		"miner_pick": "skins/fur/miner-fur/miner-pickaxe-fur",
		"spear_helm": "skins/fur/spearton-fur/spearton-helm-fur",
		"spear_shield": "skins/fur/spearton-fur/spearton-shield-fur",
		"spear_weapon": "skins/fur/spearton-fur/spearton-spear-fur",
		"sword_helm": "skins/fur/swordwrath-fur/swordwrath-helm-fur",
		"sword_weapon": "skins/fur/swordwrath-fur/swordwrath-sword-fur",
	},
	"salvage": {
		"archer_quiver": "skins/salvage/archidon/archidon-quiver-salvage",
		"magi_helm": "skins/salvage/magikill/magikill-hat-salvage",
		"magi_weapon": "skins/salvage/magikill/magikill-staff-salvage",
		"miner_bag": "skins/salvage/miner/miner-bag-salvage",
		"miner_pick": "skins/salvage/miner/miner-pickaxe-salvage",
		"spear_helm": "skins/salvage/spearton/spearton-helm-salvage",
		"spear_shield": "skins/salvage/spearton/spearton-shield-salvage",
		"spear_weapon": "skins/salvage/spearton/spearton-spear-salvage",
		"sword_helm": "skins/salvage/swordwrath/swordwrath-hat-salvage",
		"sword_weapon": "skins/salvage/swordwrath/swordwrath-sword-salvage",
	},
}

const GIANT_PREFIXES: Dictionary = {
	"bone": {"club": "skins/bone/giant/giant_club_bone", "helm": "skins/bone/giant/giant_helm_bone"},
	"fur": {"club": "skins/fur/giant-fur/giant_club_fur", "helm": "skins/fur/giant-fur/giant_helm_fur"},
	"ice": {"club": "skins/ice/giant-ice/giant_club_ice", "helm": "skins/ice/giant-ice/giant_helm_ice"},
	"lava": {"club": "skins/lava/giant-lava/giant_club_lava", "helm": "skins/lava/giant-lava/giant_helm_lava"},
	"leaf": {"club": "skins/leaf/giant-leaf/giant_club_leaf", "helm": "skins/leaf/giant-leaf/giant_helm_leaf"},
	"purple": {"club": "skins/purple/giant-purple/giant_club_purple", "helm": "skins/purple/giant-purple/giant_helm_purple"},
	"voltaic": {"club": "skins/voltaic/giant-voltaic/giant_club_volt", "helm": "skins/voltaic/giant-voltaic/giant_helm_volt"},
}
static func apply_unit(skel, unit_type: String, skin_id: String, lvls: Dictionary) -> void:
	if skel == null or skin_id == "" or skin_id == "classic":
		return
	if unit_type == "giant":
		var gm: Dictionary = GIANT_PREFIXES.get(skin_id, {})
		if not gm.is_empty():
			_set_att(skel, "weapon", str(gm.get("club", "")), int(lvls.get("giant_club", 0)))
			_set_att(skel, "giant-helm", str(gm.get("helm", "")), int(lvls.get("giant_helm", 0)))
		return
	var m: Dictionary = PREFIXES.get(skin_id, {})
	if m.is_empty():
		return
	match unit_type:
		"miner":
			_set_att(skel, "bag", str(m.get("miner_bag", "")), int(lvls.get("miner_bag", 0)))
			_set_att(skel, "weapon", str(m.get("miner_pick", "")), int(lvls.get("miner_pickaxe", 0)))
		"sword":
			_set_att(skel, "weapon", str(m.get("sword_weapon", "")), int(lvls.get("sword_blade", 0)))
			_set_att(skel, "helm", str(m.get("sword_helm", "")), int(lvls.get("sword_helm", 0)))
		"archer":
			_set_att(skel, "Quiver1", str(m.get("archer_quiver", "")), int(lvls.get("archer_quiver", 0)))
		"spear":
			_set_att(skel, "weapon", str(m.get("spear_weapon", "")), int(lvls.get("spear_spear", 0)))
			_set_att(skel, "helm", str(m.get("spear_helm", "")), int(lvls.get("spear_helm", 0)))
			_set_att(skel, "Arrow1", str(m.get("spear_shield", "")), int(lvls.get("spear_shield", 0)))
		"magikill":
			_set_att(skel, "weapon", str(m.get("magi_weapon", "")), int(lvls.get("magikill_staff", 0)))
			_set_att(skel, "helm", str(m.get("magi_helm", "")), int(lvls.get("magikill_hat", 0)))

static func _set_att(skel, slot_name: String, prefix: String, lvl: int) -> void:
	if prefix == "":
		return
	var lv: int = clampi(lvl, 0, 3)
	skel.set_attachment(slot_name, "%s-%d" % [prefix, lv])
