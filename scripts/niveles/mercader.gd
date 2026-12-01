# mercader.gd
# Mercader del nivel (uno por nivel, junto al altar de la mitad). Un ermitano encapuchado con un
# farol de pez abisal. Acercate y pulsa E para comprar frascos y objetos con fragmentos de luz.
# Colision, senales, visual y luz se crean por codigo. El origen es el pie (suelo).
class_name Mercader
extends Area2D

## Indice del nivel (0..3): los precios suben un 25 % por nivel.
var indice_nivel: int = 0

var _jugador: PersonajeWorm = null
var _texto: Label
var _farol: Node2D
var _luz: PointLight2D
var _ojos: Polygon2D
var _t: float = 0.0
var _tienda: Tienda

const FRASES: Array[String] = [
	"Luz por luz, gusanito. Asi funciona el abismo.",
	"Otro que sube... Llevate algo, no volveras a bajar.",
	"Los que te despertaron tambien me compraban.",
]


func _ready() -> void:
	add_to_group("ascii_entidad")
	add_to_group("mercaderes")
	collision_layer = 4      # Interactuable
	collision_mask = 32      # Jugador
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(36, 30)
	forma.shape = rect
	forma.position = Vector2(0, -15)
	add_child(forma)
	body_entered.connect(_on_entra)
	body_exited.connect(_on_sale)
	_crear_visual()

	_texto = Label.new()
	_texto.text = "E: comerciar"
	_texto.position = Vector2(-30, -46)
	_texto.size = Vector2(60, 10)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_font_size_override("font_size", 7)
	_texto.add_theme_constant_override("outline_size", 3)
	_texto.add_theme_color_override("font_outline_color", Color.BLACK)
	_texto.visible = false
	_texto.z_index = 20
	add_child(_texto)
	TextoMundo.elevar(_texto, Vector2(0, -41))   # sin filtro ASCII


func _crear_visual() -> void:
	var v: Node2D = Node2D.new()
	v.z_index = 3
	add_child(v)
	var p := func(pts: Array, c: Color) -> Polygon2D:
		var pol: Polygon2D = Polygon2D.new()
		pol.polygon = TitereMarino.pts(pts)
		pol.color = c
		v.add_child(pol)
		return pol
	# Fardo de mercancias detras (sacos y una concha)
	p.call([4, 0, 5, -7, 9, -10, 15, -8, 16, 0], Color(0.32, 0.24, 0.18))
	p.call([9, -10, 11, -14, 14, -13, 15, -8], Color(0.42, 0.3, 0.2))
	p.call([-16, 0, -15, -5, -11, -6, -9, 0], Color(0.55, 0.42, 0.55))
	# Tunica encorvada
	p.call([-9, 0, -8, -10, -5, -18, 0, -22, 5, -19, 7, -11, 8, 0], Color(0.16, 0.17, 0.24))
	p.call([-6, 0, -5, -9, -2, -15, 2, -15, 4, -9, 5, 0], Color(0.22, 0.24, 0.33))
	# Capucha y la oscuridad de dentro
	p.call([-6, -16, -5, -23, 0, -27, 5, -24, 6, -17, 2, -19, -2, -19], Color(0.2, 0.21, 0.3))
	p.call([-3, -18, -2, -22, 1, -23, 3, -21, 3, -18], Color(0.02, 0.02, 0.05))
	_ojos = p.call([-1.5, -20.5, -0.5, -20.5, -0.5, -19.5, -1.5, -19.5], Color(1.0, 0.85, 0.4))
	p.call([1, -20.5, 2, -20.5, 2, -19.5, 1, -19.5], Color(1.0, 0.85, 0.4))
	# Brazo con cana y farol de pez abisal
	p.call([4, -12, 9, -14, 10, -13, 5, -10], Color(0.16, 0.17, 0.24))
	var cana: Line2D = Line2D.new()
	cana.points = PackedVector2Array([Vector2(9, -13), Vector2(14, -26), Vector2(19, -29)])
	cana.width = 1.0
	cana.default_color = Color(0.45, 0.35, 0.25)
	v.add_child(cana)
	_farol = Node2D.new()
	_farol.position = Vector2(19, -29)
	v.add_child(_farol)
	var hilo: Line2D = Line2D.new()
	hilo.points = PackedVector2Array([Vector2.ZERO, Vector2(0, 5)])
	hilo.width = 0.6
	hilo.default_color = Color(0.7, 0.7, 0.6, 0.8)
	_farol.add_child(hilo)
	var bulbo: Polygon2D = Polygon2D.new()
	bulbo.polygon = TitereMarino.pts([-2, 6, 0, 4.5, 2, 6, 2, 8, 0, 9.5, -2, 8])
	bulbo.color = Color(1.0, 0.9, 0.55)
	_farol.add_child(bulbo)
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.color = Color(1.0, 0.8, 0.45)
	_luz.energy = 1.1
	_luz.texture_scale = 1.8
	_luz.position = Vector2(0, 7)
	_farol.add_child(_luz)
	# Motas de luz que caen del farol
	var motas: CPUParticles2D = CPUParticles2D.new()
	motas.amount = 5
	motas.lifetime = 2.0
	motas.position = Vector2(0, 8)
	motas.direction = Vector2(0, 1)
	motas.spread = 30.0
	motas.gravity = Vector2(0, 6)
	motas.initial_velocity_min = 2.0
	motas.initial_velocity_max = 6.0
	motas.color = Color(1.0, 0.85, 0.5, 0.7)
	_farol.add_child(motas)


func _process(delta: float) -> void:
	_t += delta
	_farol.rotation = sin(_t * 1.3) * 0.12
	_luz.energy = 1.0 + sin(_t * 3.1) * 0.12
	# Parpadeo de los ojos cada ~4 s
	_ojos.visible = fmod(_t, 4.0) > 0.12


func precio(clave: String) -> int:
	var base: Dictionary = {"frasco_vida": 300, "frasco_esencia": 350, "cuchillo_coral": 60,
		"bomba_tinta": 150, "alga_curativa": 120, "perla_aliento": 120}
	return int(round(float(base.get(clave, 100)) * (1.0 + 0.25 * float(indice_nivel)) / 5.0)) * 5


## Lo llama el jugador al pulsar E estando cerca.
func interactuar(_j: PersonajeWorm) -> void:
	if _tienda != null and is_instance_valid(_tienda):
		return
	Sonidos.reproducir(&"ui_aceptar", -4.0, 0.0)
	_tienda = Tienda.new()
	_tienda.mercader = self
	_tienda.frase = FRASES[indice_nivel % FRASES.size()]
	get_tree().current_scene.add_child(_tienda)


func _on_entra(body: Node2D) -> void:
	if body is PersonajeWorm:
		_jugador = body as PersonajeWorm
		_jugador.interactuable_cercano = self
		_texto.visible = true


func _on_sale(body: Node2D) -> void:
	if body == _jugador:
		if _jugador.interactuable_cercano == self:
			_jugador.interactuable_cercano = null
		_jugador = null
		_texto.visible = false
