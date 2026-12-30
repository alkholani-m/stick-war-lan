class_name MinerBehavior
extends RefCounted

const MINE_HIT_RATIO: float = 0.62
const MINE_HITS_PER_LOAD: int = 7

static func _get_mine_speed_mult(u: Node2D) -> float:
    return 1.0 + u.miner_pick_lvl * 0.14

static func update_spine(u: Node2D, anims: Dictionary, speeds: Dictionary) -> void:
    if u.mining_state == "mining" and not u.is_moving:
        var spd: float = float(speeds.get("mine", 1.0)) * _get_mine_speed_mult(u)
        u._play_spine_anim(anims.get("mine", "Miner-Mine"), true, spd)
    elif u.is_moving:
        u._play_spine_anim(anims.get("walk", "Miner-Walk"), true, float(speeds.get("walk", 1.0)))
    else:
        u._play_spine_anim(anims.get("idle", "Miner-Stand1"), true, float(speeds.get("idle", 1.0)))

static func process_miner(u: Node2D, delta: float) -> void:
    var home_x: float = u.battlefield.PLAYER_FORT_DOOR_X if u.team == 0 else u.battlefield.ENEMY_FORT_DOOR_X
    var stand_x: float = u.target_mine.x + u.mine_side * 38.0
    if u.mining_state == "to_mine":
        if absf(u.position.x - stand_x) <= 14.0 and absf(u.position.y - u.target_mine.y) <= 16.0:
            u.mining_state = "mining"
            u._mine_hit_phase = 0.0
            u._mine_hits_done = 0
            u._mine_hit_triggered = false
            u.facing_dir = 1.0 if u.target_mine.x >= u.position.x else -1.0
        else:
            u._move_towards(stand_x, u.target_mine.y, delta, 1.0)
    elif u.mining_state == "mining":
        if absf(u.position.x - stand_x) > 28.0 or absf(u.position.y - u.target_mine.y) > 28.0:
            u.mining_state = "to_mine"
            u._mine_hit_triggered = false
            return
        u.facing_dir = 1.0 if u.target_mine.x >= u.position.x else -1.0
        var cfg: Dictionary = SpineConfig.get_cfg("miner")
        var durs: Dictionary = cfg.get("durations", {})
        var mine_dur: float = float(durs.get("mine", 2.3333))
        var spd: float = _get_mine_speed_mult(u)
        u._mine_hit_phase += (delta * spd) / maxf(0.1, mine_dur)
        if u._mine_hit_phase >= MINE_HIT_RATIO and not u._mine_hit_triggered:
            u._mine_hit_triggered = true
            u._mine_hits_done += 1
            u._spawn_gold_sparks(u.facing_dir)
            u.battlefield.hit_mine(u.target_mine)
            u.battlefield.play_sfx_at("sword", u.target_mine.x)
        if u._mine_hit_phase >= 1.0:
            u._mine_hit_phase -= 1.0
            u._mine_hit_triggered = false
            if u._mine_hits_done >= MINE_HITS_PER_LOAD:
                u.carried_gold = 70 + u.miner_bag_lvl * 30
                u.mining_state = "returning"
    elif u.mining_state == "returning":
        if absf(u.position.x - home_x) <= 32.0:
            if u.battlefield.is_authority():
                var deposited: int = u.carried_gold
                u.battlefield.add_gold(u.team, deposited)
                if u.battlefield.has_method("spawn_floating_text"):
                    u.battlefield.spawn_floating_text(u.position + Vector2(0, -56), "+%d" % deposited, Color(1.0, 0.88, 0.22))
                u.battlefield.play_sfx_at("coin", home_x)
            u.carried_gold = 0
            var slot: Dictionary = u.battlefield.get_mine_slot(u.team, u)
            u.target_mine = slot["mine"]
            u.mine_side = slot["side"]
            u.mining_state = "to_mine"
        else:
            u._move_towards(home_x, u.lane_y, delta, 0.92)