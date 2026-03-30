extends Control

@onready var canvas_layer = $CanvasLayer
@onready var restart_button = %Retry
@onready var main_menu_button = %GiveUp
@onready var name_entry_dialog = get_node_or_null("NameEntryDialog")

func _ready():
	visible = false
	# Hide the canvas layer on start
	canvas_layer.visible = false
	
	# Ensure this node processes even when paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	canvas_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Connect buttons
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	
	# Try to find name entry dialog
	if not name_entry_dialog:
		print("WARNING: NameEntryDialog not found as direct child, searching...")
		name_entry_dialog = find_child("NameEntryDialog", true, false)
	
	# Connect name entry dialog if it exists
	if name_entry_dialog:
		#print("✓ NameEntryDialog found and connected!")
		name_entry_dialog.name_submitted.connect(_on_name_submitted)
	else:
		print("NameEntryDialog not found in scene tree!")
		#print("  Please add NameEntryDialog scene as a child of GameOverScreen")

func show_game_over():
	print("=== SHOW_GAME_OVER CALLED ===")
	visible = true
	canvas_layer.visible = true
	
	# Check if this is a high score
	var final_score = ScoreManager.score
	var final_stage = GameManager.current_stage
	
	print("Final Score: ", final_score)
	print("Final Stage: ", final_stage)
	print("Is High Score: ", HighScoreManager.is_high_score(final_score))
	print("Name Entry Dialog exists: ", name_entry_dialog != null)
	
	if HighScoreManager.is_high_score(final_score):
		# Show name entry dialog first
		if name_entry_dialog:
			print("Showing name entry dialog...")
			name_entry_dialog.show_dialog(final_score, final_stage)
			return
		else:
			print("ERROR: Cannot show name entry - dialog is null!")
			print("Adding score as Anonymous...")
			HighScoreManager.add_score("Anonymous", final_score, final_stage)
	
	# If not a high score, just pause
	print("Not a high score, just pausing game")
	get_tree().paused = true

func _on_name_submitted(_player_name: String):
	# After name is submitted, show the game over screen
	get_tree().paused = true

func _on_restart_pressed():
	# Reset the GameManager singleton BEFORE reloading
	GameManager.reset_game()
	
	# Clear invader composition
	GameManager.invader_composition.clear()
	
	get_tree().paused = false
	canvas_layer.visible = false
	
	# Reload the scene
	get_tree().reload_current_scene()

func _on_main_menu_pressed():
	get_tree().paused = false
	canvas_layer.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")  # Adjust path
