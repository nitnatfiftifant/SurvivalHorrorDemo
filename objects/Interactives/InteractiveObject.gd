@abstract class_name InteractiveObject extends Area3D

@abstract func interactive() -> void
@abstract func call_info_panel() -> void

func _ready() -> void:
	set_collision_layer(0)
	set_collision_layer(16)
	set_collision_mask(0)
