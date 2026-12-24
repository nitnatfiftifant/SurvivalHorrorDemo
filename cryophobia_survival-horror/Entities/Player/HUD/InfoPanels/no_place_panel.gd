class_name NoPlacePanel extends PanelContainer

func info_update():
	await get_tree().create_timer(1).timeout
	Global.player.hud.hide_panels()
