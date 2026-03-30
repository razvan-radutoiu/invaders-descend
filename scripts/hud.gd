extends Control

@onready var health_bar = $HealthBarContainer/HealthBar
@onready var health_label = $HealthBarContainer/HealthLabel

func _ready():
	pass

func update_defense_health(current: int, maximum: int):
	health_bar.max_value = maximum
	health_bar.value = current
	#health_label.text = "Defense Health: %d/%d" % [current, maximum]

func set_defense_max_health(maximum: int):
	health_bar.max_value = maximum
