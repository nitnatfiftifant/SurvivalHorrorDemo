class_name Level extends Node3D


func _enter_tree() -> void:
	# Регистрируем уровень до _ready() дочерних узлов и их спавнеров.
	GameState.level = self
