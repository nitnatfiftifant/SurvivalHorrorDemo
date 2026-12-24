class_name DoorDebugger extends CanvasLayer

const MAX_RECENT_EVENTS: int = 24

var _rooms: Array[Room] = []
var _door_registry: Dictionary = {}
var _recent_events: Array[String] = []
var _panel: PanelContainer
var _report: RichTextLabel


func _ready() -> void:
	_build_panel()


func configure(rooms: Array[Room], door_registry: Dictionary) -> void:
	_rooms = rooms
	_door_registry = door_registry
	_refresh_panel()


func toggle() -> void:
	if not is_instance_valid(_panel):
		return

	_panel.visible = not _panel.visible
	if _panel.visible:
		refresh_registry(false)


func refresh_registry(print_to_output: bool = false) -> void:
	var report_text := _build_report()
	if is_instance_valid(_report):
		_report.text = report_text
	if print_to_output:
		print(report_text)


static func resolve_link(door: Door, registry: Dictionary) -> Dictionary:
	if not door.use_linked_transition:
		return {
			"target": null,
			"mode": "custom",
			"status": "CUSTOM_HANDLER"
		}

	if not str(door.target_door_id).is_empty():
		var matches: Array = registry.get(door.target_door_id, [])
		if matches.is_empty():
			return {
				"target": null,
				"mode": "door_id",
				"status": "TARGET_ID_NOT_FOUND"
			}
		if matches.size() > 1:
			return {
				"target": null,
				"mode": "door_id",
				"status": "TARGET_ID_AMBIGUOUS (%d)" % matches.size()
			}
		var resolved_door := matches[0] as Door
		return {
			"target": resolved_door,
			"mode": "door_id",
			"status": "RESOLVED"
		}

	# Старые сцены продолжат работать, пока ссылки постепенно не будут заменены ID.
	if is_instance_valid(door.connect_door):
		return {
			"target": door.connect_door,
			"mode": "legacy NodePath",
			"status": "RESOLVED_LEGACY"
		}

	return {
		"target": null,
		"mode": "door_id",
		"status": "NO_TARGET_ASSIGNED"
	}


static func get_room_for_door(door: Door) -> Room:
	if not is_instance_valid(door):
		return null

	var current: Node = door.get_parent()
	while current != null:
		if current is Room:
			return current as Room
		current = current.get_parent()

	return null


func log_activation(source: Door, resolution: Dictionary) -> void:
	var target := resolution.get("target") as Door
	var target_label := "<none>"
	if is_instance_valid(target):
		target_label = _door_label(target)

	_record_event(
		"[DOOR DEBUG][ACTIVATE] source=%s | mode=%s | status=%s | target=%s" % [
			_door_label(source),
			str(resolution.get("mode", "unknown")),
			str(resolution.get("status", "unknown")),
			target_label
		]
	)


func log_transition_failure(source: Door, reason: String) -> void:
	_record_event(
		"[DOOR DEBUG][FAILED] source=%s | reason=%s" % [_door_label(source), reason]
	)


func log_transition_success(
	source: Door,
	target: Door,
	source_room: Room,
	target_room: Room,
	player: Player
) -> void:
	var spawn_name := "ExitPoint"
	if is_instance_valid(target.exit_point):
		spawn_name = str(target.get_path_to(target.exit_point))

	_record_event(
		"[DOOR DEBUG][SUCCESS] %s -> %s | room: %s -> %s | spawn=%s | player_position=%s" % [
			_door_label(source),
			_door_label(target),
			_room_label(source_room),
			_room_label(target_room),
			spawn_name,
			str(player.global_position)
		]
	)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "DoorDebuggerPanel"
	_panel.position = Vector2(12.0, 12.0)
	_panel.size = Vector2(720.0, 560.0)
	_panel.custom_minimum_size = Vector2(720.0, 560.0)
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	var layout := VBoxContainer.new()
	_panel.add_child(layout)

	var title := Label.new()
	title.text = "DOOR DEBUGGER | F8: close"
	layout.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)

	_report = RichTextLabel.new()
	_report.name = "DoorDebugReport"
	_report.bbcode_enabled = false
	_report.scroll_active = true
	_report.selection_enabled = true
	_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_report.custom_minimum_size = Vector2(690.0, 500.0)
	scroll.add_child(_report)
	_refresh_panel()


