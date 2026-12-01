# geiser.gd
# Geiser del Bosque de Algas: una boca de roca en el suelo que suelta un chorro de burbujas cada
# pocos segundos. Mientras el chorro esta activo te lanza hacia arriba (parkour). Entre chorros
# solo burbujea un poco (avisa de que va a salir). Todo por codigo; el origen es el pie (suelo).
class_name Geiser
extends Node2D

const ALTO_CHORRO: float = 96.0
const PERIODO: float = 3.2
const DURACION: float = 1.4

var _corriente: CorrienteAgua
var _chorro: CPUParticles2D
var _aviso: CPUParticles2D
var _luz: PointLight2D
var _t: float = 0.0
var activo: bool = false


func _ready() -> void:
	_t = fmod(position.x * 0.37, PERIODO)    # cada geiser va a su ritmo
	var boca: Polygon2D = Polygon2D.new()
	boca.polygon = TitereMarino.pts([-9, 0, -6, -4, -3, -5, 3, -5, 6, -4, 9, 0])
	boca.color = Color(0.32, 0.28, 0.3)
	boca.z_index = 2
	add_child(boca)
	var borde: Polygon2D = Polygon2D.new()
	borde.polygon = TitereMarino.pts([-3, -5, -2, -3, 2, -3, 3, -5])
	borde.color = Color(0.1, 0.08, 0.1)
	borde.z_index = 2
	add_child(borde)
	_corriente = CorrienteAgua.new()
	_corriente.tam = Vector2(20, ALTO_CHORRO)
	_corriente.fuerza = 2600.0
	_corriente.vel_max = 330.0
	_corriente.position = Vector2(-10, -ALTO_CHORRO)
	_corriente.monitoring = false
	_corriente.visible = false
	add_child(_corriente)
	_chorro = CPUParticles2D.new()
	_chorro.emitting = false
	_chorro.amount = 46
	_chorro.lifetime = 0.9
	_chorro.position = Vector2(0, -4)
	_chorro.direction = Vector2(0, -1)
	_chorro.spread = 8.0
	_chorro.initial_velocity_min = 90.0
	_chorro.initial_velocity_max = 140.0
	_chorro.gravity = Vector2(0, 40)
	_chorro.scale_amount_min = 1.5
	_chorro.scale_amount_max = 3.5
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.95))
	g.add_point(0.4, Color(0.6, 0.95, 1.0, 0.8))
	g.set_color(1, Color(0.6, 0.95, 1.0, 0.0))
	_chorro.color_ramp = g
	_chorro.z_index = 3
	add_child(_chorro)
	_aviso = CPUParticles2D.new()
	_aviso.amount = 6
	_aviso.lifetime = 1.2
	_aviso.position = Vector2(0, -4)
	_aviso.direction = Vector2(0, -1)
	_aviso.spread = 20.0
	_aviso.initial_velocity_min = 8.0
	_aviso.initial_velocity_max = 18.0
	_aviso.gravity = Vector2(0, -10)
	_aviso.color = Color(0.75, 0.95, 1.0, 0.7)
	add_child(_aviso)
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.color = Color(0.6, 0.95, 1.0)
	_luz.energy = 0.3
	_luz.texture_scale = 1.5
	_luz.position = Vector2(0, -20)
	add_child(_luz)


func _process(delta: float) -> void:
	_t = fmod(_t + delta, PERIODO)
	var ahora: bool = _t < DURACION
	if ahora != activo:
		activo = ahora
		_chorro.emitting = activo
		_corriente.set_deferred(&"monitoring", activo)
		if activo:
			Juice.burbujas(get_parent(), global_position + Vector2(0, -6), 8)
	_aviso.modulate.a = 1.0 if _t > PERIODO - 0.8 else 0.3
	_luz.energy = lerpf(_luz.energy, 1.1 if activo else 0.3, delta * 6.0)
