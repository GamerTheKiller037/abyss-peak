# unlock_habilidades.gd

extends Node

@export var id_unlock: int = 0
@export var area: Area2D

func _ready() -> void:
	area.body_entered.connect(unlock_habilidad)
	
func unlock_habilidad(_body):
	match id_unlock:
		0:
			InGameData.dash_unlock = true
		1:
			InGameData.pegarse_pared_unlock = true
		2:
			InGameData.double_jump_unlock = true
