extends Area2D

@export var health: int = 300
@export var max_health: int = 300
@export var shoot_cooldown: float = 0.3
@export var movement_speed: float = 50.0
@export var patrol_range: float = 900
@export var ai_level: int = 3
@export var explosion_scene: PackedScene
@export var is_boss: bool = true

# NEW: Boss type system
enum BossType { BOSS_1, BOSS_2, BOSS_3 }
@export var boss_type: BossType = BossType.BOSS_1

# Movement
var starting_position: Vector2
var movement_direction: int = 1
var half_width: float = 24.0
var stage_bounds: Rect2

# AI timers
var direction_change_timer: float = 0.0
var direction_change_interval: float = 3.0

# Shooting timer
@onready var shoot_timer: Timer = Timer.new()
@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	collision_layer = 4
	collision_mask = 2
	
	# Add and configure shooting timer
	add_child(shoot_timer)
	shoot_timer.wait_time = shoot_cooldown
	shoot_timer.one_shot = false
	shoot_timer.timeout.connect(shoot_pattern)
	shoot_timer.start()
	
	await get_tree().process_frame
	starting_position = global_position
	configure_ai()
	area_entered.connect(_on_area_entered)
	
	# Apply boss type settings AFTER sprite is ready
	apply_boss_type_settings()

# NEW: Separate visual application from stat application
func apply_boss_visuals():
	match boss_type:
		BossType.BOSS_1:
			modulate = Color(1.0, 0.3, 0.3)  # Red
		BossType.BOSS_2:
			modulate = Color(0.8, 0.2, 1.0)  # Purple
		BossType.BOSS_3:
			modulate = Color(1.0, 0.5, 0.0)  # Orange

# MODIFIED: Only set movement and shooting stats, NOT health
func apply_boss_type_settings():
	print("Applying boss type settings for type: ", boss_type)
	print("Sprite exists: ", sprite != null)
	
	match boss_type:
		BossType.BOSS_1:
			modulate = Color(1.0, 0.3, 0.3)
			movement_speed = 175
			# Boss 1 uses default sprite
			print("Boss 1 - using default sprite")
			
		BossType.BOSS_2:
			modulate = Color(0.8, 0.2, 1.0)
			movement_speed = 135
			if sprite:
				var texture_path = "res://assets/boss2_sprite.png"
				if ResourceLoader.exists(texture_path):
					sprite.texture = load(texture_path)
					print("Boss 2 - loaded texture: ", texture_path)
				else:
					print("Boss 2 - texture not found: ", texture_path)
			
		BossType.BOSS_3:
			modulate = Color(1.0, 0.5, 0.0)
			movement_speed = 140
			if sprite:
				var texture_path = "res://assets/boss3_sprite.png"
				if ResourceLoader.exists(texture_path):
					sprite.texture = load(texture_path)
					print("Boss 3 - loaded texture: ", texture_path)
				else:
					print("Boss 3 - texture not found: ", texture_path)
	
	# Update shoot timer
	if shoot_timer:
		shoot_timer.wait_time = shoot_cooldown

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
		1:
			direction_change_interval = 999
		2:
			direction_change_interval = 30
		3:
			direction_change_interval = 5
		_:
			direction_change_interval = 999

func handle_ai_behavior(delta):
	if ai_level >= 2:
		direction_change_timer += delta
		if direction_change_timer >= direction_change_interval:
			direction_change_timer = 0.0
			if randf() > 0.5:
				movement_direction *= -1

func shoot_pattern():
	if health <= 0:
		return
	
	if shoot_timer:
		shoot_timer.wait_time = shoot_cooldown
	
	var bullet_scene = preload("res://scenes/defense_bullet.tscn")
	
	# Different shooting patterns based on boss type
	match boss_type:
		BossType.BOSS_1:
			shoot_boss_1_pattern(bullet_scene)
		BossType.BOSS_2:
			shoot_boss_2_pattern(bullet_scene)
		BossType.BOSS_3:
			shoot_boss_3_pattern(bullet_scene)

