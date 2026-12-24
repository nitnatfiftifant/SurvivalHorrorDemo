class_name Player extends CharacterBody3D

const ANIM_IDLE: StringName = &"Armature|Idle"
const ANIM_WALK: StringName = &"Armature|Walk"
const ANIM_RUN: StringName = &"Armature|Run"
const ANIM_INTERACT: StringName = &"Armature|PickUpInteractive"

const INPUT_DEADZONE: float = 0.01

@export_category("Movement")
@export var speed: float = 5.0
@export var sprint_multiplier: float = 1.5
@export var turn_speed: float = 2.0

@onready var ray_interactive: RayCast3D = $InteractiveRay
@onready var weapon_raycast: RayCast3D = $WeaponRaycast
@onready var anim: AnimationPlayer = $Girl/AnimationPlayer
@onready var health_component: HealthComponent = $HealthComponent

# Оставляем публичное свойство для совместимости с GameState.
var can_move: bool = true

# Двери, в области взаимодействия которых находится игрок.
var _nearby_doors: Array[Area3D] = []


func _ready() -> void:
	GameState.player = self
	GameState.game_over_called = false

	if health_component:
		if not health_component.zero_hp.is_connected(_on_zero_hp):
			health_component.zero_hp.connect(_on_zero_hp)

	# InteractiveObject использует collision layer 16.
	# RayCast должен видеть именно Area3D, а не только физические тела.
	if ray_interactive:
		ray_interactive.collision_mask = 16
		ray_interactive.collide_with_areas = true
		ray_interactive.collide_with_bodies = false


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	if not can_move:
		velocity.x = 0.0
		velocity.z = 0.0

		_update_movement_animation(0.0, 0.0, false)
		move_and_slide()
		return

	input_interactive()

	var move_input := Input.get_axis("move_back", "move_forward")
	var turn_input := Input.get_axis("move_left", "move_right")

	_apply_rotation(turn_input, delta)
	_apply_movement(move_input)

	var sprinting := (
		Input.is_action_pressed("sprint")
		and move_input > INPUT_DEADZONE
	)

	_update_movement_animation(
		move_input,
		turn_input,
		sprinting
	)

	move_and_slide()


# --------------------------------------------------
# MOVEMENT
# --------------------------------------------------

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y += get_gravity().y * delta


func _apply_rotation(turn_input: float, delta: float) -> void:
	if absf(turn_input) <= INPUT_DEADZONE:
		return

	rotate_y(-turn_input * turn_speed * delta)


func _apply_movement(move_input: float) -> void:
	if absf(move_input) <= INPUT_DEADZONE:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var current_speed := speed

	# Бег доступен при движении вперёд.
	if (
		move_input > INPUT_DEADZONE
		and Input.is_action_pressed("sprint")
	):
		current_speed *= sprint_multiplier

	var forward := -global_transform.basis.z
	var movement := forward * move_input * current_speed

	velocity.x = movement.x
	velocity.z = movement.z


# --------------------------------------------------
# ANIMATION
# --------------------------------------------------

func _update_movement_animation(
	move_input: float,
	turn_input: float,
	sprinting: bool
) -> void:
	if anim == null:
		return

	# Не прерываем анимацию взаимодействия.
	if (
		anim.current_animation == ANIM_INTERACT
		and anim.is_playing()
	):
		return

	var next_animation := ANIM_IDLE

	if (
		absf(move_input) > INPUT_DEADZONE
		or absf(turn_input) > INPUT_DEADZONE
	):
		if sprinting:
			next_animation = ANIM_RUN
		else:
			next_animation = ANIM_WALK

	_play_animation(next_animation)


func _play_animation(animation_name: StringName) -> void:
	if anim == null:
		return

	if not anim.has_animation(animation_name):
		return

	if (
		anim.current_animation == animation_name
		and anim.is_playing()
	):
		return

	anim.play(animation_name)


func _play_interaction_animation() -> void:
	_play_animation(ANIM_INTERACT)


# --------------------------------------------------
# INTERACTION
# --------------------------------------------------

func input_interactive() -> void:
	if not Input.is_action_just_pressed("interactive"):
		return

	# Сначала проверяем объекты перед персонажем.
	if _try_interact_with_raycast():
		return

	# Если перед персонажем нет интерактивного объекта,
	# проверяем двери, в области которых он находится.
	var nearest_door := _get_nearest_door()

	if is_instance_valid(nearest_door):
		if nearest_door.has_method("activate"):
			nearest_door.call("activate")


func _try_interact_with_raycast() -> bool:
	if ray_interactive == null:
		return false

	ray_interactive.force_raycast_update()

	if not ray_interactive.is_colliding():
		return false

	var collider := ray_interactive.get_collider()
	var interactive_object := collider as InteractiveObject

	if interactive_object == null:
		return false

	interactive_object.interactive()
	_play_interaction_animation()

	return true


func register_nearby_door(door: Area3D) -> void:
	if not is_instance_valid(door):
		return

	if not _nearby_doors.has(door):
		_nearby_doors.append(door)


func unregister_nearby_door(door: Area3D) -> void:
	_nearby_doors.erase(door)


func _get_nearest_door() -> Area3D:
	var nearest: Area3D = null
	var nearest_distance := INF

	# Идём с конца, чтобы безопасно удалять недействительные ссылки.
	for index in range(_nearby_doors.size() - 1, -1, -1):
		var door := _nearby_doors[index]

		if not is_instance_valid(door):
			_nearby_doors.remove_at(index)
			continue

		var distance := global_position.distance_squared_to(
			door.global_position
		)

		if distance < nearest_distance:
			nearest_distance = distance
			nearest = door

	return nearest


# --------------------------------------------------
# HEALTH
# --------------------------------------------------

func _on_zero_hp() -> void:
	can_move = false
	GameState.game_over()
