class_name Room extends Node3D
"""
Комната управляет своей камерой, дверями и спавнерами врагов.
Переходы между комнатами централизованно обрабатывает Level.
"""

@export var is_start_room: bool = false

var camera: CameraTrigger
var doors: Array[Door] = []
var enemy_spawns: Array[EnemySpawn] = []

var _player_is_room: bool = false
var player_is_room: bool:
	get:
		return _player_is_room
	set(value):
		if _player_is_room == value:
			return
		_player_is_room = value
		_apply_active_state(value)


func _enter_tree() -> void:
	add_to_group("rooms")


func _ready() -> void:
	doors.clear()
	enemy_spawns.clear()
	camera = null

	for node in get_children():
		if node is Door:
			doors.append(node as Door)
		elif node is EnemySpawn:
			enemy_spawns.append(node as EnemySpawn)
		elif node is CameraTrigger:
			camera = node as CameraTrigger
		elif node is PivotCamera:
			for camera_node in node.get_children():
				if camera_node is CameraTrigger:
					camera = camera_node as CameraTrigger
					break

	if camera == null:
		push_warning("В комнате %s не найдена камера." % get_path())

	if is_start_room:
		player_is_room = true


func _apply_active_state(value: bool) -> void:
	if value:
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
