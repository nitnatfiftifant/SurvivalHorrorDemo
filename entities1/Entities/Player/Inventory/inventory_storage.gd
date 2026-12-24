class_name InvetoryStorage extends Node
## Хранилище всех предметов имеющихся у игрока

@export var inventory_hud: InventoryHud

var items:Array[Item]
var size_storage:int=6

signal add_item_hud

func _ready() -> void:
	add_item_hud.connect(inventory_hud.create_item_button)

func add_item(item:Item):
	items.append(item)
	emit_signal("add_item_hud", item)

func remove_item(item:Item):
	items.erase(item)
