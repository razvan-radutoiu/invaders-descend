extends Node

signal high_scores_updated

const SAVE_PATH = "user://high_scores.save"
const MAX_HIGH_SCORES = 10

var high_scores: Array[Dictionary] = []

func _ready():
	load_high_scores()

func add_score(player_name: String, score: int, stage_reached: int):
	#print("HighScoreManager.add_score called:")
	#print("  Player: ", player_name)
	#print("  Score: ", score)
	#print("  Stage: ", stage_reached)
	
	var new_entry = {
		"name": player_name,
		"score": score,
		"stage": stage_reached,
		"date": Time.get_datetime_string_from_system()
	}
	
	#print("  Created entry: ", new_entry)
	
	high_scores.append(new_entry)
	#print("  High scores size before sort: ", high_scores.size())
	
	# Sort by score (highest first)
	high_scores.sort_custom(func(a, b): return a.score > b.score)
	
	# Keep only top 10
	if high_scores.size() > MAX_HIGH_SCORES:
		high_scores.resize(MAX_HIGH_SCORES)
	
	#print("  High scores size after trimming: ", high_scores.size())
	
	save_high_scores()
	high_scores_updated.emit()
	
	# Return the rank (1-based)
	for i in range(high_scores.size()):
		if high_scores[i] == new_entry:
			print("  Rank: ", i + 1)
			return i + 1
	print("  WARNING: Entry not found in high scores!")
	return -1

func get_high_scores() -> Array[Dictionary]:
	print("HighScoreManager.get_high_scores called - returning ", high_scores.size(), " scores")
	return high_scores

func is_high_score(score: int) -> bool:
	if high_scores.size() < MAX_HIGH_SCORES:
		return true
	return score > high_scores[MAX_HIGH_SCORES - 1].score

func save_high_scores():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var(high_scores)
		file.close()
		print("High scores saved successfully")
	else:
		print("Failed to save high scores")

func load_high_scores():
	if not FileAccess.file_exists(SAVE_PATH):
		print("No save file found, starting with empty high scores")
		return
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		high_scores = file.get_var()
		file.close()
		print("High scores loaded: ", high_scores.size(), " entries")
	else:
		print("Failed to load high scores")

func clear_high_scores():
	high_scores.clear()
	save_high_scores()
	high_scores_updated.emit()
