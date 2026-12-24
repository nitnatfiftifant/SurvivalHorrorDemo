extends Node3D
class_name Door

@onready var area_3d: Area3D = $Area3D
@onready var exit_point: Node3D = $ExitPoint

@export var connected_room:Room
@export var connected_door:Door

func _ready() -> void:
	if connected_room == null and connected_door == null:
		area_3d.monitoring = false
		return
	area_3d.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not (body is PlayerController) and not (body is NPCController):
		return
	if connected_room == null or connected_door == null:
		return
	var blocked_until := int(body.get_meta(&"door_blocked_until", -1))
	if Engine.get_physics_frames() <= blocked_until:
		return
	body.set_meta(&"door_blocked_until", Engine.get_physics_frames() + 2)
	body.global_position = connected_door.exit_point.global_position
	body.global_rotation.y = connected_door.global_rotation.y + PI
	if body.has_method(&"enter_room"):
		body.call(&"enter_room", connected_room)
	if body is PlayerController:
		connected_room.activate_camera()
