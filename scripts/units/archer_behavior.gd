class_name ArcherBehavior
extends RefCounted

const DRAW_HIT_TIME: float = 0.5333
const RELOAD_TIME: float = 1.1667

static func play_attack(u: Node2D) -> void:
	u.has_released = false
	u._atk_anim_type = "draw"
	u._atk_duration = DRAW_HIT_TIME + RELOAD_TIME # 1.70s
	u._atk_hit_ratio = DRAW_HIT_TIME / u._atk_duration

static func update_spine(u: Node2D, anims: Dictionary, speeds: Dictionary) -> void:
	if u.is_moving and not u.is_being_reaped and u.has_released:
		u._play_spine_anim(anims.get("run", "Archidon-Run"), true, float(speeds.get("run", 1.0)))
	else:
		u._play_spine_anim(anims.get("idle", "Archidon-Stand1"), true, float(speeds.get("idle", 1.0)))

	if u.swing_timer > 0.0:
		if u._atk_elapsed < DRAW_HIT_TIME:
			u._play_spine_upper(anims.get("draw", "Archidon-Draw"), false, float(speeds.get("draw", 1.0)))
		else:
			u._play_spine_upper(anims.get("reload", "Archidon-Reload"), false, float(speeds.get("reload", 1.0)))
	elif u.is_player_controlled or u._find_nearest_enemy_unit() != null:
		# Archidon-Hold قيمتها loop: False في اللعبة الأصلية فتثبت على وضعية رفع القوس والاستعداد
		u._play_spine_upper(anims.get("hold", "Archidon-Hold"), false, float(speeds.get("hold", 1.0)))
	else:
		u._clear_spine_upper()
