class_name PickableItem extends InteractiveObject

@export var item:Item=null

func _ready() -> void:
	print(item.get_reference_count())

func call_info_panel() -> void:
	var player:Player = Global.player
	player.hud.pick_up_panel.item_reference = item
	player.hud.change_panel(player.hud.pick_up_panel)
	player.hud.pick_up_panel.pick_up_yes.connect(pick_up_yes)
	player.hud.pick_up_panel.pick_up_no.connect(pick_up_no)

func interactive() -> void:
	call_info_panel()

func pick_up_yes():
	queue_free()

func pick_up_no():
	var player:Player = Global.player
	player.hud.pick_up_panel.pick_up_yes.disconnect(pick_up_yes)
	player.hud.pick_up_panel.pick_up_no.disconnect(pick_up_no)
