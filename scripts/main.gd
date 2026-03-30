extends Node2D

@onready var music_player: AudioStreamPlayer2D = $MusicPlayer
@onready var tutorial_overlay: Control = $TutorialOverlay

var stage_width: int = 1920
var stage_height: int = 1080
var stage_bounds: Rect2

var game_manager: Node
var current_defense: Area2D = null  # Keep for compatibility
var all_defenders: Array = []  # NEW: Track all defenders
var total_max_health: int = 0  # NEW: Combined max health
var game_started := false

# NEW: Store the initial music volume
var initial_music_volume: float = 0

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	
	# NEW: Save the initial volume from inspector
	if music_player:
		initial_music_volume = music_player.volume_db
	
	# Get actual viewport size instead of hardcoded
	var viewport_size = get_viewport().get_visible_rect().size
	stage_width = int(viewport_size.x)
	stage_height = int(viewport_size.y)
	stage_bounds = Rect2(0, 0, stage_width, stage_height)
	
	setup_camera()
	setup_formation()
	setup_game_manager()
	$GameOverScreen.process_mode = Node.PROCESS_MODE_ALWAYS
	
	if TransitionManager:
		TransitionManager.transition_finished.connect(_on_transition_finished)

	if TransitionManager.is_transitioning:
		await handle_invader_transition()
	else:
		start_game()
	
	if music_player and music_player.stream:
		music_player.play()
		
func _on_transition_finished():
	start_game()

	if tutorial_overlay:
		tutorial_overlay.show_tutorial()
	
	# Show crosshair when gameplay starts
	if $Crosshair:
		$Crosshair.show_crosshair()

func handle_invader_transition():
	await get_tree().process_frame
	var target_pos = $Formation.global_position
	await TransitionManager.complete_transition(target_pos, 0.8)
	start_game()

func start_game():
	game_started = true
	game_manager.start_stage(1)
	
	# Show crosshair when gameplay starts
	if $Crosshair:
		$Crosshair.show_crosshair()

func _process(delta):
	if not game_started:
		return
		
	game_manager.check_win_lose_conditions()
	update_hud()

func setup_camera():
	var camera = Camera2D.new()
	camera.name = "Camera"
	
	var viewport_size = get_viewport().get_visible_rect().size
	camera.position = viewport_size / 2
	camera.zoom = Vector2.ONE
	
	add_child(camera)
	camera.enabled = true

func setup_formation():
	$Formation.position = Vector2(stage_width / 2, 150)
	$Formation.stage_bounds = stage_bounds

func setup_game_manager():
	game_manager = GameManager
	game_manager.initialize(self, $Formation, $EnemyHealth, $ShopScreen)
	game_manager.stage_started.connect(_on_stage_started)
	game_manager.stage_won.connect(_on_stage_won)
	game_manager.game_lost.connect(_on_game_lost)
	$ShopScreen.next_round_requested.connect(_on_next_round_requested)

func _on_stage_started(stage_num: int):
	print("Starting stage: ", stage_num)
	
	# Clear existing defenses
	clear_defenses()
	
	# Spawn invaders for this stage
	game_manager.spawn_invaders_for_stage()
	
	# Get stage config and spawn defenses
	var config = game_manager.get_stage_config(stage_num)
	
	# NEW: Reset defender tracking
	all_defenders.clear()
	total_max_health = 0
	
	# Spawn defenders based on the config
	for i in range(config.positions.size()):
		var pos = config.positions[i]
		var defense_type = config.defense_types[i] if config.has("defense_types") else "basic"
		spawn_defense(pos, config, defense_type)
	
	# NEW: Set health bar to combined max health
	$EnemyHealth.set_defense_max_health(total_max_health)
	update_hud()  # Initial update

func _on_stage_won():
	clear_defense_bullets()

	$VictoryScreen.show_victory()
	await get_tree().create_timer(2.0).timeout
	$VictoryScreen.visible = false

	fade_music(-80.0, 0.8)

	$ShopScreen.show_shop()

func _on_game_lost():
	clear_defense_bullets()
	$GameOverScreen.show_game_over()
	
func clear_defense_bullets():
	for bullet in get_tree().get_nodes_in_group("defense_bullet"):
		if is_instance_valid(bullet):
			bullet.queue_free()

func clear_defenses():
	for child in get_children():
		if child is Area2D and child.has_method("take_damage"):
			child.queue_free()
	all_defenders.clear()
	total_max_health = 0

func spawn_defense(pos: Vector2, config: Dictionary, defense_type: String = "basic"):
	var defense_scene: PackedScene
	
	match defense_type:
		"boss":
			defense_scene = preload("res://scenes/boss_defender.tscn")
		"sniper":
			defense_scene = preload("res://scenes/sniper_defender.tscn")
		"triple":
			defense_scene = preload("res://scenes/triple_defender.tscn")
		"basic":
			defense_scene = preload("res://scenes/defense.tscn")
		_:
			defense_scene = preload("res://scenes/triple_defender.tscn")
	
	var defense = defense_scene.instantiate()
	defense.position = pos
	defense.movement_speed = config.speed
	defense.patrol_range = config.range
	defense.shoot_cooldown = config.shoot_cooldown
	defense.ai_level = config.ai_level
	defense.stage_bounds = stage_bounds
	
	# Set boss type BEFORE adding to tree (so _ready can use it)
	if config.get("is_boss", false):
		defense.is_boss = true
		if config.has("boss_type"):
			defense.boss_type = config.boss_type
	
	# Set health after boss type is set
	defense.health = config.health
	defense.max_health = config.health
	
	add_child(defense)
	
	# NEW: Track this defender
	all_defenders.append(defense)
	total_max_health += config.health
	
	# Keep current_defense for backwards compatibility
	current_defense = defense
	
	# NEW: Connect to defender's death/damage to update health bar
	defense.tree_exiting.connect(_on_defender_removed.bind(defense))

# NEW: Handle when a defender is removed
func _on_defender_removed(defender):
	if defender in all_defenders:
		all_defenders.erase(defender)

# MODIFIED: Update health bar to show combined health of all defenders
func update_hud():
	var current_health = 0
	
	# Sum up health of all living defenders
	for defender in all_defenders:
		if is_instance_valid(defender):
			current_health += defender.health
	
	$EnemyHealth.update_defense_health(current_health, total_max_health)
		
func _on_next_round_requested():
	music_player.stream_paused = false
	# MODIFIED: Fade back to initial volume instead of 0 dB
	fade_music(initial_music_volume, 0.8)
	
func fade_music(to_db: float, time: float = 0.5):
	var tween = create_tween()
	tween.tween_property(music_player, "volume_db", to_db, time)
