extends Node

signal stage_changed(new_stage: int)

var current_stage: int = 1

func set_stage(stage: int):
	current_stage = stage
	stage_changed.emit(current_stage)

func reset_stage():
	current_stage = 1
	stage_changed.emit(current_stage)
