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
var _luz: PointLight2D
var _t: float = 0.0


func _ready() -> void:
	add_to_group("cascarones")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_mostrar_etiqueta(false)
	_crear_visual()
	if etiqueta is Label:
		var l: Label = etiqueta as Label
		l.add_theme_font_size_override("font_size", 8)
		l.add_theme_constant_override("outline_size", 3)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		TextoMundo.elevar(l)   # la "E" sin filtro ASCII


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
	_luz = luz
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = TitereJugador.COLORES[clampi(int(forma), 0, 3)].lightened(0.3)
	luz.energy = 1.0
	luz.texture_scale = 1.6
	luz.position = Vector2(9, 8)
	add_child(luz)
	# Motas de esencia que suben del cascaron vacio
	var motas: CPUParticles2D = CPUParticles2D.new()
	motas.amount = 6
	motas.lifetime = 2.4
	motas.position = Vector2(9, 18)
	motas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motas.emission_rect_extents = Vector2(8, 4)
	motas.direction = Vector2(0, -1)
	motas.spread = 25.0
	motas.gravity = Vector2(0, -6)
	motas.initial_velocity_min = 3.0
	motas.initial_velocity_max = 8.0
	var g: Gradient = Gradient.new()
	var c: Color = TitereJugador.COLORES[clampi(int(forma), 0, 3)].lightened(0.4)
	g.set_color(0, Color(c, 0.0))
	g.add_point(0.3, Color(c, 0.7))
	g.set_color(1, Color(c, 0.0))
	motas.color_ramp = g
	add_child(motas)


func _process(delta: float) -> void:
	_t += delta
	if _visual != null:
		# Flota, respira y de vez en cuando se estremece (como si algo dentro quisiera despertar)
		_visual.position.y = 26.0 + sin(_t * 2.2) * 1.5
		var resp: float = sin(_t * 1.7)
		_visual.scale = Vector2(1.0 + resp * 0.03, 1.0 - resp * 0.04)
		var ciclo: float = fmod(_t + float(int(forma)) * 1.3, 4.5)
		_visual.rotation = sin(_t * 0.9) * 0.05 + (sin(ciclo * 40.0) * 0.08 * (1.0 - ciclo / 0.35) if ciclo < 0.35 else 0.0)
	if _luz != null:
		_luz.energy = 0.9 + sin(_t * 2.0) * 0.25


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
	if etiqueta != null and is_instance_valid(etiqueta):
		etiqueta.visible = mostrar
