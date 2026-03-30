extends Control

@onready var stage_label: Label = $StageAmount

func _ready():
	stage_label.text = str(StageManager.current_stage)
	StageManager.stage_changed.connect(_on_stage_changed)

func _on_stage_changed(new_stage: int):
	stage_label.text = str(new_stage)
