class_name Inventory extends Manager

@export var inventory_resource:InventoryResource
@export var start_items:Array[Item]
@export var size:=6
@onready var inventory_gui: InventoryGUI = $"../InventoryGUI"

func _ready() -> void:
	inventory_resource.add_item_in_inventory.connect(inventory_gui.add_item)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("ui_accept"):
		##check_working()
		set_start_items()
		print_inventory()
		#for i in inventory_resource.items:
			#inventory_gui.add_item(i)
	#if Input.is_action_just_pressed("ui_cancel"):
		#print_inventory()
		#for i in inventory_resource.items:
			#inventory_gui.remove_slot(i)

func set_start_items():
	for i in start_items:
		inventory_resource.add_item(i)

func print_inventory():
	print("В контейнере " + str(inventory_resource.items.size()) + " предметов")
	for i in inventory_resource.items:
		print(i.name_item)
	print("==========================")
