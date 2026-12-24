extends Brain
class_name BrainInfectedDead
# Это скорее не мозг в обычном понимании, но у заражённого трупа есть некоторая особая логика и условия

func physics_tick(controller: NPCController, delta: float) -> void:
	controller.tick_infected_dead_brain(delta)
