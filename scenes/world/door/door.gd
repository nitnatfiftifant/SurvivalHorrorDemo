class_name Door extends Area3D

signal activated(door: Door)

@export_group("Door Link")
@export var door_id: StringName = &""
@export var target_door_id: StringName = &""
@export var use_linked_transition: bool = true

@onready var exit_point: Node3D = get_node_or_null("ExitPoint")


func activate() -> void:
	activated.emit(self)


func get_effective_id() -> StringName:
	if not str(door_id).is_empty():
		return door_id

	if is_instance_valid(GameState.level):
		return StringName(str(GameState.level.get_path_to(self)))

	return StringName(str(get_path()))


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		var player := body as Player
		player.register_nearby_door(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		var player := body as Player
		player.unregister_nearby_door(self)
