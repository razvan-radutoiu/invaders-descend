extends Area2D

@export var health: int = 3
@export var max_health: int = 3
@export var shoot_cooldown: float = 2.0
@export var movement_speed: float = 100.0
@export var patrol_range: float = 900
@export var ai_level: int = 1
@export var explosion_scene: PackedScene  # Assign your explosion.tscn here

@onready var shoot_timer: Timer = Timer.new()

var starting_position: Vector2
var movement_direction: int = 1
var stage_bounds: Rect2 = Rect2(0,0,1920,1080)  # default fallback
var half_width: float = 24.0

# AI timers
var direction_change_timer: float = 0.0
var direction_change_interval: float = 3.0

func _ready():
	# Collision setup
	collision_layer = 4
	collision_mask = 2
	
	movement_direction = 1 if randf() > 0.5 else -1
	
	add_child(shoot_timer)
	shoot_timer.wait_time = shoot_cooldown
	shoot_timer.one_shot = false
	shoot_timer.start()
	shoot_timer.timeout.connect(shoot)
	
	# Store starting position
	await get_tree().process_frame
	starting_position = global_position
	
	# Configure AI behavior
	configure_ai()
	
	area_entered.connect(_on_area_entered)
	#start_shooting()

func configure_ai():
	match ai_level:
		1:
			direction_change_interval = 999  # barely flips randomly
		2:
			direction_change_interval = 5    # occasional flips
		3:
			direction_change_interval = 1    # very erratic
		_:
			direction_change_interval = 999

func _process(delta):
	move_defender(delta)
	handle_ai_flip(delta)

# --- Movement & patrol ---
func move_defender(delta):
	# Move horizontally
	global_position.x += movement_direction * movement_speed * delta
	
	# Stage bounds (full screen patrol)
	var left_bound = stage_bounds.position.x + half_width
	var right_bound = stage_bounds.position.x + stage_bounds.size.x - half_width
	
	# Always bounce off stage edges
	if global_position.x >= right_bound:
		movement_direction = -1
		global_position.x = right_bound
	elif global_position.x <= left_bound:
		movement_direction = 1
		global_position.x = left_bound


func handle_ai_flip(delta):
	if ai_level >= 2:
		direction_change_timer += delta
		if direction_change_timer >= direction_change_interval:
			direction_change_timer = 0.0
			if randf() > 0.5:
				movement_direction *= -1

# --- Shooting ---
func start_shooting():
	while is_inside_tree():
		await get_tree().create_timer(shoot_cooldown).timeout
		if is_inside_tree():
			shoot()

func shoot():
	var bullet = preload("res://scenes/defense_bullet.tscn").instantiate()
	bullet.position = global_position
	bullet.set_direction(Vector2.UP)
	get_tree().root.add_child(bullet)

# --- Damage & death ---
func take_damage(amount: int):
	health -= amount
	spawn_hit_explosion()
	
	# Flash effect
	modulate = Color.RED
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree():
		modulate = Color.WHITE
	
	if health <= 0:
		die()

func spawn_hit_explosion():
	if explosion_scene:
		var explosion = explosion_scene.instantiate()
		explosion.global_position = global_position
		explosion.scale = Vector2(0.5, 0.5)
		get_tree().root.add_child(explosion)

func die():
	shoot_timer.stop()
	if explosion_scene:
		var explosion = explosion_scene.instantiate()
		explosion.global_position = global_position
		get_tree().root.add_child(explosion)
	
	ScoreManager.add_points(175)
	queue_free()

func _on_area_entered(area):
	if area.is_in_group("invader_bullet"):
		take_damage(1)
		area.queue_free()
