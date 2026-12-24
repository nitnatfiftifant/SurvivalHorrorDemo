@tool
extends EditorPlugin

const MAX_RUNTIME_EVENTS: int = 200
const COLOR_OK := Color("83d6a5")
const COLOR_WARN := Color("e8c879")
const COLOR_ERROR := Color("ff7777")
const COLOR_INFO := Color("9fc8ff")
const COLOR_MUTED := Color("a4a9b5")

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
var _scene_tree: Tree
var _scene_details: RichTextLabel
var _scene_summary: Label
var _scene_filter: CheckButton
var _select_source_button: Button
var _select_target_button: Button
var _selected_source: Door
var _selected_target: Door
var _scene_rows: Array[Dictionary] = []

var _runtime_tree: Tree
var _runtime_details: RichTextLabel
var _runtime_summary: Label
var _runtime_events: Array[Dictionary] = []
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
	refresh_button.pressed.connect(refresh_scene_report)
	toolbar.add_child(refresh_button)

	_scene_filter = CheckButton.new()
	_scene_filter.text = "Только проблемы"
	_scene_filter.tooltip_text = "Скрыть двери с корректными связями и двери со своей логикой"
	_scene_filter.toggled.connect(_rebuild_scene_tree)
	toolbar.add_child(_scene_filter)

	_scene_summary = Label.new()
	_scene_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scene_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_scene_summary.text = "Ожидание сцены..."
	toolbar.add_child(_scene_summary)

	_scene_tree = Tree.new()
	_scene_tree.name = "ТаблицаСвязейДверей"
	_scene_tree.columns = 5
	_scene_tree.hide_root = true
	_scene_tree.set_column_titles_visible(true)
	_scene_tree.set_column_title(0, "Статус")
	_scene_tree.set_column_title(1, "Комната")
	_scene_tree.set_column_title(2, "Дверь")
	_scene_tree.set_column_title(3, "ID")
	_scene_tree.set_column_title(4, "Переход")

	# Компактные ширины колонок.
	_scene_tree.set_column_custom_minimum_width(0, 58)
	_scene_tree.set_column_custom_minimum_width(1, 65)
	_scene_tree.set_column_custom_minimum_width(2, 60)
	_scene_tree.set_column_custom_minimum_width(3, 48)
	_scene_tree.set_column_custom_minimum_width(4, 85)

	# Колонки занимают доступное пространство,
	# а длинное содержимое не растягивает таблицу.
	for column in range(_scene_tree.columns):
		_scene_tree.set_column_expand(column, true)
		_scene_tree.set_column_clip_content(column, true)
		_scene_tree.set_column_expand_ratio(column, 1)

	_scene_tree.set_column_expand_ratio(4, 2)

	_scene_tree.scroll_horizontal_enabled = true
	_scene_tree.scroll_vertical_enabled = true
	_scene_tree.set_column_expand(4, true)
	_scene_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scene_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#_scene_tree.custom_minimum_size = Vector2(560.0, 250.0)
	_scene_tree.item_selected.connect(_on_scene_item_selected)
	_scene_tree.nothing_selected.connect(_clear_scene_selection)
	page.add_child(_scene_tree)

	var detail_header := Label.new()
	detail_header.text = "Подробности выбранной двери"
	page.add_child(detail_header)

	_scene_details = RichTextLabel.new()
	_scene_details.name = "ПодробностиДвери"
	_scene_details.bbcode_enabled = true
	_scene_details.fit_content = false
	_scene_details.scroll_active = true
	_scene_details.selection_enabled = true
	_scene_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#_scene_details.custom_minimum_size = Vector2(560.0, 130.0)
	_scene_details.text = _muted_text("Выбери строку в таблице.")
	_scene_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scene_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scene_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scene_details.scroll_active = true
	page.add_child(_scene_details)

	var actions := HBoxContainer.new()
	page.add_child(actions)
	_select_source_button = Button.new()
	_select_source_button.text = "Выбрать дверь в сцене"
	_select_source_button.disabled = true
	_select_source_button.pressed.connect(_select_source_in_editor)
	actions.add_child(_select_source_button)
	_select_target_button = Button.new()
	_select_target_button.text = "Выбрать целевую дверь"
	_select_target_button.disabled = true
	_select_target_button.pressed.connect(_select_target_in_editor)
	actions.add_child(_select_target_button)


