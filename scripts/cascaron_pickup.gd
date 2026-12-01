# cascaron_pickup.gd
# Escena: Area2D (cascaron_pickup.tscn). El jugador lo recoge con E; el personaje lo instancia al soltarlo.
class_name CascaronPickup
extends Area2D

@export var forma: FormaStats.Forma = FormaStats.Forma.CASCARON_1
## Opcional: Label/Sprite con la indicacion "E". Solo se ve cuando el jugador esta cerca.
@export var etiqueta: CanvasItem

## Mana que tiene guardado el cascaron. -1 = cascaron nuevo (se entrega con el mana lleno).
var esencia_guardada: float = -1.0

var _visual: Node2D
var _t: float = 0.0


func _ready() -> void:
	add_to_group("cascarones")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_mostrar_etiqueta(false)
	_crear_visual()


# Reemplaza el sprite antiguo por el cascaron procedural (el mismo que viste el jugador).
func _crear_visual() -> void:
	var viejo: Node = get_node_or_null("Sprite2D")
	if viejo != null:
		viejo.queue_free()
	_visual = TitereJugador.crear_visual_cascaron(int(forma))
	_visual.position = Vector2(9, 27)
	_visual.z_index = 4
	add_child(_visual)
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = TitereJugador.COLORES[clampi(int(forma), 0, 3)].lightened(0.3)
	luz.energy = 1.0
	luz.texture_scale = 1.6
	luz.position = Vector2(9, 8)
	add_child(luz)


func _process(delta: float) -> void:
	_t += delta
	if _visual != null:
		_visual.position.y = 26.0 + sin(_t * 2.2) * 1.0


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
