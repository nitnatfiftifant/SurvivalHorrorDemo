class_name WeaponItem extends Item
"""
Ресурс предмета оружия
Скорость стрельбы и перезарядки определяется подходящей анимацией у игрока
"""

# Тип стрельбы: Автоматический, Полуавтомат, Заряжаемый
@export_enum("Automate", "SemiAutomate", "Chargeable") var type_shooting:int
@export var damage:int
@export var size_magazine:int
@export var name_request_patrons:String
@export var weapon_instance:PackedScene
var weapon_player:WeaponPlayer=null

func use():
	if weapon_player == null:
		instance_weapon()

func instance_weapon():
	var weapon:WeaponPlayer=weapon_instance.instantiate()
	Global.player.hand.add_child(weapon)
	weapon.global_transform = Global.player.hand.global_transform
	weapon.item = self
	weapon_player = null
