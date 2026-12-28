class_name SwordBehavior
extends RefCounted

const JUMP_COOLDOWN: float = 10.0
const JUMP_COOLDOWN_UC: float = 5.0

static func play_attack(u: Node2D, is_opening_leap: bool) -> void:
	var cfg: Dictionary = SpineConfig.get_cfg("sword")
	var durs: Dictionary = cfg.get("durations", {})
	var hits: Dictionary = cfg.get("hit_times", {})
	if is_opening_leap:
		u._sword_leap_alt = not u._sword_leap_alt
		u._atk_anim_type = "leap2" if u._sword_leap_alt else "leap"
		u._atk_duration = float(durs.get(u._atk_anim_type, 1.3333))
		u._atk_hit_ratio = float(hits.get(u._atk_anim_type, 0.9667)) / u._atk_duration
	elif u.combo_step == 0:
		u._atk_anim_type = "chop"
		u._atk_duration = float(durs.get("attack1", 1.3333))
		u._atk_hit_ratio = float(hits.get("attack1", 1.0000)) / u._atk_duration
		u.combo_step = 1
	else:
		u._atk_anim_type = "thrust"
		u._atk_duration = float(durs.get("attack2", 1.3333))
		u._atk_hit_ratio = float(hits.get("attack2", 0.9000)) / u._atk_duration
		u.combo_step = 0

static func update_spine(u: Node2D, anims: Dictionary, speeds: Dictionary) -> void:
	if u.swing_timer > 0.0:
		if u._atk_anim_type == "leap":
			u._play_spine_anim(anims.get("leap", "Swordwrath-Jump"), false, float(speeds.get("leap", 1.0)))
		elif u._atk_anim_type == "leap2":
			u._play_spine_anim(anims.get("leap2", "Swordwrath-Jump2"), false, float(speeds.get("leap2", 1.0)))
		elif u._atk_anim_type == "thrust":
			u._play_spine_anim(anims.get("attack2", "Swordwrath-Attack2"), false, float(speeds.get("attack2", 1.0)))
		else:
			u._play_spine_anim(anims.get("attack1", "Swordwrath-Attack1"), false, float(speeds.get("attack1", 1.0)))
		return
	if u.is_moving:
		u._play_spine_anim(anims.get("run", "Swordwrath-Run"), true, float(speeds.get("run", 1.0)))
	else:
		u._play_spine_anim(anims.get("idle", "Swordwrath-Stand1"), true, float(speeds.get("idle", 1.0)))
