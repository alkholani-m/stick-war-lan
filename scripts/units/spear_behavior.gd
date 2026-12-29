class_name SpearBehavior
extends RefCounted

static func play_attack(u: Node2D) -> void:
    var cfg: Dictionary = SpineConfig.get_cfg("spear")
    var durs: Dictionary = cfg.get("durations", {})
    var hits: Dictionary = cfg.get("hit_times", {})

    var manual_shield: bool = (u.shield_mode == "shield_wall" or u.shield_mode == "up")

    if u.squad_sub_row >= 1 and not manual_shield:
        u._atk_anim_type = "overhead"
        u._atk_duration = float(durs.get("overhead", 1.6667))
        u._atk_hit_ratio = float(hits.get("overhead", 0.8000)) / u._atk_duration
    elif manual_shield:
        # عند الضغط اليدوي على زر الدرع: قتال متواصل بالتدرّع
        u._atk_anim_type = "guard_poke" if (u.combo_step % 2 == 0) else "guard_poke2"
        u._atk_duration = float(durs.get("block_attack", 1.6667))
        u._atk_hit_ratio = float(hits.get("block_attack", 0.8667)) / u._atk_duration
        u.combo_step = (u.combo_step + 1) % 2
    else:
        # القتال الطبيعي: أغلب الضربات بالتدرّع مع تبديل خفيف بالهجوم/النطح أحياناً ثم العودة للتدرّع
        var step: int = u.combo_step % 5
        if step == 4:
            # ضربة نطح/هجوم عادي واحدة بعد 4 ضربات متدرّعة
            u._atk_anim_type = "attack2" if randf() < 0.5 else "attack3"
            u._atk_duration = float(durs.get(u._atk_anim_type, 1.6667))
            u._atk_hit_ratio = float(hits.get(u._atk_anim_type, 0.9333)) / u._atk_duration
        else:
            u._atk_anim_type = "guard_poke" if (step % 2 == 0) else "guard_poke2"
            u._atk_duration = float(durs.get("block_attack", 1.6667))
            u._atk_hit_ratio = float(hits.get("block_attack", 0.8667)) / u._atk_duration
        u.combo_step = (step + 1) % 5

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
        if u.shield_mode == "shield_wall" or u.shield_mode == "up":
            u._play_spine_anim(anims.get("walk", "Spearton-Block-Walk"), true, float(speeds.get("walk", 1.0)))
        else:
            u._play_spine_anim(anims.get("run", "Spearton-Run"), true, float(speeds.get("run", 1.0)))
    else:
        if u.shield_mode == "shield_wall" or u.shield_mode == "up":
            u._play_spine_anim("Spearton-Block-Crouch", true, float(speeds.get("block", 1.0)))
        else:
            u._play_spine_anim(anims.get("idle", "Spearton-Stand1"), true, float(speeds.get("idle", 1.0)))