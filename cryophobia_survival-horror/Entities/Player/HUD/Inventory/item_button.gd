class_name ItemButton extends TextureButton


var item:Item = null : set = add_or_remove_item

func add_or_remove_item(new_item:Item):
	var child:TextureButton = get_child(0)
	if new_item == null:
		pressed.disconnect(Global.player.hud.inventory.update_info_select_item)
		child.set_texture_normal(null)
		print("предмет удалён из кнопки предмета")
		queue_free()
		return
	else:
		pressed.connect(Global.player.hud.inventory.update_info_select_item.bind(self, new_item))
		child.set_texture_normal(new_item.image)
		print("предмет установлен")
	item = new_item
