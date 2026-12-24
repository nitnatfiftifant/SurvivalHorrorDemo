class_name CameraTrigger extends Trigger

@onready var camera:Camera3D=$Camera3D

func _ready() -> void:
	set_collision_layer(0)
	set_collision_mask(2)
	body_entered.connect(run_event)

func event() -> void:
	get_viewport().get_camera_3d().current = false
	camera.current = true

func run_event(body):
	event()