func _build_runtime_tab(tabs: TabContainer) -> void:
	var page := VBoxContainer.new()
	page.name = "Журнал игры"
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_child(page)

	var toolbar := HBoxContainer.new()
	page.add_child(toolbar)
	var hint := Label.new()
	hint.text = "Переходы при запуске игры из редактора"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(hint)
	var clear_button := Button.new()
	clear_button.text = "Очистить журнал"
	clear_button.pressed.connect(clear_runtime_log)
	toolbar.add_child(clear_button)

	_runtime_summary = Label.new()
	_runtime_summary.text = "Событий: 0"
	page.add_child(_runtime_summary)

	_runtime_tree = Tree.new()
	_runtime_tree.name = "ТаблицаСобытийДверей"
	_runtime_tree.columns = 3
	_runtime_tree.hide_root = true
	_runtime_tree.set_column_titles_visible(true)
	_runtime_tree.set_column_title(0, "Время")
	_runtime_tree.set_column_title(1, "Результат")
	_runtime_tree.set_column_title(2, "Переход")

	_runtime_tree.set_column_custom_minimum_width(0, 60)
	_runtime_tree.set_column_custom_minimum_width(1, 80)
	_runtime_tree.set_column_custom_minimum_width(2, 100)

	for column in range(_runtime_tree.columns):
		_runtime_tree.set_column_expand(column, true)
		_runtime_tree.set_column_clip_content(column, true)
		_runtime_tree.set_column_expand_ratio(column, 1)

	_runtime_tree.set_column_expand_ratio(2, 2)

	_runtime_tree.scroll_horizontal_enabled = true
	_runtime_tree.scroll_vertical_enabled = true
	_runtime_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_runtime_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#_runtime_tree.custom_minimum_size = Vector2(560.0, 250.0)
	_runtime_tree.item_selected.connect(_on_runtime_item_selected)
	page.add_child(_runtime_tree)

	var detail_header := Label.new()
	detail_header.text = "Подробности события"
	page.add_child(detail_header)
	_runtime_details = RichTextLabel.new()
	_runtime_details.name = "ПодробностиСобытияДвери"
	_runtime_details.bbcode_enabled = true
	_runtime_details.fit_content = false
	_runtime_details.scroll_active = true
	_runtime_details.selection_enabled = true
	_runtime_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_runtime_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_runtime_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_runtime_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_runtime_details.scroll_active = true
	_runtime_details.text = _muted_text("Запусти игру через F6/F5 и активируй дверь.")
	page.add_child(_runtime_details)


func _on_scene_changed(_scene_root: Node) -> void:
	call_deferred("refresh_scene_report")


func refresh_scene_report() -> void:
	if not is_instance_valid(_scene_tree):
		return
	var scene_root := EditorInterface.get_edited_scene_root()
	_scene_rows.clear()
	_selected_source = null
	_selected_target = null
	_select_source_button.disabled = true
	_select_target_button.disabled = true
	_scene_details.text = _muted_text("Выбери строку в таблице.")

	if scene_root == null:
		_scene_summary.text = "Нет открытой сцены"
		_scene_tree.clear()
		return

	var doors: Array[Door] = []
	_collect_doors(scene_root, doors)
	if doors.is_empty():
		_scene_summary.text = "Дверей: 0"
		_scene_tree.clear()
		_scene_details.text = _muted_text("В открытой сцене двери не найдены.")
		return

	var ids: Dictionary = {}
	for door in doors:
		var source_id := _get_effective_id(scene_root, door)
		var matches: Array = ids.get(source_id, [])
		matches.append(door)
		ids[source_id] = matches

	var counts := {"OK": 0, "WARN": 0, "ERROR": 0, "CUSTOM": 0}
	for door in doors:
		var row := _analyze_door(scene_root, door, ids)
		_scene_rows.append(row)
		counts[row["category"]] += 1

	_scene_summary.text = "Дверей: %d · проблем: %d" % [
		doors.size(),
		counts["WARN"] + counts["ERROR"]
	]

	_scene_summary.tooltip_text = "Работают: %d · предупреждения: %d · ошибки: %d · своя логика: %d" % [
		counts["OK"],
		counts["WARN"],
		counts["ERROR"],
		counts["CUSTOM"]
	]
	_rebuild_scene_tree()


