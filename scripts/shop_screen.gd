extends Control

signal next_round_requested
signal upgrade_purchased(upgrade_type: String)

@onready var stage_clear_sound: AudioStreamPlayer2D = $StageClear
@onready var upgrade1_button = $Panel/UpgradesContainer/Upgrade1
@onready var upgrade2_button = $Panel/UpgradesContainer/Upgrade2
@onready var upgrade3_button = $Panel/UpgradesContainer/Upgrade3
@onready var upgrade4_button = $Panel/Upgrade4
@onready var upgrade5_button = $Panel/Upgrade5
@onready var upgrade6_button = $Panel/Upgrade6
@onready var next_round_button = $Panel/NextRoundBtn
@onready var info_panel = $InfoPanel
@onready var info_label = $InfoPanel/InfoLabel

# BASE prices (first purchase)
const BASE_PRICES = {
	"fire_rate": 50,
	"damage": 60,
	"speed": 50,
	"add_invader": 1,
	"add_invader2": 1,
	"add_invader3": 1,
}

# Price increase per level for upgrades
const PRICE_INCREASE_PER_LEVEL = {
	"fire_rate": 30,    # +30 per level
	"damage": 35,       # +50 per level
	"speed": 10,        # +40 per level
	"add_invader": 0,   # Always same price
	"add_invader2": 0,  # Always same price
	"add_invader3": 0   # Always same price
}

const DESCRIPTIONS = {
	"fire_rate": "Increase fire rate for all invaders\n\nReduces cooldown by 0.05 seconds per shot",
	"damage": "Increase laser damage\n\nDeals 10 more damage per shot",
	"speed": "Increase speed for invaders\n\nUpgrades speed by 20 percent",
	"add_invader": "Buy Green Invader\n\nStandard invader, your invasions' bread and butter",
	"add_invader2": "Buy Red Invader\n\nHigh health, slower fire rate",
	"add_invader3": "Buy Blue Invader\n\nFast fire rate, medium health"
}

# Current prices (calculated based on upgrade levels)
var current_prices = {}

func _ready():
	visible = false
	
	# Connect button signals
	upgrade1_button.pressed.connect(_on_upgrade1_pressed)
	upgrade2_button.pressed.connect(_on_upgrade2_pressed)
	upgrade3_button.pressed.connect(_on_upgrade3_pressed)
	upgrade4_button.pressed.connect(_on_upgrade4_pressed)
	upgrade5_button.pressed.connect(_on_upgrade5_pressed)
	upgrade6_button.pressed.connect(_on_upgrade6_pressed)
	next_round_button.pressed.connect(_on_next_round_pressed)
	
	# Connect hover signals
	upgrade1_button.mouse_entered.connect(_on_upgrade1_hover)
	upgrade2_button.mouse_entered.connect(_on_upgrade2_hover)
	upgrade3_button.mouse_entered.connect(_on_upgrade3_hover)
	upgrade4_button.mouse_entered.connect(_on_upgrade4_hover)
	upgrade5_button.mouse_entered.connect(_on_upgrade5_hover)
	upgrade6_button.mouse_entered.connect(_on_upgrade6_hover)
	
	# Connect mouse exit to hide info
	upgrade1_button.mouse_exited.connect(_on_upgrade_unhover)
	upgrade2_button.mouse_exited.connect(_on_upgrade_unhover)
	upgrade3_button.mouse_exited.connect(_on_upgrade_unhover)
	upgrade4_button.mouse_exited.connect(_on_upgrade_unhover)
	upgrade5_button.mouse_exited.connect(_on_upgrade_unhover)
	upgrade6_button.mouse_exited.connect(_on_upgrade_unhover)
	
	# Hide info panel initially
	if info_panel:
		info_panel.visible = false

# NEW: Calculate prices based on current upgrade levels
func calculate_prices():
	current_prices.clear()
	
	# Get current upgrade levels from GameManager
	var fire_rate_level = GameManager.player_fire_rate_level
	var damage_level = GameManager.player_damage_level
	var speed_level = GameManager.player_speed_level
	
	# Calculate price for each upgrade type
	current_prices["fire_rate"] = BASE_PRICES["fire_rate"] + (PRICE_INCREASE_PER_LEVEL["fire_rate"] * fire_rate_level)
	current_prices["damage"] = BASE_PRICES["damage"] + (PRICE_INCREASE_PER_LEVEL["damage"] * damage_level)
	current_prices["speed"] = BASE_PRICES["speed"] + (PRICE_INCREASE_PER_LEVEL["speed"] * speed_level)
	
	# Invader prices stay the same
	current_prices["add_invader"] = BASE_PRICES["add_invader"]
	current_prices["add_invader2"] = BASE_PRICES["add_invader2"]
	current_prices["add_invader3"] = BASE_PRICES["add_invader3"]
	
	#print("Current upgrade levels - Fire Rate: %d, Damage: %d, Speed: %d" % [fire_rate_level, damage_level, speed_level])
	#print("Current prices: %s" % [current_prices])

