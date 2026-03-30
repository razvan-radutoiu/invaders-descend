extends CanvasLayer

signal transition_finished

var sprite: AnimatedSprite2D
var is_transitioning := false
var movement_sound: AudioStreamPlayer2D  # NEW: Reference to sound

func _ready():
	layer = 100  # Render on top of everything

func start_invader_transition(from_pos: Vector2, animated_sprite: AnimatedSprite2D):
	is_transitioning = true
	
	# Clone the sprite with all properties
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = animated_sprite.sprite_frames
	sprite.animation = animated_sprite.animation
	sprite.frame = animated_sprite.frame
	sprite.speed_scale = animated_sprite.speed_scale
	sprite.scale = animated_sprite.scale
	sprite.rotation = animated_sprite.rotation
	sprite.global_position = from_pos
	sprite.play("default")
	
	add_child(sprite)
	
	# NEW: Create and play movement sound
	movement_sound = AudioStreamPlayer2D.new()
	movement_sound.stream = preload("res://assets/sounds/movement2.ogg")  # Adjust path to your sound file
	movement_sound.volume_db = -27  # Adjust volume as needed
	movement_sound.pitch_scale = 1.5
	add_child(movement_sound)
	movement_sound.play(0.3)

func complete_transition(to_pos: Vector2, duration: float = 0.8):
	if not sprite or not is_transitioning:
		return
	
	var start_pos = sprite.global_position
	var initial_scale = sprite.scale
	
	# Phase 1: Drift far left (looking around) - maintain scale
	var look_duration = 5.0
	var look_left_pos = start_pos + Vector2(-1337, randf_range(-15, 15))
	
	var look_tween = create_tween()
	look_tween.set_ease(Tween.EASE_IN_OUT)
	look_tween.set_trans(Tween.TRANS_SINE)
	look_tween.set_parallel(true)
	
	look_tween.tween_property(sprite, "global_position", look_left_pos, look_duration)
	look_tween.tween_property(sprite, "rotation", sprite.rotation - 0.7, look_duration)
	
	await look_tween.finished
	
	# Brief pause
	await get_tree().create_timer(0.4).timeout
	
	# Phase 2: Move back right a bit, not too fast (repositioning)
	var reposition_duration = 1.8
	var reposition_pos = look_left_pos + Vector2(80, 50)
	
	var reposition_tween = create_tween()
	reposition_tween.set_ease(Tween.EASE_OUT)
	reposition_tween.set_trans(Tween.TRANS_SINE)
	reposition_tween.set_parallel(true)
	
	reposition_tween.tween_property(sprite, "global_position", reposition_pos, reposition_duration)
	reposition_tween.tween_property(sprite, "rotation", sprite.rotation + 0.2, reposition_duration)
	
	await get_tree().create_timer(0.9).timeout
	await reposition_tween.finished
	
	# Phase 3: Scale down while moving into position
	var final_tween = create_tween()
	final_tween.set_ease(Tween.EASE_IN)
	final_tween.set_trans(Tween.TRANS_CUBIC)
	final_tween.set_parallel(true)
	
	final_tween.tween_property(sprite, "global_position", to_pos, duration)
	final_tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), duration)
	final_tween.tween_property(sprite, "rotation", 4, duration)
	
	await final_tween.finished
	
	# NEW: Clean up sound
	if movement_sound:
		movement_sound.stop()
		movement_sound.queue_free()
		movement_sound = null
	
	if sprite:
		sprite.queue_free()
		sprite = null
	
	is_transitioning = false
	emit_signal("transition_finished")

func cancel_transition():
	# NEW: Clean up sound on cancel
	if movement_sound:
		movement_sound.stop()
		movement_sound.queue_free()
		movement_sound = null
	
	if sprite:
		sprite.queue_free()
		sprite = null
	
	is_transitioning = false
