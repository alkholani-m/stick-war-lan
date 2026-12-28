extends Node

const SAVE_PATH: String = "user://campaign_save.cfg"

const DIFFICULTIES: Array = [
    {"id": 0, "name": "متوسط",  "en": "NORMAL", "hp_mult": 1.00, "gold_mult": 1.00, "ai_interval": 5.2, "col": Color(0.24, 0.80, 0.42)},
    {"id": 1, "name": "صعب",    "en": "HARD",   "hp_mult": 1.35, "gold_mult": 1.35, "ai_interval": 3.8, "col": Color(0.98, 0.68, 0.16)},
    {"id": 2, "name": "جنوني",  "en": "INSANE", "hp_mult": 1.85, "gold_mult": 1.80, "ai_interval": 2.6, "col": Color(0.96, 0.24, 0.24)},
]

const STAGES: Array = [
    {
        "id": 1,
        "name": "كمين السيّافين",
        "en": "AMBUSH",
        "unlocked_units": ["miner", "sword"],
        "enemy_hp": 800,
        "enemy_gold": 400,
        "enemy_allowed": ["miner", "sword"],
        "reward_pts": 2,
        "unlock_text": "يفتح: الرامي (ARCHER)"
    },
    {
        "id": 2,
        "name": "وادي السهام",
        "en": "ARCHERS RIDGE",
        "unlocked_units": ["miner", "sword", "archer"],
        "enemy_hp": 1100,
        "enemy_gold": 550,
        "enemy_allowed": ["miner", "sword", "archer"],
        "reward_pts": 2,
        "unlock_text": "يفتح: الرمّاح (SPEAR)"
    },
    {
        "id": 3,
        "name": "جدار الرماح",
        "en": "SPEAR WALL",
        "unlocked_units": ["miner", "sword", "archer", "spear"],
        "enemy_hp": 1450,
        "enemy_gold": 750,
        "enemy_allowed": ["miner", "sword", "archer", "spear"],
        "reward_pts": 2,
        "unlock_text": "يفتح: الساحر (MAGIKILL)"
    },
    {
        "id": 4,
        "name": "سحر الظلام",
        "en": "DARK MAGIC",
        "unlocked_units": ["miner", "sword", "archer", "spear", "magikill"],
        "enemy_hp": 1900,
        "enemy_gold": 1050,
        "enemy_allowed": ["miner", "sword", "archer", "spear", "magikill"],
        "reward_pts": 3,
        "unlock_text": "يفتح: العملاق (GIANT)"
    },
    {
        "id": 5,
        "name": "أرض العمالقة",
        "en": "GIANT LAND",
        "unlocked_units": ["miner", "sword", "archer", "spear", "magikill", "giant"],
        "enemy_hp": 2400,
        "enemy_gold": 1350,
        "enemy_allowed": ["miner", "sword", "archer", "spear", "magikill", "giant"],
        "reward_pts": 3,
        "unlock_text": "يفتح: المرحلة الأخيرة"
    },
    {
        "id": 6,
        "name": "القلعة الأخيرة",
        "en": "FINAL BOSS",
        "unlocked_units": ["miner", "sword", "archer", "spear", "magikill", "giant"],
        "enemy_hp": 3000,
        "enemy_gold": 1650,
        "enemy_allowed": ["miner", "sword", "archer", "spear", "magikill", "giant"],
        "reward_pts": 4,
        "unlock_text": "ختم اللعبة!"
    },
]

var current_stage: int = 1
var unlocked_stage: int = 1
var difficulty: int = 0
var difficulty_chosen_once: bool = false

func _ready() -> void:
    load_progress()

func get_stage_data(stage_id: int = -1) -> Dictionary:
    var sid: int = current_stage if stage_id <= 0 else stage_id
    sid = clampi(sid, 1, STAGES.size())
    return STAGES[sid - 1]

func get_difficulty_data() -> Dictionary:
    return DIFFICULTIES[clampi(difficulty, 0, DIFFICULTIES.size() - 1)]

func is_unit_unlocked(unit_type: String) -> bool:
    var sdata: Dictionary = get_stage_data()
    var arr: Array = sdata["unlocked_units"]
    return arr.has(unit_type)

func set_difficulty(diff_id: int) -> void:
    difficulty = clampi(diff_id, 0, DIFFICULTIES.size() - 1)
    difficulty_chosen_once = true
    save_progress()

func complete_current_stage() -> int:
    var sdata: Dictionary = get_stage_data()
    if current_stage >= unlocked_stage and unlocked_stage < STAGES.size():
        unlocked_stage = current_stage + 1
    save_progress()
    return int(sdata.get("reward_pts", 2))

func save_progress() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("campaign", "unlocked_stage", unlocked_stage)
    cfg.set_value("campaign", "difficulty", difficulty)
    cfg.set_value("campaign", "difficulty_chosen_once", difficulty_chosen_once)
    cfg.save(SAVE_PATH)

func load_progress() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) == OK:
        unlocked_stage = int(cfg.get_value("campaign", "unlocked_stage", 1))
        difficulty = int(cfg.get_value("campaign", "difficulty", 0))
        difficulty_chosen_once = bool(cfg.get_value("campaign", "difficulty_chosen_once", false))