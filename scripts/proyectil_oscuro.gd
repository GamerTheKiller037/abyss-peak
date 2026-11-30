# proyectil_oscuro.gd
# Escena: Area2D (proyectil_oscuro.tscn)
# Peticion 8: aspecto procedural (nucleo claro, cuerpo morado oscuro y borde magenta brillante),
# estela de particulas, destello al lanzarlo, luz propia e impacto con particulas.
# El dano (25/32/40 segun la forma) y el costo (25 esencia + 20 estamina) NO cambian.
class_name ProyectilOscuro
extends Area2D

const VELOCIDAD: float = 260.0
const DURACION: float = 1.5
const COLOR_CUERPO: Color = Color(0.22, 0.04, 0.32)
const COLOR_BORDE: Color = Color(1.0, 0.25, 0.95)
const COLOR_NUCLEO: Color = Color(0.95, 0.85, 1.0)

# El personaje los asigna antes de agregar el proyectil a la escena
var direccion: Vector2 = Vector2.RIGHT
var dano: int = 25

var _visual: Node2D
var _borde: Polygon2D
var _nucleo: Polygon2D
var _luz: PointLight2D
var _t: float = 0.0
var _impactado: bool = false


func _ready() -> void:
	rotation = direccion.angle()
	body_entered.connect(_on_body_entered)
	var sprite_viejo: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
	if sprite_viejo != null:
		sprite_viejo.visible = false # se conserva el nodo para no romper la escena
	_crear_visual()
	_destello_lanzamiento()
	get_tree().create_timer(DURACION).timeout.connect(_desvanecer)


static func _circulo(radio: float, lados: int, estirar: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in lados:
		var a: float = TAU * float(i) / float(lados)
		var r: float = radio
		if cos(a) < 0.0:
			r *= 1.0 + (-cos(a)) * (estirar - 1.0) # cola alargada hacia atras
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


func _crear_visual() -> void:
	_visual = Node2D.new()
	_visual.z_index = 12
	add_child(_visual)
	var aditivo: CanvasItemMaterial = CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_borde = Polygon2D.new()
	_borde.polygon = _circulo(6.5, 14, 1.9)
	_borde.color = COLOR_BORDE
	_visual.add_child(_borde)
	var cuerpo: Polygon2D = Polygon2D.new()
	cuerpo.polygon = _circulo(5.0, 14, 1.7)
	cuerpo.color = COLOR_CUERPO
	_visual.add_child(cuerpo)
	_nucleo = Polygon2D.new()
	_nucleo.polygon = _circulo(2.2, 10, 1.3)
	_nucleo.color = COLOR_NUCLEO
	_nucleo.position = Vector2(1.5, 0)
	_visual.add_child(_nucleo)
	var halo: Polygon2D = Polygon2D.new()
	halo.polygon = _circulo(10.0, 16, 1.5)
	halo.color = Color(COLOR_BORDE, 0.18)
	halo.material = aditivo
	_visual.add_child(halo)

	var estela: CPUParticles2D = CPUParticles2D.new()
	estela.amount = 22
	estela.lifetime = 0.35
	estela.local_coords = false
	estela.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	estela.emission_sphere_radius = 3.0
	estela.direction = Vector2(-1, 0)
	estela.spread = 25.0
	estela.initial_velocity_min = 10.0
	estela.initial_velocity_max = 30.0
	estela.scale_amount_min = 1.0
	estela.scale_amount_max = 2.5
	var rampa: Gradient = Gradient.new()
	rampa.set_color(0, Color(COLOR_BORDE, 0.9))
	rampa.set_color(1, Color(COLOR_CUERPO, 0.0))
	estela.color_ramp = rampa
	estela.z_index = 11
	add_child(estela)

	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.texture_scale = 1.2
	_luz.energy = 1.1
	_luz.color = Color(0.85, 0.3, 1.0)
	add_child(_luz)


func _destello_lanzamiento() -> void:
	# Pequena "carga": el proyectil nace pequeno y crece de golpe con un anillo que se abre
	_visual.scale = Vector2(0.3, 0.3)
	var tw: Tween = create_tween()
	tw.tween_property(_visual, "scale", Vector2(1.15, 1.15), 0.07)
	tw.tween_property(_visual, "scale", Vector2.ONE, 0.08)
	var anillo: Line2D = Line2D.new()
	anillo.points = _circulo(5.0, 16, 1.0)
	anillo.closed = true
	anillo.width = 1.5
	anillo.default_color = COLOR_BORDE
	anillo.z_index = 12
	add_child(anillo)
	var tw2: Tween = create_tween().set_parallel(true)
	tw2.tween_property(anillo, "scale", Vector2(2.6, 2.6), 0.18)
	tw2.tween_property(anillo, "modulate:a", 0.0, 0.18)
	tw2.chain().tween_callback(anillo.queue_free)


func _process(delta: float) -> void:
	_t += delta
	# Pulso suave del borde y del nucleo (sin parpadeo fuerte)
	var p: float = 0.5 + 0.5 * sin(_t * 18.0)
	_borde.color = COLOR_BORDE.lerp(Color(1.0, 0.55, 1.0), p * 0.35)
	_nucleo.scale = Vector2.ONE * (0.9 + 0.2 * p)
	_luz.energy = 1.0 + 0.2 * p


func _physics_process(delta: float) -> void:
	if not _impactado:
		position += direccion * VELOCIDAD * delta


func _on_body_entered(body: Node2D) -> void:
	if _impactado or body.is_in_group("personajes"):
		return
	if body.has_method("recibir_dano"):
		body.call("recibir_dano", dano)
	_impacto()


func _impacto() -> void:
	_impactado = true
	set_deferred("monitoring", false)
	var padre: Node = get_parent()
	if padre != null:
		var chispas: CPUParticles2D = CPUParticles2D.new()
		chispas.one_shot = true
		chispas.explosiveness = 1.0
		chispas.amount = 18
		chispas.lifetime = 0.45
		chispas.spread = 180.0
		chispas.initial_velocity_min = 40.0
		chispas.initial_velocity_max = 110.0
		chispas.damping_min = 120.0
		chispas.damping_max = 180.0
		chispas.scale_amount_min = 1.0
		chispas.scale_amount_max = 2.5
		var rampa: Gradient = Gradient.new()
		rampa.set_color(0, COLOR_NUCLEO)
		rampa.set_color(1, Color(COLOR_BORDE, 0.0))
		chispas.color_ramp = rampa
		chispas.z_index = 12
		chispas.global_position = global_position
		padre.add_child(chispas)
		chispas.emitting = true
		get_tree().create_timer(0.8).timeout.connect(chispas.queue_free)
	EfectosCamara.sacudir(get_tree(), 1.5, 0.12)
	_desvanecer()


func _desvanecer() -> void:
	if not is_inside_tree():
		return
	_impactado = true
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_visual, "scale", Vector2(1.8, 1.8), 0.1)
	tw.tween_property(self, "modulate:a", 0.0, 0.1)
	tw.chain().tween_callback(queue_free)
