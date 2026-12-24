class_name ItemSlot extends Button

@onready var item_texture: TextureRect = $TextureRect
@onready var count_label: Label = $CountLabel

var item:Item : set = set_texture

signal select_slot

func set_texture(value:Item):
	item = value
	item_texture.texture = item.image
	if item.amount > 1:
		count_label.text = str(item.amount)
	else:
		count_label.text = ""

func _on_pressed() -> void:
	emit_signal("select_slot", item)

func _process(delta: float) -> void:
	update_slot()

func update_slot():
	# обновление слота, будет использоваться, когда собственно предмет меняется
	# а по сути обновлять нужно только количество, поэтому вот
	count_label.text = str(item.amount)
