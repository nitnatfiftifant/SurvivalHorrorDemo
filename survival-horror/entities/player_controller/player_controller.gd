extends CharacterBody3D
class_name PlayerController

signal room_changed(previous: Room, current: Room)
signal health_changed(previous: int, current: int)

@export_group("Survival")
@export_range(1, 1000, 1) var max_health := 100
@export var has_flamethrower := false
@export var threatens_with_fire := false
@export var starting_room: Room

@export_group("Movement")
@export_range(0.0, 20.0, 0.1, "or_greater") var forward_speed := 3.0
@export_range(0.0, 1.0, 0.05) var backward_speed_multiplier := 0.65

@export_group("Turning")
@export_range(0.0, 360.0, 1.0, "or_greater") var turn_speed_degrees := 120.0

@export_group("Floor")
@export_range(0.0, 2.0, 0.01) var snap_length := 0.3

var current_room: Room
var current_health: int

func _ready() -> void:
	floor_snap_length = snap_length
	current_health = max_health
	if starting_room != null:
		enter_room(starting_room)

func enter_room(room: Room) -> void:
	if room == current_room:
		return
	var previous := current_room
	if current_room != null:
		current_room.unregister_occupant(self)
	current_room = room
	if current_room != null:
		current_room.register_occupant(self)
	room_changed.emit(previous, current_room)

func receive_damage(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	var previous := current_health
	current_health = maxi(0, current_health - amount)
	health_changed.emit(previous, current_health)

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_apply_controls(delta)
	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity += get_gravity() * delta

func _apply_controls(delta: float) -> void:
	var turn_input := Input.get_axis("rotate_right", "rotate_left")
	if not is_zero_approx(turn_input):
		velocity.x = 0.0
		velocity.z = 0.0
		rotate_y(deg_to_rad(turn_speed_degrees) * turn_input * delta)
		return

	var move_input := Input.get_axis("move_backward", "move_forward")
	var speed := forward_speed
	if move_input < 0.0:
		speed *= backward_speed_multiplier

	var forward := -global_transform.basis.z
	velocity.x = forward.x * move_input * speed
	velocity.z = forward.z * move_input * speed
