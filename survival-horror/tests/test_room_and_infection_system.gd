extends SceneTree

var _failures := 0

func _init() -> void:
	call_deferred(&"_run_tests")

func _run_tests() -> void:
	_test_room_path()
	_test_authored_world_connections_and_npcs()
	_test_door_transition()
	_test_infected_reveals_with_advantage()
	_test_infected_stays_hidden_in_corridor()
	_test_infected_dead_waits_for_fire_threat_to_leave()
	await _test_level_geometry_stays_in_its_room()
	if _failures == 0:
		print("ROOM_AND_INFECTION_SYSTEM_TEST_OK")
	quit(_failures)

func _make_npc(state: NPCConfig.TYPE_STATE_LIFE) -> NPCController:
	var npc := NPCController.new()
	var npc_config := NPCConfig.new()
	npc_config.initial_state = state
	npc_config.reveal_delay = 0.0
	npc.config = npc_config
	npc.current_health = npc_config.max_health
	npc.state_life = state
	return npc

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

func _test_room_path() -> void:
	var world := World.new()
	var kitchen := Room.new()
	var corridor := Room.new()
	var kitchen_door := Door.new()
	var corridor_door := Door.new()
	kitchen_door.connected_room = corridor
	kitchen_door.connected_door = corridor_door
	corridor_door.connected_room = kitchen
	corridor_door.connected_door = kitchen_door
	kitchen.doors = [kitchen_door]
	corridor.doors = [corridor_door]
	var path := world.find_room_path(kitchen, corridor)
	_expect(path == [kitchen, corridor], "World must find a path through connected doors")
	kitchen_door.free()
	corridor_door.free()
	kitchen.free()
	corridor.free()
	world.free()

func _test_authored_world_connections_and_npcs() -> void:
	var world_scene := load("res://world/world.tscn") as PackedScene
	var world := world_scene.instantiate() as World
	root.add_child(world)
	var corridor := world.get_room(&"Corridor")
	var kitchen := world.get_room(&"Kitchen")
	var medbay := world.get_room(&"Medbay")
	var storage := world.get_room(&"Storage")
	_expect(world.rooms.size() == 4, "The test world must contain four loaded rooms")
	_expect(world.find_room_path(kitchen, medbay) == [kitchen, corridor, medbay], "Kitchen and Medbay must be connected through Corridor")
	_expect(world.find_room_path(storage, kitchen) == [storage, corridor, kitchen], "Storage and Kitchen must be connected through Corridor")
	_expect(corridor.get_npcs().size() == 1, "Corridor must contain the Engineer")
	_expect(medbay.get_npcs().size() == 1, "Medbay must contain the Medic")
	_expect(storage.get_npcs().size() == 1, "Storage must contain the Technician")
	world.free()

func _test_door_transition() -> void:
	var world_scene := load("res://world/world.tscn") as PackedScene
	var world := world_scene.instantiate() as World
	root.add_child(world)
	var player := PlayerController.new()
	root.add_child(player)
	var corridor := world.get_room(&"Corridor")
	var kitchen := world.get_room(&"Kitchen")
	player.enter_room(corridor)
	var door := corridor.get_door_to(kitchen)
	door._on_body_entered(player)
	_expect(player.current_room == kitchen, "A connected door must update the player's room")
	_expect(player.global_position.is_equal_approx(door.connected_door.exit_point.global_position), "A connected door must move the player to the paired exit point")
	var expected_yaw := wrapf(door.connected_door.global_rotation.y + PI, -PI, PI)
	_expect(is_equal_approx(wrapf(player.global_rotation.y, -PI, PI), expected_yaw), "The player must face into the destination room")
	player.free()
	world.free()

func _test_level_geometry_stays_in_its_room() -> void:
	var game_scene := load("res://game/game.tscn") as PackedScene
	var game := game_scene.instantiate()
	root.add_child(game)
	var kitchen_geometry := game.get_node("World/Rooms/Kitchen/CSGCombiner3D") as Node3D
	var corridor_geometry := game.get_node("World/Rooms/Corridor/CSGCombiner3D") as Node3D
	var kitchen_position := kitchen_geometry.global_position
	var corridor_position := corridor_geometry.global_position
	for _frame in 4:
		await physics_frame
	_expect(kitchen_geometry.global_position.is_equal_approx(kitchen_position), "A door must never move Kitchen geometry")
	_expect(corridor_geometry.global_position.is_equal_approx(corridor_position), "A door must never move Corridor geometry")
	game.free()

func _test_infected_reveals_with_advantage() -> void:
	var room := Room.new()
	var infected := _make_npc(NPCConfig.TYPE_STATE_LIFE.Infected)
	var human := _make_npc(NPCConfig.TYPE_STATE_LIFE.Alive)
	room.add_child(infected)
	room.add_child(human)
	root.add_child(room)
	room.register_occupant(infected)
	room.register_occupant(human)
	infected.current_room = room
	infected.tick_character_brain(0.1)
	_expect(infected.state_life == NPCConfig.TYPE_STATE_LIFE.Monstr, "An infected NPC must reveal when infection has numerical advantage")
	room.free()

func _test_infected_stays_hidden_in_corridor() -> void:
	var room := Room.new()
	room.is_corridor = true
	var infected := _make_npc(NPCConfig.TYPE_STATE_LIFE.Infected)
	var human := _make_npc(NPCConfig.TYPE_STATE_LIFE.Alive)
	room.add_child(infected)
	room.add_child(human)
	root.add_child(room)
	room.register_occupant(infected)
	room.register_occupant(human)
	infected.current_room = room
	infected.tick_character_brain(1.0)
	_expect(infected.state_life == NPCConfig.TYPE_STATE_LIFE.Infected, "An unthreatened infected NPC must not reveal in a corridor")
	room.free()

func _test_infected_dead_waits_for_fire_threat_to_leave() -> void:
	var room := Room.new()
	var infected_dead := _make_npc(NPCConfig.TYPE_STATE_LIFE.InfectedDead)
	var player := PlayerController.new()
	player.current_health = 100
	player.has_flamethrower = true
	player.threatens_with_fire = true
	room.add_child(infected_dead)
	room.add_child(player)
	root.add_child(room)
	room.register_occupant(infected_dead)
	room.register_occupant(player)
	infected_dead.current_room = room
	infected_dead.tick_infected_dead_brain(1.0)
	_expect(infected_dead.state_life == NPCConfig.TYPE_STATE_LIFE.InfectedDead, "An infected corpse must stay hidden under a fire threat")
	player.threatens_with_fire = false
	infected_dead.tick_infected_dead_brain(0.1)
	_expect(infected_dead.state_life == NPCConfig.TYPE_STATE_LIFE.RevealedMonster, "An infected corpse may reveal when only one unprotected player remains")
	room.free()
