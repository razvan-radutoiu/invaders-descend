extends Area2D

@export var speed: float = 420.0
@export var acceleration: float = 200.0
@export var max_speed: float = 1200.0
@export var acceleration_factor := 1.05
@export var damage: int = 1  # Add damage property
@onready var laser_sound: AudioStreamPlayer2D = $Laser

var direction: Vector2 = Vector2.DOWN

func _ready():
	# Collision setup
	collision_layer = 2
	collision_mask = 4
	
	# Get damage level from GameManager singleton
	if GameManager and GameManager.has_method("get_invader_bullet_damage"):
		damage = GameManager.get_invader_bullet_damage()
		#print("Bullet created with damage: ", damage)
	else:
		print("GameManager singleton not found!")
	
	# Visual feedback for upgraded damage
	if damage > 1:
		var scale_factor = 1.0 + (damage - 1) * 0.2
		scale = Vector2.ONE * scale_factor
		modulate = Color(1.0, 1.0 - (damage - 1) * 0.15, 1.0 - (damage - 1) * 0.2)
	
	if laser_sound:
		laser_sound.play()
	
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(5.0).timeout.connect(queue_free)

func _process(delta):
	speed *= acceleration_factor
	if speed > max_speed:
		speed = max_speed
	position += direction * speed * delta

func set_direction(new_direction: Vector2):
	direction = new_direction.normalized()
	rotation = direction.angle() + PI / 2

func _on_area_entered(_area):
	queue_free()
