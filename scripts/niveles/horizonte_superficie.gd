# horizonte_superficie.gd
# Fondo de La Superficie visto DESDE DEBAJO DEL AGUA: aun estas sumergido, pero muy cerca de salir.
# Arriba se ve la superficie del mar ondulando (una franja brillante), el sol deformado por el agua
# y el cielo palido detras; abajo, el agua turquesa que se oscurece y siluetas de rocas lejanas.
#
# Antes era un Parallax2D con scroll 0.12: al saltar, el fondo "saltaba contigo". Ahora el fondo
# sigue a la camara en vertical con MUCHO retraso: en un salto se queda quieto en el mundo (se nota
# que te mueves tu) y solo se recoloca despacio cuando subes o bajas de verdad por el nivel.
# En horizontal se mueve al 12 % de la camara (paralaje lejano).
class_name HorizonteSuperficie
extends Node2D

## Ancho del nivel en pixeles (para repartir las rocas lejanas).
var ancho_px: float = 4000.0
var semilla: int = 1

const SUPERFICIE: float = -88.0      # altura de la franja de la superficie respecto al centro de pantalla
const PARALAJE_X: float = 0.12
const SEGUIMIENTO_Y: float = 0.45     # que tan rapido se recoloca en vertical (1/s)

var _y: float = INF
var _t: float = 0.0
var _lejos: Node2D
var _ola: Line2D
var _ola_brillo: Line2D
var _sol: Node2D
var _material: CanvasItemMaterial


func _ready() -> void:
	z_index = -30
	set_meta(&"ascii_excluir", true)
	_material = CanvasItemMaterial.new()
	_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED   # las antorchas no lo iluminan
	_crear_agua()
	_crear_cielo_y_sol()
	_crear_superficie()
	_crear_rocas()
	# (ronda 10) sin los destellos de la superficie: con el filtro ASCII parpadeaban y mareaban


func _poly(pts: PackedVector2Array, colores: PackedColorArray, padre: Node2D) -> Polygon2D:
	var p: Polygon2D = Polygon2D.new()
	p.polygon = pts
	if colores.size() == 1:
		p.color = colores[0]
	else:
		p.vertex_colors = colores
	p.material = _material
	padre.add_child(p)
	return p


func _franja(y0: float, y1: float, c0: Color, c1: Color) -> void:
	_poly(PackedVector2Array([Vector2(-420, y0), Vector2(420, y0), Vector2(420, y1), Vector2(-420, y1)]),
		PackedColorArray([c0, c0, c1, c1]), self)


func _crear_agua() -> void:
	# De arriba (cielo deformado) a abajo (agua profunda); muy alto para que nunca se vea el borde
	_franja(-700.0, SUPERFICIE - 30.0, Color(0.62, 0.82, 0.86), Color(0.78, 0.9, 0.88))
	_franja(SUPERFICIE - 30.0, SUPERFICIE, Color(0.78, 0.9, 0.88), Color(0.86, 0.97, 0.95))
	_franja(SUPERFICIE, SUPERFICIE + 50.0, Color(0.32, 0.72, 0.78), Color(0.16, 0.5, 0.6))
	_franja(SUPERFICIE + 50.0, SUPERFICIE + 220.0, Color(0.16, 0.5, 0.6), Color(0.05, 0.22, 0.32))
	_franja(SUPERFICIE + 220.0, 900.0, Color(0.05, 0.22, 0.32), Color(0.02, 0.1, 0.16))


func _crear_cielo_y_sol() -> void:
	_sol = Node2D.new()
	_sol.position = Vector2(70, SUPERFICIE - 24.0)
	add_child(_sol)
	for k in 4:
		var r: float = 9.0 + k * 9.0
		_poly(TitereMarino.elipse(r * 1.35, r, 20), PackedColorArray([Color(1.0, 0.96, 0.8, 0.5 - k * 0.11)]), _sol)
	# Rayos que bajan del sol al agua (columnas de luz suaves)
	for k in 5:
		var x: float = -60.0 + k * 34.0
		var ancho: float = 8.0 + float(k % 2) * 6.0
		var c0: Color = Color(1.0, 1.0, 0.9, 0.18)
		var c1: Color = Color(1.0, 1.0, 0.9, 0.0)
		_poly(PackedVector2Array([Vector2(x, SUPERFICIE), Vector2(x + ancho, SUPERFICIE),
				Vector2(x + ancho + 60.0, SUPERFICIE + 210.0), Vector2(x + 30.0, SUPERFICIE + 210.0)]),
			PackedColorArray([c0, c0, c1, c1]), _sol)


