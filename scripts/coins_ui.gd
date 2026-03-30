extends Control

@onready var coin_label: Label = $Panel/HBoxContainer/CoinLabel

func _ready():
	coin_label.text = str(CoinsManager.coins)
	CoinsManager.coins_changed.connect(_on_coins_changed)

func _on_coins_changed(amount: int):
	coin_label.text = str(amount)
