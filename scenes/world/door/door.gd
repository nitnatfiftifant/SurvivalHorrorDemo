class_name Door extends Area3D
"""
Всё что делает дверь, передаёт информацию своей комнате
"""

# ссылка на свою позицию, куда игрок должен будет переместиться
@onready var exit_point:Node3D=$ExitPoint
@export var connect_door:Door

var target:Player

signal transition_in_other_room

func _process(delta: float) -> void:
	if target:
		if Input.is_action_just_pressed("interactive"):
			emit_signal("transition_in_other_room", connect_door)

func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		target = body

func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		target = null
