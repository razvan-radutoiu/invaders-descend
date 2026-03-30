extends Node

const SPACING_Y: float = 80.0  # Match Formation's SPACING_Y

# Game state
var current_stage: int = 1
var game_over: bool = false

# Player upgrades (persistent across stages)
var player_fire_rate_level: int = 0
var player_damage_level: int = 0
var player_speed_level: int = 0
var invader_composition: Array[Dictionary] = []

# References (set by Main)
var main_scene: Node2D
var formation: Node2D
var hud: Control
var shop: Control

signal stage_started(stage_num: int)
signal stage_won
signal game_lost

func _ready():
	pass

func initialize(main: Node2D, form: Node2D, hud_ref: Control, shop_ref: Control):
	main_scene = main
	formation = form
	hud = hud_ref
	shop = shop_ref
	
	# Connect shop signals
	shop.next_round_requested.connect(_on_next_round_requested)
	shop.upgrade_purchased.connect(_on_upgrade_purchased)

func start_stage(stage_num: int):
	# Reset everything on stage 1 (new game or retry)
	if stage_num == 1:
		reset_game()
	
	current_stage = stage_num
	game_over = false
	StageManager.set_stage(stage_num)
	stage_started.emit(stage_num)

func reset_game():
	# Reset currency and score
	CoinsManager.reset_coins()
	ScoreManager.reset_score()
	
	# Reset all upgrades
	player_fire_rate_level = 0
	player_damage_level = 0
	player_speed_level = 0
	
	# Clear invader composition
	invader_composition.clear()
	
	# Reset formation speed to base
	if formation:
		formation.movement_speed = 275.0
	
	print("Game reset - all upgrades and composition cleared")

func check_win_lose_conditions():
	if game_over:
		return
	
	# Check if all invaders destroyed (LOSE)
	if formation.get_invader_count() == 0:
		lose_game()
		return
	
	# Check if all defenses destroyed (WIN)
	var defense_count = 0
	for child in main_scene.get_children():
		if child is Area2D and child.has_method("take_damage"):
			defense_count += 1
	
	if defense_count == 0:
		win_stage()

func win_stage():
	if game_over:
		return
	
	game_over = true
	var reward = 50 + (current_stage * 10)
	CoinsManager.add_coins(reward)
	stage_won.emit()

func lose_game():
	if game_over:
		return
	
	game_over = true
	
	# Check if this is a high score
	var final_score = ScoreManager.score
	var final_stage = current_stage
	
	if HighScoreManager.is_high_score(final_score):
		print("New high score achieved! Score: ", final_score, " Stage: ", final_stage)
		# Signal will be caught by main or game_over_screen to show name entry
		game_lost.emit()
	else:
		game_lost.emit()

func _on_next_round_requested():
	shop.hide_shop()
	shop.reset_shop()
	current_stage += 1
	start_stage(current_stage)

func _on_upgrade_purchased(upgrade_type: String):
	match upgrade_type:
		"fire_rate":
			player_fire_rate_level += 1
			apply_fire_rate_upgrade()
		"damage":
			player_damage_level += 1
			apply_damage_upgrade()
		"speed":
			player_speed_level += 1
			apply_speed_upgrade()
		"add_invader":
			add_invader_to_composition("res://scenes/invader.tscn", InvaderType.create_basic())
		"add_invader2":
			add_invader_to_composition("res://scenes/invader2.tscn", InvaderType.create_type2())
		"add_invader3":
			add_invader_to_composition("res://scenes/invader3.tscn", InvaderType.create_type3())

func apply_fire_rate_upgrade():
	# Apply to ALL current invaders
	for child in formation.get_children():
		if child is CharacterBody2D:
			# Use the invader's type base cooldown, not a hardcoded value
			var base_cooldown = child.invader_type.shoot_cooldown if child.invader_type else 0.5
			child.shoot_cooldown = max(0.1, base_cooldown - (player_fire_rate_level * 0.05))

func get_invader_bullet_damage() -> int:
	var dmg = 1 + player_damage_level
	#print("GameManager damage query: level=", player_damage_level, " returning=", dmg)
	return dmg

func apply_damage_upgrade():
	print("Invader damage level increased to: ", player_damage_level)

func apply_speed_upgrade():
	if not formation:
		return
	
	var base_speed := 275.0
	formation.movement_speed = base_speed * (1.0 + player_speed_level * 0.20)



func get_stage_config(stage_num: int) -> Dictionary:
	var base_health = 3
	var base_speed = 100.0
	var base_shoot_cooldown = 2.0
	var base_range = 300.0
	
	# Check if this is a boss stage and which boss
	var boss_info = get_boss_info(stage_num)
	
	if boss_info.is_boss:
		return {
			"positions": [Vector2(960, 980)],
			"speed": boss_info.speed,
			"range": base_range,
			"health": boss_info.health,
			"shoot_cooldown": boss_info.shoot_cooldown,
			"ai_level": 3,
			"defense_types": ["boss"],
			"is_boss": true,
			"boss_type": boss_info.boss_type
		}
	
	# Normal stage config...
	var health = base_health + ((stage_num - 1) * 2)
	var speed = base_speed + ((stage_num - 1) * 15.0)
	var shoot_cooldown = max(0.5, base_shoot_cooldown - ((stage_num - 1) * 0.15))
	var ai_level = min(3, 1 + ((stage_num - 1) / 2))
	
	var num_defenders = 1 + int((stage_num - 1) / 3)
	var positions = calculate_defender_positions(num_defenders)
	
	var defense_types = []
	for i in range(num_defenders):
		defense_types.append(get_defender_type_for_stage(stage_num, i, num_defenders))
	
	return {
		"positions": positions,
		"speed": speed,
		"range": base_range,
		"health": health,
		"shoot_cooldown": shoot_cooldown,
		"ai_level": ai_level,
		"defense_types": defense_types,
		"is_boss": false
	}

