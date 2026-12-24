class_name PickUpPanel extends MarginContainer

@onready var item_texture: TextureRect = $Panel/MarginContainer/VBoxContainer/TextureRect/ItemTexture
@onready var pick_up_item_label: Label = $Panel/MarginContainer/VBoxContainer/LabelsContainer/PickUpItemLabel
@onready var yes_button: Button = $Panel/MarginContainer/VBoxContainer/HBoxContainer/YesButton
@onready var no_button: Button = $Panel/MarginContainer/VBoxContainer/HBoxContainer/NoButton

var item_reference:Item

signal pick_up_yes
signal pick_up_no
#signal no_place_in_inventory

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	yes_button.pressed.connect(yes_pressed)
	no_button.pressed.connect(no_pressed)

func info_update():
	if item_reference:
		item_texture.texture = item_reference.image
		pick_up_item_label.text = item_reference.name_item

func yes_pressed():
	var player:Player = Global.player
	if player.inventory_storage.items.size() < player.inventory_storage.size_storage:
		player.inventory_storage.add_item(item_reference)
		emit_signal("pick_up_yes")
		player.hud.hide_panels()
	else:
		player.hud.change_panel(player.hud.no_place_panel)
		emit_signal("pick_up_no")

func no_pressed():
	var player:Player = Global.player
	emit_signal("pick_up_no")
	player.hud.hide_panels()
