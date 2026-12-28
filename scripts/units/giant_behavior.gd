class_name GiantBehavior
extends RefCounted

static func play_attack(u: Node2D) -> void:
    var cfg: Dictionary = SpineConfig.get_cfg("giant")
    var durs: Dictionary = cfg.get("durations", {})
    var hits: Dictionary = cfg.get("hit_times", {})
    u._current_spine_anim = ""
    if u.combo_step == 0:
        u._atk_anim_type = "giant_club"
        u._atk_duration = float(durs.get("attack1", 3.0000))
        u._atk_hit_ratio = float(hits.get("attack1", 1.6667)) / u._atk_duration
        u.combo_step = 1
    elif u.combo_step == 1:
        u._atk_anim_type = "giant_stomp"
        u._atk_duration = float(durs.get("stomp", 2.1333))
        u._atk_hit_ratio = float(hits.get("stomp", 1.2333)) / u._atk_duration
        u.combo_step = 2
    else:
        u._atk_anim_type = "corpse_slam"
        u._atk_duration = float(durs.get("attack2", 4.2667))
        u._atk_hit_ratio = float(hits.get("attack2", 1.7667)) / u._atk_duration
        u.combo_step = 0

static func update_spine(u: Node2D, anims: Dictionary, speeds: Dictionary) -> void:
    if u.swing_timer > 0.0:
        if u._atk_anim_type == "giant_stomp":
            u._play_spine_anim(anims.get("stomp", "Giant-Stomp"), false, float(speeds.get("stomp", 1.0)))
        elif u._atk_anim_type == "corpse_slam":
            u._play_spine_anim(anims.get("attack2", "Giant-Attack2"), false, float(speeds.get("attack2", 1.0)))
        else:
            u._play_spine_anim(anims.get("attack1", "Giant-Attack"), false, float(speeds.get("attack1", 1.0)))
        return
    if u.is_moving:
        u._play_spine_anim(anims.get("walk", "Giant-Walk"), true, float(speeds.get("walk", 1.0)))
    else:
        u._play_spine_anim(anims.get("idle", "Giant-Stand"), true, float(speeds.get("idle", 1.0)))