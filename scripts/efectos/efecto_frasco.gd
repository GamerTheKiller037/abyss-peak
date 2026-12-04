# efecto_frasco.gd
# "Juice" al beber un frasco. Se crea como hijo del jugador y se borra solo.
#  - Vida: chispas ambar que suben, anillo calido que se abre, luz calida y destello del cuerpo.
#  - Esencia: particulas violetas que giran y se CONCENTRAN hacia el cuerpo, anillo que se cierra
#    y un pulso oscuro. Son distintos a proposito para reconocerlos sin mirar el HUD.
class_name EfectoFrasco
extends Node2D

var esencia: bool = false
var _luz: PointLight2D
var _t: float = 0.0
var _orbes: Array[Node2D] = []
var _segundo_pulso: bool = false
var _aditivo: CanvasItemMaterial
const DURACION: float = 1.1


static func crear(es_esencia: bool) -> EfectoFrasco:
	var e: EfectoFrasco = EfectoFrasco.new()
	e.esencia = es_esencia
	return e


func _ready() -> void:
	z_index = 12
	var c: Color = IconosObjetos.COLOR_ESENCIA if esencia else IconosObjetos.COLOR_VIDA
	var aditivo: CanvasItemMaterial = CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	aditivo.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_aditivo = aditivo

	var p: CPUParticles2D = CPUParticles2D.new()
	p.one_shot = true
	p.amount = 34
	p.lifetime = 0.9
	p.explosiveness = 0.35
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	p.material = aditivo
	var rampa: Gradient = Gradient.new()
	if esencia:
		# Remolino que se concentra: nacen en un anillo y son atraidas al centro girando
		p.emission_sphere_radius = 22.0
		p.radial_accel_min = -90.0
		p.radial_accel_max = -60.0
		p.tangential_accel_min = 70.0
		p.tangential_accel_max = 110.0
		p.gravity = Vector2.ZERO
		rampa.set_color(0, Color(0.3, 0.15, 0.9, 0.0))
		rampa.add_point(0.3, Color(0.7, 0.5, 1.0, 0.95))
		rampa.set_color(1, Color(0.95, 0.9, 1.0, 0.0))
	else:
		# Chispas calidas que brotan y suben flotando
		p.emission_sphere_radius = 8.0
		p.direction = Vector2(0, -1)
		p.spread = 50.0
		p.initial_velocity_min = 20.0
		p.initial_velocity_max = 55.0
		p.gravity = Vector2(0, -30)
		p.damping_min = 15.0
		p.damping_max = 30.0
		rampa.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
		rampa.add_point(0.4, Color(1.0, 0.55, 0.15, 0.9))
		rampa.set_color(1, Color(0.8, 0.15, 0.05, 0.0))
	p.color_ramp = rampa
	add_child(p)
	p.emitting = true

	# Anillo: el de vida se abre, el de esencia se cierra
	var anillo: Line2D = Line2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 24:
		var a: float = TAU * i / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 10.0)
	anillo.points = pts
	anillo.closed = true
	anillo.width = 1.6
	anillo.default_color = c
	anillo.material = aditivo
	add_child(anillo)
	var tw: Tween = create_tween().set_parallel(true)
	if esencia:
		anillo.scale = Vector2(3.2, 3.2)
		tw.tween_property(anillo, "scale", Vector2(0.3, 0.3), 0.55).set_ease(Tween.EASE_IN)
	else:
		anillo.scale = Vector2(0.4, 0.4)
		tw.tween_property(anillo, "scale", Vector2(3.4, 3.4), 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(anillo, "modulate:a", 0.0, 0.6)

	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.texture_scale = 2.4
	_luz.color = c
	_luz.energy = 0.0
	add_child(_luz)
	EfectosCamara.sacudir(get_tree(), 0.8, 0.12)
	_columna(c)
	if esencia:
		# Dos orbes que giran en espiral hacia el cuerpo
		for k in 3:
			var o: Polygon2D = Polygon2D.new()
			o.polygon = TitereMarino.elipse(1.6, 1.6, 8, Vector2.ZERO)
			o.color = Color(0.85, 0.7, 1.0, 0.95)
			o.material = aditivo
			add_child(o)
			_orbes.append(o)
	else:
		# Cruces "+" que suben flotando (se lee "vida" sin mirar el HUD)
		for k in 3:
			var cruz: Polygon2D = Polygon2D.new()
			cruz.polygon = PackedVector2Array([Vector2(-0.7, -2.4), Vector2(0.7, -2.4), Vector2(0.7, -0.7), Vector2(2.4, -0.7),
				Vector2(2.4, 0.7), Vector2(0.7, 0.7), Vector2(0.7, 2.4), Vector2(-0.7, 2.4), Vector2(-0.7, 0.7),
				Vector2(-2.4, 0.7), Vector2(-2.4, -0.7), Vector2(-0.7, -0.7)])
			cruz.color = Color(1.0, 0.85, 0.55, 0.95)
			cruz.material = aditivo
			cruz.position = Vector2(-8.0 + k * 8.0, -2.0 + absf(k - 1) * 4.0)
			cruz.scale = Vector2.ZERO
			add_child(cruz)
			var tc: Tween = cruz.create_tween()
			tc.tween_interval(0.08 * k)
			tc.tween_property(cruz, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tc.parallel().tween_property(cruz, "position:y", cruz.position.y - 20.0, 0.8).set_ease(Tween.EASE_OUT)
			tc.parallel().tween_property(cruz, "modulate:a", 0.0, 0.5).set_delay(0.35)


## Columna de luz vertical que nace del cuerpo (degradado de abajo a arriba).
func _columna(c: Color) -> void:
	var col: Polygon2D = Polygon2D.new()
	col.polygon = PackedVector2Array([Vector2(-6, 6), Vector2(6, 6), Vector2(3, -34), Vector2(-3, -34)])
	col.vertex_colors = PackedColorArray([Color(c, 0.55), Color(c, 0.55), Color(c, 0.0), Color(c, 0.0)])
	col.material = _aditivo
	col.scale = Vector2(0.3, 0.0)
	add_child(col)
	var tw: Tween = col.create_tween()
	tw.tween_property(col, "scale", Vector2(1.0, 1.0), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(col, "scale:x", 0.0, 0.5).set_ease(Tween.EASE_IN)


func _process(delta: float) -> void:
	_t += delta
	var k: float = _t / DURACION
	# Luz que sube y baja suave (sin parpadeo)
	_luz.energy = sin(clampf(k, 0.0, 1.0) * PI) * (1.6 if not esencia else 1.3)
	for i in _orbes.size():
		var r: float = maxf(0.0, 20.0 * (1.0 - k * 1.6))
		var a: float = _t * 9.0 + TAU * float(i) / float(_orbes.size())
		_orbes[i].position = Vector2(cos(a), sin(a) * 0.8) * r
		_orbes[i].visible = r > 0.5
	# Segundo pulso cuando "entra" el efecto: anillo hacia afuera y destello
	if not _segundo_pulso and k >= 0.55:
		_segundo_pulso = true
		var c: Color = IconosObjetos.COLOR_ESENCIA if esencia else IconosObjetos.COLOR_VIDA
		var padre: Node = get_parent().get_parent() if get_parent() != null else null
		Juice.anillo(padre, global_position, Color(c.lightened(0.3), 0.85), 24.0, 0.35, 0.8)
		Juice.destello(padre, global_position, c, 2.6, 1.0)
	if _t >= DURACION + 0.3:
		queue_free()
