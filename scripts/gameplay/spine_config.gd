class_name SpineConfig
extends RefCounted

const SPINE_DATA_PATH: String = "res://assets/spine_universal_test/test_universal.tres"
const BASE_UNIT_SCALE: float = 0.21

# ثوابت مستخرجة من libil2cpp.so
const SHOULD_RUN_SPEED_THRESHOLD: float = 0.15  # Unit::ShouldRun (0xBB2F38)
const ARCHER_RELEASE_THRESHOLD: float = 0.30    # Archer::ReleaseAttack (0xB884A4)

const UNIT_SPINE: Dictionary = {
	"miner": {
		"skins": ["Miner", "Miner_Red"],
		"scale": BASE_UNIT_SCALE,
		"mass": 2.0,
		"collider_size": Vector2(1.180, 4.389),
		"collider_offset": Vector2(0.058, 2.217),
		"durations": {
			"idle": 2.6667,
			"walk": 2.0000,
			"mine": 2.3333,
			"attack1": 1.0000,
		},
		"hit_times": {
			"attack1": 0.6667,
		},
		"speed": {
			"idle": 1.0,
			"walk": 1.0,
			"mine": 1.0,
			"attack1": 1.0,
			"death": 1.0
		},
		"anims": {
			"idle": "Miner-Stand1",
			"walk": "Miner-Walk",
			"mine": "Miner-Mine",
			"attack1": "Miner-Attack1",
			"death": "Death1"
		}
	},
	"sword": {
		"skins": ["Swordwrath", "Swordwrath_Red"],
		"scale": BASE_UNIT_SCALE,
		"mass": 2.0,
		"collider_size": Vector2(0.747, 3.535),
		"collider_offset": Vector2(0.292, 1.863),
		"durations": {
			"attack1": 1.3333,
			"attack2": 1.3333,
			"leap": 1.3333,
			"leap2": 1.3333,
			"block": 2.0000,
			"walk": 1.6667,
			"run": 2.0000,
		},
		"hit_times": {
			"attack1": 1.0000,
			"attack2": 0.9000,
			"leap": 0.9667,
			"leap2": 0.9667,
		},
		"speed": {
			"idle": 1.0,
			"walk": 1.0,
			"run": 1.0,
			"attack1": 1.0,
			"attack2": 1.0,
			"leap": 1.0,
			"leap2": 1.0,
			"block": 1.0,
			"death": 1.0
		},
		"anims": {
			"idle": "Swordwrath-Stand1",
			"walk": "Swordwrath-Walk",
			"run": "Swordwrath-Run",
			"attack1": "Swordwrath-Attack1",
			"attack2": "Swordwrath-Attack2",
			"leap": "Swordwrath-Jump",
			"leap2": "Swordwrath-Jump2",
			"block": "Swordwrath-Block",
			"death": "Death1"
		}
	},
	"archer": {
		"skins": ["Archidon", "Archidon_Red"],
		"scale": BASE_UNIT_SCALE,
		"mass": 2.0,
		"collider_size": Vector2(0.675, 4.156),
		"collider_offset": Vector2(0.147, 2.025),
		"durations": {
			"draw": 2.0000,
			"hold": 2.0000,
			"reload": 1.1667,
			"run": 2.0000,
			"walk": 1.6667,
			"walk2": 1.6667,
			"idle": 2.6667,
			"death": 2.3667,
		},
		"hit_times": {
			"drawn": 0.5000,
			"draw": 0.5333,
		},
		"physics": {
			"run_power": 64.0,
			"walk_power": 30.0,
			"running_drag": 13.5,
			"stopping_drag": 3.0,
			"static_drag": 30.0,
			"range_units": 15.0,
			"attack_range_units": 1.5,
			"headshot_bonus_damage": 22.0,
			"uc_damage_mult": 2.0,
			"damage_upgrade_pct": 0.20,
			"uc_speed": 1.30,
			"default_uc_speed": 1.15,
			"has_uc_speed_boost": false,
		},
		"speed": {
			"idle": 1.0,
			"walk": 1.0,
			"walk2": 1.0,
			"run": 1.0,
			"draw": 1.0,
			"hold": 1.0,
			"reload": 1.0,
			"death": 1.0
		},
		"anims": {
			"idle": "Archidon-Stand1",
			"walk": "Archidon-Walk",
			"walk2": "Archidon-Walk2",
			"run": "Archidon-Run",
			"draw": "Archidon-Draw",
			"hold": "Archidon-Hold",
			"reload": "Archidon-Reload",
			"death": "Archidon-Death1"
		}
	},
	"spear": {
		"skins": ["Spearton", "Spearton_Red"],
		"scale": BASE_UNIT_SCALE,
		"mass": 2.0,
		"collider_size": Vector2(0.747, 4.070),
		"collider_offset": Vector2(0.292, 2.131),
		"durations": {
			"idle": 2.6667,
			"walk": 2.0000,
			"run": 2.0000,
			"attack": 1.6667,
			"attack2": 1.6667,
			"attack3": 1.6667,
			"block": 2.0000,
			"block_attack": 1.6667,
			"overhead": 1.6667,
			"jump": 1.3333,
			"throw": 1.7333,
		},
		"hit_times": {
			"attack": 0.8667,
			"attack2": 0.9333,
			"attack3": 0.9333,
			"block_attack": 0.8667,
			"overhead": 0.8000,
			"jump": 0.9667,
			"throw": 0.8333,
		},
		"speed": {
			"idle": 1.0,
			"walk": 1.0,
			"run": 1.0,
			"attack": 1.0,
			"attack2": 1.0,
			"attack3": 1.0,
			"block": 1.0,
			"block_attack": 1.0,
			"throw": 1.0,
			"death": 1.0
		},
		"anims": {
			"idle": "Spearton-Stand1",
			"walk": "Spearton-Block-Walk",
			"run": "Spearton-Run",
			"attack": "Spearton-Attack1",
			"attack2": "Spearton-Attack2",
			"attack3": "Spearton-Attack3",
			"block": "Spearton-Block",
			"block_attack": "Spearton-Block-Attack1",
			"throw": "Spearton-Throw",
			"death": "Death1"
		}
	},
	"magikill": {
		"skins": ["Magikill", "Magikill_Red"],
		"scale": BASE_UNIT_SCALE,
		"mass": 2.0,
		"collider_size": Vector2(0.747, 4.626),
		"collider_offset": Vector2(0.292, 2.408),
		"durations": {
			"idle": 2.6667,
			"walk": 2.0000,
			"spell1": 1.6667,
			"spell2": 2.0000,
		},
		"hit_times": {
			"spell1": 1.0000,
			"spell2": 1.3667,
		},
		"speed": {
			"idle": 1.0,
			"walk": 1.0,
			"spell1": 1.0,
			"spell2": 1.0,
			"death": 1.0
		},
		"anims": {
			"idle": "Magikill-Stand",
			"walk": "Magikill-Walk",
			"spell1": "Magikill-Spell1",
			"spell2": "Magikill-Spell2",
			"death": "Death1"
		}
	},
	"giant": {
		"res_path": "res://assets/spine_giant/giant_skeleton_data.tres",
		"skins": ["Giant", "Giant_Red"],
		"scale": BASE_UNIT_SCALE * (0.90 / 0.34),
		"mass": 20.0,
		"collider_size": Vector2(1.390, 9.415),
		"collider_offset": Vector2(-0.029, 4.385),
		"durations": {
			"idle": 4.6667,
			"walk": 3.0000,
			"attack1": 3.0000,
			"attack2": 4.2667,
			"stomp": 2.1333,
			"death": 4.0000,
		},
		"hit_times": {
			"attack1": 1.6667,
			"attack2": 1.7667,
			"stomp": 1.2333,
		},
		"speed": {
			"idle": 1.0,
			"walk": 1.0,
			"attack1": 1.0,
			"attack2": 1.0,
			"stomp": 1.0,
			"death": 1.0
		},
		"anims": {
			"idle": "Giant-Stand",
			"walk": "Giant-Walk",
			"attack1": "Giant-Attack",
			"attack2": "Giant-Attack2",
			"stomp": "Giant-Stomp",
			"death": "Giant-Death"
		}
	},
	"minion": {
		"skins": ["Swordwrath", "Swordwrath_Red"],
		"scale": BASE_UNIT_SCALE * (0.28 / 0.34),
		"mass": 2.0,
		"collider_size": Vector2(0.747, 4.360),
		"collider_offset": Vector2(0.292, 2.250),
		"speed": {
			"idle": 1.0,
			"walk": 1.0,
			"run": 1.0,
			"attack": 1.0,
			"death": 1.0
		},
		"anims": {
			"idle": "Swordwrath-Stand1",
			"walk": "Swordwrath-Run",
			"run": "Swordwrath-Run",
			"attack": "Swordwrath-Attack1",
			"death": "Death1"
		}
	}
}

static func get_cfg(unit_type: String) -> Dictionary:
	return UNIT_SPINE.get(unit_type, {})

static func has_spine(unit_type: String) -> bool:
	return UNIT_SPINE.has(unit_type)
