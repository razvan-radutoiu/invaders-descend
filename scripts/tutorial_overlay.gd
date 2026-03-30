extends Control

@onready var label: Label = $Panel/VBoxContainer/TutorialLabel

var has_moved := false
var has_shot := false
var tutorial_complete := false

func _ready():
	#layer = 200  # Render on top of everything
	visible = false
	
	# Create label if it doesn't exist
	if not label:
		label = Label.new()
		add_child(label)
	
	# Setup label
	label.anchor_left = 0.5
	label.anchor_right = 0.5
	label.anchor_top = 0.3
	label.anchor_bottom = 0.3
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BOTH
	label.size = Vector2(600, 200)
	label.position = Vector2(-300, -100)
	
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func show_tutorial():
	visible = true


func _process(_delta):
	if tutorial_complete or not visible:
		return
	
	# Check for movement input
	if not has_moved:
		if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W) or \
		   Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S) or \
		   Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A) or \
		   Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
			has_moved = true


	
	# Check for shooting input
	if not has_shot:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			has_shot = true

	
	# Hide tutorial when both actions completed
	if has_moved and has_shot:
		complete_tutorial()


func complete_tutorial():
	tutorial_complete = true
	print("Tutorial complete!")
	
	# Fade out animation
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 0.8)
	await tween.finished
	
	queue_free()
