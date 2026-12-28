class_name MinionBehavior
extends RefCounted

static func play_attack(u: Node2D) -> void:
	u._atk_duration = 0.42
	u._atk_hit_ratio = 0.50

static func update_spine(u: Node2D, anims: Dictionary, speeds: Dictionary) -> void:
	if u.swing_timer > 0.0:
		u._play_spine_anim(anims.get("attack", "Swordwrath-Attack1"), false, float(speeds.get("attack", 1.0)))
		return
	if u.is_moving:
		u._play_spine_anim(anims.get("run", "Swordwrath-Run"), true, float(speeds.get("run", 1.0)))
	else:
		u._play_spine_anim(anims.get("idle", "Swordwrath-Stand1"), true, float(speeds.get("idle", 1.0)))
