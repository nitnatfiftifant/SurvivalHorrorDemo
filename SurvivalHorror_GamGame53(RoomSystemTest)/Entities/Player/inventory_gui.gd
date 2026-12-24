class_name InventoryGUI extends Control

@export var s_item_slot:PackedScene=preload("res://GUI/Menus/InventoryMenu/item_slot.tscn")

@onready var grid_container: GridContainer = %ContainerSlots

@onready var name_item_label: Label = %NameItemLabel
@onready var description_item_label: Label = %DescriptionItemLabel

var is_open:=false

var focused_item:Item

func _ready() -> void:
	close()

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("inventory"):
		if is_open:
			close()
		else:
			open()

func open():
	update_health_points(Global.player.health_manager.hp)
	is_open = true
	visible = true

func close():
	is_open = false
	visible = false

func instance_slot_item(item:Item):
	var item_slot:ItemSlot=s_item_slot.instantiate()
	grid_container.add_child(item_slot)
	item_slot.item = item
	item_slot.select_slot.connect(focus_on_item)

func update_slots():
	for i:ItemSlot in grid_container.get_children():
		i.update_slot()

func focus_on_item(item:Item):
	name_item_label.text = str(item.name_item)
	description_item_label.text = str(item.description_item)
	focused_item = item

func focus_reset():
	name_item_label.text = ""
	description_item_label.text = ""
	focused_item = null

func add_item(item:Item):
	for i:ItemSlot in grid_container.get_children():
		if i.item == item:
			return
	instance_slot_item(item)

func remove_slot(item_for_remove:Item):
	for slot in grid_container.get_children():
		if slot.item == item_for_remove:
			slot.queue_free()

func update_health_points(health):
	var hue = (health / 100.0) * 0.4
	%ColorRect.color = Color.from_hsv(hue, 1.0, 1.0, 1.0)

func _on_focus_reset_button_pressed() -> void:
	print("Сброс фокуса")
	if focused_item:
		focus_reset()

func _on_use_button_pressed() -> void:
	# Проверка пока учитывает только предмет оружия
	# Эта конструкция выдаст null, если сфокусированный предмет, нечто иное
	var item := focused_item as WeaponItem
	if not item:
		return
	
	item.use()
	
	print(focused_item.name_item)

func _on_combine_button_pressed() -> void:
	# TODO как должно работать
	# Игрок выбирает предмет, после нажимает кнопку Combine, интерфейс начинает ожидать следующий
	# нажатый слот предмета, а когда он нажимается, происходить комбинирование. Если происходит сброс
	# фокуса, интерфейс переходит в обычное состояние без сфокусированного предмета.
	# Ну и собственно, если нет сфокусированного предмета или нажата другая функциональная кнопка,
	# то эта кнопка ничего не делает и интерфейс делает другие штуки, будто Combine и не нажималась
	# То бишь надо сделать ожидание следующей кнопки, после нажатия, но с постоянной проверкой,
	# не происходит ли условий, сбрасывающих ожидание. А также в самих предметах реализовать функцию
	# комбинирования, то бишь сфокусированный предмет должен получать следующий требуемый предмет для
	# комбинирования. Сложно короче.
	pass

func _on_explore_button_pressed() -> void:
	pass # Replace with function body.

func _on_drop_button_pressed() -> void:
	pass # Replace with function body.
