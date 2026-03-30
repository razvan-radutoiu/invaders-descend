extends Control

signal back_pressed

@export var custom_font: Font

@onready var scores_container = $Panel/ScrollContainer/VBoxContainer
@onready var back_button = $Panel/BackButton
@onready var clear_button = $Panel/ClearButton

func _ready():
	visible = false
	
	if back_button:
		back_button.pressed.connect(_on_back_pressed)
	
	if clear_button:
		clear_button.pressed.connect(_on_clear_pressed)
	
	HighScoreManager.high_scores_updated.connect(_on_high_scores_updated)

func show_high_scores():
	visible = true
	refresh_scores()

func hide_high_scores():
	visible = false

func refresh_scores():
	if not scores_container:
		return
	
	for child in scores_container.get_children():
		child.queue_free()
	
	var high_scores = HighScoreManager.get_high_scores()
	
	if high_scores.is_empty():
		var no_scores_label = Label.new()
		no_scores_label.text = "No high scores yet! Play a game to set a record!"
		no_scores_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_scores_label.add_theme_font_size_override("font_size", 24)
		apply_custom_font(no_scores_label)
		scores_container.add_child(no_scores_label)
		return
	
	var header = create_score_entry("Rank", "Name", "Score", "Stage", "Date", true)
	scores_container.add_child(header)
	
	var separator = HSeparator.new()
	separator.custom_minimum_size = Vector2(0, 10)
	scores_container.add_child(separator)
	
	for i in range(high_scores.size()):
		var entry = high_scores[i]
		
		var score_entry = create_score_entry(
			str(i + 1),
			entry.get("name", "Unknown"),
			str(entry.get("score", 0)),
			str(entry.get("stage", 1)),
			format_date(entry.get("date", "")),
			false
		)
		
		if i < 3:
			score_entry.modulate = (
				Color.GOLD if i == 0
				else Color.SILVER if i == 1
				else Color(0.8, 0.5, 0.2)
			)
		
		scores_container.add_child(score_entry)

func create_score_entry(rank: String, name: String, score: String, stage: String, date: String, is_header: bool) -> HBoxContainer:
	var container = HBoxContainer.new()
	container.custom_minimum_size = Vector2(0, 40)
	
	container.add_child(create_label(rank, 80, is_header))
	container.add_child(create_label(name, 200, is_header))
	container.add_child(create_label(score, 150, is_header))
	container.add_child(create_label(stage, 100, is_header))
	container.add_child(create_label(date, 250, is_header))
	
	return container

func create_label(text: String, min_width: float, is_header: bool) -> Label:
	var label = Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(min_width, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	label.add_theme_font_size_override(
		"font_size",
		20 if is_header else 18
	)
	
	if is_header:
		label.add_theme_color_override("font_color", Color.YELLOW)
	
	apply_custom_font(label)
	return label

func apply_custom_font(label: Label):
	if custom_font:
		label.add_theme_font_override("font", custom_font)

func format_date(date_str: String) -> String:
	if date_str.is_empty():
		return "Unknown"
	return date_str.split("T")[0]

func _on_high_scores_updated():
	if visible:
		refresh_scores()

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	back_pressed.emit()

func _on_clear_pressed():
	var dialog = ConfirmationDialog.new()
	dialog.title = "Clear High Scores"
	dialog.dialog_text = "Are you sure?\n This cannot be undone."
	
	dialog.confirmed.connect(func():
		HighScoreManager.clear_high_scores()
		dialog.queue_free()
	)
	
	dialog.canceled.connect(func():
		dialog.queue_free()
	)
	
	add_child(dialog)
	dialog.popup_centered()
