@tool
extends EditorPlugin

const MAX_RUNTIME_EVENTS: int = 200
const COLOR_OK := "#83d6a5"
const COLOR_WARN := "#e8c879"
const COLOR_ERROR := "#ff7777"
const COLOR_MUTED := "#a4a9b5"
const COLOR_TITLE := "#9fc8ff"

class DoorRuntimeCapture extends EditorDebuggerPlugin:
	var host: Object

	func _has_capture(capture: String) -> bool:
		return capture == "door_debugger"

	func _capture(message: String, data: Array, _session_id: int) -> bool:
		if message != "door_debugger:event":
			return false
		if host != null and not data.is_empty():
			host.call_deferred("receive_runtime_event", data[0])
		return true


var _dock: EditorDock
var _scene_report: RichTextLabel
var _runtime_report: RichTextLabel
var _summary_label: Label
var _runtime_events: Array[String] = []
var _runtime_capture: DoorRuntimeCapture


func _enter_tree() -> void:
	_build_dock()

	_runtime_capture = DoorRuntimeCapture.new()
	_runtime_capture.host = self
	add_debugger_plugin(_runtime_capture)

	if not scene_changed.is_connected(_on_scene_changed):
		scene_changed.connect(_on_scene_changed)
	call_deferred("refresh_scene_report")


func _exit_tree() -> void:
	if scene_changed.is_connected(_on_scene_changed):
		scene_changed.disconnect(_on_scene_changed)

	if _runtime_capture != null:
		remove_debugger_plugin(_runtime_capture)
		_runtime_capture.host = null
		_runtime_capture = null

	if is_instance_valid(_dock):
		remove_dock(_dock)
		_dock.queue_free()


func _build_dock() -> void:
	_dock = EditorDock.new()
	_dock.name = "DoorDebuggerDock"
	_dock.title = "Отладчик дверей"
	_dock.default_slot = EditorDock.DOCK_SLOT_RIGHT_UL

	var tabs := TabContainer.new()
	tabs.name = "ВкладкиОтладчикаДверей"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dock.add_child(tabs)

	_build_scene_tab(tabs)
	_build_runtime_tab(tabs)
	add_dock(_dock)


func _build_scene_tab(tabs: TabContainer) -> void:
	var page := VBoxContainer.new()
	page.name = "Связи сцены"
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(page)

	var toolbar := HBoxContainer.new()
	page.add_child(toolbar)

	var refresh_button := Button.new()
	refresh_button.text = "Обновить"
	refresh_button.tooltip_text = "Повторно проверить двери в открытой сцене"
	refresh_button.pressed.connect(refresh_scene_report)
	toolbar.add_child(refresh_button)

	_summary_label = Label.new()
	_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_label.text = "Ожидание сцены..."
	toolbar.add_child(_summary_label)

	_scene_report = RichTextLabel.new()
	_scene_report.name = "ОтчётСвязейДверей"
	_scene_report.bbcode_enabled = true
	_scene_report.scroll_active = true
	_scene_report.selection_enabled = true
	_scene_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scene_report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scene_report.custom_minimum_size = Vector2(360.0, 320.0)
	page.add_child(_scene_report)


func _build_runtime_tab(tabs: TabContainer) -> void:
	var page := VBoxContainer.new()
	page.name = "Журнал игры"
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(page)

	var toolbar := HBoxContainer.new()
	page.add_child(toolbar)

	var hint := Label.new()
	hint.text = "События переходов при запуске игры из редактора"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(hint)

	var clear_button := Button.new()
	clear_button.text = "Очистить"
	clear_button.pressed.connect(clear_runtime_log)
	toolbar.add_child(clear_button)

	_runtime_report = RichTextLabel.new()
	_runtime_report.name = "ЖурналПереходовДверей"
	_runtime_report.bbcode_enabled = true
	_runtime_report.scroll_active = true
	_runtime_report.selection_enabled = true
	_runtime_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_runtime_report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_runtime_report.custom_minimum_size = Vector2(360.0, 320.0)
	_runtime_report.text = (
		"[color=%s]Журнал пока пуст.[/color]\n" % COLOR_MUTED
		+ "[color=%s]Запусти игру через F6/F5 и активируй дверь.[/color]" % COLOR_MUTED
	)
	page.add_child(_runtime_report)


func _on_scene_changed(_scene_root: Node) -> void:
	call_deferred("refresh_scene_report")


