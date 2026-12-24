@abstract class_name WeaponItem extends Equipment
## Ресурс предмета оружия

# Тип стрельбы: Автоматический, Полуавтомат, Заряжаемый
@export_enum("Automate", "SemiAutomate", "Chargeable") var type_shooting:int
@export var damage:int
@export var speed_fire:float
@export var speed_reload:float
# Нужен для определения сколько патронов помещается в одну обойму
# Количество патронов и размер стака патронов определяются в соответствующих патронах
@export var size_magazine:int
# Тип требуемых патронов, нужно написать правильное имя предмета
@export var name_patrons:String
# количество текущих патронов в оружии, в основном нужно чтобы подбираемое оружие
# имело изначально какое-то количество патронов
@export var current_ammo:int

func use():
	pass

func apply_effect():
	pass

func combine():
	# думаю патроны можно комбинировать с оружием, чтобы перезарядить внутри инвенторя
	# хотя эта функция не особо полезна, только если чтобы подготовить все стволы
	pass
