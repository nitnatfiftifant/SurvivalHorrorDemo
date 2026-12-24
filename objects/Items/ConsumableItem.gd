@abstract class_name ConsumableItem extends Item

@export var size_stack:int=1
# Текущее количество предмета, не должно быть больше размера стака
# если подбирается больше предметов, то создаётся новый предмет
@export var quantity:int=1
@export var is_patron:bool=false

# функция которая даёт уникальный эффект предмета
@abstract func apply_effect()

func use():
	apply_effect()

func combine():
	# думаю патроны можно комбинировать с оружием, чтобы перезарядить внутри инвенторя
	# хотя эта функция не особо полезна, только если чтобы подготовить все стволы
	pass