func refresh_scene_report() -> void:
	if not is_instance_valid(_scene_report):
		return

	var scene_root := EditorInterface.get_edited_scene_root()
	if scene_root == null:
		_summary_label.text = "Нет открытой сцены"
		_scene_report.text = "[color=%s]Открой сцену, чтобы проверить её двери.[/color]" % COLOR_MUTED
		return

	var doors: Array[Door] = []
	_collect_doors(scene_root, doors)

	if doors.is_empty():
		_summary_label.text = "Дверей: 0"
		_scene_report.text = (
			"[b][color=%s]В открытой сцене двери не найдены.[/color][/b]\n\n" % COLOR_MUTED
			+ "Проверяются все дочерние узлы, включая вложенные сцены."
		)
		return

	var ids: Dictionary = {}
	for door in doors:
		var effective_id := _get_effective_id(scene_root, door)
		var matches: Array = ids.get(effective_id, [])
		matches.append(door)
		ids[effective_id] = matches

	var ok_count := 0
	var warning_count := 0
	var error_count := 0
	var lines := PackedStringArray()
	lines.append("[font_size=16][b][color=%s]Проверка дверей[/color][/b][/font_size]" % COLOR_TITLE)
	lines.append("[color=%s]Сцена: %s[/color]" % [COLOR_MUTED, _escape_bbcode(str(scene_root.scene_file_path))])
	lines.append("Найдено дверей: [b]%d[/b]" % doors.size())
	lines.append("")

	for door in doors:
		var manual_id := str(door.door_id).strip_edges()
		var source_id := _get_effective_id(scene_root, door)
		var target_id := str(door.target_door_id).strip_edges()
		var room_name := _get_room_label(door)
		var status_text := ""
		var status_color := COLOR_WARN
		var destination_text := ""
		var target_door: Door = null

		if ids[source_id].size() > 1:
			status_text = "КОНФЛИКТ ID ИСТОЧНИКА"
			status_color = COLOR_ERROR
			error_count += 1
		elif not door.use_linked_transition:
			status_text = "СВОЯ ЛОГИКА"
			status_color = COLOR_TITLE
			warning_count += 1
			destination_text = "Встроенный переход отключён"
		elif target_id.is_empty():
			status_text = "НАЗНАЧЕНИЕ НЕ ЗАДАНО"
			status_color = COLOR_WARN
			warning_count += 1
			destination_text = "Целевая дверь не указана"
		else:
			var target_matches: Array = ids.get(target_id, [])
			if target_matches.is_empty():
				status_text = "ЦЕЛЬ НЕ НАЙДЕНА"
				status_color = COLOR_ERROR
				error_count += 1
				destination_text = "ID «%s» отсутствует в открытой сцене" % _escape_bbcode(target_id)
			elif target_matches.size() > 1:
				status_text = "НЕОДНОЗНАЧНЫЙ ID ЦЕЛИ"
				status_color = COLOR_ERROR
				error_count += 1
				destination_text = "Найдено совпадений: %d" % target_matches.size()
			else:
				target_door = target_matches[0] as Door
				status_text = "СВЯЗЬ НАЙДЕНА"
				status_color = COLOR_OK
				ok_count += 1
				destination_text = "%s / %s" % [
					_escape_bbcode(_get_room_label(target_door)),
					_escape_bbcode(str(target_door.get_path()))
				]

		var id_label := source_id
		if manual_id.is_empty():
			id_label += " [автоматический ID по пути]"

		lines.append("[b]%s[/b]  [color=%s][b]%s[/b][/color]" % [
			_escape_bbcode(str(door.name)), status_color, status_text
		])
		lines.append("  Комната: %s" % _escape_bbcode(room_name))
		lines.append("  ID: [color=%s]%s[/color]" % [COLOR_TITLE, _escape_bbcode(id_label)])
		lines.append("  Путь: %s" % _escape_bbcode(str(door.get_path())))
		if not target_id.is_empty():
			lines.append("  Назначение: %s" % _escape_bbcode(target_id))
		lines.append("  Результат: %s" % destination_text)
		if is_instance_valid(target_door) and not is_instance_valid(target_door.exit_point):
			lines.append("  [color=%s]ВНИМАНИЕ: у целевой двери нет ExitPoint.[/color]" % COLOR_WARN)
			warning_count += 1
		lines.append("")

	# Отдельный список ID, на которые ссылаются несколько дверей.
	var duplicate_lines := PackedStringArray()
	for id_variant in ids.keys():
		var matches: Array = ids[id_variant]
		if matches.size() > 1:
			duplicate_lines.append("[color=%s]ID «%s»: %d узла[/color]" % [
				COLOR_ERROR, _escape_bbcode(str(id_variant)), matches.size()
			])
	if not duplicate_lines.is_empty():
		lines.append("[b][color=%s]Повторяющиеся ID[/color][/b]" % COLOR_ERROR)
		for duplicate_line in duplicate_lines:
			lines.append(duplicate_line)
		lines.append("")

	lines.append("[b]Легенда[/b]")
	lines.append("[color=%s]Зелёный: связь разрешается однозначно.[/color]" % COLOR_OK)
	lines.append("[color=%s]Жёлтый: не настроено или используется своя логика.[/color]" % COLOR_WARN)
	lines.append("[color=%s]Красный: конфликт или несуществующая цель.[/color]" % COLOR_ERROR)

	_summary_label.text = "Дверей: %d | OK: %d | предупреждения: %d | проблемы: %d" % [
		doors.size(), ok_count, warning_count, error_count
	]
	_scene_report.text = "\n".join(lines)
	_scene_report.scroll_to_line(0)


