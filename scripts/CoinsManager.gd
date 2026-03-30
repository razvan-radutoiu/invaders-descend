# CoinsManager.gd
extends Node

signal coins_changed(amount: int)

var coins: int = 0

func add_coins(amount: int):
	coins += amount
	coins_changed.emit(coins)

func can_afford(cost: int) -> bool:
	return coins >= cost

func spend_coins(cost: int) -> bool:
	if coins < cost:
		return false
	coins -= cost
	coins_changed.emit(coins)
	return true

func reset_coins():
	coins = 0
	coins_changed.emit(coins)