# Boss 1: 5-bullet spread (original)
func shoot_boss_1_pattern(bullet_scene: PackedScene):
	var bullet_data = [
		{"offset": Vector2(-180, 0), "direction": Vector2.UP},
		{"offset": Vector2(-30, 0), "direction": Vector2(-0.5, -1).normalized()},
		{"offset": Vector2(0, 0), "direction": Vector2.UP},
		{"offset": Vector2(30, 0), "direction": Vector2(0.5, -1).normalized()},
		{"offset": Vector2(180, 0), "direction": Vector2.UP}
	]
	
	for data in bullet_data:
		var bullet = bullet_scene.instantiate()
		bullet.position = global_position + data["offset"]
		bullet.set_direction(data["direction"])
		get_tree().root.add_child(bullet)

# Boss 2: Wide spread pattern (7 bullets)
func shoot_boss_2_pattern(bullet_scene: PackedScene):
	var bullet_data = [
		{"offset": Vector2(-240, 0), "direction": Vector2(-0.8, -1).normalized()},
		{"offset": Vector2(-160, 0), "direction": Vector2(-0.6, -1).normalized()},
		{"offset": Vector2(-80, 0), "direction": Vector2(-0.3, -1).normalized()},
		{"offset": Vector2(0, 0), "direction": Vector2.UP},
		{"offset": Vector2(80, 0), "direction": Vector2(0.3, -1).normalized()},
		{"offset": Vector2(160, 0), "direction": Vector2(0.6, -1).normalized()},
		{"offset": Vector2(240, 0), "direction": Vector2(0.8, -1).normalized()}
	]
	
	for data in bullet_data:
		var bullet = bullet_scene.instantiate()
		bullet.position = global_position + data["offset"]
		bullet.set_direction(data["direction"])
		get_tree().root.add_child(bullet)

# Boss 3: Spiral + Center pattern with gaps
var spiral_angle: float = 0.0
func shoot_boss_3_pattern(bullet_scene: PackedScene):
	# Fire center bullets with delays AND wider spacing
	for i in range(3):
		get_tree().create_timer(i * 0.12).timeout.connect(
			func():
				if is_inside_tree() and health > 0:
					var bullet = bullet_scene.instantiate()
					bullet.position = global_position + Vector2(i * 60 - 60, 0)  # Wider spacing
					bullet.set_direction(Vector2.UP)
					get_tree().root.add_child(bullet)
		)
	
	# Spiral pattern (6 bullets in a rotating circle)
	for i in range(6):
		var angle = spiral_angle + (i * PI / 3)
		var direction = Vector2(cos(angle), sin(angle) - 1).normalized()
		var offset = Vector2(cos(angle), sin(angle)) * 100
		
		var bullet = bullet_scene.instantiate()
		bullet.position = global_position + offset
		bullet.set_direction(direction)
		get_tree().root.add_child(bullet)
	
	spiral_angle += 0.3

func take_damage(amount: int):
	health -= amount
	spawn_hit_explosion()
	
	# Visual feedback based on boss type
	var damage_color = Color.DARK_RED
	match boss_type:
		BossType.BOSS_2:
			damage_color = Color(0.5, 0.0, 0.8)
		BossType.BOSS_3:
			damage_color = Color(0.8, 0.2, 0.0)
	
	modulate = damage_color
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree():
		apply_boss_visuals()  # Restore color only
	
	if health <= 0:
		die()

func spawn_hit_explosion():
	if explosion_scene:
		var explosion = explosion_scene.instantiate()
		explosion.global_position = global_position
		explosion.scale = Vector2(1.0, 1.0)
		get_tree().root.add_child(explosion)

func die():
	if shoot_timer:
		shoot_timer.stop()
	if explosion_scene:
		var explosion = explosion_scene.instantiate()
		explosion.global_position = global_position
		explosion.scale = Vector2(2.0, 2.0)
		get_tree().root.add_child(explosion)
	
	var points = 1000 + (int(boss_type) * 500)
	ScoreManager.add_points(points)
	queue_free()

func _on_area_entered(area):
	if area.is_in_group("invader_bullet"):
		var damage_amount = area.get("damage") if area.get("damage") != null else 1
		take_damage(damage_amount)
		area.queue_free()
