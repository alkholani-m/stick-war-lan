class_name MagikillBehavior
extends RefCounted

static func play_attack(u: Node2D) -> void:
	var cfg: Dictionary = SpineConfig.get_cfg("magikill")
	var durs: Dictionary = cfg.get("durations", {})
	var hits: Dictionary = cfg.get("hit_times", {})
	u._atk_anim_type = "attack"
	u._atk_duration = float(durs.get("spell1", 1.6667))
	u._atk_hit_ratio = 0.35 / u._atk_duration

static func update_spine(u: Node2D, anims: Dictionary, speeds: Dictionary) -> void:
	if u.swing_timer > 0.0:
		if u._atk_anim_type == "summon":
			u._play_spine_anim(anims.get("spell2", "Magikill-Spell2"), false, float(speeds.get("spell2", 1.0)))
		else:
			u._play_spine_anim(anims.get("spell1", "Magikill-Spell1"), false, float(speeds.get("spell1", 1.0)))
		return
	if u.is_moving:
		u._play_spine_anim(anims.get("walk", "Magikill-Walk"), true, float(speeds.get("walk", 1.0)))
	else:
		u._play_spine_anim(anims.get("idle", "Magikill-Stand"), true, float(speeds.get("idle", 1.0)))

