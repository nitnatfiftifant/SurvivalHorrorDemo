class_name Room extends Node3D
"""
Комната управляет своей камерой, дверями и спавнерами врагов.
"""

@export var is_start_room: bool = false

var camera: CameraTrigger
var doors: Array[Door] = []
var enemy_spawns: Array[EnemySpawn] = []

var player_is_room: bool = false: set = active


func _ready() -> void:
	for node in get_children():
		if node is Door:
			doors.append(node)
		elif node is EnemySpawn:
			enemy_spawns.append(node)
		elif node is CameraTrigger:
			camera = node
		elif node is PivotCamera and node.get_child_count() > 0:
			camera = node.get_child(0) as CameraTrigger

	if camera == null:
		push_error("В комнате должна быть камера.")

	if doors.is_empty():
		push_error("В комнате нет дверей.")
	else:
		for door in doors:
			door.transition_in_other_room.connect(change_room)

	if is_start_room:
		player_is_room = true


func change_room(door_in_other_room: Door) -> void:
	if not is_instance_valid(door_in_other_room):
		return

	var other_room := door_in_other_room.get_parent() as Room
	if other_room == null:
		push_error("У связанной двери родитель не является Room.")
		return

	player_is_room = false
	other_room.player_is_room = true

	if is_instance_valid(GameState.player):
		GameState.player.global_transform = door_in_other_room.exit_point.global_transform


func active(value: bool) -> void:
	player_is_room = value

	if player_is_room:
		for spawn in enemy_spawns:
			var current_enemy := spawn.enemy
			if is_instance_valid(current_enemy) and is_instance_valid(current_enemy.timer_reset):
				if not current_enemy.timer_reset.is_stopped():
					current_enemy.timer_reset.stop()

		if is_instance_valid(camera):
			camera.current = true

		for spawn in enemy_spawns:
			if not spawn.is_dead:
				spawn.spawn_enemy()
	else:
		if is_instance_valid(camera):
			camera.current = false

		for spawn in enemy_spawns:
			var current_enemy := spawn.enemy
			if is_instance_valid(current_enemy) and is_instance_valid(current_enemy.timer_reset):
				current_enemy.timer_reset.start()
