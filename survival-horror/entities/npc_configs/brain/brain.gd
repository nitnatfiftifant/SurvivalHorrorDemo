@abstract
extends Resource
class_name Brain
# Абстрактный ресурс для всей ИИ логики

func enter(_controller: NPCController) -> void:
	pass

func exit(_controller: NPCController) -> void:
	pass

func physics_tick(_controller: NPCController, _delta: float) -> void:
	pass
