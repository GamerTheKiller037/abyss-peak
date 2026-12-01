# ambiente_marino.gd
# Ambiente submarino que acompana a la camara (peticion 5):
#  - Plancton / polvo flotando (CPUParticles2D, muy barato).
#  - Rayos de luz que se mecen despacio (Polygon2D con mezcla aditiva).
#  - Manchas de niebla que derivan (Sprite2D con degradado radial).
#  - Bancos de peces lejanos como siluetas.
# Todo se mueve con senos lentos: no hay parpadeo fuerte. Se agrega como hijo de la Camera2D.
class_name AmbienteMarino
extends Node2D

const MEDIO: Vector2 = Vector2(213, 120) # mitad del viewport base 426x240
const SEPARACION_RAYOS: float = 110.0

var estilo: String = "abismo"
var tinte: Color = Color(1, 1, 1)
var _t: float = 0.0
var _rayos: Array[Polygon2D] = []
var _nieblas: Array[Sprite2D] = []
var _peces: Array[Node2D] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	# No debe heredar la capa de "entidad" del jugador (cuelga de su camara): se ve como fondo
	set_meta(&"ascii_excluir", true)


func configurar(estilo_fondo: String, tinte_zona: Color) -> void:
	estilo = estilo_fondo
	tinte = tinte_zona


func _ready() -> void:
	name = "AmbienteMarino"
	_rng.seed = hash(estilo)
	var n_rayos: int = 3
	var a_rayos: float = 0.05
	var n_niebla: int = 4
	var n_peces: int = 2
	var n_plancton: int = 45
	match estilo:
		"ruinas":
			n_rayos = 2
			a_rayos = 0.04
		"abismo":
			n_rayos = 1
			a_rayos = 0.03
			n_niebla = 5
			n_plancton = 55
		"algas":
			n_rayos = 4
			a_rayos = 0.06
			n_peces = 3
		"superficie":
			n_rayos = 5
			a_rayos = 0.08
			n_niebla = 2
			n_peces = 3
	_crear_plancton(n_plancton)
	for i in n_rayos:
		_crear_rayo(i, a_rayos)
	for i in n_niebla:
		_crear_niebla()
	for i in n_peces:
		_crear_banco()
	_crear_burbujas_sueltas()
	if estilo == "ruinas":
		_crear_polvo_dorado()


## Una que otra burbuja grande que sube por la pantalla (todas las zonas).
func _crear_burbujas_sueltas() -> void:
	var b: CPUParticles2D = CPUParticles2D.new()
	b.amount = 10
	b.lifetime = 6.0
	b.preprocess = 6.0
	b.position = Vector2(0, 140)
	b.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	b.emission_rect_extents = Vector2(240, 8)
	b.direction = Vector2(0, -1)
	b.spread = 6.0
	b.gravity = Vector2(0, -5)
	b.initial_velocity_min = 14.0
	b.initial_velocity_max = 30.0
	b.tangential_accel_min = -8.0
	b.tangential_accel_max = 8.0
	b.scale_amount_min = 1.5
	b.scale_amount_max = 3.5
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(0.85, 0.97, 1.0, 0.0))
	g.add_point(0.15, Color(0.85, 0.97, 1.0, 0.55))
	g.set_color(1, Color(0.85, 0.97, 1.0, 0.0))
	b.color_ramp = g
	b.set_meta(&"ascii_excluir", true)
	add_child(b)


## Templo: polvo dorado que flota en los rayos de luz de los ventanales.
func _crear_polvo_dorado() -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.amount = 30
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(240, 140)
	p.gravity = Vector2(0, 1.5)
	p.spread = 180.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.5, 0.0))
	g.add_point(0.5, Color(1.0, 0.85, 0.5, 0.7))
	g.set_color(1, Color(1.0, 0.85, 0.5, 0.0))
	p.color_ramp = g
	p.material = _material_aditivo()
	p.set_meta(&"ascii_excluir", true)
	add_child(p)


func _crear_plancton(cantidad: int) -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.amount = cantidad
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.local_coords = false # quedan en el mundo: al moverse la camara se nota la profundidad
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = MEDIO + Vector2(30, 20)
	p.direction = Vector2(0.3, -1)
	p.spread = 60.0
	p.gravity = Vector2(0, -1.5)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 5.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var rampa: Gradient = Gradient.new()
	var c: Color = Color(0.8, 0.95, 1.0).lerp(tinte, 0.35)
	rampa.set_color(0, Color(c, 0.0))
	rampa.set_color(1, Color(c, 0.0))
	rampa.add_point(0.25, Color(c, 0.7))
	rampa.add_point(0.75, Color(c, 0.7))
	p.color_ramp = rampa
	p.z_index = 4
	add_child(p)