func get_boss_info(stage_num: int) -> Dictionary:
	if stage_num == 10:
		return {
			"is_boss": true,
			"boss_type": 0,  # BossType.BOSS_1
			"health": 300,
			"speed": 150.0,
			"shoot_cooldown": 1
		}
	elif stage_num == 20:
		return {
			"is_boss": true,
			"boss_type": 1,  # BossType.BOSS_2
			"health": 500,
			"speed": 150.0,
			"shoot_cooldown": 0.5
		}
	elif stage_num == 30:
		return {
			"is_boss": true,
			"boss_type": 2,  # BossType.BOSS_3
			"health": 750,
			"speed": 145.0,
			"shoot_cooldown": 0.6
		}
	elif stage_num % 10 == 0:
		# Any other boss stages repeat the pattern
		var boss_cycle = ((stage_num / 10) - 1) % 3
		var multiplier = int(stage_num / 30) + 1
		return {
			"is_boss": true,
			"boss_type": boss_cycle,
			"health": (300 + boss_cycle * 200) * multiplier,
			"speed": (80.0 + boss_cycle * 20.0),
			"shoot_cooldown": max(0.15, 0.3 - boss_cycle * 0.05)
		}
	
	return {"is_boss": false}

func get_defender_type_for_stage(stage_num: int, defender_index: int, total_defenders: int) -> String:
	# Stage 1-2: Only basic defenders
	if stage_num <= 2:
		return "basic"
	
	# Stage 3-4: Mix of basic and triple
	if stage_num <= 4:
		return "triple" if defender_index % 2 == 0 else "basic"
	
	# Stage 5-6: Introduce sniper (1 sniper max)
	if stage_num <= 6:
		if defender_index == 0:  # First defender is sniper
			return "sniper"
		return "triple" if defender_index % 2 == 1 else "basic"
	
	# Stage 7-9: More variety, can have multiple snipers
	if stage_num <= 9:
		var roll = randi() % 100
		if roll < 30:  # 30% chance sniper
			return "sniper"
		elif roll < 65:  # 35% chance triple
			return "triple"
		else:  # 35% chance basic
			return "basic"
	
	# Stage 10+: After first boss, high variety
	var roll = randi() % 100
	if roll < 30:
		return "sniper"
	elif roll < 60:
		return "triple"
	else:
		return "basic"

func get_random_defense_type(stage_num: int) -> String:
	var available_types = ["basic"]
	
	if stage_num >= 3:
		available_types.append("triple")
	if stage_num >= 5:
		available_types.append("fast")
	if stage_num >= 7:
		available_types.append("sniper")
	
	return available_types[randi() % available_types.size()]

func calculate_defender_positions(count: int) -> Array:
	var positions = []
	var screen_width = 1920
	var y_position = 980
	
	if count == 1:
		# Single defender in center
		positions.append(Vector2(screen_width / 2, y_position))
	else:
		# Spread defenders evenly across the screen
		var spacing = screen_width / (count + 1)
		for i in range(count):
			var x = spacing * (i + 1)
			positions.append(Vector2(x, y_position))
	
	return positions

func get_defense_type_for_stage(stage_num: int) -> String:
	# Return different defense types based on stage
	if stage_num % 10 == 0:
		return "boss"
	elif stage_num <= 3:
		return "basic"
	elif stage_num <= 6:
		return "fast"
	else:
		return "heavy"

func spawn_invaders_for_stage():
	var existing_invaders = []
	for child in formation.get_children():
		if child is CharacterBody2D:
			existing_invaders.append(child)

	# If invaders exist, just keep them where they are!
	# Don't move them at all - they're already positioned from last round
	if existing_invaders.size() > 0:
		# Just apply fire rate upgrades and return
		apply_fire_rate_upgrade()
		return

	# Only spawn new invaders if none exist (first stage only)
	if invader_composition.is_empty():
		invader_composition.append({
			"scene": "res://scenes/invader.tscn",
			"type": InvaderType.create_basic()
		})

	# Spawn new invaders at their calculated grid positions
	for i in range(invader_composition.size()):
		var entry = invader_composition[i]
		var pos = formation.calculate_grid_position(i, invader_composition.size())
		var invader = formation.spawn_invader(pos, entry.scene, entry.type)
		invader.died.connect(_on_invader_died)
		entry["instance"] = invader

	apply_fire_rate_upgrade()





func _on_invader_died(invader_node):
	# When an invader dies, we need to reorganize the formation
	# Wait a tiny bit for the death animation, then reorganize
	await get_tree().create_timer(0.1).timeout
	
	if not is_instance_valid(formation):
		return
	
	# Remove from composition
	for i in range(invader_composition.size()):
		var entry = invader_composition[i]
		if entry.has("instance") and entry["instance"] == invader_node:
			invader_composition.remove_at(i)
			break
	
	# Reorganize remaining invaders smoothly
	formation.reorganize_formation()

	
# Add these new functions:
func add_invader_to_composition(scene_path: String, type: InvaderType):
	invader_composition.append({
		"scene": scene_path,
		"type": type
	})
	# Add to formation immediately during shop
	var invader = formation.add_invader_to_formation(scene_path, type)
	invader.died.connect(_on_invader_died)
