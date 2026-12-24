extends Node

var player: Player
var level: Level
var game_over_called := false


func game_over() -> void:
	if game_over_called:
		return

	game_over_called = true
	if is_instance_valid(player):
		player.can_move = false

	print("Вы умерли")
