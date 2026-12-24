class_name HealthComponent extends Component
"""
Менеджер по обработке полученного урона
"""

@export var max_hp:int=100 : set = change_max_hp
@export var hp:int=100 : set = change_hp

signal zero_hp

func change_max_hp(value:int):
	max_hp = value

func change_hp(value:int):
	if value <= 0:
		emit_signal("zero_hp")
		value = 0
	elif value > max_hp:
		value = max_hp
	hp = value

func take_damage(damage: int):
	hp -= damage
