@tool
extends AnimationPlayer

@export_tool_button("إنشاء الحركات تلقائياً (Idle / Walk / Attack)") var gen_anims = _generate_all_animations

func _generate_all_animations() -> void:
	# إنشاء مكتبة الحركات الافتراضية أو جلبها
	var lib: AnimationLibrary
	if has_animation_library(""):
		lib = get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		add_animation_library("", lib)

	# مسح الحركات القديمة إن وُجدت حتى لا تتكرر
	for a_name in ["idle", "walk", "attack"]:
		if lib.has_animation(a_name):
			lib.remove_animation(a_name)

	# 1. حركة الوقوف والتنفس (idle)
	var idle := Animation.new()
	idle.length = 1.0
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_rot_track(idle, "Skeleton2D/Hip/Spine", [0.0, 0.5, 1.0], [0.0, 0.04, 0.0])
	_add_rot_track(idle, "Skeleton2D/Hip/Spine/Head", [0.0, 0.5, 1.0], [0.0, -0.05, 0.0])
	_add_rot_track(idle, "Skeleton2D/Hip/Spine/Arm_L", [0.0, 0.5, 1.0], [0.0, 0.08, 0.0])
	_add_rot_track(idle, "Skeleton2D/Hip/Spine/Arm_R", [0.0, 0.5, 1.0], [0.0, -0.08, 0.0])
	lib.add_animation("idle", idle)

	# 2. حركة المشي (walk)
	var walk := Animation.new()
	walk.length = 0.8
	walk.loop_mode = Animation.LOOP_LINEAR
	# الأرجل
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_L", [0.0, 0.2, 0.4, 0.6, 0.8], [0.4, 0.0, -0.4, 0.0, 0.4])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_R", [0.0, 0.2, 0.4, 0.6, 0.8], [-0.4, 0.0, 0.4, 0.0, -0.4])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_L/Shin_L", [0.0, 0.2, 0.4, 0.6, 0.8], [0.1, 0.4, 0.1, 0.0, 0.1])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_R/Shin_R", [0.0, 0.2, 0.4, 0.6, 0.8], [0.1, 0.0, 0.1, 0.4, 0.1])
	# الذراعان (عكس الأرجل)
	_add_rot_track(walk, "Skeleton2D/Hip/Spine/Arm_L", [0.0, 0.4, 0.8], [-0.4, 0.4, -0.4])
	_add_rot_track(walk, "Skeleton2D/Hip/Spine/Arm_R", [0.0, 0.4, 0.8], [0.4, -0.4, 0.4])
	# ميلان خفيف للجذع
	_add_rot_track(walk, "Skeleton2D/Hip/Spine", [0.0, 0.2, 0.4, 0.6, 0.8], [0.05, 0.0, 0.05, 0.0, 0.05])
	lib.add_animation("walk", walk)

	# 3. حركة الضربة / الهجوم (attack)
	var attack := Animation.new()
	attack.length = 0.5
	attack.loop_mode = Animation.LOOP_NONE
	_add_rot_track(attack, "Skeleton2D/Hip/Spine", [0.0, 0.15, 0.25, 0.5], [0.0, -0.25, 0.35, 0.0])
	_add_rot_track(attack, "Skeleton2D/Hip/Spine/Arm_R", [0.0, 0.15, 0.25, 0.5], [0.0, -1.2, 1.3, 0.0])
	_add_rot_track(attack, "Skeleton2D/Hip/Spine/Arm_R/Forearm_R", [0.0, 0.15, 0.25, 0.5], [0.0, -0.8, 0.2, 0.0])
	lib.add_animation("attack", attack)

func _add_rot_track(anim: Animation, bone_path: String, times: Array, values: Array) -> void:
	var track_idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track_idx, NodePath(bone_path + ":rotation"))
	for i in range(times.size()):
		anim.track_insert_key(track_idx, times[i], values[i])
