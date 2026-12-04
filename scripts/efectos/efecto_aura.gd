# efecto_aura.gd
# Aura que acompana al jugador mientras dura un objeto con efecto en el tiempo (ronda 10):
#   "alga"  : Alga curativa (10 s, +3 vida/s). Hojitas verdes que brotan del cuerpo y suben
#             meciendose, un pulso verde suave cada segundo (cuando entra la vida) y luz tenue.
#   "perla" : Perla de aliento (15 s, la estamina se recupera mucho mas rapido y se llena al usarla).
#             Brillos nacarados que orbitan el cuerpo, un destello en forma de estrella al usarla y
#             un anillo nacarado cada 1.5 s.
# Se crea como hijo del jugador. Si se vuelve a usar el mismo objeto, solo se reinicia el tiempo.
# Coste: un CPUParticles2D continuo con pocas particulas + una luz, nada mas.
class_name EfectoAura
extends Node2D

const COLOR_ALGA: Color = Color(0.35, 1.0, 0.5)
const COLOR_PERLA: Color = Color(0.85, 0.95, 1.0)

var tipo: String = "alga"
var duracion: float = 10.0
var _t: float = 0.0
var _pulso: float = 0.0
var _particulas: CPUParticles2D
var _luz: PointLight2D


## Crea el aura o, si el jugador ya tiene una del mismo tipo, le reinicia el tiempo.
static func aplicar(jugador: Node2D, tipo_aura: String, segundos: float, centro: Vector2) -> EfectoAura:
	for h in jugador.get_children():
		var a: EfectoAura = h as EfectoAura
		if a != null and a.tipo == tipo_aura and not a.is_queued_for_deletion():
			a.duracion = segundos
			a._t = 0.0
			a._estallido()
			return a
	var e: EfectoAura = EfectoAura.new()
	e.tipo = tipo_aura
	e.duracion = segundos
	e.position = centro
	jugador.add_child(e)
	return e


func _color() -> Color:
	return COLOR_ALGA if tipo == "alga" else COLOR_PERLA


func _ready() -> void:
	z_index = 12
	var aditivo: CanvasItemMaterial = CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	aditivo.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_particulas = CPUParticles2D.new()
	_particulas.local_coords = false
	_particulas.material = aditivo
	var r: Gradient = Gradient.new()
	if tipo == "alga":
		# Hojitas: rectangulos alargados que suben girando y meciendose
		_particulas.amount = 10
		_particulas.lifetime = 1.3
		_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_particulas.emission_rect_extents = Vector2(6, 10)
		_particulas.direction = Vector2(0, -1)
		_particulas.spread = 25.0
		_particulas.initial_velocity_min = 8.0
		_particulas.initial_velocity_max = 20.0
		_particulas.gravity = Vector2(0, -6)
		_particulas.angular_velocity_min = -180.0
		_particulas.angular_velocity_max = 180.0
		_particulas.tangential_accel_min = -12.0
		_particulas.tangential_accel_max = 12.0
		_particulas.scale_amount_min = 1.0
		_particulas.scale_amount_max = 2.0
		_particulas.texture = _textura_hoja()
		r.set_color(0, Color(0.6, 1.0, 0.6, 0.0))
		r.add_point(0.2, Color(0.45, 1.0, 0.55, 0.8))
		r.set_color(1, Color(0.1, 0.5, 0.25, 0.0))
	else:
		# Brillos nacarados que orbitan (aceleracion tangencial) alrededor del cuerpo
		_particulas.amount = 14
		_particulas.lifetime = 1.0
		_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_particulas.emission_sphere_radius = 13.0
		_particulas.gravity = Vector2(0, -8)
		_particulas.tangential_accel_min = 40.0
		_particulas.tangential_accel_max = 70.0
		_particulas.radial_accel_min = -10.0
		_particulas.radial_accel_max = 0.0
		_particulas.scale_amount_min = 0.8
		_particulas.scale_amount_max = 1.8
		r.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
		r.add_point(0.3, Color(0.9, 0.95, 1.0, 0.95))
		r.add_point(0.65, Color(1.0, 0.8, 0.95, 0.7))
		r.set_color(1, Color(0.6, 0.85, 1.0, 0.0))
	_particulas.color_ramp = r
	add_child(_particulas)
	_particulas.emitting = true

	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.texture_scale = 1.3
	_luz.color = _color()
	_luz.energy = 0.0
	add_child(_luz)
	_estallido()


## Al usar el objeto: rafaga + anillo + destello.
func _estallido() -> void:
	var padre: Node = get_parent()
	if padre == null:
		return
	var pos: Vector2 = global_position
	var c: Color = _color()
	Juice.anillo(padre.get_parent(), pos, Color(c, 0.9), 22.0, 0.4)
	Juice.destello(padre.get_parent(), pos, c, 2.2, 1.4)
	var p: CPUParticles2D = CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 18
	p.lifetime = 0.7
	p.spread = 180.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 60.0
	p.damping_min = 50.0
	p.damping_max = 80.0
	p.gravity = Vector2(0, -20)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	p.material = _particulas.material if _particulas != null else null
	if tipo == "alga":
		p.texture = _textura_hoja()
		p.angular_velocity_min = -240.0
		p.angular_velocity_max = 240.0
	var r: Gradient = Gradient.new()
	r.set_color(0, Color(1, 1, 1, 0.95))
	r.add_point(0.25, Color(c, 0.9))
	r.set_color(1, Color(c.darkened(0.4), 0.0))
	p.color_ramp = r
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
	if tipo == "perla":
		_estrella()


## Destello en forma de estrella de 4 puntas (brillo de perla).
func _estrella() -> void:
	var s: Polygon2D = Polygon2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 8:
		var a: float = TAU * float(i) / 8.0 - PI * 0.5
		var rr: float = 14.0 if i % 2 == 0 else 2.2
		pts.append(Vector2(cos(a), sin(a)) * rr)
	s.polygon = pts
	s.color = Color(1, 1, 1, 0.95)
	s.material = _particulas.material
	s.scale = Vector2(0.2, 0.2)
	add_child(s)
	var tw: Tween = s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector2(1.0, 1.0), 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(s, "rotation", 0.8, 0.5)
	tw.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.12)
	tw.chain().tween_callback(s.queue_free)


static var _hoja: Texture2D = null


static func _textura_hoja() -> Texture2D:
	if _hoja != null:
		return _hoja
	var img: Image = Image.create(3, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	img.set_pixel(0, 1, Color(1, 1, 1, 0))
	img.set_pixel(2, 0, Color(1, 1, 1, 0))
	_hoja = ImageTexture.create_from_image(img)
	return _hoja


func _process(delta: float) -> void:
	_t += delta
	var restante: float = duracion - _t
	# Luz que respira suave (sin parpadeo); se apaga en el ultimo segundo
	var k_fin: float = clampf(restante, 0.0, 1.0)
	_luz.energy = (0.55 + 0.2 * sin(_t * 3.0)) * k_fin * minf(_t * 3.0, 1.0)
	_pulso += delta
	var cada: float = 1.0 if tipo == "alga" else 1.5
	if _pulso >= cada and restante > 0.5:
		_pulso = 0.0
		var padre: Node = get_parent().get_parent() if get_parent() != null else null
		Juice.anillo(padre, global_position, Color(_color(), 0.55), 15.0, 0.45, 1.0 if tipo == "perla" else 0.6)
	if restante <= 0.6:
		_particulas.emitting = false
	if restante <= -1.4:
		queue_free()