func _analyze_door(scene_root: Node, door: Door, ids: Dictionary) -> Dictionary:
	var manual_id := str(door.get("door_id")).strip_edges()
	var source_id := _get_effective_id(scene_root, door)
	var target_id := str(door.get("target_door_id")).strip_edges()
	var custom_logic := not bool(door.get("use_linked_transition"))
	var room := _get_room_node(door)
	var target: Door = null
	var status := "OK"
	var category := "OK"
	var explanation := "Связь разрешается однозначно."

	if ids.get(source_id, []).size() > 1:
		status = "ДУБЛЬ ID"
		category = "ERROR"
		explanation = "ID этой двери используется несколькими дверями."
	elif custom_logic:
		status = "СВОЯ ЛОГИКА"
		category = "CUSTOM"
		explanation = "Стандартный переход отключён. Поведение задаётся скриптом или триггером."
	elif target_id.is_empty():
		status = "НЕТ ЦЕЛИ"
		category = "WARN"
		explanation = "Не заполнен target_door_id."
	else:
		var targets: Array = ids.get(target_id, [])
		if targets.is_empty():
			status = "ЦЕЛЬ НЕ НАЙДЕНА"
			category = "ERROR"
			explanation = "В открытой сцене нет двери с таким ID."
		elif targets.size() > 1:
			status = "ЦЕЛЬ НЕОДНОЗНАЧНА"
			category = "ERROR"
			explanation = "Целевой ID принадлежит нескольким дверям."
		else:
			target = targets[0] as Door
			if target.get_node_or_null("ExitPoint") == null:
				status = "НЕТ EXITPOINT"
				category = "WARN"
				explanation = "Дверь найдена, но у неё нет дочернего узла ExitPoint."

	return {
		"source": door,
		"target": target,
		"source_id": source_id,
		"target_id": target_id,
		"manual_id": not manual_id.is_empty(),
		"room": room,
		"status": status,
		"category": category,
		"explanation": explanation,
		"source_path": _relative_path(scene_root, door),
		"target_path": _relative_path(scene_root, target) if is_instance_valid(target) else "",
		"target_room": _get_room_node(target) if is_instance_valid(target) else null,
		"has_exit_point": is_instance_valid(target) and target.get_node_or_null("ExitPoint") != null
	}


func _rebuild_scene_tree(_enabled: bool = false) -> void:
	if not is_instance_valid(_scene_tree):
		return
	_scene_tree.clear()
	var root := _scene_tree.create_item()
	for row in _scene_rows:
		if _scene_filter.button_pressed and row["category"] in ["OK", "CUSTOM"]:
			continue
		var item := _scene_tree.create_item(root)
		var category: String = row["category"]
		var color := _category_color(category)
		var source := row["source"] as Door
		var target := row["target"] as Door
		item.set_text(0, str(row["status"]))
		item.set_text(1, str((row["room"] as Node).name) if is_instance_valid(row["room"]) else "(без комнаты)")
		item.set_text(2, str(source.name))
		var displayed_id := str(row["source_id"])

		# Автоматический ID фактически является путём узла.
		# Для таблицы достаточно обозначения "авто".
		if not row["manual_id"]:
			displayed_id = "авто"
		elif displayed_id.length() > 14:
			displayed_id = displayed_id.left(13) + "…"

		item.set_text(3, displayed_id)
		item.set_tooltip_text(3, str(row["source_id"]))
		var transition_text := ""
		if is_instance_valid(target):
			transition_text = "%s / %s" % [str((row["target_room"] as Node).name) if is_instance_valid(row["target_room"]) else "?", str(target.name)]
		elif category == "CUSTOM":
			transition_text = "Обрабатывается отдельно"
		else:
			transition_text = "→ %s" % str(row["target_id"]) if not str(row["target_id"]).is_empty() else "Не задано"
		item.set_text(4, transition_text)
		item.set_custom_color(0, color)
		item.set_custom_color(3, COLOR_INFO)
		item.set_metadata(0, row)
		item.set_tooltip_text(0, str(row["explanation"]))
		item.set_tooltip_text(2, str(row["source_path"]))
		item.set_tooltip_text(4, str(row["target_path"]))
	if root.get_first_child() == null:
		var empty_item := _scene_tree.create_item(root)
		empty_item.set_text(0, "Нет проблем")
		empty_item.set_text(1, "Все связи корректны")
		empty_item.set_selectable(0, false)


