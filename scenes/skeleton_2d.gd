@tool
extends Skeleton2D

@export_tool_button("إنشاء العظام الآن") var build_action = _build_rig

func _build_rig() -> void:
	# حذف العظام القديمة إن وُجدت حتى لا تتكرر
	for child in get_children():
		child.free()

	var owner_node := get_tree().edited_scene_root

	# الحوض (نقطة المركز الأساسية)
	var hip := _make_bone("Hip", Vector2(0, 0), self, owner_node)
	
	# العمود الفقري والرأس
	var spine := _make_bone("Spine", Vector2(0, -60), hip, owner_node)
	_make_bone("Head", Vector2(0, -55), spine, owner_node)
	
	# الذراع اليسرى
	var arm_l := _make_bone("Arm_L", Vector2(-30, 5), spine, owner_node)
	_make_bone("Forearm_L", Vector2(-20, 45), arm_l, owner_node)
	
	# الذراع اليمنى
	var arm_r := _make_bone("Arm_R", Vector2(30, 5), spine, owner_node)
	_make_bone("Forearm_R", Vector2(20, 45), arm_r, owner_node)
	
	# الساق اليسرى
	var thigh_l := _make_bone("Thigh_L", Vector2(-18, 10), hip, owner_node)
	var shin_l := _make_bone("Shin_L", Vector2(-10, 55), thigh_l, owner_node)
	_make_bone("Foot_L", Vector2(-8, 50), shin_l, owner_node)
	
	# الساق اليمنى
	var thigh_r := _make_bone("Thigh_R", Vector2(18, 10), hip, owner_node)
	var shin_r := _make_bone("Shin_R", Vector2(10, 55), thigh_r, owner_node)
	_make_bone("Foot_R", Vector2(8, 50), shin_r, owner_node)

	# حفظ وضعية الراحة (Rest Pose) لكل عظمة
	for b in find_children("*", "Bone2D", true, false):
		b.rest = b.transform

func _make_bone(b_name: String, pos: Vector2, parent: Node, owner_node: Node) -> Bone2D:
	var b := Bone2D.new()
	b.name = b_name
	b.position = pos
	b.set_autocalculate_length_and_angle(false)
	b.length = 25.0
	parent.add_child(b)
	b.owner = owner_node
	return b
