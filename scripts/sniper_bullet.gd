extends Area2D

@export var speed: float = 500.0  # Faster than normal
var direction: Vector2 = Vector2.UP

func _ready():
	add_to_group("defense_bullet")
	
	collision_layer = 8
	collision_mask = 1
	
	# Visual distinction - larger and different color
	scale = Vector2(1.5, 1.5)
	modulate = Color(0.5, 0.5, 1.0)
	
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(5.0).timeout.connect(queue_free)
	
	if $Sprite2D:
		$Sprite2D.rotation = direction.angle()

func _process(delta):
	position += direction * speed * delta

func set_direction(new_direction: Vector2):
	direction = new_direction.normalized()
	if $Sprite2D:
		$Sprite2D.rotation = direction.angle()

func _on_area_entered(area):
	# Sniper bullets deal 2 damage
	if area.has_method("take_damage"):
		area.take_damage(2)
	queue_free()
