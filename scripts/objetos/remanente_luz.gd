# remanente_luz.gd
# Lo que queda al morir (como la mancha de sangre de Dark Souls): un orbe grande de luz con
# TODOS los fragmentos que llevabas. Huye de ti muy despacio; hay que golpearlo para recuperarlos.
# Tamano segun la cantidad:  < 300 pequeno (1 golpe) | < 1500 mediano (2) | mas grande (3).
# Cuanto mas grande, un poco mas rapido huye. No hace dano y no cuenta como enemigo.
class_name RemanenteLuz
extends CharacterBody2D

const DISTANCIA_HUIDA: float = 90.0
const CORREA: float = 72.0   # no se aleja mas que esto de donde caiste (no se pierde en el mapa)

var cantidad: int = 100
var golpes: int = 1
var vel_huida: float = 12.0
var radio: float = 7.0
var _origen: Vector2
var _jugador: Node2D
var _t: float = 0.0
var _invul: float = 0.0
var _visual: Node2D
var _luz: PointLight2D
var _anillo: Line2D
var _recogido: bool = false


func configurar(total: int) -> void:
	cantidad = total
	if total < 300:
		golpes = 1
		vel_huida = 10.0
		radio = 6.0
	elif total < 1500:
		golpes = 2
		vel_huida = 16.0
		radio = 9.0
	else:
		golpes = 3
		vel_huida = 23.0
		radio = 12.0


func _ready() -> void:
	add_to_group("remanentes")
	add_to_group("inofensivo")      # el cuerpo del jugador no recibe dano al tocarlo
	add_to_group("ascii_entidad")
	collision_layer = 8              # la espada, la magia y los arrojables lo golpean
	collision_mask = 1 | 2           # choca con suelo y paredes (no se mete en la roca)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var forma: CollisionShape2D = CollisionShape2D.new()
	var c: CircleShape2D = CircleShape2D.new()
	c.radius = radio
	forma.shape = c
	add_child(forma)
	_origen = global_position
	_visual = IconosObjetos.orbe_luz(radio)
	_visual.z_index = 9
	add_child(_visual)
	_anillo = Line2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 28:
		var a: float = TAU * i / 28.0
		pts.append(Vector2(cos(a), sin(a)) * (radio + 4.0))
	_anillo.points = pts
	_anillo.closed = true
	_anillo.width = 1.0
	_anillo.default_color = Color(1.0, 0.95, 0.7, 0.6)
	_anillo.z_index = 9
	add_child(_anillo)
	var chispas: CPUParticles2D = CPUParticles2D.new()
	chispas.amount = 10 + golpes * 6
	chispas.lifetime = 1.4
	chispas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	chispas.emission_sphere_radius = radio
	chispas.gravity = Vector2(0, -12)
	chispas.initial_velocity_max = 6.0
	chispas.color = Color(1.0, 0.9, 0.55, 0.8)
	chispas.z_index = 9
	add_child(chispas)
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.texture_scale = 1.5 + golpes * 0.6
	_luz.color = Color(1.0, 0.85, 0.5)
	_luz.energy = 1.1
	add_child(_luz)
	var jugadores: Array[Node] = get_tree().get_nodes_in_group("personajes")
	if not jugadores.is_empty():
		_jugador = jugadores[0] as Node2D


func _physics_process(delta: float) -> void:
	if _recogido:
		return
	_t += delta
	if _invul > 0.0:
		_invul -= delta
	_visual.scale = Vector2.ONE * (1.0 + 0.08 * sin(_t * 3.0))
	_anillo.rotation += delta * 0.6
	_anillo.scale = Vector2.ONE * (1.0 + 0.1 * sin(_t * 2.0))
	var v: Vector2 = Vector2(0, sin(_t * 1.6) * 6.0)
	if _jugador != null and is_instance_valid(_jugador):
		var d: Vector2 = global_position - (_jugador.global_position + Vector2(0, 14))
		if d.length() < DISTANCIA_HUIDA:
			v += d.normalized() * vel_huida
	# Correa: si se aleja demasiado de donde cayo, se frena
	var desde: Vector2 = global_position - _origen
	if desde.length() > CORREA and v.dot(desde) > 0.0:
		v -= desde.normalized() * v.dot(desde.normalized())
	velocity = v
	move_and_slide()


func recibir_dano(_cantidad: int) -> void:
	if _recogido or _invul > 0.0:
		return
	_invul = 0.25               # un tajo = un golpe
	golpes -= 1
	Sonidos.reproducir(&"impacto", -6.0, 0.05)
	EfectosCamara.sacudir(get_tree(), 1.2, 0.1)
	var tw: Tween = create_tween()
	_visual.modulate = Color(3, 3, 2.5)
	tw.tween_property(_visual, "modulate", Color.WHITE, 0.2)
	if _jugador != null:
		velocity = (global_position - _jugador.global_position).normalized() * 60.0
	if golpes <= 0:
		_recuperar()


func _recuperar() -> void:
	_recogido = true
	set_deferred("collision_layer", 0)
	# Estalla en orbes que vuelan hacia ti y te devuelven todo
	var n: int = Inventario.recuperar_remanente()
	Inventario.aviso.emit("Recuperas %d fragmentos de luz" % n)
	Sonidos.reproducir(&"remanente", -2.0)
	EfectosCamara.pausa_golpe(get_tree(), 0.08)
	for i in 16:
		var o: OrbeLuz = OrbeLuz.new()
		o.valor = 0   # solo visual: la cantidad ya se sumo
		var ang: float = TAU * i / 16.0
		o._vel = Vector2(cos(ang), sin(ang)) * 110.0
		o._espera = 0.15
		get_parent().add_child(o)
		o.global_position = global_position
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_visual, "scale", Vector2(2.5, 2.5), 0.25)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_property(_luz, "energy", 3.0, 0.1)
	tw.chain().tween_callback(queue_free)
