# cascaron_pickup.gd
# Escena: Area2D (cascaron_pickup.tscn). El jugador lo recoge con E; el personaje lo instancia al soltarlo.
class_name CascaronPickup
extends Area2D

@export var forma: FormaStats.Forma = FormaStats.Forma.CASCARON_1
## Opcional: Label/Sprite con la indicacion "E". Solo se ve cuando el jugador esta cerca.
@export var etiqueta: CanvasItem

## Mana que tiene guardado el cascaron. -1 = cascaron nuevo (se entrega con el mana lleno).
var esencia_guardada: float = -1.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_mostrar_etiqueta(false)


func _on_body_entered(body: Node2D) -> void:
	var jugador: PersonajeWorm = body as PersonajeWorm
	if jugador == null:
		return
	jugador.cascaron_cercano = self
	_mostrar_etiqueta(true)


func _on_body_exited(body: Node2D) -> void:
	var jugador: PersonajeWorm = body as PersonajeWorm
	if jugador == null:
		return
	if jugador.cascaron_cercano == self:
		jugador.cascaron_cercano = null
	_mostrar_etiqueta(false)


func _mostrar_etiqueta(mostrar: bool) -> void:
	if etiqueta != null:
		etiqueta.visible = mostrar
