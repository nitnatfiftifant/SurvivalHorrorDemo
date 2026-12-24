class_name Enemy extends CharacterBody3D

signal is_dead

@export var model:Node3D
@export var anim:AnimationPlayer
@onready var detect_player_hit_box: HitBox = $DetectPlayerHitBox

@onready var vision_raycast: RayCast3D = $VisionRaycast
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

@export var speed:float = 1.5
@export var turn_speed:float = 1.5

@onready var health_component: HealthComponent = $HealthComponent


var visible_player:=false
var is_can_patrol:=false

var vision_angle:=90

var is_can_move:=true : set = return_is_can_move

var timer_reset:Timer


func _ready() -> void:
	detect_player_hit_box.is_detect.connect(anim_attack)
	
	timer_reset = Timer.new()
	timer_reset.wait_time = 5
	timer_reset.autostart = false
	timer_reset.one_shot = true
	timer_reset.timeout.connect(remove)
	add_child(timer_reset)

func _physics_process(delta: float) -> void:
	if visible_player:
		chase()
		rotate_y(-turn_speed * get_turn_input_to_player() * delta)
	else:
		if is_can_patrol == false:
			idle()
	
	if visible_player == false:
		check_visible_player()
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	if is_can_move:
		anim.play("Armature|Walk")
		move_and_slide()

func anim_attack():
	var rand_select = randi_range(0, 2)
	match rand_select:
		0:
			anim.play("Armature|Attack")
		1:
			anim.play("Armature|Attack2")
		2:
			anim.play("Armature|Attack3")

func return_is_can_move(value):
	is_can_move = value
	#if value == false:
		#await get_tree().create_timer(1).timeout
		#is_can_move = true

func get_turn_input_to_player() -> float:
	var to_player = (global_position - GameState.player.global_position).normalized()
	to_player.y = 0 # игнорируем высоту
	
	var forward = -transform.basis.z
	forward.y = 0
	
	# угол между направлением врага и направлением на игрока
	var angle = forward.signed_angle_to(to_player, Vector3.UP)
	
	# Если угол достаточно маленький, считаем что input = 0
	if abs(angle) < 0.05:
		return 0.0
	
	# Если игрок слева → вернётся отрицательное, если справа → положительное
	return sign(angle)

func check_visible_player():
	var direction_to_player = (GameState.player.global_position - global_position).normalized()
	var distance_to_player = global_position.distance_to(GameState.player.global_position)
	var local_direction = vision_raycast.to_local(global_position + direction_to_player * distance_to_player) - vision_raycast.to_local(global_position)
	var forward_direction = -transform.basis.z
	vision_raycast.target_position = local_direction
	vision_raycast.force_raycast_update()

	if rad_to_deg(forward_direction.angle_to(direction_to_player)) > vision_angle / 2.0:
		visible_player = false
	else:
		visible_player = true

	if vision_raycast.is_colliding():
		var collider = vision_raycast.get_collider()
		if not (collider is Player):
			visible_player = false

func set_target(pos: Vector3):
	nav_agent.set_target_position(pos)

func _on_navigation_agent_3d_velocity_computed(safe_velocity: Vector3) -> void:
	velocity.x = safe_velocity.x
	velocity.z = safe_velocity.z
	velocity.lerp(velocity, 0.2)

func chase():
	set_target(GameState.player.global_position)
	var next_path_position: Vector3 = nav_agent.get_next_path_position()
	var direction: Vector3 = (next_path_position - global_position)
	
	var direction_to_player = (GameState.player.global_position - global_position).normalized()
	var forward_direction = -transform.basis.z
	
	if direction.length() > 0.05:
		direction = direction.normalized()
		velocity = direction * speed
	else:
		velocity.x = 0
		velocity.z = 0

func idle():
	
	velocity.x = 0
	velocity.z = 0

func dead():
	# обработка смерти
	emit_signal("is_dead")
	queue_free()
	pass

func remove():
	# очищает комнату если игрок вышел в другую, чтобы не лишний раз не грузило
	queue_free()
	pass
