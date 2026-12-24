extends SceneTree

var _failures := 0

func _init() -> void:
	_test_human_death()
	_test_infection_cycle()
	_test_revealed_monster_cannot_hide()
	_test_fire_is_final()
	if _failures == 0:
		print("NPC_STATE_MACHINE_TEST_OK")
	quit(_failures)

func _make_npc(initial_state: NPCConfig.TYPE_STATE_LIFE) -> NPCController:
	var npc := NPCController.new()
	var npc_config := NPCConfig.new()
	npc_config.initial_state = initial_state
	npc_config.max_health = 100
	npc.config = npc_config
	npc.current_health = npc_config.max_health
	npc.state_life = initial_state
	return npc

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _test_human_death() -> void:
	var npc := _make_npc(NPCConfig.TYPE_STATE_LIFE.Alive)
	npc.receive_damage(100)
	_expect(npc.state_life == NPCConfig.TYPE_STATE_LIFE.Dead, "A human must become Dead after lethal conventional damage")
	npc.free()

func _test_infection_cycle() -> void:
	var npc := _make_npc(NPCConfig.TYPE_STATE_LIFE.Infected)
	npc.reveal()
	_expect(npc.state_life == NPCConfig.TYPE_STATE_LIFE.Monstr, "A hidden infected must reveal as Monstr")
	npc.return_to_disguise()
	_expect(npc.state_life == NPCConfig.TYPE_STATE_LIFE.Infected, "Monstr must be able to return to its disguise")
	npc.receive_damage(100)
	_expect(npc.state_life == NPCConfig.TYPE_STATE_LIFE.InfectedDead, "A conventionally killed infected must imitate a corpse")
	npc.reveal()
	_expect(npc.state_life == NPCConfig.TYPE_STATE_LIFE.RevealedMonster, "An infected corpse must reveal permanently")
	npc.free()

func _test_revealed_monster_cannot_hide() -> void:
	var npc := _make_npc(NPCConfig.TYPE_STATE_LIFE.RevealedMonster)
	npc.return_to_disguise()
	_expect(npc.state_life == NPCConfig.TYPE_STATE_LIFE.RevealedMonster, "RevealedMonster must never return to disguise")
	npc.free()

func _test_fire_is_final() -> void:
	var npc := _make_npc(NPCConfig.TYPE_STATE_LIFE.RevealedMonster)
	npc.receive_damage(1, NPCController.DAMAGE_TYPE.Fire)
	_expect(npc.is_permanently_destroyed(), "Fire must permanently destroy an infected character")
	npc.infect_corpse()
	_expect(npc.state_life == NPCConfig.TYPE_STATE_LIFE.Dead, "A fire-destroyed corpse must not become infected again")
	npc.free()
