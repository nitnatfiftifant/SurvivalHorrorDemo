extends Node3D
class_name Room

signal occupant_entered(occupant: Node3D)
signal occupant_exited(occupant: Node3D)

@export var room_id: StringName
@export var is_corridor := false
@export var doors: Array[Door] = []

var occupants: Array[Node3D] = []
var camera: Camera3D

func _ready() -> void:
	if room_id.is_empty():
		room_id = StringName(name)
	if doors.is_empty():
		for child in get_children():
			if child is Door:
				doors.append(child)
	for child in get_children():
		if child is Camera3D:
			camera = child
			break

func register_occupant(occupant: Node3D) -> void:
	if occupant == null or occupants.has(occupant):
		return
	occupants.append(occupant)
	occupant_entered.emit(occupant)

func unregister_occupant(occupant: Node3D) -> void:
	if not occupants.has(occupant):
		return
	occupants.erase(occupant)
	occupant_exited.emit(occupant)

func get_npcs() -> Array[NPCController]:
	var result: Array[NPCController] = []
	for occupant in occupants:
		if is_instance_valid(occupant) and occupant is NPCController:
			result.append(occupant)
	return result

func get_players() -> Array[PlayerController]:
	var result: Array[PlayerController] = []
	for occupant in occupants:
		if is_instance_valid(occupant) and occupant is PlayerController:
			result.append(occupant)
	return result

func get_connected_rooms() -> Array[Room]:
	var result: Array[Room] = []
	for door in doors:
		if is_instance_valid(door) and door.connected_room != null and not result.has(door.connected_room):
			result.append(door.connected_room)
	return result

func get_door_to(room: Room) -> Door:
	for door in doors:
		if is_instance_valid(door) and door.connected_room == room:
			return door
	return null

func activate_camera() -> void:
	if camera != null:
		camera.make_current()

func has_fire_threat() -> bool:
	for player in get_players():
		if player.has_flamethrower and player.threatens_with_fire:
			return true
	return false

func get_living_side_count() -> int:
	var count := 0
	for player in get_players():
		if player.current_health > 0:
			count += 1
	for npc in get_npcs():
		if npc.state_life == NPCConfig.TYPE_STATE_LIFE.Alive:
			count += 1
	return count

func get_infection_side_count() -> int:
	var count := 0
	for npc in get_npcs():
		if npc.state_life == NPCConfig.TYPE_STATE_LIFE.Infected or npc.state_life == NPCConfig.TYPE_STATE_LIFE.Monstr or npc.state_life == NPCConfig.TYPE_STATE_LIFE.RevealedMonster:
			count += 1
	return count

func has_observer_for(subject: Node3D) -> bool:
	for player in get_players():
		if _is_looking_at(player, subject, 12.0, 110.0):
			return true
	for npc in get_npcs():
		if npc != subject and npc.state_life == NPCConfig.TYPE_STATE_LIFE.Alive:
			if _is_looking_at(npc, subject, npc.config.perception_range, npc.config.field_of_view_degrees):
				return true
	return false

func get_nearest_living_target(from: Node3D) -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	for candidate in get_players():
		var distance := from.global_position.distance_squared_to(candidate.global_position)
		if candidate.current_health > 0 and distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	for candidate in get_npcs():
		if candidate == from or candidate.state_life != NPCConfig.TYPE_STATE_LIFE.Alive:
			continue
		var distance := from.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _is_looking_at(observer: Node3D, subject: Node3D, max_distance: float, field_of_view: float) -> bool:
	var to_subject := subject.global_position - observer.global_position
	to_subject.y = 0.0
	if to_subject.is_zero_approx() or to_subject.length() > max_distance:
		return false
	var forward := -observer.global_transform.basis.z.normalized()
	return forward.dot(to_subject.normalized()) >= cos(deg_to_rad(field_of_view * 0.5))
