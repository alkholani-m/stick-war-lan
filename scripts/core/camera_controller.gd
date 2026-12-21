extends Camera2D

@export var world_width: float = 3600.0
@export var view_width: float = 1152.0
@export var view_height: float = 648.0
@export var key_speed: float = 850.0
@export var start_x: float = 576.0

var _dragging: bool = false
var _last_drag_x: float = 0.0
var _shake_amount: float = 0.0
var follow_target: Node2D = null

func _ready() -> void:
	enabled = true
	_sync_viewport_limits()
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)
	var half_w: float = view_width * 0.5
	position = Vector2(clampf(start_x, half_w, maxf(half_w, world_width - half_w)), view_height * 0.5)

func _on_viewport_resized() -> void:
	_sync_viewport_limits()
	jump_to_x(position.x)

func _sync_viewport_limits() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x > 1.0 and vp_size.y > 1.0:
		view_width = vp_size.x
		view_height = vp_size.y
	limit_left = 0
	limit_top = 0
	limit_right = int(world_width)
	limit_bottom = int(view_height)

func add_shake(strength: float) -> void:
	_shake_amount = maxf(_shake_amount, strength)

func jump_to_x(tx: float) -> void:
	var half_w: float = view_width * 0.5
	position.x = clampf(tx, half_w, maxf(half_w, world_width - half_w))

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(follow_target):
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = event.pressed; _last_drag_x = event.position.x
	elif event is InputEventMouseMotion and _dragging:
		var dx: float = event.position.x - _last_drag_x; _last_drag_x = event.position.x; _move_camera(-dx)
	elif event is InputEventScreenTouch:
		_dragging = event.pressed; _last_drag_x = event.position.x
	elif event is InputEventScreenDrag:
		var dx: float = event.position.x - _last_drag_x; _last_drag_x = event.position.x; _move_camera(-dx)

func _process(delta: float) -> void:
	var half_w: float = view_width * 0.5
	if is_instance_valid(follow_target):
		position.x = lerpf(position.x, clampf(follow_target.position.x, half_w, maxf(half_w, world_width - half_w)), delta * 6.0)
	else:
		var dir: float = 0.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D): dir += 1.0
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A): dir -= 1.0
		if dir != 0.0: _move_camera(dir * key_speed * delta)

	if _shake_amount > 0.1:
		offset = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
		_shake_amount = lerpf(_shake_amount, 0.0, delta * 12.0)
	else:
		offset = Vector2.ZERO; _shake_amount = 0.0

func _move_camera(delta_x: float) -> void:
	var half_w: float = view_width * 0.5
	position.x = clampf(position.x + delta_x, half_w, maxf(half_w, world_width - half_w))
