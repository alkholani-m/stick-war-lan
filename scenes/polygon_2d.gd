@tool
extends AnimationPlayer

@export_tool_button("توليد الحركات المضبوطة (Idle / Walk / Attack)") var gen_anims = _generate_clean_animations

func _generate_clean_animations() -> void:
	var lib: AnimationLibrary
	if has_animation_library(""):
		lib = get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		add_animation_library("", lib)

	for a_name in ["idle", "walk", "attack"]:
		if lib.has_animation(a_name):
			lib.remove_animation(a_name)

	# 1. حركة الوقوف والتنفس (idle)
	var idle := Animation.new()
	idle.length = 1.2
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_rot_track(idle, "Skeleton2D/Hip/Spine", [0.0, 0.6, 1.2], [0.0, 0.03, 0.0])
	_add_rot_track(idle, "Skeleton2D/Hip/Spine/Head", [0.0, 0.6, 1.2], [0.0, -0.04, 0.0])
	_add_rot_track(idle, "Skeleton2D/Hip/Spine/Arm_L", [0.0, 0.6, 1.2], [0.0, 0.05, 0.0])
	_add_rot_track(idle, "Skeleton2D/Hip/Spine/Arm_R", [0.0, 0.6, 1.2], [0.0, -0.05, 0.0])
	lib.add_animation("idle", idle)

	# 2. حركة المشي المتوازنة (walk)
	var walk := Animation.new()
	walk.length = 0.8
	walk.loop_mode = Animation.LOOP_LINEAR
	# الأرجل (زوايا طبيعية لا تشوّه الفخذ أو الركبة)
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_L", [0.0, 0.2, 0.4, 0.6, 0.8], [0.28, 0.0, -0.28, 0.0, 0.28])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_R", [0.0, 0.2, 0.4, 0.6, 0.8], [-0.28, 0.0, 0.28, 0.0, -0.28])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_L/Shin_L", [0.0, 0.2, 0.4, 0.6, 0.8], [0.05, 0.25, 0.05, 0.0, 0.05])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_R/Shin_R", [0.0, 0.2, 0.4, 0.6, 0.8], [0.05, 0.0, 0.05, 0.25, 0.05])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_L/Shin_L/Foot_L", [0.0, 0.4, 0.8], [0.0, -0.1, 0.0])
	_add_rot_track(walk, "Skeleton2D/Hip/Thigh_R/Shin_R/Foot_R", [0.0, 0.4, 0.8], [-0.1, 0.0, -0.1])
	# الذراعان (عكس الأرجل وبمدى مريح لا يسبب انتفاخاً)
	_add_rot_track(walk, "Skeleton2D/Hip/Spine/Arm_L", [0.0, 0.4, 0.8], [-0.25, 0.25, -0.25])
	_add_rot_track(walk, "Skeleton2D/Hip/Spine/Arm_R", [0.0, 0.4, 0.8], [0.25, -0.25, 0.25])
	_add_rot_track(walk, "Skeleton2D/Hip/Spine/Arm_L/Forearm_L", [0.0, 0.4, 0.8], [-0.1, 0.0, -0.1])
	_add_rot_track(walk, "Skeleton2D/Hip/Spine/Arm_R/Forearm_R", [0.0, 0.4, 0.8], [0.0, -0.1, 0.0])
	# ميلان خفيف للجذع
	_add_rot_track(walk, "Skeleton2D/Hip/Spine", [0.0, 0.2, 0.4, 0.6, 0.8], [0.04, 0.0, 0.04, 0.0, 0.04])
	lib.add_animation("walk", walk)

	# 3. حركة الهجوم (attack)
	var attack := Animation.new()
	attack.length = 0.5
	attack.loop_mode = Animation.LOOP_NONE
	_add_rot_track(attack, "Skeleton2D/Hip/Spine", [0.0, 0.15, 0.28, 0.5], [0.0, -0.18, 0.25, 0.0])
	_add_rot_track(attack, "Skeleton2D/Hip/Spine/Arm_R", [0.0, 0.15, 0.28, 0.5], [0.0, -0.9, 1.0, 0.0])
	_add_rot_track(attack, "Skeleton2D/Hip/Spine/Arm_R/Forearm_R", [0.0, 0.15, 0.28, 0.5], [0.0, -0.6, 0.15, 0.0])
	lib.add_animation("attack", attack)

func _add_rot_track(anim: Animation, bone_path: String, times: Array, values: Array) -> void:
	var track_idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track_idx, NodePath(bone_path + ":rotation"))
	for i in range(times.size()):
		anim.track_insert_key(track_idx, times[i], values[i])
