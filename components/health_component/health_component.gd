class_name HealthComponent extends Component
"""
Компонент здоровья: ограничивает HP диапазоном 0..max_hp
и отправляет zero_hp только при первом переходе в 0.
"""

@export var max_hp: int = 100: set = change_max_hp
@export var hp: int = 100: set = change_hp

signal zero_hp


func change_max_hp(value: int) -> void:
	max_hp = maxi(1, value)
	if hp > max_hp:
		hp = max_hp


func change_hp(value: int) -> void:
	var previous_hp := hp
	hp = clampi(value, 0, max_hp)

	if previous_hp > 0 and hp == 0:
		zero_hp.emit()


func take_damage(damage: int) -> void:
	if damage <= 0 or hp <= 0:
		return

	hp -= damage
