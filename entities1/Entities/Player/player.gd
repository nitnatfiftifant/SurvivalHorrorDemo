class_name Player extends CharacterBody3D

# Узлы функционала
@onready var ray_interactive:RayCast3D = $InteractiveRay
@onready var weapon_raycast: RayCast3D = $Girl/WeaponRaycast
@onready var anim:AnimationPlayer = $Girl/AnimationPlayer

# Менеджеры
@onready var inventory_storage:InvetoryStorage = $InventoryStorage
@onready var characterics_parameters: CharactericsParameters = $CharactericsParameters

@onready var hud: HUD = %HUD

# Переменные передвижения
var can_move:bool=true
var speed: float = 0.0
var turn_speed: float = 2.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	Global.player = self

func _physics_process(delta):
	if can_move:
		input_interactive()

		var vy = velocity.y
		velocity = Vector3.ZERO

		var move_input = Input.get_axis("move_back", "move_forward")
		var turn_input = Input.get_axis("move_left", "move_right")
		
		if turn_input == 0:
			if Input.is_action_pressed("Sprint"):
				velocity += -transform.basis.z * move_input * speed * 1.5
			else:
				velocity += -transform.basis.z * move_input * speed
			velocity.y = vy - gravity * delta

		if move_input or turn_input:
			if Input.is_action_pressed("Sprint") and turn_input == 0:
				anim.play("Armature|Run")
			else:
				anim.play("Armature|Walk")
		else:
			anim.play("Armature|Idle")

		rotate_y(-turn_speed * turn_input * delta)

		move_and_slide()

func input_interactive():
	if Input.is_action_just_pressed("interactive"):
		if ray_interactive.is_colliding():
			var collider=ray_interactive.get_collider()
			if collider as Area3D:
				var interactive_object:InteractiveObject = collider
				interactive_object.interactive()
				anim.play("Armature|PickUpInteractive")
			else:
				print(collider.name + " перегараживает луч")
		else:
			print("Не с чем взаимодействовать")
