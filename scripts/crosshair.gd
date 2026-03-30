extends Node2D  # Or Sprite2D if your crosshair is a Sprite

@export var lerp_speed := 20

func _ready():
	# Hide crosshair initially until gameplay starts
	visible = false

func _process(delta):
	if not visible:
		return
		
	var target := get_global_mouse_position()
	position = position.lerp(target, lerp_speed * delta)
	process_mode = Node.PROCESS_MODE_ALWAYS

# Call this function to show the crosshair when gameplay starts
func show_crosshair():
	visible = true
