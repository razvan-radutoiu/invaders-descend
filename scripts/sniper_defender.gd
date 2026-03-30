extends Area2D

@export var health: int = 2
@export var max_health: int = 2
@export var shoot_cooldown: float = 3.0  # Slower fire rate
@export var movement_speed: float = 80.0  # Slower movement
@export var patrol_range: float = 900
@export var ai_level: int = 2
@export var explosion_scene: PackedScene

var starting_position: Vector2
var movement_direction: int = 1
var half_width: float = 24.0
var stage_bounds: Rect2
var direction_change_timer: float = 0.0
var direction_change_interval: float = 3.0

@onready var shoot_timer: Timer = Timer.new()
@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	collision_layer = 4
	collision_mask = 2
	
	movement_direction = 1 if randf() > 0.6 else -1
	# Visual distinction - purple/blue tint
	#modulate = Color(0.5, 0.5, 1.0)
	
	add_child(shoot_timer)
	shoot_timer.wait_time = shoot_cooldown
	shoot_timer.one_shot = false
	shoot_timer.timeout.connect(shoot_sniper)
	shoot_timer.start()
	
	await get_tree().process_frame
	starting_position = global_position
	configure_ai()
	area_entered.connect(_on_area_entered)

func _process(delta):
	handle_movement(delta)
	handle_ai_behavior(delta)

func handle_movement(delta):
	if not stage_bounds:
		return
	global_position.x += movement_direction * movement_speed * delta
	
	var left_bound = stage_bounds.position.x + half_width
	var right_bound = stage_bounds.position.x + stage_bounds.size.x - half_width
	
	if global_position.x >= right_bound:
		movement_direction = -1
		global_position.x = right_bound
	elif global_position.x <= left_bound:
		movement_direction = 1
		global_position.x = left_bound

func configure_ai():
	match ai_level:
		1: direction_change_interval = 999
		2: direction_change_interval = 30
		3: direction_change_interval = 5
		_: direction_change_interval = 999

func handle_ai_behavior(delta):
	if ai_level >= 2:
		direction_change_timer += delta
		if direction_change_timer >= direction_change_interval:
			direction_change_timer = 0.0
			if randf() > 0.5:
				movement_direction *= -1

func shoot_sniper():
	if health <= 0:
		return
	
	# Shoots ONE powerful bullet straight up
	var bullet_scene = preload("res://scenes/sniper_bullet.tscn")
	var bullet = bullet_scene.instantiate()
	bullet.position = global_position
	bullet.set_direction(Vector2.UP)
	get_tree().root.add_child(bullet)

func take_damage(amount: int):
	health -= amount
	spawn_hit_explosion()
	
	modulate = Color.BLUE_VIOLET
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
	if shoot_timer:
		shoot_timer.stop()
	if explosion_scene:
		var explosion = explosion_scene.instantiate()
		explosion.global_position = global_position
		get_tree().root.add_child(explosion)
	
	ScoreManager.add_points(250)
	queue_free()

func _on_area_entered(area):
	if area.is_in_group("invader_bullet"):
		var damage_amount = area.get("damage") if area.get("damage") != null else 1
		take_damage(damage_amount)
		area.queue_free()
