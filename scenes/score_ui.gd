extends Control

@onready var score_label: Label = $ScoreAmount

func _ready():
	score_label.text = str(ScoreManager.score)
	ScoreManager.score_changed.connect(_on_score_changed)

func _on_score_changed(new_score: int):
	score_label.text = str(new_score)
