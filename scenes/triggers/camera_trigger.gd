class_name CameraTrigger extends Camera3D
"""
Хоть и называется CameraTrigger, функцию триггера я убрал и сделал их в Room
"""

# Если комнатам большая и в камеру всё не помещается, 
# то нужно поставить сделать галочку
# и сделать камеру дочерним узлом PivotCamera
@export var is_move:=false

var spawns:Array[EnemySpawn]

func _process(delta: float) -> void:
	if current and is_move:
		if get_parent() as PivotCamera:
			get_parent().global_position = GameState.player.global_position
