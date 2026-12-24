extends Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	if sprite:
		play_anim("idle")

func play_anim(anim_name: String) -> void:
	if not sprite or not sprite.sprite_frames:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)

func set_facing_left(facing_left: bool) -> void:
	if sprite:
		sprite.flip_h = facing_left

func set_team_color(color: Color) -> void:
	if sprite:
		sprite.modulate = color
