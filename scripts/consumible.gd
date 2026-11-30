# consumible.gd
# Escena: Area2D. Sirve para pociones de vida y de esencia oscura (mana).
class_name Consumible
extends Area2D

enum Tipo { VIDA, ESENCIA }

@export var tipo: Tipo = Tipo.VIDA
@export var cantidad: int = 25


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("personajes"):
		return

	match tipo:
		Tipo.VIDA:
			if InGameData.vida >= InGameData.vida_max:
				return # vida llena: no se desperdicia
			InGameData.cambiar_vida(cantidad)
		Tipo.ESENCIA:
			# El parasito no tiene mana (esencia_max = 0): tampoco gasta el consumible
			if InGameData.esencia_max <= 0.0 or InGameData.esencia >= InGameData.esencia_max:
				return
			InGameData.recuperar_esencia(float(cantidad))
			InGameData.updateUI.emit()

	Sonidos.reproducir(&"recoger", -4.0)
	queue_free()
