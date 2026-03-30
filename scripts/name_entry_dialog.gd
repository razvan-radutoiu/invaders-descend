extends Control

signal name_submitted(player_name: String)

@onready var name_input = %NameInput
@onready var submit_button = %SubmitButton
@onready var skip_button = %SkipButton
@onready var message_label = %MessageLabel

var final_score: int = 0
var final_stage: int = 1

func _ready():
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if submit_button:
		submit_button.pressed.connect(_on_submit_pressed)
	
	if skip_button:
		skip_button.pressed.connect(_on_skip_pressed)
	
	if name_input:
		name_input.text_submitted.connect(_on_text_submitted)

func show_dialog(score: int, stage: int):
	final_score = score
	final_stage = stage
	visible = true
	
	if message_label:
		message_label.text = "New High Score!\nScore: %d \n Stage Reached: %d\n\nEnter your name:" % [score, stage]
	
	if name_input:
		name_input.text = ""
		name_input.grab_focus()
	
	get_tree().paused = true

func hide_dialog():
	visible = false
	get_tree().paused = false

func _on_submit_pressed():
	submit_name()

func _on_skip_pressed():
	submit_name()

func _on_text_submitted(_text: String):
	submit_name()

func submit_name():
	var player_name = "Anonymous"
	
	if name_input and not name_input.text.strip_edges().is_empty():
		player_name = name_input.text.strip_edges()
		# Limit name length
		if player_name.length() > 20:
			player_name = player_name.substr(0, 20)
	
	#print("=== SUBMITTING HIGH SCORE ===")
	#print("Name: ", player_name)
	#print("Score: ", final_score)
	#print("Stage: ", final_stage)
	
	# Add to high scores
	var rank = HighScoreManager.add_score(player_name, final_score, final_stage)
	#print("High score added! Rank: ", rank)
	
	# Verify it was saved
	var all_scores = HighScoreManager.get_high_scores()
	#print("Total high scores after adding: ", all_scores.size())
	
	name_submitted.emit(player_name)
	hide_dialog()
