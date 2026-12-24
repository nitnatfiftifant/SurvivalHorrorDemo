class_name Enemy extends CharacterBody3D

signal is_dead

@export var model: Node3D
@export var anim: AnimationPlayer
@export var speed: float = 1.5
@export var turn_speed: float = 1.5

@onready var detect_player_hit_box: HitBox = $DetectPlayerHitBox
@onready var vision_raycast: RayCast3D = $VisionRaycast
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var health_component: HealthComponent = $HealthComponent

var visible_player: bool = false
var is_can_patrol: bool = false
var vision_angle: float = 90.0
var is_can_move: bool = true
var is_attacking: bool = false
var is_defeated: bool = false
var timer_reset: Timer


func _ready() -> void:
	if detect_player_hit_box:
		detect_player_hit_box.target_entered.connect(_on_attack_target_entered)
		detect_player_hit_box.target_exited.connect(_on_attack_target_exited)

	if health_component:
		health_component.zero_hp.connect(dead)

	if anim and not anim.animation_finished.is_connected(_on_animation_finished):
		anim.animation_finished.connect(_on_animation_finished)

	timer_reset = Timer.new()
	timer_reset.wait_time = 5.0
	timer_reset.autostart = false
	timer_reset.one_shot = true
	timer_reset.timeout.connect(remove)
	add_child(timer_reset)


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.y = 0.0

	if is_attacking:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if visible_player and is_instance_valid(GameState.player):
		if is_can_move:
			chase()
			rotate_y(-turn_speed * get_turn_input_to_player() * delta)
	else:
		idle()
		check_visible_player()

	if is_can_move:
		if visible_player:
			_play_animation(&"Armature|Walk")
		else:
			_play_animation(&"Armature|Idle")

	move_and_slide()


func _on_attack_target_entered() -> void:
	is_can_move = false
	_try_start_attack()


func _on_attack_target_exited() -> void:
	if not detect_player_hit_box.has_targets() and not is_attacking:
		is_can_move = true


func _try_start_attack() -> void:
	if is_defeated or is_attacking:
		return

	if not detect_player_hit_box.has_targets():
		is_can_move = true
		return

	anim_attack()


func anim_attack() -> void:
	if anim == null:
		is_can_move = true
		return

	var attack_animations: Array[StringName] = [
		&"Armature|Attack",
		&"Armature|Attack2",
		&"Armature|Attack3"
	]
	var available_animations: Array[StringName] = []
	for animation_name in attack_animations:
		if anim.has_animation(animation_name):
			available_animations.append(animation_name)

	if available_animations.is_empty():
		push_warning("У Enemy нет доступных анимаций атаки.")
		is_can_move = true
		return

	is_attacking = true
	is_can_move = false
	velocity.x = 0.0
	velocity.z = 0.0
	anim.play(available_animations.pick_random())


func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name not in [
		&"Armature|Attack",
		&"Armature|Attack2",
		&"Armature|Attack3"
	]:
		return

	if is_defeated:
		return

	detect_player_hit_box.apply_damage()
	is_attacking = false

	if detect_player_hit_box.has_targets():
		_try_start_attack()
	else:
		is_can_move = true


func _play_animation(animation_name: StringName) -> void:
	if anim == null or not anim.has_animation(animation_name):
		return
	if anim.current_animation != animation_name:
		anim.play(animation_name)


func get_turn_input_to_player() -> float:
	if not is_instance_valid(GameState.player):
		return 0.0

	var to_player := GameState.player.global_position - global_position
	to_player.y = 0.0
	if to_player.length_squared() < 0.0001:
		return 0.0

	var forward := -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return 0.0

	var angle := forward.normalized().signed_angle_to(to_player.normalized(), Vector3.UP)
	if absf(angle) < 0.05:
		return 0.0

	return signf(angle)


func check_visible_player() -> void:
	if not is_instance_valid(GameState.player):
		visible_player = false
		return

	var to_player := GameState.player.global_position - global_position
	var flat_direction := Vector3(to_player.x, 0.0, to_player.z)
	if flat_direction.length_squared() < 0.0001:
		visible_player = true
		return

	var forward := -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		visible_player = false
		return

	if rad_to_deg(forward.normalized().angle_to(flat_direction.normalized())) > vision_angle * 0.5:
		visible_player = false
		return

	vision_raycast.target_position = vision_raycast.to_local(GameState.player.global_position + Vector3.UP)
	vision_raycast.force_raycast_update()
	visible_player = not vision_raycast.is_colliding() or vision_raycast.get_collider() == GameState.player


func set_target(pos: Vector3) -> void:
	nav_agent.target_position = pos


func _on_navigation_agent_3d_velocity_computed(safe_velocity: Vector3) -> void:
	velocity.x = safe_velocity.x
	velocity.z = safe_velocity.z


func chase() -> void:
	if not is_instance_valid(GameState.player):
		return

	set_target(GameState.player.global_position)
	var next_path_position: Vector3 = nav_agent.get_next_path_position()
	var direction := next_path_position - global_position
	direction.y = 0.0

	if direction.length_squared() > 0.0025:
		direction = direction.normalized()
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	nav_agent.velocity = Vector3(velocity.x, 0.0, velocity.z)


func idle() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func dead() -> void:
	if is_defeated:
		return

	is_defeated = true
	is_attacking = false
	is_can_move = false
	is_dead.emit()
	queue_free()


func remove() -> void:
	# Удаление при выходе игрока из комнаты, без отметки спавнера как пройденного.
	queue_free()
