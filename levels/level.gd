class_name Level extends Node3D

var rooms: Array[Room] = []
var doors: Array[Door] = []
var door_registry: Dictionary = {}


func _enter_tree() -> void:
	# Регистрируем уровень до _ready() дочерних узлов и их спавнеров.
	GameState.level = self


func _ready() -> void:
	rebuild_door_registry()


# Можно вызвать после динамического добавления/удаления комнат или дверей.
func rebuild_door_registry() -> void:
	for old_door in doors:
		if is_instance_valid(old_door) and old_door.activated.is_connected(_on_door_activated):
			old_door.activated.disconnect(_on_door_activated)

	_collect_rooms()
	_register_doors()


func _collect_rooms() -> void:
	rooms.clear()

	for node in get_tree().get_nodes_in_group("rooms"):
		if node is Room and is_ancestor_of(node):
			rooms.append(node as Room)


func _register_doors() -> void:
	doors.clear()
	door_registry.clear()

	for room in rooms:
		for door in room.doors:
			if not is_instance_valid(door):
				continue

			doors.append(door)
			var door_id := door.get_effective_id()
			var entries: Array = door_registry.get(door_id, [])
			entries.append(door)
			door_registry[door_id] = entries

			if not door.activated.is_connected(_on_door_activated):
				door.activated.connect(_on_door_activated)


func _on_door_activated(source_door: Door) -> void:
	if not is_instance_valid(source_door):
		return

	var resolution := _resolve_door_link(source_door)
	var target_door := resolution.get("target") as Door
	_send_door_debug_event(
		"ACTIVATED",
		source_door,
		target_door,
		str(resolution.get("status", "UNKNOWN"))
	)

	# Специальная дверь сама обрабатывает activated и не использует стандартный переход.
	if not source_door.use_linked_transition:
		return

	if target_door == null:
		_log_transition_failure(source_door, str(resolution.get("status", "UNKNOWN")))
		return

	var source_room := _get_room_for_door(source_door)
	var target_room := _get_room_for_door(target_door)
	if source_room == null:
		_log_transition_failure(source_door, "SOURCE_ROOM_NOT_FOUND", target_door)
		return
	if target_room == null:
		_log_transition_failure(source_door, "TARGET_ROOM_NOT_FOUND", target_door)
		return
	if not is_instance_valid(target_door.exit_point):
		_log_transition_failure(source_door, "TARGET_EXIT_POINT_NOT_FOUND", target_door)
		return
	if not is_instance_valid(GameState.player):
		_log_transition_failure(source_door, "PLAYER_NOT_FOUND", target_door)
		return

	var player := GameState.player
	if source_room != target_room:
		source_room.player_is_room = false
		target_room.player_is_room = true

	player.global_transform = target_door.exit_point.global_transform
	player.velocity = Vector3.ZERO

	_send_door_debug_event(
		"SUCCESS",
		source_door,
		target_door,
		"",
		{
			"source_room": str(source_room.get_path()),
			"target_room": str(target_room.get_path()),
			"spawn_point": str(target_door.get_path_to(target_door.exit_point)),
			"player_position": str(player.global_position)
		}
	)


func _resolve_door_link(source_door: Door) -> Dictionary:
	if not source_door.use_linked_transition:
		return {
			"target": null,
			"status": "CUSTOM_HANDLER"
		}

	var target_id := source_door.target_door_id
	if str(target_id).strip_edges().is_empty():
		return {
			"target": null,
			"status": "NO_TARGET_ASSIGNED"
		}

	var matches: Array = door_registry.get(target_id, [])
	if matches.is_empty():
		return {
			"target": null,
			"status": "TARGET_ID_NOT_FOUND"
		}
	if matches.size() > 1:
		return {
			"target": null,
			"status": "TARGET_ID_AMBIGUOUS"
		}

	return {
		"target": matches[0] as Door,
		"status": "RESOLVED"
	}


func _get_room_for_door(door: Door) -> Room:
	if not is_instance_valid(door):
		return null

	var current: Node = door.get_parent()
	while current != null:
		if current is Room:
			return current as Room
		current = current.get_parent()

	return null


func _log_transition_failure(source_door: Door, reason: String, target_door: Door = null) -> void:
	_send_door_debug_event("FAILED", source_door, target_door, reason)


# Эти сообщения получает редакторный плагин через встроенный канал отладчика Godot.
# В самой игре никакой панели или дополнительного UI не создаётся.
func _send_door_debug_event(
	kind: String,
	source_door: Door,
	target_door: Door = null,
	reason: String = "",
	extra: Dictionary = {}
) -> void:
	if not EngineDebugger.is_active():
		return

	var payload: Dictionary = {
		"kind": kind,
		"source_id": str(source_door.get_effective_id()) if is_instance_valid(source_door) else "",
		"source_path": str(source_door.get_path()) if is_instance_valid(source_door) else "",
		"target_id": str(target_door.get_effective_id()) if is_instance_valid(target_door) else "",
		"target_path": str(target_door.get_path()) if is_instance_valid(target_door) else "",
		"reason": reason
	}
	payload.merge(extra, true)
	EngineDebugger.send_message("door_debugger:event", [payload])
