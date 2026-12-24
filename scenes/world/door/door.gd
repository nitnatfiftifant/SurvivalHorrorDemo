class_name Door extends Area3D
"""
Базовая дверь. По умолчанию отправляет запрос на стандартный переход.
Нестандартные двери могут отключить use_linked_transition и подписаться на activated.
"""

signal activated(door: Door)

@export_group("Door Link")
@export var door_id: StringName = &""
@export var target_door_id: StringName = &""
@export var use_linked_transition: bool = true

@onready var exit_point: Node3D = get_node_or_null("ExitPoint")

var target: Player


func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return

	if Input.is_action_just_pressed("interactive"):
		activate()


# Можно вызвать извне, например из триггера или скрипта специальной двери.
func activate() -> void:
	activated.emit(self)


func get_effective_id() -> StringName:
	if not str(door_id).is_empty():
		return door_id

	# Автоматический ID удобен для диагностики старых дверей без ручного ID.
	# Он действует только в пределах текущей сцены и меняется при переименовании узлов.
	if is_instance_valid(GameState.level):
		return StringName(str(GameState.level.get_path_to(self)))

	return StringName(str(get_path()))


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		target = body as Player


func _on_body_exited(body: Node3D) -> void:
	if body == target:
		target = null
