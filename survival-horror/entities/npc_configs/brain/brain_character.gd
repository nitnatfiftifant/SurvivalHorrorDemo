@abstract
extends Brain
class_name BrainCharacter
# Абстрактный ресурс для всех персонажей. Alive и Infected использует один и тот же мозг, но с некоторыми разными параметрами
# Разные персонажи уникальны и их уникальная логика наследуется от этого класса

func physics_tick(controller: NPCController, delta: float) -> void:
	controller.tick_character_brain(delta)
