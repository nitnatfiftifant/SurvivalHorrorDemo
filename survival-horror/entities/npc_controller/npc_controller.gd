extends CharacterBody3D
class_name NPCController

signal state_changed(previous: NPCConfig.TYPE_STATE_LIFE, current: NPCConfig.TYPE_STATE_LIFE)
signal health_changed(previous: int, current: int)
signal permanently_destroyed
signal room_changed(previous: Room, current: Room)
signal target_attacked(target: Node3D)

enum DAMAGE_TYPE {
	Conventional,
	Fire,
	MonsterAttack,
}

@export var config: NPCConfig
@export var world: World
@export var starting_room: Room
@export_group("Movement")
@export_range(0.0, 20.0, 0.1, "or_greater") var movement_speed := 2.5
@export_range(0.0, 2.0, 0.05) var stopping_distance := 0.15

var current_health: int
var state_life: NPCConfig.TYPE_STATE_LIFE
var active_brain: Brain
var _movement_target := Vector3.ZERO
var _has_movement_target := false
var _destroyed_by_fire := false
var _reveal_timer := 0.0
var _attack_cooldown_left := 0.0
var _compromised := false
var current_room: Room
var _room_route: Array[Room] = []
var _destination_room: Room

func _ready() -> void:
	assert(config != null, "NPCController requires an NPCConfig")
	current_health = config.max_health
	state_life = config.initial_state
	_refresh_brain()
	if starting_room != null:
		enter_room(starting_room)

func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_attack_cooldown_left = maxf(0.0, _attack_cooldown_left - delta)
	_update_movement(delta)
	if active_brain != null:
		active_brain.physics_tick(self, delta)
	move_and_slide()

func move_to(target: Vector3) -> void:
	_movement_target = target
	_has_movement_target = true

func move_to_room(target_room: Room) -> bool:
	if world == null or current_room == null or target_room == null:
		return false
	_room_route = world.find_room_path(current_room, target_room)
	if _room_route.size() < 2:
		return current_room == target_room
	_destination_room = target_room
	_move_to_next_door()
	return true

func enter_room(room: Room) -> void:
	if room == current_room:
		return
	var previous := current_room
	if current_room != null:
		current_room.unregister_occupant(self)
	current_room = room
	if current_room != null:
		current_room.register_occupant(self)
	room_changed.emit(previous, current_room)
	if not _room_route.is_empty() and _room_route[0] == current_room:
		_room_route.pop_front()
	if current_room == _destination_room:
		_room_route.clear()
		stop_moving()
	elif not _room_route.is_empty():
		_move_to_next_door()

func stop_moving() -> void:
	_has_movement_target = false
	velocity.x = 0.0
	velocity.z = 0.0

func rotate_to(target: Vector3) -> void:
	var flat_target := Vector3(target.x, global_position.y, target.z)
	if not global_position.is_equal_approx(flat_target):
		look_at(flat_target, Vector3.UP)

func receive_damage(amount: int, type: DAMAGE_TYPE = DAMAGE_TYPE.Conventional) -> void:
	if amount <= 0 or is_permanently_destroyed():
		return

	var previous_health := current_health
	current_health = maxi(0, current_health - amount)
	health_changed.emit(previous_health, current_health)

	if type == DAMAGE_TYPE.Fire:
		current_health = 0
		_destroyed_by_fire = true
		transition_to(NPCConfig.TYPE_STATE_LIFE.Dead)
		permanently_destroyed.emit()
		return

	if current_health > 0:
		return

	match state_life:
		NPCConfig.TYPE_STATE_LIFE.Alive:
			transition_to(NPCConfig.TYPE_STATE_LIFE.Dead)
		NPCConfig.TYPE_STATE_LIFE.Infected, NPCConfig.TYPE_STATE_LIFE.Monstr, NPCConfig.TYPE_STATE_LIFE.RevealedMonster:
			transition_to(NPCConfig.TYPE_STATE_LIFE.InfectedDead)

func kill_by_monster() -> void:
	if state_life == NPCConfig.TYPE_STATE_LIFE.Alive or state_life == NPCConfig.TYPE_STATE_LIFE.Dead:
		current_health = 0
		transition_to(NPCConfig.TYPE_STATE_LIFE.InfectedDead)

func reveal(permanently: bool = false) -> void:
	if state_life == NPCConfig.TYPE_STATE_LIFE.Infected:
		transition_to(
			NPCConfig.TYPE_STATE_LIFE.RevealedMonster
			if permanently
			else NPCConfig.TYPE_STATE_LIFE.Monstr
		)
	elif state_life == NPCConfig.TYPE_STATE_LIFE.InfectedDead:
		transition_to(NPCConfig.TYPE_STATE_LIFE.RevealedMonster)

func return_to_disguise() -> void:
	if state_life == NPCConfig.TYPE_STATE_LIFE.Monstr:
		current_health = config.max_health
		transition_to(NPCConfig.TYPE_STATE_LIFE.Infected)

func infect_corpse() -> void:
	if state_life == NPCConfig.TYPE_STATE_LIFE.Dead and not _destroyed_by_fire:
		transition_to(NPCConfig.TYPE_STATE_LIFE.InfectedDead)

func mark_compromised() -> void:
	_compromised = true
	if state_life == NPCConfig.TYPE_STATE_LIFE.Infected or state_life == NPCConfig.TYPE_STATE_LIFE.Monstr:
		reveal(true)

