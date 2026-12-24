extends Node3D
class_name World

@onready var rooms_root: Node = $Rooms

var rooms: Array[Room] = []

func _ready() -> void:
	_collect_rooms()
	_validate_connections()

func add_room(room_scene: PackedScene) -> Room:
	var room := room_scene.instantiate() as Room
	assert(room != null, "Room scene root must inherit Room")
	rooms_root.add_child(room)
	rooms.append(room)
	return room

func get_room(room_id: StringName) -> Room:
	for room in rooms:
		if room.room_id == room_id:
			return room
	return null

func find_room_path(from: Room, to: Room) -> Array[Room]:
	if from == null or to == null:
		return []
	if from == to:
		return [from]

	var frontier: Array[Room] = [from]
	var came_from: Dictionary[Room, Room] = {}
	var visited: Dictionary[Room, bool] = {from: true}
	while not frontier.is_empty():
		var current: Room = frontier.pop_front()
		for next_room in current.get_connected_rooms():
			if visited.has(next_room):
				continue
			visited[next_room] = true
			came_from[next_room] = current
			if next_room == to:
				return _reconstruct_path(came_from, from, to)
			frontier.append(next_room)
	return []

func _collect_rooms() -> void:
	rooms.clear()
	for child in rooms_root.get_children():
		if child is Room:
			rooms.append(child)

func _validate_connections() -> void:
	for room in rooms:
		for door in room.doors:
			if door.connected_room == null and door.connected_door == null:
				continue
			assert(door.connected_room != null, "Door %s has a connected door but no connected room" % door.get_path())
			assert(door.connected_door != null, "Door %s has a connected room but no connected door" % door.get_path())
			assert(door.connected_door.connected_room == room, "Door connection must be bidirectional: %s" % door.get_path())

func _reconstruct_path(came_from: Dictionary[Room, Room], from: Room, to: Room) -> Array[Room]:
	var reversed_path: Array[Room] = [to]
	var current := to
	while current != from:
		current = came_from[current]
		reversed_path.append(current)
	reversed_path.reverse()
	return reversed_path
