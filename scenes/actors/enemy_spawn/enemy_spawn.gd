class_name EnemySpawn extends Node3D

@export var scene_enemy: PackedScene

var enemy: Enemy
var is_dead: bool = false


func spawn_enemy() -> void:
	if is_dead:
		return

	if is_instance_valid(enemy):
		return
	enemy = null

	if scene_enemy == null:
		push_error("EnemySpawn: не назначена сцена врага.")
		return
	if not is_instance_valid(GameState.level):
		push_error("EnemySpawn: GameState.level ещё не зарегистрирован.")
		return

	var spawned_enemy := scene_enemy.instantiate() as Enemy
	if spawned_enemy == null:
		push_error("EnemySpawn: назначенная сцена не содержит Enemy.")
		return

	enemy = spawned_enemy
	spawned_enemy.is_dead.connect(deactive_spawn)
	spawned_enemy.tree_exited.connect(_on_enemy_tree_exited.bind(spawned_enemy), CONNECT_ONE_SHOT)

	GameState.level.add_child(spawned_enemy)
	spawned_enemy.global_transform = global_transform


func _on_enemy_tree_exited(exited_enemy: Enemy) -> void:
	if enemy == exited_enemy:
		enemy = null


func deactive_spawn() -> void:
	is_dead = true