func _on_scene_item_selected() -> void:
	var item := _scene_tree.get_selected()
	if item == null:
		return
	var row: Dictionary = item.get_metadata(0)
	_selected_source = row.get("source") as Door
	_selected_target = row.get("target") as Door
	_select_source_button.disabled = not is_instance_valid(_selected_source)
	_select_target_button.disabled = not is_instance_valid(_selected_target)

	var lines := PackedStringArray()
	lines.append("[b][font_size=15]%s[/font_size][/b]  %s" % [
		_escape_bbcode(str(_selected_source.name)), _status_text(row["category"], row["status"])
	])
	lines.append("[color=%s]Комната:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str((row["room"] as Node).name) if is_instance_valid(row["room"]) else "(без комнаты)")])
	lines.append("[color=%s]ID двери:[/color] %s%s" % [COLOR_MUTED.to_html(), _escape_bbcode(str(row["source_id"])), "" if row["manual_id"] else " [автоматический]"])
	lines.append("[color=%s]Путь:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str(row["source_path"]))])
	lines.append("[color=%s]Назначение ID:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str(row["target_id"]) if not str(row["target_id"]).is_empty() else "не задано")])
	if is_instance_valid(_selected_target):
		lines.append("[color=%s]Целевая дверь:[/color] %s / %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str((_selected_target.get_parent() as Node).name)), _escape_bbcode(str(_selected_target.name))])
		lines.append("[color=%s]Путь цели:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str(row["target_path"]))])
		lines.append("[color=%s]Точка появления:[/color] %s" % [COLOR_MUTED.to_html(), "найдена" if row["has_exit_point"] else "[color=%s]отсутствует[/color]" % COLOR_WARN.to_html()])
	lines.append("[color=%s]Проверка:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str(row["explanation"]))])
	_scene_details.text = "\n".join(lines)


func _clear_scene_selection() -> void:
	_selected_source = null
	_selected_target = null
	if is_instance_valid(_select_source_button):
		_select_source_button.disabled = true
	if is_instance_valid(_select_target_button):
		_select_target_button.disabled = true
	if is_instance_valid(_scene_details):
		_scene_details.text = _muted_text("Выбери строку в таблице.")


func _select_source_in_editor() -> void:
	_select_node_in_editor(_selected_source)


func _select_target_in_editor() -> void:
	_select_node_in_editor(_selected_target)


func _select_node_in_editor(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var selection := EditorInterface.get_selection()
	selection.clear()
	selection.add_node(node)
	EditorInterface.edit_node(node)


func receive_runtime_event(payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var event_data: Dictionary = payload
	var kind := str(event_data.get("kind", "EVENT"))
	var reason := str(event_data.get("reason", ""))
	# Обычная активация сразу сопровождается SUCCESS или FAILED. Не дублируем её в журнале.
	# Исключение — двери, передающие управление своей пользовательской логике.
	if kind == "ACTIVATED" and reason != "CUSTOM_HANDLER":
		return
	if kind == "ACTIVATED":
		kind = "CUSTOM"
		reason = "Управление передано пользовательской логике двери."

	var event_data_copy := event_data.duplicate(true)
	event_data_copy["kind"] = kind
	event_data_copy["reason_ru"] = _translate_reason(reason)
	event_data_copy["time"] = Time.get_time_string_from_system()
	_runtime_events.append(event_data_copy)
	while _runtime_events.size() > MAX_RUNTIME_EVENTS:
		_runtime_events.pop_front()
	_rebuild_runtime_tree()


func _rebuild_runtime_tree() -> void:
	if not is_instance_valid(_runtime_tree):
		return
	_runtime_tree.clear()
	var root := _runtime_tree.create_item()
	for event_data in _runtime_events:
		var item := _runtime_tree.create_item(root)
		var kind := str(event_data.get("kind", "EVENT"))
		var color := _runtime_color(kind)
		item.set_text(0, str(event_data.get("time", "")))
		item.set_text(1, _runtime_status(kind))
		var source := _short_runtime_path(str(event_data.get("source_path", event_data.get("source_id", "?"))))
		var target := _short_runtime_path(str(event_data.get("target_path", event_data.get("target_id", ""))))
		var transition := source
		if not target.is_empty():
			transition += "  →  " + target
		elif kind == "FAILED":
			transition += "  →  (переход не выполнен)"
		elif kind == "CUSTOM":
			transition += "  →  (своя логика)"
		item.set_text(2, transition)
		item.set_custom_color(1, color)
		item.set_metadata(0, event_data)
		item.set_tooltip_text(2, "%s → %s" % [str(event_data.get("source_path", "")), str(event_data.get("target_path", ""))])
	_runtime_summary.text = "Событий: %d" % _runtime_events.size()
	var child := root.get_first_child()
	var last_child: TreeItem = null
	while child != null:
		last_child = child
		child = child.get_next()
	if last_child != null:
		last_child.select(0)


func _on_runtime_item_selected() -> void:
	var item := _runtime_tree.get_selected()
	if item == null:
		return
	var data: Dictionary = item.get_metadata(0)
	var kind := str(data.get("kind", "EVENT"))
	var color := _runtime_color(kind)
	var lines := PackedStringArray()
	lines.append("[b][color=%s]%s[/color][/b]  %s" % [color.to_html(), _runtime_status(kind), _escape_bbcode(str(data.get("time", "")))])
	lines.append("[color=%s]Откуда:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(_short_runtime_path(str(data.get("source_path", ""))))])
	lines.append("[color=%s]ID двери:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str(data.get("source_id", "?")))])
	if not str(data.get("target_id", "")).is_empty():
		lines.append("[color=%s]ID назначения:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(str(data.get("target_id", "")))])
	if not str(data.get("target_path", "")).is_empty():
		lines.append("[color=%s]Куда:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(_short_runtime_path(str(data.get("target_path", ""))))])
	var source_room := str(data.get("source_room", ""))
	var target_room := str(data.get("target_room", ""))
	if not source_room.is_empty() or not target_room.is_empty():
		lines.append("[color=%s]Комната:[/color] %s → %s" % [COLOR_MUTED.to_html(), _escape_bbcode(_short_runtime_path(source_room)), _escape_bbcode(_short_runtime_path(target_room))])
	var spawn := str(data.get("spawn_point", ""))
	if not spawn.is_empty():
		lines.append("[color=%s]Точка появления:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(spawn)])
	var position := str(data.get("player_position", ""))
	if not position.is_empty():
		lines.append("[color=%s]Позиция игрока:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(position)])
	var reason := str(data.get("reason_ru", ""))
	if not reason.is_empty():
		lines.append("[color=%s]Примечание:[/color] %s" % [COLOR_MUTED.to_html(), _escape_bbcode(reason)])
	_runtime_details.text = "\n".join(lines)


func clear_runtime_log() -> void:
	_runtime_events.clear()
	_rebuild_runtime_tree()
	_runtime_details.text = _muted_text("Журнал очищен. Запусти игру через F6/F5 и активируй дверь.")


func _collect_doors(node: Node, result: Array[Door]) -> void:
	if node is Door:
		result.append(node as Door)
	for child in node.get_children():
		_collect_doors(child, result)


func _get_effective_id(scene_root: Node, door: Door) -> String:
	var manual_id := str(door.get("door_id")).strip_edges()
	if not manual_id.is_empty():
		return manual_id
	return str(scene_root.get_path_to(door))


func _get_room_node(door: Door) -> Node:
	if not is_instance_valid(door):
		return null
	var current: Node = door.get_parent()
	while current != null:
		if current is Room:
			return current
		current = current.get_parent()
	return null


func _relative_path(scene_root: Node, node: Node) -> String:
	if not is_instance_valid(node):
		return ""
	return str(scene_root.get_path_to(node))


func _category_color(category: String) -> Color:
	match category:
		"OK":
			return COLOR_OK
		"WARN":
			return COLOR_WARN
		"ERROR":
			return COLOR_ERROR
		_:
			return COLOR_INFO


func _runtime_color(kind: String) -> Color:
	match kind:
		"SUCCESS":
			return COLOR_OK
		"FAILED":
			return COLOR_ERROR
		"CUSTOM":
			return COLOR_INFO
		_:
			return COLOR_MUTED


func _runtime_status(kind: String) -> String:
	match kind:
		"SUCCESS":
			return "УСПЕХ"
		"FAILED":
			return "ОШИБКА"
		"CUSTOM":
			return "СВОЯ ЛОГИКА"
		_:
			return kind


func _translate_reason(reason: String) -> String:
	match reason:
		"TARGET_ID_NOT_FOUND":
			return "Целевая дверь с указанным ID не найдена."
		"TARGET_ID_AMBIGUOUS":
			return "Целевой ID принадлежит нескольким дверям."
		"NO_TARGET_ASSIGNED":
			return "Для двери не назначен target_door_id."
		"SOURCE_ROOM_NOT_FOUND":
			return "Не удалось определить комнату исходной двери."
		"TARGET_ROOM_NOT_FOUND":
			return "Не удалось определить комнату целевой двери."
		"TARGET_EXIT_POINT_NOT_FOUND":
			return "У целевой двери отсутствует ExitPoint."
		"PLAYER_NOT_FOUND":
			return "Игрок не найден."
		"CUSTOM_HANDLER":
			return "Используется пользовательская логика двери."
		"":
			return ""
		_:
			return reason


func _short_runtime_path(path: String) -> String:
	if path.is_empty():
		return ""
	var parts := path.split("/", false)
	if parts.size() > 2 and parts[0] == "root":
		return "/".join(parts.slice(2))
	return path


func _status_text(category: String, status: String) -> String:
	return "[color=%s][b]%s[/b][/color]" % [_category_color(category).to_html(), _escape_bbcode(status)]


func _muted_text(value: String) -> String:
	return "[color=%s]%s[/color]" % [COLOR_MUTED.to_html(), _escape_bbcode(value)]


func _escape_bbcode(value: String) -> String:
	return value.replace("[", "[lb]").replace("]", "[rb]")
