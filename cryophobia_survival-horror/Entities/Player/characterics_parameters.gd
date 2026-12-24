class_name CharactericsParameters extends Node
## Здесь происходит настройка и изменение параметров игрока.
## Такие как сколько хп, скорость, броня и прочее.
## Уникальные эффекты и прочее расчитываются в предметах и триггерах, 
## после передаются сюда.

## Параметры не использовать напрямую, только в особых ситуациях

@export var hud: HUD

@export var max_health_points:int=100
@export var health_points:int=max_health_points

# В основном используется для бега
@export var max_speed: float = 6.0
var speed: float = 0.1

# используется для расчёта полученного урона
var armor:int

# В основном используется для бега и атаки оружием ближнего боя
var max_stamina:float=100
var stamina:float=max_stamina

signal health_is_null
signal signal_change_speed
signal signal_change_health
signal signal_change_armor

func _ready() -> void:
	await get_tree().create_timer(1).timeout
	start_setting()

func start_setting():
	change_health_points(-50)
	change_speed(max_speed/2)

func change_speed(new_speed:float):
	speed += new_speed
	speed = clampf(speed, 0.1, max_speed)
	Global.player.speed = speed

func change_health_points(increment_health_points:int, ignore_armor:bool=true):
	# Расчёт происходит здесь, не во вне(только если это не процентный урон)
	if ignore_armor:
		health_points = clamp(health_points+increment_health_points, 0, max_health_points)
	else:
		if increment_health_points < 0:
			var damage_multiplier = 1.0 - (armor * 0.05)
			increment_health_points *= damage_multiplier
			health_points = clamp(health_points+increment_health_points, 0, max_health_points)
		else:
			health_points = clamp(health_points+increment_health_points, 0, max_health_points)
	
	if health_points <=0:
		emit_signal("health_is_null")
	
	update_hud_health()
	print("Количество здоровья = " + str(health_points))

func change_stamina():
	pass

func update_hud_health():
	hud.inventory.update_health_points(health_points)
