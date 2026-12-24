extends Brain
class_name BrainMonstr
# Общий мозг для Monstr и RevealMonster - который тот же Monstr, но немного с другими параметрами

func physics_tick(controller: NPCController, delta: float) -> void:
	controller.tick_monster_brain(delta)