func _build_report() -> String:
	var lines := PackedStringArray()
	var door_count := 0
	for room in _rooms:
		door_count += room.doors.size()

	lines.append("Rooms: %d | Doors: %d" % [_rooms.size(), door_count])
	lines.append("Standard link: target_door_id -> unique effective door ID")
	lines.append("Legacy connect_door is still supported during migration.")

	for room in _rooms:
		lines.append("")
		lines.append("ROOM: %s | active=%s" % [_room_label(room), str(room.player_is_room)])

		if room.doors.is_empty():
			lines.append("  (no doors; room may use custom triggers)")

		for door in room.doors:
			var id_source := "manual"
			if str(door.door_id).is_empty():
				id_source = "auto path"

			var resolution := resolve_link(door, _door_registry)
			var target := resolution.get("target") as Door
			var target_id_text := str(door.target_door_id)
			if target_id_text.is_empty():
				if str(resolution.get("mode", "")) == "legacy NodePath" and is_instance_valid(target):
					target_id_text = "legacy: " + str(target.get_path())
				elif str(resolution.get("mode", "")) == "custom":
					target_id_text = "custom handler"
				else:
					target_id_text = "<not assigned>"

			var destination_text := "<unresolved>"
			var spawn_text := "<unavailable>"
			if is_instance_valid(target):
				var target_room := get_room_for_door(target)
				destination_text = _room_label(target_room)
				if is_instance_valid(target.exit_point):
					spawn_text = str(target.get_path_to(target.exit_point))
				else:
					spawn_text = "MISSING ExitPoint"

			lines.append("  Door: %s" % str(door.get_path()))
			lines.append("    ID: %s (%s)" % [str(door.get_effective_id()), id_source])
			lines.append("    Target ID: %s" % target_id_text)
			lines.append(
				"    Resolution: %s | mode=%s" % [
					str(resolution.get("status", "unknown")),
					str(resolution.get("mode", "unknown"))
				]
			)
			lines.append("    Destination room: %s | spawn: %s" % [destination_text, spawn_text])
			if not door.use_linked_transition:
				lines.append("    Built-in transition: disabled; activated signal is available to custom logic.")

	var duplicate_lines := PackedStringArray()
	for key in _door_registry:
		var entries: Array = _door_registry[key]
		if entries.size() > 1:
			duplicate_lines.append("DUPLICATE ID: %s (%d doors)" % [str(key), entries.size()])
	if not duplicate_lines.is_empty():
		lines.append("")
		lines.append("ID CONFLICTS (diagnostic only):")
		for conflict in duplicate_lines:
			lines.append("  " + conflict)

	lines.append("")
	lines.append("RECENT EVENTS:")
	if _recent_events.is_empty():
		lines.append("  No door activations yet.")
	else:
		for event_text in _recent_events:
			lines.append("  " + event_text)

	return "\n".join(lines)


func _refresh_panel() -> void:
	if is_instance_valid(_report):
		_report.text = _build_report()


func _record_event(message: String) -> void:
	_recent_events.append(message)
	while _recent_events.size() > MAX_RECENT_EVENTS:
		_recent_events.pop_front()

	print(message)
	_refresh_panel()


func _door_label(door: Door) -> String:
	if not is_instance_valid(door):
		return "<freed door>"
	return "%s [%s]" % [str(door.name), str(door.get_effective_id())]


func _room_label(room: Room) -> String:
	if not is_instance_valid(room):
		return "<room not found>"
	return "%s (%s)" % [str(room.name), str(room.get_path())]