func show_shop():
	visible = true
	stage_clear_sound.play()
	
	# Calculate prices based on current upgrade levels
	calculate_prices()
	
	# Update button labels to show current level
	update_button_labels()
	
	# Update button states based on current coins
	update_button_affordability()
	
	# Unpause to allow UI interaction
	get_tree().paused = false

# NEW: Update button text to show current level
func update_button_labels():
	upgrade1_button.text = "Fire Rate (Lv %d)" % GameManager.player_fire_rate_level
	upgrade2_button.text = "Damage (Lv %d)" % GameManager.player_damage_level
	upgrade3_button.text = "Speed (Lv %d)" % GameManager.player_speed_level

func update_button_affordability():
	# Disable buttons if player can't afford them
	upgrade1_button.disabled = not CoinsManager.can_afford(current_prices["fire_rate"])
	upgrade2_button.disabled = not CoinsManager.can_afford(current_prices["damage"])
	upgrade3_button.disabled = not CoinsManager.can_afford(current_prices["speed"])
	upgrade4_button.disabled = not CoinsManager.can_afford(current_prices["add_invader3"])
	upgrade5_button.disabled = not CoinsManager.can_afford(current_prices["add_invader2"])
	upgrade6_button.disabled = not CoinsManager.can_afford(current_prices["add_invader"])

func hide_shop():
	visible = false
	if info_panel:
		info_panel.visible = false

# Hover functions
func _on_upgrade1_hover():
	show_info("fire_rate")

func _on_upgrade2_hover():
	show_info("damage")

func _on_upgrade3_hover():
	show_info("speed")

func _on_upgrade4_hover():
	show_info("add_invader3")

func _on_upgrade5_hover():
	show_info("add_invader2")
	
func _on_upgrade6_hover():
	show_info("add_invader")

func _on_upgrade_unhover():
	if info_panel:
		info_panel.visible = false

func show_info(upgrade_type: String):
	if not info_panel or not info_label:
		return

	var cost = current_prices.get(upgrade_type, 0)
	var description = DESCRIPTIONS.get(upgrade_type, "No description")
	
	# Add "Next level" info for stat upgrades
	var level_info = ""
	match upgrade_type:
		"fire_rate":
			var next_level = GameManager.player_fire_rate_level + 1
			level_info = "\n\nCurrent Level: %d → %d" % [GameManager.player_fire_rate_level, next_level]
		"damage":
			var next_level = GameManager.player_damage_level + 1
			level_info = "\n\nCurrent Level: %d → %d" % [GameManager.player_damage_level, next_level]
		"speed":
			var next_level = GameManager.player_speed_level + 1
			level_info = "\n\nCurrent Level: %d → %d" % [GameManager.player_speed_level, next_level]

	info_label.bbcode_text = "%s%s\n\nCost: [img=24x24]res://assets/coin.png[/img] %d" % [
		description,
		level_info,
		cost
	]

	info_panel.visible = true

# Purchase functions
func _on_upgrade1_pressed():
	if try_purchase("fire_rate"):
		update_button_labels()
		update_button_affordability()

func _on_upgrade2_pressed():
	if try_purchase("damage"):
		update_button_labels()
		update_button_affordability()

func _on_upgrade3_pressed():
	if try_purchase("speed"):
		update_button_labels()
		update_button_affordability()

func _on_upgrade4_pressed():
	if try_purchase("add_invader3"):
		update_button_affordability()

func _on_upgrade5_pressed():
	if try_purchase("add_invader2"):
		update_button_affordability()
		
func _on_upgrade6_pressed():
	if try_purchase("add_invader"):
		update_button_affordability()

func _on_next_round_pressed():
	next_round_requested.emit()

func reset_shop():
	# Recalculate prices for next shop visit (prices increase with levels)
	calculate_prices()
	update_button_labels()
	update_button_affordability()

func try_purchase(upgrade_type: String) -> bool:
	var cost = current_prices.get(upgrade_type, 0)
	if not CoinsManager.spend_coins(cost):
		print("Not enough coins! Need %d, have %d" % [cost, CoinsManager.coins])
		flash_button_red(get_button_for_upgrade(upgrade_type))
		return false
	
	print("Purchased: %s for %d coins" % [upgrade_type, cost])
	upgrade_purchased.emit(upgrade_type)
	
	# Recalculate prices immediately after purchase
	calculate_prices()
	
	return true

func get_button_for_upgrade(upgrade_type: String) -> Button:
	match upgrade_type:
		"fire_rate": return upgrade1_button
		"damage": return upgrade2_button
		"speed": return upgrade3_button
		"add_invader3": return upgrade4_button
		"add_invader2": return upgrade5_button
		"add_invader": return upgrade6_button
	return null

func flash_button_red(button: Button):
	if not button:
		return
	
	var original_color = button.modulate
	button.modulate = Color.RED
	await get_tree().create_timer(0.2).timeout
	if is_instance_valid(button):
		button.modulate = original_color
