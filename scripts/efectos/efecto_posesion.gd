# efecto_posesion.gd
# "Juice" de POSEER un cascaron: zarcillos violetas que salen del cascaron, se enroscan y se
# cierran sobre el gusano; al final (DURACION_ENTRADA) un anillo oscuro estalla hacia fuera.
# Se crea en el nivel (no en el jugador) y se borra solo.
class_name EfectoPosesion
extends Node2D

const DURACION_ENTRADA: float = 0.45   # lo que tarda el gusano en meterse en el cascaron
const DURACION_TOTAL: float = 1.2
const COLOR_ZARCILLO: Color = Color(0.55, 0.25, 0.95, 0.9)
const COLOR_NUCLEO: Color = Color(0.95, 0.85, 1.0, 1.0)

var _t: float = 0.0
var _zarcillos: Array[Line2D] = []
var _angulos: Array[float] = []
var _anillo: Line2D
var _luz: PointLight2D
var _estallo: bool = false


static func crear(padre: Node, pos: Vector2) -> EfectoPosesion:
	var e: EfectoPosesion = EfectoPosesion.new()
	padre.add_child(e)
	e.global_position = pos
	return e


func _ready() -> void:
	z_index = 13
	var aditivo: CanvasItemMaterial = CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# Zarcillos: 6 lineas que giran y se cierran hacia el centro
	for i in 6:
		var l: Line2D = Line2D.new()
		l.width = 1.5
		l.default_color = COLOR_ZARCILLO
		l.material = aditivo
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(COLOR_ZARCILLO, 0.0))
		g.set_color(1, COLOR_NUCLEO)
		l.gradient = g
		add_child(l)
		_zarcillos.append(l)
		_angulos.append(TAU * float(i) / 6.0 + randf_range(-0.3, 0.3))
	# Particulas que se concentran (remolino hacia dentro)
	var p: CPUParticles2D = CPUParticles2D.new()
	p.one_shot = true
	p.amount = 40
	p.lifetime = DURACION_ENTRADA + 0.1
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 26.0
	p.gravity = Vector2.ZERO
	p.radial_accel_min = -180.0
	p.radial_accel_max = -120.0
	p.tangential_accel_min = 90.0
	p.tangential_accel_max = 140.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.material = aditivo
	var r: Gradient = Gradient.new()
	r.set_color(0, Color(0.3, 0.1, 0.7, 0.0))
	r.add_point(0.4, Color(0.7, 0.45, 1.0, 0.95))
	r.set_color(1, Color(1.0, 0.95, 1.0, 0.0))
	p.color_ramp = r
	add_child(p)
	p.emitting = true
	# Luz violeta que crece hasta el estallido
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.color = Color(0.6, 0.35, 1.0)
	_luz.energy = 0.2
	_luz.texture_scale = 1.4
	add_child(_luz)
	_anillo = Line2D.new()
	_anillo.width = 2.0
	_anillo.default_color = Color(0.75, 0.55, 1.0, 0.9)
	_anillo.material = aditivo
	add_child(_anillo)


func _process(delta: float) -> void:
	_t += delta
	var k: float = clampf(_t / DURACION_ENTRADA, 0.0, 1.0)
	# Zarcillos: espirales que se acortan y se cierran
	for i in _zarcillos.size():
		var pts: PackedVector2Array = PackedVector2Array()
		var a0: float = _angulos[i] + _t * 5.0
		var radio: float = lerpf(30.0, 2.0, k)
		for s in 9:
			var f: float = float(s) / 8.0
			var a: float = a0 + f * 2.2
			pts.append(Vector2(cos(a), sin(a)) * radio * (1.0 - f * 0.85))
		_zarcillos[i].points = pts
		_zarcillos[i].modulate.a = 1.0 - clampf((_t - DURACION_ENTRADA) * 6.0, 0.0, 1.0)
	_luz.energy = lerpf(0.2, 1.8, k) if not _estallo else maxf(0.0, _luz.energy - delta * 3.0)
	if not _estallo and _t >= DURACION_ENTRADA:
		_estallo = true
		var chispas: CPUParticles2D = CPUParticles2D.new()
		chispas.one_shot = true
		chispas.amount = 26
		chispas.lifetime = 0.5
		chispas.explosiveness = 1.0
		chispas.spread = 180.0
		chispas.initial_velocity_min = 40.0
		chispas.initial_velocity_max = 110.0
		chispas.damping_min = 120.0
		chispas.damping_max = 200.0
		chispas.gravity = Vector2.ZERO
		chispas.scale_amount_min = 1.0
		chispas.scale_amount_max = 2.0
		chispas.material = _anillo.material
		var r: Gradient = Gradient.new()
		r.set_color(0, COLOR_NUCLEO)
		r.set_color(1, Color(0.4, 0.15, 0.8, 0.0))
		chispas.color_ramp = r
		add_child(chispas)
		chispas.emitting = true
	# Anillo que se abre tras el estallido
	if _estallo:
		var e: float = clampf((_t - DURACION_ENTRADA) / 0.4, 0.0, 1.0)
		var pts2: PackedVector2Array = PackedVector2Array()
		var rad: float = lerpf(4.0, 34.0, e)
		for s in 25:
			var a2: float = TAU * float(s) / 24.0
			pts2.append(Vector2(cos(a2), sin(a2)) * rad)
		_anillo.points = pts2
		_anillo.modulate.a = 1.0 - e
	if _t >= DURACION_TOTAL:
		queue_free()
