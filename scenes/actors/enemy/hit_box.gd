extends Area3D

var targets:Array[Entiti]

var damage:=30

@onready var animation_player: AnimationPlayer = $"../AnimationPlayer"


func _ready() -> void:
	animation_player.animation_finished.connect(anim_finished)

func anim_finished(anim:String):
	if anim == "Attack":
		course_damage()
		get_parent().is_can_move = true

func course_damage():
	if targets.is_empty() == false:
		for i in targets:
			i.health_manager.take_damage(damage)
		animation_player.play("Attack")

func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		targets.append(body)
		if animation_player.is_playing() == false:
			animation_player.play("Attack")
			get_parent().is_can_move = false

func _on_body_exited(body: Node3D) -> void:
	if body is Entiti:
		targets.erase(body)
