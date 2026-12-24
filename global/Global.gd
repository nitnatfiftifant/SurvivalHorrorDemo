extends Node

var player:Player

func game_over():
	Global.player.can_move = false
	print("Вы умерли")