func _collect_doors(node: Node, result: Array[Door]) -> void:
	if node is Door:
		result.append(node as Door)
	for child in node.get_children():
		_collect_doors(child, result)


func _get_effective_id(scene_root: Node, door: Door) -> String:
	var manual_id := str(door.door_id).strip_edges()
	if not manual_id.is_empty():
		return manual_id
	return str(scene_root.get_path_to(door))


func _get_room_label(door: Door) -> String:
	var current: Node = door.get_parent()
	while current != null:
		if current is Room:
			return str(current.name)
		current = current.get_parent()
	return "(без Room)"


func receive_runtime_event(payload: Variant) -> void:
	if not payload is Dictionary:
		return

	var event_data: Dictionary = payload
	var kind := str(event_data.get("kind", "СОБЫТИЕ"))
	var color := COLOR_MUTED
	match kind:
		"SUCCESS":
			color = COLOR_OK
		"FAILED":
			color = COLOR_ERROR
		"ACTIVATED":
			color = COLOR_TITLE

	var line := "[color=%s][b]%s[/b][/color] " % [color, _escape_bbcode(kind)]
	line += "Источник: %s" % _escape_bbcode(str(event_data.get("source_id", "?")))
	var target_id := str(event_data.get("target_id", ""))
	if not target_id.is_empty():
		line += " → Цель: %s" % _escape_bbcode(target_id)
	var reason := str(event_data.get("reason", ""))
	if not reason.is_empty():
		line += " | %s" % _escape_bbcode(reason)

	var source_room := str(event_data.get("source_room", ""))
	var target_room := str(event_data.get("target_room", ""))
	if not source_room.is_empty() or not target_room.is_empty():
		line += "\n  Комната: %s → %s" % [
			_escape_bbcode(source_room), _escape_bbcode(target_room)
		]
	var spawn_point := str(event_data.get("spawn_point", ""))
	if not spawn_point.is_empty():
		line += "\n  Точка появления: %s" % _escape_bbcode(spawn_point)
	var player_position := str(event_data.get("player_position", ""))
	if not player_position.is_empty():
		line += "\n  Позиция игрока: %s" % _escape_bbcode(player_position)

	var timestamp := Time.get_time_string_from_system()
	_runtime_events.append("[color=%s]%s[/color] %s" % [COLOR_MUTED, timestamp, line])
	while _runtime_events.size() > MAX_RUNTIME_EVENTS:
		_runtime_events.pop_front()
	_refresh_runtime_report()


func clear_runtime_log() -> void:
	_runtime_events.clear()
	_refresh_runtime_report()


func _refresh_runtime_report() -> void:
	if not is_instance_valid(_runtime_report):
		return
	if _runtime_events.is_empty():
		_runtime_report.text = (
			"[color=%s]Журнал пуст.[/color]\n" % COLOR_MUTED
			+ "[color=%s]Запусти игру через F6/F5 и активируй дверь.[/color]" % COLOR_MUTED
		)
	else:
		_runtime_report.text = "\n\n".join(_runtime_events)
		_runtime_report.scroll_to_line(_runtime_report.get_line_count() - 1)


func _escape_bbcode(value: String) -> String:
	return value.replace("[", "[lb]").replace("]", "[rb]")
