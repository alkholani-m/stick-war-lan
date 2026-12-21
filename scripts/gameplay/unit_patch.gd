# Stick War LAN - unit.gd patch (Formation Deadzone, Knockdown/Get-Up, Spearton Bash, Trapper AI)
# أضف هذه المتغيرات والدوال إلى ملف unit.gd الخاص بك أو ادمجها داخل منطق _physics_process / _process

var target_slot_pos: Vector2 = Vector2.ZERO
var knockback_vel: Vector2 = Vector2.ZERO
var z_height: float = 0.0
var z_vel: float = 0.0
var knock_rot: float = 0.0
var knockdown_timer: float = 0.0
var is_knocked_down: bool = false
var atk_combo: int = 0
var trap_state: String = "EXIT_TO_SPOT" # EXIT_TO_SPOT | PLANTING | RETURN_TO_FORT
var trap_plant_timer: float = 0.0
var trap_target_x: float = 0.0
var carried_spikes: bool = false
var slow_timer: float = 0.0

func apply_knockdown(force_x: float, lift_z: float = 190.0) -> void:
	if unit_type == "giant" or is_dying:
		return
	knockback_vel = Vector2(force_x, 0.0)
	z_vel = lift_z
	is_knocked_down = true
	knockdown_timer = 0.45

func _update_knockdown(delta: float) -> bool:
	if not is_knocked_down and z_height <= 0.0 and absf(knockback_vel.x) < 2.0:
		knock_rot = move_toward(knock_rot, 0.0, delta * 10.0)
		return false

	position += knockback_vel * delta
	knockback_vel.x = move_toward(knockback_vel.x, 0.0, delta * 420.0)

	z_vel -= 680.0 * delta
	z_height += z_vel * delta
	if z_height <= 0.0:
		z_height = 0.0
		if absf(z_vel) > 90.0:
			z_vel = -z_vel * 0.25
		else:
			z_vel = 0.0

	if z_height > 2.0:
		knock_rot = move_toward(knock_rot, PI * 0.5 * (-1.0 if facing < 0 else 1.0), delta * 14.0)
	elif knockdown_timer > 0.0:
		knockdown_timer -= delta
		knock_rot = PI * 0.5 * (-1.0 if facing < 0 else 1.0)
	else:
		knock_rot = move_toward(knock_rot, 0.0, delta * 12.0)
		if absf(knock_rot) < 0.08:
			is_knocked_down = false
	return true

func _move_to_slot_smooth(dest: Vector2, speed: float, delta: float) -> void:
	var diff: Vector2 = dest - position
	var dist: float = diff.length()
	# Deadzone لمنع الاهتزاز السريع في الرصة
	if dist < 8.0:
		velocity = Vector2.ZERO
		is_walking = false
		return
	var step: float = minf(dist, speed * delta)
	position += diff.normalized() * step
	position.y = clampf(position.y, battlefield.LANE_MIN_Y, battlefield.LANE_MAX_Y)
	z_index = int(position.y)
	is_walking = true

func _process_trapper_ai(delta: float) -> void:
	var bf = battlefield
	if trap_state == "EXIT_TO_SPOT":
		carried_spikes = true
		var dest := Vector2(trap_target_x, bf.LANE_BASE_Y)
		facing = 1 if dest.x >= position.x else -1
		if absf(position.x - dest.x) < 14.0:
			trap_state = "PLANTING"
			trap_plant_timer = 1.25
			is_walking = false
		else:
			_move_to_slot_smooth(dest, move_speed, delta)
	elif trap_state == "PLANTING":
		trap_plant_timer -= delta
		if trap_plant_timer <= 0.0:
			carried_spikes = false
			bf.spawn_spike_trap(team, Vector2(position.x, position.y))
			trap_state = "RETURN_TO_FORT"
	elif trap_state == "RETURN_TO_FORT":
		var base_x: float = bf.PLAYER_BASE_X if team == 0 else bf.ENEMY_BASE_X
		var home := Vector2(base_x, bf.LANE_BASE_Y)
		facing = 1 if home.x >= position.x else -1
		if absf(position.x - home.x) < 28.0:
			bf.on_trapper_returned(team, self)
			queue_free()
		else:
			_move_to_slot_smooth(home, move_speed * 1.15, delta)

func trigger_spearton_bash(target: Node2D) -> void:
	atk_combo += 1
	if atk_combo >= 3 and is_instance_valid(target):
		atk_combo = 0
		var dir: float = 1.0 if target.position.x >= position.x else -1.0
		target.apply_knockdown(dir * 260.0, 210.0)
		if battlefield and battlefield.has_method("shake_camera"):
			battlefield.shake_camera(5.0)
