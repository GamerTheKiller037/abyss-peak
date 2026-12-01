# arrojable.gd
# Objetos que se lanzan desde el inventario rapido (tecla F).
#  - cuchillo_coral: va recto y rapido, 12 de dano, se clava un momento en la pared.
#  - bomba_tinta: sale en arco, estalla al tocar algo o a los 1.2 s: 28 de dano en area y nube de tinta.
class_name Arrojable
extends Area2D

const DANO_CUCHILLO: int = 12
const DANO_BOMBA: int = 28
const RADIO_BOMBA: float = 34.0

var id: String = "cuchillo_coral"
var direccion: Vector2 = Vector2.RIGHT
var _vel: Vector2 = Vector2.ZERO
var _visual: Node2D
var _vida: float = 0.0
var _terminado: bool = false


static func crear(id_objeto: String, dir: Vector2) -> Arrojable:
	var a: Arrojable = Arrojable.new()
	a.id = id_objeto
	a.direccion = dir.normalized()
	return a


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2 | 8   # suelo, pared y enemigos
	var forma: CollisionShape2D = CollisionShape2D.new()
	var c: CircleShape2D = CircleShape2D.new()
	c.radius = 3.0 if id == "cuchillo_coral" else 4.5
	forma.shape = c
	add_child(forma)
	add_to_group("ascii_entidad")
	_visual = IconosObjetos.objeto(id)
	_visual.rotation = 0.0
	_visual.z_index = 12
	add_child(_visual)
	if id == "cuchillo_coral":
		_vel = direccion * 330.0
		_visual.rotation = direccion.angle()
	else:
		_vel = Vector2(direccion.x * 150.0, -150.0 + direccion.y * 120.0)
		if direccion.x == 0.0:
			_vel.x = 0.0
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _terminado:
		return
	_vida += delta
	if id == "bomba_tinta":
		_vel.y += 420.0 * delta
		_visual.rotation += delta * 8.0
		if _vida > 1.2:
			_explotar()
			return
	elif _vida > 1.0:
		_desvanecer()
		return
	position += _vel * delta


func _on_body_entered(body: Node2D) -> void:
	if _terminado or body.is_in_group("personajes"):
		return
	if id == "bomba_tinta":
		_explotar()
		return
	if body.has_method("recibir_dano"):
		body.call("recibir_dano", DANO_CUCHILLO)
		Sonidos.reproducir(&"impacto", -6.0, 0.1)
		_desvanecer()
	else:
		# Se clava en la pared un instante
		_terminado = true
		Sonidos.reproducir(&"golpe", -10.0, 0.1)
		get_tree().create_timer(0.6).timeout.connect(_desvanecer)


func _explotar() -> void:
	_terminado = true
	set_deferred("monitoring", false)
	for en in get_tree().get_nodes_in_group("enemigos"):
		var n2: Node2D = en as Node2D
		if n2 != null and n2.global_position.distance_to(global_position) <= RADIO_BOMBA + 8.0 and n2.has_method("recibir_dano"):
			n2.call("recibir_dano", DANO_BOMBA)
	for r in get_tree().get_nodes_in_group("remanentes"):
		var n3: Node2D = r as Node2D
		if n3.global_position.distance_to(global_position) <= RADIO_BOMBA:
			n3.call("recibir_dano", 1)
	Sonidos.reproducir(&"explosion", -2.0)
	EfectosCamara.sacudir(get_tree(), 3.0, 0.3)
	_visual.visible = false
	var nube: CPUParticles2D = CPUParticles2D.new()
	nube.one_shot = true
	nube.explosiveness = 0.9
	nube.amount = 40
	nube.lifetime = 1.1
	nube.spread = 180.0
	nube.initial_velocity_min = 30.0
	nube.initial_velocity_max = 90.0
	nube.damping_min = 80.0
	nube.damping_max = 120.0
	nube.scale_amount_min = 3.0
	nube.scale_amount_max = 6.0
	var rampa: Gradient = Gradient.new()
	rampa.set_color(0, Color(0.6, 0.4, 1.0, 0.95))
	rampa.add_point(0.2, Color(0.12, 0.06, 0.2, 0.9))
	rampa.set_color(1, Color(0.02, 0.01, 0.05, 0.0))
	nube.color_ramp = rampa
	nube.z_index = 12
	add_child(nube)
	nube.emitting = true
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.texture_scale = 2.5
	luz.color = Color(0.7, 0.4, 1.0)
	luz.energy = 1.6
	add_child(luz)
	create_tween().tween_property(luz, "energy", 0.0, 0.4)
	get_tree().create_timer(1.3).timeout.connect(queue_free)


func _desvanecer() -> void:
	if not is_inside_tree():
		return
	_terminado = true
	set_deferred("monitoring", false)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)
