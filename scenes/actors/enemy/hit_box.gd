extends Area3D
class_name HitBox

signal target_entered
signal target_exited

@export var damage: int = 30
var targets: Array[Player] = []


func has_targets() -> bool:
	_prune_invalid_targets()
	return not targets.is_empty()


func apply_damage() -> void:
	_prune_invalid_targets()
	for target in targets:
		if target.health_component:
			target.health_component.take_damage(damage)


func _prune_invalid_targets() -> void:
	for index in range(targets.size() - 1, -1, -1):
		if not is_instance_valid(targets[index]) or not targets[index].is_inside_tree():
			targets.remove_at(index)


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player == null or targets.has(player):
		return

	targets.append(player)
	target_entered.emit()


func _on_body_exited(body: Node3D) -> void:
	var player := body as Player
	if player == null or not targets.has(player):
		return

	targets.erase(player)
	target_exited.emit()
