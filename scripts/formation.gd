extends Node2D

@export var movement_speed: float = 275
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D

const MAX_COLUMNS_WIDE: int = 7  # CHANGED: Max columns for WIDE formation
const MAX_COLUMNS_LONG: int = 2   # NEW: Max columns for LONG formation
const SPACING_X: float = 80.0
const SPACING_Y: float = 80.0

var stage_bounds: Rect2
var margin: float = 32.0

# NEW: Formation style tracking
enum FormationStyle { WIDE, LONG }
var current_formation: FormationStyle = FormationStyle.WIDE
var is_transitioning := false

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _process(delta):
	# Don't process movement/shooting until game actually starts
	if not get_parent().game_started:
		return
	
	# NEW: Handle formation swap input
	handle_formation_swap()
	
	handle_movement(delta)
	handle_shooting()

# NEW: Formation swap function
func handle_formation_swap():
	if is_transitioning:
		return
	
	if Input.is_action_just_pressed("ui_focus_prev") or Input.is_key_pressed(KEY_Q):  # Q key
		swap_formation()
	elif Input.is_action_just_pressed("ui_focus_next") or Input.is_key_pressed(KEY_E):  # E key
		swap_formation()

# NEW: Swap between WIDE and LONG formations
func swap_formation():
	if is_transitioning:
		return
	
	is_transitioning = true
	
	# Toggle formation style
	if current_formation == FormationStyle.WIDE:
		current_formation = FormationStyle.LONG
	else:
		current_formation = FormationStyle.WIDE
	
	# Reorganize with new style
	reorganize_formation()
	
	# Brief cooldown to prevent spam
	await get_tree().create_timer(0.35).timeout
	is_transitioning = false

func handle_movement(delta):
	var direction = Vector2.ZERO
	
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		direction.y -= 1
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		direction.y += 1
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		direction.x -= 1
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		direction.x += 1
	
	direction = direction.normalized()
	position += direction * movement_speed * delta
	
	# Define the lower boundary
	var lower_boundary = 600
	
	# Calculate the furthest invader positions
	var leftmost_invader_x = INF
	var rightmost_invader_x = -INF
	
	for child in get_children():
		if child is CharacterBody2D:
			var invader_global_x = child.global_position.x
			leftmost_invader_x = min(leftmost_invader_x, invader_global_x)
			rightmost_invader_x = max(rightmost_invader_x, invader_global_x)
	
	# Apply bounds based on furthest invaders
	if stage_bounds != Rect2():
		# Calculate how much we need to adjust to keep invaders on screen
		if leftmost_invader_x < margin:
			position.x += margin - leftmost_invader_x
		if rightmost_invader_x > stage_bounds.size.x - margin:
			position.x -= rightmost_invader_x - (stage_bounds.size.x - margin)
		
		# Clamp Y position
		position.y = clamp(position.y, margin, min(stage_bounds.size.y - margin, lower_boundary))
	else:
		# If no stage_bounds set, just limit Y
		position.y = min(position.y, lower_boundary)

func handle_shooting():
	var mouse_pos = get_global_mouse_position()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		for child in get_children():
			if child is CharacterBody2D:
				var shoot_direction = (mouse_pos - child.global_position).normalized()
				child.shoot(shoot_direction)

func spawn_invader(offset: Vector2, invader_scene_path: String = "res://scenes/invader.tscn", invader_type: InvaderType = null):
	var invader = load(invader_scene_path).instantiate()
	invader.position = offset
	
	# Set type if provided
	if invader_type:
		invader.setup_type(invader_type)
	
	add_child(invader)
	
	# Start formation sound if this is the first invader
	if not sound.playing:
		sound.play(0.3)
	
	# Stop sound when invader dies
	invader.tree_exited.connect(_on_invader_removed)
	
	return invader

func _on_invader_removed():
	if not has_invaders():
		sound.stop()
		
func has_invaders() -> bool:
	for child in get_children():
		if child is CharacterBody2D:
			return true
	return false

func add_invader_to_existing_formation(_index: int):
	# Add a new invader to the formation dynamically
	var spacing = 80
	var current_count = get_invader_count()
	
	# Recalculate positions for all invaders
	var total_width = current_count * spacing
	var start_x = -total_width / 2
	
	# Reposition existing invaders
	var invader_index = 0
	for child in get_children():
		if child is CharacterBody2D:
			child.position.x = start_x + (invader_index * spacing)
			invader_index += 1
	
	# Add new invader at the end
	var new_offset = Vector2(start_x + (current_count * spacing), 0)
	spawn_invader(new_offset)

func get_invader_count() -> int:
	var count = 0
	for child in get_children():
		if child is CharacterBody2D:
			count += 1
	return count

# MODIFIED: Calculate grid position based on formation style
func calculate_grid_position(index: int, total_count: int) -> Vector2:
	var max_cols: int
	var spacing_x: float
	var spacing_y: float
	
	if current_formation == FormationStyle.LONG:
		# LONG formation: fewer columns (2), more rows, closer horizontal spacing
		max_cols = MAX_COLUMNS_LONG
		spacing_x = SPACING_X * 0.7  # Tighter horizontal spacing
		spacing_y = SPACING_Y
	else:
		# WIDE formation: many columns (up to 10), fewer rows
		max_cols = MAX_COLUMNS_WIDE
		spacing_x = SPACING_X
		spacing_y = SPACING_Y
	
	var row = index / max_cols
	var col = index % max_cols
	
	# Calculate how many invaders are in this row
	var remaining = total_count - (row * max_cols)
	var cols_in_row = min(max_cols, remaining)
	
	# Center the row
	var row_width = (cols_in_row - 1) * spacing_x
	var start_x = -row_width / 2.0
	
	# Use negative Y to place rows ABOVE
	return Vector2(start_x + (col * spacing_x), -row * spacing_y)

func reorganize_formation():
	var invaders = []
	for child in get_children():
		if child is CharacterBody2D:
			invaders.append(child)
	
	for i in range(invaders.size()):
		var target_pos = calculate_grid_position(i, invaders.size())
		# Smoothly tween to new position
		var tween = create_tween()
		tween.tween_property(invaders[i], "position", target_pos, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func add_invader_to_formation(invader_scene: String, invader_type: InvaderType):
	# First, get current invader positions and preserve them
	var existing_invaders = []
	for child in get_children():
		if child is CharacterBody2D:
			existing_invaders.append({
				"node": child,
				"current_pos": child.position
			})
	
	var current_count = existing_invaders.size()
	
	# Calculate position for new invader based on current count
	var new_position = calculate_grid_position(current_count, current_count + 1)
	var invader = spawn_invader(new_position, invader_scene, invader_type)
	
	# Now recalculate ALL positions and tween smoothly
	existing_invaders.append({
		"node": invader,
		"current_pos": new_position
	})
	
	for i in range(existing_invaders.size()):
		var target_pos = calculate_grid_position(i, existing_invaders.size())
		var inv = existing_invaders[i]["node"]
		
		# Only tween if position actually changed
		if inv.position.distance_to(target_pos) > 0.1:
			var tween = create_tween()
			tween.tween_property(inv, "position", target_pos, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	return invader
