class_name WeaponManager extends Node

var item:WeaponItem

var current_weapon:Weapon

func _process(delta: float) -> void:
	#if item.type_shooting == 0:
		#if Input.is_action_pressed("Fire"):
			#item.current_ammo -= 1
	#elif item.type_shooting == 1:
		#if Input.is_action_just_pressed("Fire"):
			#item.current_ammo -= 1
	#elif item.type_shooting == 2:
		##TODO заряжаемое оружие надо будет продумать, пока без него
		#if Input.is_action_pressed("Fire"):
			#pass
	pass
