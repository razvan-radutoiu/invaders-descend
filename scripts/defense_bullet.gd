extends Area2D

@export var speed: float = 300.0
var direction: Vector2 = Vector2.UP

func _ready():
	add_to_group("defense_bullet")
	
	# Collision setup
	collision_layer = 8   # Layer 4: Defense Bullets
	collision_mask = 1    # Only detect Layer 1: Invaders
	
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(5.0).timeout.connect(queue_free)
	
	# Rotate the sprite to match the direction
	if $Sprite2D:
		$Sprite2D.rotation = direction.angle()  # angle() returns radians

func _process(delta):
	position += direction * speed * delta

func set_direction(new_direction: Vector2):
	direction = new_direction.normalized()
	
	# Rotate sprite to match new direction
	if $Sprite2D:
		$Sprite2D.rotation = direction.angle()

func _on_area_entered(area):
	queue_free()
