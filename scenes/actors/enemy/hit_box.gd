extends Area3D
class_name HitBox

signal is_detect

var targets:Array[CharacterBody3D]

var damage:=30

func anim_finished(anim:String):
	if anim == "Attack":
		course_damage()
		get_parent().is_can_move = true

func course_damage():
	if targets.is_empty() == false:
		for i in targets:
			i.health_manager.take_damage(damage)
		is_detect.emit()

func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		targets.append(body)
		get_parent().is_can_move = false

func _on_body_exited(body: Node3D) -> void:
	if body is CharacterBody3D:
		targets.erase(body)
