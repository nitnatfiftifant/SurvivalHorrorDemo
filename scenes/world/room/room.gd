class_name Room extends Node3D
"""
Комнаты могут создаваться как изолированные сцены, но после должны быть 
локальными объектами, либо с редактируемыми узлами, чтобы соединять двери этой комнаты
с дверями в других комнатах
"""

@export var is_start_room:=false
# в комнате обязательно должна быть одна камера и хотя-бы одна дверь
var camera:CameraTrigger
var doors:Array[Door]
var enemy_spawns:Array[EnemySpawn]

var player_is_room:=false : set = active

func _ready() -> void:
	# Чтобы лишний раз не перепутать всё
	for node in get_children():
		if node is Door:
			doors.append(node)
		elif node is EnemySpawn:
			enemy_spawns.append(node)
		elif node is CameraTrigger:
			camera = node
		elif node is PivotCamera:
			# небезопасно, ну и хер с ним
			camera = node.get_child(0)
	if (camera as CameraTrigger) == null:
		push_error("В комнате должна быть камера")
	if doors.is_empty() == false:
		for door in doors:
			door.transition_in_other_room.connect(change_room)
	else:
		push_error("В комнате нет дверей")
	if is_start_room:
		player_is_room = true

func change_room(door_in_other_room):
	var other_room :Room= door_in_other_room.get_parent()
	self.player_is_room = false
	other_room.player_is_room = true
	GameState.player.global_transform = door_in_other_room.exit_point.global_transform

func active(value):
	player_is_room = value
	if player_is_room:
		for i in enemy_spawns:
			var enemy:Enemy=i.enemy
			if enemy:
				if enemy.timer_reset.is_stopped() == false:
					enemy.timer_reset.stop()
		camera.current = true
		for i in enemy_spawns:
			if i.is_dead == false:
				i.spawn_enemy()
	else:
		camera.current = false
		for i in enemy_spawns:
			var enemy:Enemy=i.enemy
			if enemy:
				enemy.timer_reset.start()
