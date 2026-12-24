class_name Player extends CharacterBody3D

@onready var ray_interactive: RayCast3D = $InteractiveRay
@onready var weapon_raycast: RayCast3D = $WeaponRaycast
@onready var anim: AnimationPlayer = $Girl/AnimationPlayer
@onready var health_component: HealthComponent = $HealthComponent

var can_move: bool = true
var speed: float = 5.0
var turn_speed: float = 2.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	GameState.player = self
	GameState.game_over_called = false

	if health_component and not health_component.zero_hp.is_connected(_on_zero_hp):
		health_component.zero_hp.connect(_on_zero_hp)


func _physics_process(delta: float) -> void:
	var previous_vertical_velocity := velocity.y
	velocity = Vector3.ZERO

	if not is_on_floor():
		velocity.y = previous_vertical_velocity - gravity * delta

	if not can_move:
		move_and_slide()
		return

	input_interactive()

	var move_input := Input.get_axis("move_back", "move_forward")
	var turn_input := Input.get_axis("move_left", "move_right")

	if is_zero_approx(turn_input):
		var current_speed := speed
		if Input.is_action_pressed("sprint"):
			current_speed *= 1.5

		var movement := -global_transform.basis.z * move_input * current_speed
		velocity.x = movement.x
		velocity.z = movement.z
	else:
		rotate_y(-turn_speed * turn_input * delta)

	# Не прерываем анимацию подбора каждый кадр анимацией ходьбы/ожидания.
	if anim and anim.current_animation != &"Armature|PickUpInteractive":
		_update_movement_animation(move_input, turn_input)

	move_and_slide()


func _update_movement_animation(move_input: float, turn_input: float) -> void:
	if anim == null:
		return

	var next_animation: StringName = &"Armature|Idle"
	if not is_zero_approx(move_input) or not is_zero_approx(turn_input):
		if Input.is_action_pressed("sprint") and is_zero_approx(turn_input):
			next_animation = &"Armature|Run"
		else:
			next_animation = &"Armature|Walk"

	if anim.has_animation(next_animation) and anim.current_animation != next_animation:
		anim.play(next_animation)


func input_interactive() -> void:
	if not Input.is_action_just_pressed("interactive"):
		return

	if not ray_interactive.is_colliding():
		print("Не с чем взаимодействовать")
		return

	var collider := ray_interactive.get_collider()
	var interactive_object := collider as InteractiveObject
	if interactive_object != null:
		interactive_object.interactive()
		if anim and anim.has_animation(&"Armature|PickUpInteractive"):
			anim.play(&"Armature|PickUpInteractive")
	else:
		print(str(collider.name) + " перегараживает луч")


func _on_zero_hp() -> void:
	can_move = false
	GameState.game_over()