func _material_aditivo() -> CanvasItemMaterial:
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _crear_rayo(i: int, alfa: float) -> void:
	var r: Polygon2D = Polygon2D.new()
	var ancho: float = _rng.randf_range(14.0, 30.0)
	var incl: float = _rng.randf_range(30.0, 70.0)
	r.polygon = PackedVector2Array([Vector2(0, -150), Vector2(ancho, -150),
		Vector2(ancho * 2.2 + incl, 150), Vector2(incl, 150)])
	var c: Color = Color(0.7, 0.95, 1.0).lerp(tinte, 0.3)
	r.vertex_colors = PackedColorArray([Color(c, alfa), Color(c, alfa), Color(c, 0.0), Color(c, 0.0)])
	r.material = _material_aditivo()
	r.z_index = -4
	r.set_meta(&"base", -MEDIO.x + i * SEPARACION_RAYOS + _rng.randf_range(-20, 20))
	r.set_meta(&"fase", _rng.randf() * TAU)
	add_child(r)
	_rayos.append(r)


func _crear_niebla() -> void:
	var s: Sprite2D = Sprite2D.new()
	var g: Gradient = Gradient.new()
	var c: Color = Color(0.35, 0.5, 0.6).lerp(tinte, 0.4)
	g.set_color(0, Color(c, 0.10))
	g.set_color(1, Color(c, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	s.texture = tex
	s.scale = Vector2(_rng.randf_range(2.5, 4.5), _rng.randf_range(1.2, 2.0))
	s.position = Vector2(_rng.randf_range(-MEDIO.x, MEDIO.x), _rng.randf_range(-MEDIO.y, MEDIO.y))
	s.z_index = -3
	s.set_meta(&"vel", _rng.randf_range(3.0, 7.0) * (1.0 if _rng.randf() < 0.5 else -1.0))
	add_child(s)
	_nieblas.append(s)


func _crear_banco() -> void:
	var banco: Node2D = Node2D.new()
	banco.z_index = -4
	var dir: float = 1.0 if _rng.randf() < 0.5 else -1.0
	var n: int = _rng.randi_range(5, 9)
	for k in n:
		var pez: Polygon2D = Polygon2D.new()
		pez.polygon = PackedVector2Array([Vector2(0, 0), Vector2(-4, -1.6), Vector2(-7, 0),
			Vector2(-9, -1.5), Vector2(-9, 1.5), Vector2(-7, 0), Vector2(-4, 1.6)])
		pez.color = Color(0.03, 0.06, 0.1, 0.75).lerp(Color(tinte * 0.15, 0.75), 0.3)
		pez.position = Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-9, 9))
		pez.scale = Vector2(dir, 1.0) * _rng.randf_range(0.7, 1.1)
		pez.set_meta(&"fase", _rng.randf() * TAU)
		banco.add_child(pez)
	banco.position = Vector2(_rng.randf_range(-MEDIO.x, MEDIO.x), _rng.randf_range(-MEDIO.y * 0.7, MEDIO.y * 0.5))
	banco.set_meta(&"vel", _rng.randf_range(8.0, 15.0) * dir)
	add_child(banco)
	_peces.append(banco)


func _process(delta: float) -> void:
	_t += delta
	var cam_x: float = global_position.x
	for r in _rayos:
		# Parallax suave: los rayos se deslizan un poco al moverse la camara y se mecen despacio
		var base: float = float(r.get_meta(&"base")) - fposmod(cam_x * 0.15, SEPARACION_RAYOS * 4.0)
		r.position.x = wrapf(base, -MEDIO.x - 120.0, MEDIO.x + 60.0)
		r.skew = sin(_t * 0.35 + float(r.get_meta(&"fase"))) * 0.08
		r.modulate.a = 0.75 + 0.25 * sin(_t * 0.4 + float(r.get_meta(&"fase")))
	for s in _nieblas:
		s.position.x += float(s.get_meta(&"vel")) * delta
		s.position.x = wrapf(s.position.x, -MEDIO.x - 140.0, MEDIO.x + 140.0)
	for b in _peces:
		var vel: float = float(b.get_meta(&"vel"))
		b.position.x += vel * delta
		b.position.y += sin(_t * 0.7 + b.position.x * 0.01) * 0.08
		if b.position.x > MEDIO.x + 60.0:
			b.position.x = -MEDIO.x - 60.0
		elif b.position.x < -MEDIO.x - 60.0:
			b.position.x = MEDIO.x + 60.0
		for pez in b.get_children():
			var p: Node2D = pez as Node2D
			p.position.y += sin(_t * 3.0 + float(p.get_meta(&"fase"))) * 0.03
