extends CharacterBody2D

signal died

@export var invader_type: InvaderType
@export var death_sound: AudioStream  # Assign your sound file here
var health: int = 1
var max_health: int = 1
var can_shoot := true
var shoot_cooldown := 0.5
var is_dying := false

@onready var sprite: AnimatedSprite2D = $Sprite2D
@onready var death_audio: AudioStreamPlayer2D = $DeathSound

func _ready():
	sprite.play("default")
	
	
	# Apply invader type settings if set
	if invader_type:
		apply_type_settings()
	
	# Hit detection area
	var area := Area2D.new()
	area.name = "HitArea"
	area.collision_layer = 1
	area.collision_mask = 8
	var col_shape := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32, 32)
	col_shape.shape = shape
	area.add_child(col_shape)
	add_child(area)
	area.area_entered.connect(_on_area_entered)
	
	# Setup shader material for death effect
	setup_death_shader()

func setup_death_shader():
	var shader_material = ShaderMaterial.new()
	var shader = load("res://assets/shaders/disintegrate.gdshader")
	shader_material.shader = shader
	
	var noise = NoiseTexture2D.new()
	var noise_gen = FastNoiseLite.new()
	noise_gen.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise_gen.frequency = 0.1
	noise.noise = noise_gen
	noise.width = 64
	noise.height = 64
	
	shader_material.set_shader_parameter("noise_texture", noise)
	shader_material.set_shader_parameter("dissolve_amount", 0.0)
	shader_material.set_shader_parameter("edge_thickness", 0.08)
	shader_material.set_shader_parameter("edge_color", Color(1.0, 0.6, 0.0, 1.0))
	
	sprite.material = shader_material

func setup_type(type: InvaderType):
	invader_type = type
	apply_type_settings()

func apply_type_settings():
	if not invader_type:
		return
	
	max_health = invader_type.max_health
	health = max_health
	shoot_cooldown = invader_type.shoot_cooldown

func shoot(target_direction: Vector2):
	
	if not can_shoot or is_dying:
		return
	
	var bullet = preload("res://scenes/bullet.tscn").instantiate()
	bullet.position = global_position
	bullet.set_direction(target_direction)
	bullet.add_to_group("invader_bullet")
	
	get_tree().root.add_child(bullet)
	
	can_shoot = false
	await get_tree().create_timer(shoot_cooldown).timeout
	can_shoot = true

func take_damage(amount: int):
	if is_dying:
		return
		
	health -= amount
	
	# Visual feedback - flash white
	var original_color = modulate
	modulate = Color.WHITE
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree():
		modulate = original_color
	
	if health <= 0:
		die()

func die():
	if is_dying:
		return
	
	is_dying = true
	can_shoot = false
	
	if death_audio and death_audio.stream:
		death_audio.play()
	
	# Play disintegration animation
	await play_death_animation()
	
	# Wait for sound to finish if it's still playing
	if death_audio and death_audio.playing:
		await death_audio.finished
	#await death_audio.finished
	died.emit(self)
	queue_free()

func play_death_animation():
	var duration = 0.6
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Animate the dissolve effect
	tween.tween_method(
		func(value): sprite.material.set_shader_parameter("dissolve_amount", value),
		0.0,
		1.0,
		duration
	)
	
	# Optional: Add slight upward drift and fade
	tween.tween_property(self, "position:y", position.y - 20, duration)
	tween.tween_property(self, "modulate:a", 0.0, duration * 0.5).set_delay(duration * 0.5)
	
	await tween.finished

func _on_area_entered(area):
	if area.is_in_group("defense_bullet"):
		take_damage(1)