func tick_character_brain(delta: float) -> void:
	if state_life != NPCConfig.TYPE_STATE_LIFE.Infected or current_room == null:
		return
	if _compromised or current_room.has_fire_threat():
		reveal(true)
		return
	if current_room.is_corridor:
		_reveal_timer = 0.0
		return

	var living_count := current_room.get_living_side_count()
	var infection_count := current_room.get_infection_side_count()
	var has_target := current_room.get_nearest_living_target(self) != null
	var has_advantage := infection_count >= living_count and living_count > 0
	var unseen_opportunity := has_target and not current_room.has_observer_for(self)
	if has_advantage or unseen_opportunity:
		_reveal_timer += delta
		if _reveal_timer >= config.reveal_delay:
			reveal(false)
	else:
		_reveal_timer = 0.0

func tick_infected_dead_brain(delta: float) -> void:
	if current_room == null or current_room.has_fire_threat():
		_reveal_timer = 0.0
		return
	var living_count := current_room.get_living_side_count()
	if living_count <= 1:
		_reveal_timer += delta
		if _reveal_timer >= config.reveal_delay:
			reveal(true)
	else:
		_reveal_timer = 0.0

func tick_monster_brain(_delta: float) -> void:
	if current_room == null:
		return
	var target := current_room.get_nearest_living_target(self)
	if target == null:
		stop_moving()
		return
	move_to(target.global_position)
	if global_position.distance_to(target.global_position) <= config.attack_range:
		_attack_target(target)

func transition_to(next_state: NPCConfig.TYPE_STATE_LIFE) -> bool:
	if next_state == state_life or not _can_transition(state_life, next_state):
		return false

	var previous_state := state_life
	if active_brain != null:
		active_brain.exit(self)
	state_life = next_state
	_reveal_timer = 0.0
	_refresh_brain()
	state_changed.emit(previous_state, state_life)
	return true

func is_permanently_destroyed() -> bool:
	return _destroyed_by_fire

func _can_transition(from: NPCConfig.TYPE_STATE_LIFE, to: NPCConfig.TYPE_STATE_LIFE) -> bool:
	match from:
		NPCConfig.TYPE_STATE_LIFE.Alive:
			return to == NPCConfig.TYPE_STATE_LIFE.Dead or to == NPCConfig.TYPE_STATE_LIFE.InfectedDead
		NPCConfig.TYPE_STATE_LIFE.Dead:
			return to == NPCConfig.TYPE_STATE_LIFE.InfectedDead
		NPCConfig.TYPE_STATE_LIFE.Infected:
			return to == NPCConfig.TYPE_STATE_LIFE.Monstr or to == NPCConfig.TYPE_STATE_LIFE.RevealedMonster or to == NPCConfig.TYPE_STATE_LIFE.InfectedDead or to == NPCConfig.TYPE_STATE_LIFE.Dead
		NPCConfig.TYPE_STATE_LIFE.InfectedDead:
			return to == NPCConfig.TYPE_STATE_LIFE.RevealedMonster or to == NPCConfig.TYPE_STATE_LIFE.Dead
		NPCConfig.TYPE_STATE_LIFE.Monstr:
			return to == NPCConfig.TYPE_STATE_LIFE.Infected or to == NPCConfig.TYPE_STATE_LIFE.InfectedDead or to == NPCConfig.TYPE_STATE_LIFE.RevealedMonster or to == NPCConfig.TYPE_STATE_LIFE.Dead
		NPCConfig.TYPE_STATE_LIFE.RevealedMonster:
			return to == NPCConfig.TYPE_STATE_LIFE.InfectedDead or to == NPCConfig.TYPE_STATE_LIFE.Dead
	return false

func _refresh_brain() -> void:
	match state_life:
		NPCConfig.TYPE_STATE_LIFE.Alive, NPCConfig.TYPE_STATE_LIFE.Infected:
			active_brain = config.brain_character
		NPCConfig.TYPE_STATE_LIFE.InfectedDead:
			active_brain = config.brain_infected_dead
		NPCConfig.TYPE_STATE_LIFE.Monstr, NPCConfig.TYPE_STATE_LIFE.RevealedMonster:
			active_brain = config.brain_monster
		NPCConfig.TYPE_STATE_LIFE.Dead:
			active_brain = null
	if active_brain != null:
		active_brain.enter(self)

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

func _update_movement(_delta: float) -> void:
	if not _has_movement_target or state_life == NPCConfig.TYPE_STATE_LIFE.Dead or state_life == NPCConfig.TYPE_STATE_LIFE.InfectedDead:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var offset := _movement_target - global_position
	offset.y = 0.0
	if offset.length() <= stopping_distance:
		stop_moving()
		return

	var direction := offset.normalized()
	velocity.x = direction.x * movement_speed
	velocity.z = direction.z * movement_speed
	rotate_to(global_position + direction)

func _attack_target(target: Node3D) -> void:
	if _attack_cooldown_left > 0.0:
		return
	_attack_cooldown_left = config.attack_cooldown
	if target is NPCController:
		var npc := target as NPCController
		npc.kill_by_monster()
		if state_life == NPCConfig.TYPE_STATE_LIFE.Monstr:
			return_to_disguise()
	elif target is PlayerController:
		(target as PlayerController).receive_damage(config.attack_damage)
	target_attacked.emit(target)

func _move_to_next_door() -> void:
	if current_room == null or _room_route.is_empty():
		return
	var door := current_room.get_door_to(_room_route[0])
	if door == null:
		_room_route.clear()
		stop_moving()
		return
	move_to(door.global_position)
