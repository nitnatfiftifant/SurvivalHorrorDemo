class_name Player extends Entiti
"""Отвечает за передвижение и имеет ссылки на прочий функционал"""

# Переменные передвижения
var can_move:bool=true
var speed: float = 3.0
var turn_speed: float = 2.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var hand: Node3D = $Hand
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var inventory: Inventory = $Inventory

func _ready() -> void:
	Global.player = self
	health_manager.zero_hp.connect(game_over)

func game_over():
	# Нужно обработать смерть
	print("Смерть")
	get_tree().reload_current_scene()
	pass

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()

func _physics_process(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta
	if can_move:

		#var vy = velocity.y
		#velocity = Vector3.ZERO

		#var move_input = Input.get_vector("move_back", "move_forward", "move_left", "move_right")
		#var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		#if Input.is_action_pressed("move_sprint"):
			#velocity += -transform.basis.z * move_input * speed * 1.5
		#else:
			#velocity += -transform.basis.z * move_input * speed
		#velocity.y = vy - gravity * delta

		var input_dir := Input.get_vector( "move_right", "move_left", "move_back", "move_forward")
		var direction := (Vector3(input_dir.x, 0, input_dir.y)).normalized()
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		else:
			velocity.x = move_toward(velocity.x, 0, speed)
			velocity.z = move_toward(velocity.z, 0, speed)

		#if move_input or turn_input:
			#if Input.is_action_pressed("Sprint") and turn_input == 0:
				#anim.play("Armature|Run")
			#else:
				#anim.play("Armature|Walk")
		#else:
			#anim.play("Armature|Idle")

		rotate_toward_mouse_multiple_layers()
		move_and_slide()

# Способ 3: Если нужно несколько слоёв
func rotate_toward_mouse_multiple_layers():
	var camera = get_viewport().get_camera_3d()
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_length = 1000
	
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * ray_length
	
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	
	# Например, 1-й и 32-й слои: (1 << 2) | (1 << 31)
	#query.collision_mask = (1 << 0) | (1 << 31)
	query.collision_mask = (1 << 31)
	
	var result = space.intersect_ray(query)
	if result:
		var target_pos = result.position
		target_pos.y = 0.9
		look_at(target_pos, Vector3.UP)
		rotation.x = 0
		rotation.z = 0
