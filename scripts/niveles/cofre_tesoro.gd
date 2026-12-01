# cofre_tesoro.gd
# Cofre de un cuarto secreto: una almeja gigante incrustada de perlas. Acercate y pulsa E para
# abrirla: se abre con un destello, suelta fragmentos de luz y, a veces, un objeto.
# Colision, senales, visual, luz y texto se crean por codigo. El origen es el pie (suelo).
class_name CofreTesoro
extends Area2D

## Fragmentos que suelta al abrirse.
var fragmentos: int = 150
## Objeto extra ("" = ninguno): cuchillo, bomba, alga, perla...
var objeto: String = ""

var _jugador: PersonajeWorm = null
var _texto: Label
var _tapa: Polygon2D
var _brillo: Polygon2D
var _luz: PointLight2D
var _motas: CPUParticles2D
var _abierto: bool = false
var _t: float = 0.0


func _ready() -> void:
	add_to_group("ascii_entidad")
	add_to_group("cofres")
	collision_layer = 4      # Interactuable
	collision_mask = 32      # Jugador
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(34, 26)
	forma.shape = rect
	forma.position = Vector2(0, -13)
	add_child(forma)
	body_entered.connect(_on_entra)
	body_exited.connect(_on_sale)
	_crear_visual()
	_texto = Label.new()
	_texto.text = "E: abrir"
	_texto.position = Vector2(-30, -34)
	_texto.size = Vector2(60, 10)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_font_size_override("font_size", 7)
	_texto.add_theme_constant_override("outline_size", 3)
	_texto.add_theme_color_override("font_outline_color", Color.BLACK)
	_texto.visible = false
	add_child(_texto)
	TextoMundo.elevar(_texto, Vector2(0, -29))


func _crear_visual() -> void:
	var v: Node2D = Node2D.new()
	v.z_index = 3
	add_child(v)
	# Base de la almeja (valva inferior) con estrias
	var base: Polygon2D = Polygon2D.new()
	base.polygon = TitereMarino.pts([-11, 0, -12, -4, -9, -7, 9, -7, 12, -4, 11, 0])
	base.color = Color(0.45, 0.32, 0.5)
	v.add_child(base)
	for i in 5:
		var l: Line2D = Line2D.new()
		var x: float = -8.0 + i * 4.0
		l.points = PackedVector2Array([Vector2(x * 0.6, -1), Vector2(x, -6)])
		l.width = 0.8
		l.default_color = Color(0.7, 0.55, 0.75)
		v.add_child(l)
	# Interior (se ve al abrir) y la perla
	_brillo = Polygon2D.new()
	_brillo.polygon = TitereMarino.pts([-9, -7, -6, -9, 6, -9, 9, -7])
	_brillo.color = Color(1.0, 0.9, 0.7)
	v.add_child(_brillo)
	var perla: Polygon2D = Polygon2D.new()
	perla.polygon = TitereMarino.elipse(2.2, 2.2, 10)
	perla.position = Vector2(0, -9)
	perla.color = Color(1.0, 0.98, 0.9)
	v.add_child(perla)
	# Tapa (valva superior): pivota en la bisagra trasera
	_tapa = Polygon2D.new()
	_tapa.polygon = TitereMarino.pts([0, 0, 1, -4, 5, -7, 21, -7, 24, -4, 23, 0])
	_tapa.position = Vector2(-12, -7)
	_tapa.color = Color(0.55, 0.38, 0.62)
	v.add_child(_tapa)
	for i in 3:
		var p: Polygon2D = Polygon2D.new()
		p.polygon = TitereMarino.elipse(1.2, 1.2, 8)
		p.position = Vector2(6 + i * 6, -4)
		p.color = Color(0.95, 0.85, 1.0)
		_tapa.add_child(p)
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.color = Color(1.0, 0.85, 0.55)
	_luz.energy = 0.6
	_luz.texture_scale = 1.6
	_luz.position = Vector2(0, -10)
	add_child(_luz)
	# Destellos que delatan el tesoro
	_motas = CPUParticles2D.new()
	_motas.amount = 6
	_motas.lifetime = 1.6
	_motas.position = Vector2(0, -9)
	_motas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motas.emission_rect_extents = Vector2(9, 2)
	_motas.direction = Vector2(0, -1)
	_motas.spread = 25.0
	_motas.gravity = Vector2(0, -6)
	_motas.initial_velocity_min = 4.0
	_motas.initial_velocity_max = 10.0
	_motas.color = Color(1.0, 0.9, 0.55, 0.8)
	add_child(_motas)


func _process(delta: float) -> void:
	_t += delta
	if not _abierto:
		# La tapa "respira" y deja escapar luz
		_tapa.rotation = -0.06 - 0.05 * (0.5 + 0.5 * sin(_t * 2.2))
		_luz.energy = 0.55 + 0.15 * sin(_t * 2.2)


func interactuar(_j: PersonajeWorm) -> void:
	if _abierto:
		return
	_abierto = true
	_texto.visible = false
	if _jugador != null and _jugador.interactuable_cercano == self:
		_jugador.interactuable_cercano = null
	Sonidos.reproducir(&"magia", -4.0, 0.0)
	EfectosCamara.sacudir(get_tree(), 2.0, 0.25)
	var tw: Tween = create_tween()
	tw.tween_property(_tapa, "rotation", -1.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw2: Tween = create_tween()
	tw2.tween_property(_luz, "energy", 2.4, 0.15)
	tw2.tween_property(_luz, "energy", 0.35, 1.2)
	Juice.destello(get_parent(), global_position + Vector2(0, -10), Color(1.0, 0.9, 0.6), 3.5, 1.4)
	Juice.anillo(get_parent(), global_position + Vector2(0, -10), Color(1.0, 0.9, 0.6, 0.9), 30.0, 0.45)
	Juice.chispas(get_parent(), global_position + Vector2(0, -10), Vector2.UP, Color(1.0, 0.9, 0.6))
	_motas.emitting = false
	OrbeLuz.regar(get_parent(), global_position + Vector2(0, -12), fragmentos)
	if objeto != "":
		var obj: Consumible = NivelBase.POCION_VIDA.instantiate() as Consumible
		obj.tipo = Consumible.Tipo.OBJETO
		obj.id_objeto = objeto
		obj.position = position + Vector2(18, -8)
		get_parent().add_child(obj)
	_mensaje("Tesoro encontrado")


func _mensaje(texto: String) -> void:
	var n: Node = get_parent()
	while n != null and not (n is NivelBase):
		n = n.get_parent()
	if n != null:
		(n as NivelBase)._mostrar_mensaje(texto, 2.5)


func _on_entra(body: Node2D) -> void:
	if body is PersonajeWorm and not _abierto:
		_jugador = body as PersonajeWorm
		_jugador.interactuable_cercano = self
		_texto.visible = true


func _on_sale(body: Node2D) -> void:
	if body == _jugador:
		if _jugador.interactuable_cercano == self:
			_jugador.interactuable_cercano = null
		_jugador = null
		_texto.visible = false
