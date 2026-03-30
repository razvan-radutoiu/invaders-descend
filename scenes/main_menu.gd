extends Node2D

@onready var play_button = $VBoxContainer/MarginContainer/VBoxContainer/PlayButton
@onready var quit_button = $VBoxContainer/MarginContainer/VBoxContainer/QuitButton
@onready var title_label = %TitleLabel
@onready var animated_sprite = $Sprite2D
#@onready var sound = %Movement

@onready var high_scores_button = $VBoxContainer/MarginContainer/VBoxContainer/HighScoreButton
@onready var high_score_screen = $HighScoreScreen

@onready var audioBtn = $HoverSound

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if high_scores_button:
		high_scores_button.pressed.connect(_on_high_score_button_pressed)
		
	if high_score_screen:
		high_score_screen.visible = false
		
	#if high_score_screen:
		#high_score_screen.back_pressed.connect(show_main_menu)
	
	if animated_sprite:
		animated_sprite.play("default")
		animated_sprite.speed_scale = 0.5
		#sound.play()
		
	
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
func _on_play_pressed():
	# Start the transition with the sprite's current position
	var sprite_global_pos = animated_sprite.global_position
	
	# Fade out UI but keep sprite visible
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(play_button, "modulate:a", 0.0, 0.3)
	tween.tween_property(quit_button, "modulate:a", 0.0, 0.3)
	tween.tween_property(title_label, "modulate:a", 0.0, 0.3)
	tween.tween_property(high_scores_button, "modulate:a", 0.0, 0.3)
	
	await tween.finished
	
	# Hide the original sprite and start transition
	animated_sprite.visible = false
	TransitionManager.start_invader_transition(sprite_global_pos, animated_sprite)
	
	# Change scene
	GameManager.reset_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_quit_pressed():
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	get_tree().quit()


func _on_play_button_mouse_entered() -> void:
	audioBtn.play(0.0)


func _on_quit_button_mouse_entered() -> void:
	audioBtn.play(0.0)

func _on_high_score_button_mouse_entered() -> void:
	audioBtn.play(0.0)


func _on_high_score_button_pressed() -> void:
	if high_score_screen:
		high_score_screen.show_high_scores()
		# Hide main menu buttons
		hide_main_menu()
		
func hide_main_menu():
	# Hide your menu buttons
	$VBoxContainer/MarginContainer/VBoxContainer/PlayButton.visible = false
	$VBoxContainer/MarginContainer/VBoxContainer/HighScoreButton.visible = false
	$VBoxContainer/MarginContainer/VBoxContainer/QuitButton.visible = false
	# etc.
