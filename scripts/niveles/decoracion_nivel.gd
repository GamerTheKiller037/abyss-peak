# decoracion_nivel.gd
# Mas ambientacion en todos los niveles (pedido del 1-dic), dibujada por codigo y BARATA:
# cada trozo del mapa (32 columnas) es un solo nodo que dibuja todos sus adornos una vez
# en _draw(); Godot no lo vuelve a dibujar ni lo procesa cada frame, y lo recorta fuera de camara.
#
# Adornos por zona:
#   ruinas      escombros, craneos, velas, estandartes rotos y raices colgando
#   abismo      racimos de cristal que brillan, gusanos tubo, costillas gigantes y hongos
#   algas       pasto marino, conchas, estrellas de mar, abanicos de coral y piedras con percebes
#   superficie  tablones de naufragio, cuerdas, anclas, botellas y conchas
class_name DecoracionNivel
extends Node2D

const TAM: float = 16.0
const COLUMNAS_TROZO: int = 32

var _piezas: Array = []    # [tipo, Vector2 posicion (pie), escala, semilla]
var _estilo: String = "ruinas"
var _brillo: float = 1.0   # compensa la oscuridad del CanvasModulate en lo que debe brillar
var _paleta: Dictionary = {}


## Crea un trozo de decoracion por cada 32 columnas del mapa y lo agrega a "padre".
static func crear(padre: Node, m: MapaNivel, estilo: String, paleta: Dictionary, oscuridad: Color, semilla: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = semilla * 13 + 5
	var trozos: Dictionary = {}
	var brillo: float = clampf(1.0 / maxf(0.2, (oscuridad.r + oscuridad.g + oscuridad.b) / 3.0), 1.0, 3.5)
	for c in m.solidos.keys():
		var cel: Vector2i = c
		var arriba: Vector2i = cel + Vector2i(0, -1)
		var abajo: Vector2i = cel + Vector2i(0, 1)
		var t: int = int(m.solidos[cel])
		if t == GeneradorTiles.T.PLATAFORMA or t == GeneradorTiles.T.FALSA:
			continue
		var tipo: String = ""
		var pie: Vector2 = Vector2.ZERO
		if not m.solidos.has(arriba) and not m.solidos.has(arriba + Vector2i(0, -1)) and not m.frente.has(arriba) \
				and rng.randf() < 0.26:
			tipo = _tipo_suelo(estilo, rng)
			pie = Vector2(cel.x * TAM + rng.randf_range(2.0, 14.0), cel.y * TAM)
		elif not m.solidos.has(abajo) and not m.solidos.has(abajo + Vector2i(0, 1)) and not m.frente.has(abajo) \
				and rng.randf() < 0.15:
			tipo = _tipo_techo(estilo, rng)
			pie = Vector2(cel.x * TAM + rng.randf_range(2.0, 14.0), (cel.y + 1) * TAM)
		if tipo == "":
			continue
		var k: int = cel.x / COLUMNAS_TROZO
		if not trozos.has(k):
			var d: DecoracionNivel = DecoracionNivel.new()
			d._estilo = estilo
			d._brillo = brillo
			d._paleta = paleta
			d.z_index = -1
			d.name = "Decoracion_%d" % k
			trozos[k] = d
		(trozos[k] as DecoracionNivel)._piezas.append([tipo, pie, rng.randf_range(0.75, 1.25), rng.randi()])
	for k in trozos.keys():
		padre.add_child(trozos[k])
		(trozos[k] as DecoracionNivel)._crear_motas()


static func _tipo_suelo(estilo: String, rng: RandomNumberGenerator) -> String:
	var opciones: Array[String] = []
	match estilo:
		"ruinas": opciones = ["escombros", "escombros", "craneo", "vela", "columna_rota", "pasto"]
		"abismo": opciones = ["cristales", "cristales", "gusanos_tubo", "costilla", "hongo", "hongo"]
		"algas": opciones = ["pasto", "pasto", "concha", "estrella", "abanico", "percebes"]
		_: opciones = ["tablon", "concha", "ancla", "botella", "pasto", "escombros"]
	return opciones[rng.randi_range(0, opciones.size() - 1)]


static func _tipo_techo(estilo: String, rng: RandomNumberGenerator) -> String:
	match estilo:
		"ruinas": return ["raices", "estandarte", "raices"][rng.randi_range(0, 2)]
		"abismo": return ["raices", "cristal_techo"][rng.randi_range(0, 1)]
		"algas": return ["raices", "raices"][0]
		_: return ["cuerda", "raices"][rng.randi_range(0, 1)]


## Motas bioluminiscentes que flotan sobre algunos adornos (una sola emisora por trozo, barata).
func _crear_motas() -> void:
	var puntos: PackedVector2Array = PackedVector2Array()
	for p in _piezas:
		if String(p[0]) in ["cristales", "hongo", "vela", "gusanos_tubo", "abanico", "pasto", "cristal_techo", "estandarte"]:
			puntos.append(p[1] + Vector2(0, -6))
	if puntos.size() < 2:
		return
	var m: CPUParticles2D = CPUParticles2D.new()
	m.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	m.emission_points = puntos
	m.amount = clampi(puntos.size() * 2, 4, 24)
	m.lifetime = 3.5
	m.preprocess = 3.5
	m.direction = Vector2(0, -1)
	m.spread = 60.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 7.0
	m.gravity = Vector2(0, -2)
	m.tangential_accel_min = -3.0
	m.tangential_accel_max = 3.0
	m.scale_amount_min = 0.8
	m.scale_amount_max = 1.6
	var c: Color = _brilla(_col("brillo", Color(0.6, 0.95, 1.0)), 0.9)
	if _estilo == "ruinas":
		c = _brilla(Color(1.0, 0.7, 0.35), 0.9)
	var r: Gradient = Gradient.new()
	r.set_color(0, Color(c, 0.0))
	r.add_point(0.3, Color(c, 0.85))
	r.set_color(1, Color(c, 0.0))
	m.color_ramp = r
	add_child(m)


func _col(clave: String, defecto: Color) -> Color:
	return _paleta.get(clave, defecto)


func _brilla(c: Color, fuerza: float = 1.0) -> Color:
	return Color(c.r * _brillo * fuerza, c.g * _brillo * fuerza, c.b * _brillo * fuerza, c.a)


func _draw() -> void:
	var base: Color = _col("base", Color(0.4, 0.4, 0.45))
	var oscuro: Color = _col("oscuro", Color(0.15, 0.15, 0.2))
	var claro: Color = _col("claro", Color(0.7, 0.7, 0.75))
	var vegetal: Color = _col("vegetal", Color(0.2, 0.55, 0.35))
	var acento: Color = _col("acento", Color(0.6, 0.3, 0.8))
	var hueso: Color = Color(0.78, 0.74, 0.62)
	for p in _piezas:
		var tipo: String = p[0]
		var o: Vector2 = p[1]
		var e: float = p[2]
		var r: RandomNumberGenerator = RandomNumberGenerator.new()
		r.seed = int(p[3])
		match tipo:
			"escombros":
				for k in r.randi_range(2, 4):
					var c: Vector2 = o + Vector2(r.randf_range(-6, 6), -r.randf_range(1, 3)) * e
					var t: float = r.randf_range(1.5, 3.5) * e
					draw_colored_polygon(PackedVector2Array([c + Vector2(-t, t * 0.6), c + Vector2(-t * 0.4, -t * 0.7),
						c + Vector2(t * 0.8, -t * 0.4), c + Vector2(t, t * 0.6)]), base.lerp(oscuro, r.randf() * 0.6))
			"craneo":
				draw_circle(o + Vector2(0, -3.5) * e, 3.2 * e, hueso)
				draw_rect(Rect2(o + Vector2(-2, -1.2) * e, Vector2(4, 1.5) * e), hueso)
				draw_circle(o + Vector2(-1.2, -3.8) * e, 0.9 * e, Color(0.05, 0.04, 0.04))
				draw_circle(o + Vector2(1.2, -3.8) * e, 0.9 * e, Color(0.05, 0.04, 0.04))
			"vela":
				draw_rect(Rect2(o + Vector2(-1, -5) * e, Vector2(2, 5) * e), Color(0.85, 0.82, 0.7))
				draw_circle(o + Vector2(0, -6.5) * e, 1.6 * e, _brilla(Color(1.0, 0.75, 0.35, 0.9), 0.9))
				draw_circle(o + Vector2(0, -6.5) * e, 4.0 * e, _brilla(Color(1.0, 0.6, 0.2, 0.12)))
			"columna_rota":
				draw_rect(Rect2(o + Vector2(-3, -10) * e, Vector2(6, 10) * e), base.lerp(claro, 0.3))
				draw_colored_polygon(PackedVector2Array([o + Vector2(-3, -10) * e, o + Vector2(3, -12) * e,
					o + Vector2(3, -10) * e]), base.lerp(claro, 0.3))
				draw_line(o + Vector2(-1, -9) * e, o + Vector2(0, -3) * e, oscuro, 1.0)
			"pasto":
				for k in r.randi_range(3, 6):
					var x: float = r.randf_range(-5, 5) * e
					var h: float = r.randf_range(3, 8) * e
					draw_line(o + Vector2(x, 0), o + Vector2(x + r.randf_range(-2, 2), -h), vegetal.lerp(claro, r.randf() * 0.3), 1.0)
			"cristales":
				var cc: Color = _brilla(_col("brillo", Color(0.5, 0.9, 1.0)), 0.8)
				for k in r.randi_range(2, 4):
					var x2: float = r.randf_range(-4, 4) * e
					var h2: float = r.randf_range(4, 10) * e
					var inc: float = r.randf_range(-2, 2)
					draw_colored_polygon(PackedVector2Array([o + Vector2(x2 - 1.5, 0), o + Vector2(x2 + inc, -h2),
						o + Vector2(x2 + 1.5, 0)]), cc.lerp(Color.WHITE, r.randf() * 0.3))
				draw_circle(o + Vector2(0, -4) * e, 8.0 * e, Color(cc.r, cc.g, cc.b, 0.08))
			"gusanos_tubo":
				for k in r.randi_range(2, 4):
					var x3: float = r.randf_range(-5, 5) * e
					var h3: float = r.randf_range(4, 9) * e
					draw_line(o + Vector2(x3, 0), o + Vector2(x3, -h3), hueso.lerp(oscuro, 0.3), 2.0)
					draw_circle(o + Vector2(x3, -h3), 1.6, _brilla(Color(0.9, 0.2, 0.3), 0.7))
			"costilla":
				for k in 3:
					var x4: float = (k - 1) * 4.0 * e
					var pts: PackedVector2Array = PackedVector2Array()
					for j in 6:
						var a: float = j / 5.0
						pts.append(o + Vector2(x4 + sin(a * 2.2) * 5.0 * e, -a * 14.0 * e))
					draw_polyline(pts, hueso, 1.5)
			"hongo":
				var hc: Color = _brilla(acento.lerp(Color(0.4, 0.9, 1.0), 0.4), 0.8)
				draw_line(o, o + Vector2(0, -4) * e, claro, 1.0)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-3.5, -4) * e, o + Vector2(0, -7) * e,
					o + Vector2(3.5, -4) * e]), hc)
				draw_circle(o + Vector2(0, -5) * e, 6.0 * e, Color(hc.r, hc.g, hc.b, 0.07))
			"concha":
				var cs: Color = Color(0.95, 0.8, 0.75)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-4, 0) * e, o + Vector2(-3, -3) * e, o + Vector2(0, -4.5) * e,
					o + Vector2(3, -3) * e, o + Vector2(4, 0) * e]), cs)
				for k in 3:
					draw_line(o, o + Vector2((k - 1) * 2.5, -4) * e, cs.darkened(0.3), 0.6)
			"estrella":
				var es: PackedVector2Array = PackedVector2Array()
				for k in 10:
					var a2: float = TAU * k / 10.0 - PI / 2.0
					var rr: float = (3.5 if k % 2 == 0 else 1.4) * e
					es.append(o + Vector2(0, -2) + Vector2(cos(a2), sin(a2)) * rr)
				draw_colored_polygon(es, Color(0.95, 0.45, 0.3))
			"abanico":
				for k in 7:
					var a3: float = -PI / 2.0 + (k - 3) * 0.28
					draw_line(o, o + Vector2(cos(a3), sin(a3)) * 9.0 * e, acento.lerp(Color(1, 0.5, 0.6), 0.5), 1.0)
			"percebes":
				draw_colored_polygon(PackedVector2Array([o + Vector2(-5, 0) * e, o + Vector2(-3, -4) * e, o + Vector2(3, -5) * e,
					o + Vector2(5, 0) * e]), base)
				for k in 4:
					draw_circle(o + Vector2(r.randf_range(-3, 3), -r.randf_range(2, 4)) * e, 0.9, hueso)
			"tablon":
				draw_set_transform(o + Vector2(0, -1.5), r.randf_range(-0.25, 0.25), Vector2.ONE)
				draw_rect(Rect2(Vector2(-7, -1.5) * e, Vector2(14, 3) * e), Color(0.42, 0.3, 0.2))
				draw_line(Vector2(-5, 0) * e, Vector2(5, 0) * e, Color(0.3, 0.2, 0.12), 0.6)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"ancla":
				var ac: Color = Color(0.35, 0.33, 0.3)
				draw_line(o + Vector2(0, -12) * e, o + Vector2(0, -1) * e, ac, 1.5)
				draw_arc(o + Vector2(0, -4) * e, 4.0 * e, 0.0, PI, 8, ac, 1.5)
				draw_line(o + Vector2(-3, -10) * e, o + Vector2(3, -10) * e, ac, 1.5)
			"botella":
				draw_colored_polygon(PackedVector2Array([o + Vector2(-2, 0), o + Vector2(-2, -5) * e, o + Vector2(-0.8, -7) * e,
					o + Vector2(0.8, -7) * e, o + Vector2(2, -5) * e, o + Vector2(2, 0)]), Color(0.3, 0.6, 0.45, 0.8))
			"raices":
				for k in r.randi_range(2, 4):
					var x5: float = r.randf_range(-6, 6)
					var pts2: PackedVector2Array = PackedVector2Array()
					var largo: float = r.randf_range(8, 22) * e
					for j in 6:
						var a4: float = j / 5.0
						pts2.append(o + Vector2(x5 + sin(a4 * 3.0 + x5) * 2.0, a4 * largo))
					draw_polyline(pts2, vegetal.lerp(oscuro, 0.5), 1.0)
			"estandarte":
				var ec: Color = acento.lerp(Color(0.5, 0.1, 0.1), 0.5)
				draw_line(o + Vector2(-5, 1), o + Vector2(5, 1), Color(0.3, 0.25, 0.2), 1.0)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-4, 1), o + Vector2(4, 1), o + Vector2(4, 14) * e,
					o + Vector2(1, 11) * e, o + Vector2(-1, 15) * e, o + Vector2(-4, 12) * e]), ec)
				draw_circle(o + Vector2(0, 6) * e, 1.8, _brilla(Color(0.9, 0.75, 0.4), 0.7))
			"cristal_techo":
				var ct: Color = _brilla(_col("brillo", Color(0.5, 0.9, 1.0)), 0.7)
				for k in r.randi_range(2, 3):
					var x6: float = r.randf_range(-4, 4) * e
					draw_colored_polygon(PackedVector2Array([o + Vector2(x6 - 1.5, 0), o + Vector2(x6, r.randf_range(5, 10) * e),
						o + Vector2(x6 + 1.5, 0)]), ct)
			"cuerda":
				var pts3: PackedVector2Array = PackedVector2Array()
				var l2: float = r.randf_range(10, 24) * e
				for j in 8:
					var a5: float = j / 7.0
					pts3.append(o + Vector2(sin(a5 * PI) * 3.0, a5 * l2))
				draw_polyline(pts3, Color(0.55, 0.45, 0.3), 1.0)
