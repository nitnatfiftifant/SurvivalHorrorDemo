class_name InventoryHud extends PanelContainer

# Переменные инвентаря
@onready var health_texture: TextureRect = %HealthTexture
@onready var weapon_select: TextureRect = %WeaponSelect
@onready var helmet_select: TextureRect = %HelmetSelect
@onready var armor_select: TextureRect = %ArmorSelect

@onready var items: HBoxContainer = %Items
@onready var item_name: RichTextLabel = %ItemName
@onready var description_item: RichTextLabel = %DescriptionItem

@onready var maps: TextureRect = %Maps

@onready var use: Button = %Use
@onready var combine: Button = %Combine
@onready var drop: Button = %Drop

var scene_item_button:PackedScene=preload("res://Entities/Player/HUD/Inventory/item.tscn")

var select_button_item:ItemButton
var select_item:Item

var combine_item_first:Item

func create_item_button(item):
	var item_button = scene_item_button.instantiate()
	items.add_child(item_button)
	for i in (items.get_children() as Array[ItemButton]):
		if i.item:
			print("в этой кнопке уже есть предмет")
			continue
		else:
			i.item = item
			return

func delete_item_button():
	select_button_item.item = null

func update_health_points(health):
	var hue = (health / 100.0) * 0.4
	health_texture.self_modulate = Color.from_hsv(hue, 1.0, 1.0, 1.0)

func update_info_select_item(button:ItemButton, item:Item):
	select_item = item
	select_button_item = button

func _process(delta: float) -> void:
	if select_item:
		item_name.text = select_item.name_item
		description_item.text = select_item.description_item
	else:
		item_name.text = ""
		description_item.text = ""

func _on_use_pressed() -> void:
	print(Global.player.characterics_parameters.health_points)
	if select_item as ConsumableItem:
		select_item.quantity -= 1
		select_item.use()
	if select_item.quantity <= 0:
		Global.player.inventory_storage.remove_item(select_item)
		select_item = null
		delete_item_button()
	print(Global.player.characterics_parameters.health_points)


func _on_combine_pressed() -> void:
	combine_item_first = select_item
	select_item.combine()
	pass # Replace with function body.

func _on_drop_pressed() -> void:
	Global.player.inventory_storage.remove_item(select_item)
	select_item.drop()
	select_item = null
	delete_item_button()
