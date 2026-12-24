class_name EnemySpawn extends Node3D

@export var scene_enemy:PackedScene

var enemy:Enemy

var is_dead:=false

func spawn_enemy():
	if enemy == null:
		if is_dead == false:
			enemy = scene_enemy.instantiate()
			enemy.global_transform = self.global_transform
			enemy.is_dead.connect(deactive_spawn)
			GameState.level.add_child(enemy)
		else:
			print("Враг в этом спавне уже умирал")
	else:
		print("Враг ещё не сброшен")

func deactive_spawn():
	is_dead = true
