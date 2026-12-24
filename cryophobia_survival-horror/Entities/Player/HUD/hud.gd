class_name HUD extends Control

@onready var inventory: InventoryHud = $Inventory
@onready var no_place_panel: NoPlacePanel = $NoPlacePanel
@onready var pick_up_panel: PickUpPanel = $PickUpPanel
@onready var interactive_panel: InteractivePanel = $InteractivePanel
@onready var warning_panel: WarningPanel = $WarningPanel

var active_panel:Control=null

func _ready() -> void:
	hide_panels()

func hide_panels():
	active_panel = null
	for i in get_children():
		i.visible = false

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("inventory"):
		if active_panel:
			if active_panel == inventory:
				inventory.update_info_select_item(null, null)
				hide_panels()
		else:
			change_panel(inventory)
	if active_panel:
		Global.player.can_move = false
	else:
		Global.player.can_move = true

func change_panel(next_panel:Control):
	if active_panel != null:
		active_panel.visible=false
	next_panel.visible=true
	if next_panel.has_method("info_update"):
		next_panel.info_update()
	active_panel = next_panel