func _crear_superficie() -> void:
	_ola = Line2D.new()
	_ola.width = 5.0
	_ola.default_color = Color(0.92, 1.0, 1.0, 0.75)
	_ola.material = _material
	add_child(_ola)
	_ola_brillo = Line2D.new()
	_ola_brillo.width = 1.5
	_ola_brillo.default_color = Color(1.0, 1.0, 1.0, 0.95)
	_ola_brillo.material = _material
	add_child(_ola_brillo)
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 44:
		pts.append(Vector2(-260.0 + i * 12.0, SUPERFICIE))
	_ola.points = pts
	_ola_brillo.points = pts


func _crear_rocas() -> void:
	_lejos = Node2D.new()
	add_child(_lejos)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = semilla + 99
	var ancho_lejos: float = ancho_px * PARALAJE_X + 900.0
	var x: float = -400.0
	while x < ancho_lejos:
		var w: float = rng.randf_range(50.0, 140.0)
		var h: float = rng.randf_range(40.0, 120.0)
		var base_y: float = SUPERFICIE + 230.0
		var c: Color = Color(0.04, 0.17, 0.24, 0.85)
		_poly(PackedVector2Array([Vector2(x, base_y), Vector2(x + w * 0.2, base_y - h * 0.7),
				Vector2(x + w * 0.45, base_y - h), Vector2(x + w * 0.7, base_y - h * 0.6), Vector2(x + w, base_y)]),
			PackedColorArray([c]), _lejos)
		# Algas lejanas sobre la roca
		if rng.randf() < 0.6:
			var a: Line2D = Line2D.new()
			var ax: float = x + w * rng.randf_range(0.3, 0.7)
			var ay: float = base_y - h * 0.8
			a.points = PackedVector2Array([Vector2(ax, ay), Vector2(ax + 3, ay - 14), Vector2(ax - 2, ay - 28)])
			a.width = 2.0
			a.default_color = Color(0.08, 0.3, 0.28, 0.8)
			a.material = _material
			_lejos.add_child(a)
		x += w * rng.randf_range(0.7, 1.4)


func _crear_particulas() -> void:
	# Destellos de la superficie
	var d: CPUParticles2D = CPUParticles2D.new()
	d.amount = 26
	d.lifetime = 1.4
	d.position = Vector2(0, SUPERFICIE)
	d.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	d.emission_rect_extents = Vector2(240, 3)
	d.gravity = Vector2.ZERO
	d.initial_velocity_min = 0.0
	d.initial_velocity_max = 3.0
	d.scale_amount_min = 1.0
	d.scale_amount_max = 2.2
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1, 1, 0.95, 0.0))
	g.add_point(0.5, Color(1, 1, 0.95, 0.95))
	g.set_color(1, Color(1, 1, 0.95, 0.0))
	d.color_ramp = g
	d.material = _material
	add_child(d)


func _process(delta: float) -> void:
	_t += delta
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	var c: Vector2 = cam.get_screen_center_position()
	if _y == INF or absf(c.y - _y) > 400.0:
		_y = c.y   # teletransporte (altar, reaparecer): se recoloca de golpe
	_y = lerpf(_y, c.y, 1.0 - exp(-SEGUIMIENTO_Y * delta))
	_y = clampf(_y, c.y - 70.0, c.y + 70.0)   # en caidas largas no se queda atras del todo
	global_position = Vector2(c.x, _y)
	_lejos.position.x = -c.x * PARALAJE_X
	# La superficie ondula (dos senos) y el sol "tiembla" como visto a traves del agua
	var pts: PackedVector2Array = _ola.points
	for i in pts.size():
		var x: float = pts[i].x
		pts[i].y = SUPERFICIE + sin(_t * 0.7 + x * 0.045) * 1.2 + sin(_t * 0.4 - x * 0.11) * 0.6
	_ola.points = pts
	_ola_brillo.points = pts
	# Ondulacion del sol mas lenta y suave (con ASCII los cambios rapidos se veian como parpadeo)
	_sol.scale = Vector2(1.0 + 0.015 * sin(_t * 0.6), 1.0 + 0.02 * sin(_t * 0.5 + 1.0))
