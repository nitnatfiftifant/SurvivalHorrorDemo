class_name Level extends Node3D

@export var enable_door_debugger: bool = true

var rooms: Array[Room] = []
var doors: Array[Door] = []
var door_registry: Dictionary = {}
var door_debugger: DoorDebugger


func _enter_tree() -> void:
	# Регистрируем уровень до _ready() дочерних узлов и их спавнеров.
	GameState.level = self


func _ready() -> void:
	rebuild_door_registry()

	if enable_door_debugger:
		door_debugger = DoorDebugger.new()
		add_child(door_debugger)
		door_debugger.configure(rooms, door_registry)
		door_debugger.refresh_registry(true)


# Можно вызвать после динамического добавления/удаления комнат или дверей.
func rebuild_door_registry() -> void:
	for old_door in doors:
		if is_instance_valid(old_door) and old_door.activated.is_connected(_on_door_activated):
			old_door.activated.disconnect(_on_door_activated)

	_collect_rooms()
	_register_doors()

	if is_instance_valid(door_debugger):
		door_debugger.configure(rooms, door_registry)
		door_debugger.refresh_registry(false)


func _unhandled_input(event: InputEvent) -> void:
	if not enable_door_debugger or not is_instance_valid(door_debugger):
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F8:
			door_debugger.toggle()
			get_viewport().set_input_as_handled()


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

	var resolution := DoorDebugger.resolve_link(source_door, door_registry)
	if is_instance_valid(door_debugger):
		door_debugger.log_activation(source_door, resolution)

	# Специальная дверь сама обрабатывает activated и не использует стандартный переход.
	if not source_door.use_linked_transition:
		return

	var target_door := resolution.get("target") as Door
	if target_door == null:
		_log_transition_failure(source_door, str(resolution.get("status", "UNKNOWN")))
		return

	var source_room := DoorDebugger.get_room_for_door(source_door)
	var target_room := DoorDebugger.get_room_for_door(target_door)
	if source_room == null:
		_log_transition_failure(source_door, "SOURCE_ROOM_NOT_FOUND")
		return
	if target_room == null:
		_log_transition_failure(source_door, "TARGET_ROOM_NOT_FOUND")
		return
	if not is_instance_valid(target_door.exit_point):
		_log_transition_failure(source_door, "TARGET_EXIT_POINT_NOT_FOUND")
		return
	if not is_instance_valid(GameState.player):
		_log_transition_failure(source_door, "PLAYER_NOT_FOUND")
		return

	var player := GameState.player
	if source_room != target_room:
		source_room.player_is_room = false
		target_room.player_is_room = true

	player.global_transform = target_door.exit_point.global_transform
	player.velocity = Vector3.ZERO

	if is_instance_valid(door_debugger):
		door_debugger.log_transition_success(
			source_door,
			target_door,
			source_room,
			target_room,
			player
		)


func _log_transition_failure(source_door: Door, reason: String) -> void:
	if is_instance_valid(door_debugger):
		door_debugger.log_transition_failure(source_door, reason)
	else:
		print("[DOOR DEBUG][FAILED] %s | reason=%s" % [source_door.get_path(), reason])
