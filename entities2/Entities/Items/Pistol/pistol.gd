class_name WeaponPlayer extends Node3D

"""
Оружие напрямую использует информацию из инвентаря игрока
"""

@onready var damage_raycast: RayCast3D = $DamageRaycast
var anim :AnimationPlayer
var inventory :InventoryResource

var item:WeaponItem

var is_can_shoot:=true

func _ready() -> void:
	anim = Global.player.anim as AnimationPlayer
	inventory = Global.player.inventory.inventory_resource
	anim.animation_finished.connect(anim_finished)

func anim_finished(animation: String):
	if animation == "ReloadPistol" or animation == "ShootPistol":
		is_can_shoot = true

func _process(delta: float) -> void:
	raycast_to_mouse()
	if damage_raycast.is_colliding():
		var collider = damage_raycast.get_collider()
		$Decal.global_position = damage_raycast.get_collision_point()
	if Input.is_action_just_pressed("shoot"):
		shoot()
	if Input.is_action_just_pressed("reload"):
		reload()

func raycast_to_mouse():
	damage_raycast.global_position = Global.player.global_position
	damage_raycast.global_position.y = 0.9
	var camera = get_viewport().get_camera_3d()
	
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_length = 1000
	
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * ray_length
	
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	var result = space.intersect_ray(query)
	
	if result:
		$Target.global_position = result.position
		damage_raycast.look_at($Target.global_position)

func shoot():
	if anim:
		# по сути анимация отвечает и за скорострельность
		if is_can_shoot:
			if item.amount > 0:
				anim.play("ShootPistol")
				item.amount -= 1
				if damage_raycast.is_colliding():
					var collider = damage_raycast.get_collider()
					if collider is Enemy:
						collider.health_manager.take_damage(item.damage)
			else:
				reload()

func reload():
	if anim:
		# проверка анимации для кд, но сама анимация и перезарядка будет происходить
		# только при конкретных условиях
		if anim.get_current_animation() != "ReloadPistol":
			# Когда начинается перезарядка нельзя стрелять
			# TODO: Но эту проверку нужно засунуть глубже в проверки, чтобы разрешить
			# стрелять, когда есть патроны в магазине, но уже нет в инвентаре
			
			# Сколько патронов нужно
			var different:int = item.size_magazine - item.amount
			if different == 0:
				print("Патроны есть, придурок")
				return
			is_can_shoot = false
			
			# Берём массив всех нужных патронов из инвентаря игрока
			var request_patrons:Array[Item]=inventory.find_items_by_name(item.name_request_patrons)
			if request_patrons.is_empty() == false:
				for i in request_patrons:
					if i.amount > different:
						i.amount -= different
						item.amount += different
						break
					elif i.amount <= different:
						item.amount += i.amount
						different -= i.amount
						i.amount = 0
						inventory.remove_item(i)
				anim.play("ReloadPistol")
			else:
				is_can_shoot = true
				print("В инвентаре нет подходящих патронов")
	else:
		print("Пока идёт перезарядка, нельзя ещё раз перезарядиться")
