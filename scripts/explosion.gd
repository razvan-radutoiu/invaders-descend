extends Node2D

@onready var explosion_sound: AudioStreamPlayer2D = $AudioStreamPlayer2D
@export var particle_color: Color = Color.ORANGE

func _ready():
	# Create particles
	create_particles()
	
	# Create flash effect
	create_flash()
	
	# Play sound
	play_sound()
	
	# Auto-cleanup after animation
	await get_tree().create_timer(1.0).timeout
	queue_free()

func create_particles():
	var particles = GPUParticles2D.new()
	add_child(particles)
	
	particles.amount = 20
	particles.lifetime = 0.5
	particles.one_shot = true
	particles.explosiveness = 1.0
	
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, 0, 0)
	material.spread = 180
	material.initial_velocity_min = 100
	material.initial_velocity_max = 200
	material.gravity = Vector3(0, 300, 0)
	material.scale_min = 2.0
	material.scale_max = 6.0
	material.color = particle_color
	
	particles.process_material = material
	particles.emitting = true

func create_flash():
	# Create a flash sprite
	var flash = Sprite2D.new()
	add_child(flash)
	
	# Create a simple circle texture
	var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	
	# Draw a circle
	for x in range(32):
		for y in range(32):
			var dist = Vector2(x - 16, y - 16).length()
			if dist < 16:
				var alpha = 1.0 - (dist / 16.0)
				img.set_pixel(x, y, Color(1, 0.8, 0.3, alpha))
	
	flash.texture = ImageTexture.create_from_image(img)
	flash.modulate = Color(1, 1, 1, 1)
	
	# Animate the flash
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "scale", Vector2(2, 2), 0.3)
	tween.tween_property(flash, "modulate:a", 0.0, 0.3)

func play_sound():
	explosion_sound.play()
