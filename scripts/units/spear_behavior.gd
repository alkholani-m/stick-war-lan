class_name SpearBehavior
extends RefCounted

static func play_attack(u: Node2D) -> void:
    var cfg: Dictionary = SpineConfig.get_cfg("spear")
    var durs: Dictionary = cfg.get("durations", {})
    var hits: Dictionary = cfg.get("hit_times", {})

    var in_block_window: bool = (u.shield_mode == "shield_wall") or ((u.anim_time - u.last_block_time) <= 0.5)
    var cur_is_block_atk: bool = (u._current_spine_anim in ["Spearton-Block-Attack1", "Spearton-Block-Attack2"])

    if in_block_window or cur_is_block_atk:
        u._atk_anim_type = "guard_poke" if (u.combo_step % 2 == 0) else "guard_poke2"
        u._atk_duration = float(durs.get("block_attack", 1.6667))
        u._atk_hit_ratio = float(hits.get("block_attack", 0.8667)) / u._atk_duration
        u.combo_step = (u.combo_step + 1) % 2
    elif u.squad_sub_row >= 1:
        u._atk_anim_type = "overhead"
        u._atk_duration = float(durs.get("overhead", 1.6667))
        u._atk_hit_ratio = float(hits.get("overhead", 0.8000)) / u._atk_duration
    else:
        var step: int = u.combo_step % 3
        if step == 0:
            u._atk_anim_type = "attack1"
            u._atk_duration = float(durs.get("attack", 1.6667))
            u._atk_hit_ratio = float(hits.get("attack", 0.8667)) / u._atk_duration
        elif step == 1:
            u._atk_anim_type = "attack2"
            u._atk_duration = float(durs.get("attack2", 1.6667))
            u._atk_hit_ratio = float(hits.get("attack2", 0.9333)) / u._atk_duration
        else:
            u._atk_anim_type = "attack3"
            u._atk_duration = float(durs.get("attack3", 1.6667))
            u._atk_hit_ratio = float(hits.get("attack3", 0.9333)) / u._atk_duration
        u.combo_step = (step + 1) % 3

static func update_spine(u: Node2D, anims: Dictionary, speeds: Dictionary) -> void:
    if u.swing_timer > 0.0:
        match u._atk_anim_type:
            "spear_throw":
                u._play_spine_anim(anims.get("throw", "Spearton-Throw"), false, float(speeds.get("throw", 1.0)))
            "guard_poke":
                u._play_spine_anim("Spearton-Block-Attack1", false, float(speeds.get("block_attack", 1.0)))
            "guard_poke2":
                u._play_spine_anim("Spearton-Block-Attack2", false, float(speeds.get("block_attack", 1.0)))
            "overhead":
                u._play_spine_anim(anims.get("overhead", "Spearton-Overhead"), false, float(speeds.get("overhead", 1.0)))
            "attack2":
                u._play_spine_anim(anims.get("attack2", "Spearton-Attack2"), false, float(speeds.get("attack2", 1.0)))
            "attack3":
                u._play_spine_anim(anims.get("attack3", "Spearton-Attack3"), false, float(speeds.get("attack3", 1.0)))
            _:
                u._play_spine_anim(anims.get("attack", "Spearton-Attack1"), false, float(speeds.get("attack", 1.0)))
        return

    if u.is_moving:
        if u.shield_mode == "shield_wall":
            u._play_spine_anim(anims.get("walk", "Spearton-Block-Walk"), true, float(speeds.get("walk", 1.0)))
        else:
            u._play_spine_anim(anims.get("run", "Spearton-Run"), true, float(speeds.get("run", 1.0)))
    else:
        if u.shield_mode == "shield_wall":
            u._play_spine_anim("Spearton-Block-Crouch", true, float(speeds.get("block", 1.0)))
        else:
            u._play_spine_anim(anims.get("idle", "Spearton-Stand1"), true, float(speeds.get("idle", 1.0)))
