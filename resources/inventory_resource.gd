class_name InventoryResource extends Resource

@export var items:Array[Item]

signal add_item_in_inventory

#func start_add_items():
	#for i in items:
		#emit_signal("add_item_in_inventory", i)

func find_items_by_name(name:String) -> Array[Item]:
	# Возвращает массив всех предметов, имеющих нужное название
	var found_items:Array[Item]
	for i in items:
		if i.name_item == name:
			found_items.append(i)
	return found_items

func remove_item(item:Item):
	items.erase(item)

func add_item(item:Item):
	items.append(item)
	emit_signal("add_item_in_inventory", item)
