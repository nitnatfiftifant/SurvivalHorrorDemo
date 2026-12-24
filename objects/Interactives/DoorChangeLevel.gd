class_name DoorChangeLevel extends InteractiveObject
## Это дверь которая меняет уровень.
## Не реализованно, пока не работает

# Если дверь заблокированна она должна открываться либо ключом либо связанным триггером
@export var is_blocked:bool=false
@export var required_item:String
@export var required_trigger:Trigger

## TODO здесь надо думать, как лучше сделать
## Либо напрямую менять уровень, либо делать это через LevelManager
@export var other_side:Door

func interactive() -> void:
	if is_blocked:
		var player_has_required_item:=false
		for i in Global.player.inventory_storage.items:
			if i.name_item == required_item:
				player_has_required_item = true
		if player_has_required_item:
			is_blocked = false
			call_info_panel()
			go_through_door()
		else:
			call_info_panel()
	else:
		go_through_door()

func go_through_door():
	#print("Переход к двери " + other_side.name)
	Global.player.global_transform = other_side.global_transform

func call_info_panel() -> void:
	if is_blocked:
		#print("Дверь заблокированна. Требуется " + required_item)
		pass
	else:
		#print("Дверь разблокированна")
		pass
	await get_tree().create_timer(1).timeout
