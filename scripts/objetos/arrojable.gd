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
	EfectosCamara.sacudir(get_tree(), 3.5, 0.28)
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
	_estallido_tinta()
	get_tree().create_timer(1.3).timeout.connect(queue_free)


## Explosion de tinta (ronda 10): mancha que se abre, gotas que salpican y caen, anillo,
## charco en el suelo que se seca y una pausa de golpe minima para que se sienta el impacto.
func _estallido_tinta() -> void:
	var padre: Node = get_parent()
	var centro: Vector2 = global_position
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(centro.x * 13.0 + centro.y * 7.0)
	# Mancha: estrella irregular oscura con borde violeta
	for capa in 2:
		var m: Polygon2D = Polygon2D.new()
		var pts: PackedVector2Array = PackedVector2Array()
		var n: int = 18
		for i in n:
			var a: float = TAU * float(i) / float(n)
			var rr: float = (RADIO_BOMBA * (0.55 if i % 2 == 0 else 0.32)) * rng.randf_range(0.75, 1.25)
			pts.append(Vector2(cos(a), sin(a)) * rr * (1.0 - capa * 0.25))
		m.polygon = pts
		m.color = Color(0.45, 0.2, 0.75, 0.85) if capa == 0 else Color(0.04, 0.02, 0.08, 0.95)
		m.z_index = 11 + capa
		m.scale = Vector2(0.15, 0.15)
		m.rotation = rng.randf() * TAU
		padre.add_child(m)
		m.global_position = centro
		var tw: Tween = m.create_tween()
		tw.tween_property(m, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(m, "scale", Vector2(1.08, 1.08), 0.35)
		tw.parallel().tween_property(m, "modulate:a", 0.0, 0.35)
		tw.tween_callback(m.queue_free)
	# Gotas de tinta que salpican y caen por gravedad
	var gotas: CPUParticles2D = CPUParticles2D.new()
	gotas.one_shot = true
	gotas.explosiveness = 1.0
	gotas.amount = 26
	gotas.lifetime = 0.9
	gotas.local_coords = false
	gotas.spread = 180.0
	gotas.direction = Vector2(0, -1)
	gotas.initial_velocity_min = 70.0
	gotas.initial_velocity_max = 170.0
	gotas.gravity = Vector2(0, 420)
	gotas.scale_amount_min = 1.2
	gotas.scale_amount_max = 2.6
	var rg: Gradient = Gradient.new()
	rg.set_color(0, Color(0.5, 0.25, 0.85, 1.0))
	rg.add_point(0.3, Color(0.08, 0.03, 0.14, 1.0))
	rg.set_color(1, Color(0.02, 0.01, 0.04, 0.0))
	gotas.color_ramp = rg
	gotas.z_index = 12
	padre.add_child(gotas)
	gotas.global_position = centro
	gotas.emitting = true
	get_tree().create_timer(1.2).timeout.connect(gotas.queue_free)
	Juice.anillo(padre, centro, Color(0.75, 0.45, 1.0, 0.9), RADIO_BOMBA * 1.1, 0.3)
	Juice.anillo(padre, centro, Color(0.3, 0.1, 0.5, 0.8), RADIO_BOMBA * 0.7, 0.4, 0.8)
	Juice.burbujas(padre, centro, 5)
	EfectosCamara.pausa_golpe(get_tree(), 0.04)
	# Charco: si hay suelo cerca debajo, queda una mancha que se seca en 2.5 s
	var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(centro, centro + Vector2(0, RADIO_BOMBA + 12.0), 1 | 2)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)
	if not hit.is_empty():
		var charco: Polygon2D = Polygon2D.new()
		var pc: PackedVector2Array = PackedVector2Array()
		for i in 12:
			var a2: float = PI * float(i) / 11.0
			pc.append(Vector2(-cos(a2) * rng.randf_range(12.0, 18.0), -sin(a2) * rng.randf_range(1.5, 3.0)))
		charco.polygon = pc
		charco.color = Color(0.06, 0.02, 0.1, 0.9)
		charco.z_index = 5
		charco.scale = Vector2(0.2, 1.0)
		padre.add_child(charco)
		charco.global_position = Vector2(centro.x, (hit["position"] as Vector2).y + 0.5)
		var tc: Tween = charco.create_tween()
		tc.tween_property(charco, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT)
		tc.tween_interval(1.6)
		tc.tween_property(charco, "modulate:a", 0.0, 0.9)
		tc.tween_callback(charco.queue_free)


func _desvanecer() -> void:
	if not is_inside_tree():
		return
	_terminado = true
	set_deferred("monitoring", false)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)
