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
var _mecer: bool = false   # este trozo lleva el shader de vaiven (plantas, banderas)

const TECHO: Array[String] = ["bandera", "candelabro", "estalactita", "farolillos"]
const MECIDOS: Array[String] = ["bandera", "alga_gigante", "anemona", "palmera", "pasto_foso", "farolillos"]
const SHADER_VAIVEN: Shader = preload("res://shaders/algas_vaiven.gdshader")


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
				and rng.randf() < 0.45:
			tipo = _tipo_suelo(estilo, rng)
			pie = Vector2(cel.x * TAM + rng.randf_range(2.0, 14.0), cel.y * TAM)
		elif not m.solidos.has(abajo) and not m.solidos.has(abajo + Vector2i(0, 1)) and not m.frente.has(abajo) \
				and rng.randf() < 0.28:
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
	# Adornos especiales que pone el generador (alfombras, estandartes, ventanales, geiseres...)
	for e in m.entidades:
		if String(e["t"]) != "deco":
			continue
		var tipo2: String = String(e["tipo"])
		var x: int = int(e["x"])
		var y: int = int(e["y"])
		var pie2: Vector2 = Vector2(x * TAM + TAM * 0.5, (y + 1) * TAM)
		if tipo2 in TECHO:
			pie2.y = y * TAM
		var mecido: bool = tipo2 in MECIDOS
		var k2: String = ("m%d" if mecido else "e%d") % (x / COLUMNAS_TROZO)
		if not trozos.has(k2):
			var d2: DecoracionNivel = DecoracionNivel.new()
			d2._estilo = estilo
			d2._brillo = brillo
			d2._paleta = paleta
			d2._mecer = mecido
			d2.z_index = -2 if tipo2 in ["ventanal", "naufragio", "ruina_arco", "arco_santuario"] else -1
			d2.name = "Decoracion_%s" % k2
			if mecido:
				var mat: ShaderMaterial = ShaderMaterial.new()
				mat.shader = SHADER_VAIVEN
				d2.material = mat
			trozos[k2] = d2
		(trozos[k2] as DecoracionNivel)._piezas.append([tipo2, pie2, 1.0, x * 7919 + y, int(e.get("ancho", 1))])
	for k in trozos.keys():
		padre.add_child(trozos[k])
		(trozos[k] as DecoracionNivel)._crear_motas()


static func _tipo_suelo(estilo: String, rng: RandomNumberGenerator) -> String:
	var opciones: Array[String] = []
	match estilo:
		"ruinas": opciones = ["escombros", "craneo", "vela", "vela", "columna_rota", "pasto", "vela"]
		"abismo": opciones = ["cristales", "cristales", "gusanos_tubo", "costilla", "hongo", "hongo"]
		"algas": opciones = ["pasto", "pasto", "concha", "estrella", "abanico", "percebes", "abanico", "pasto"]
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
		if String(p[0]) in ["cristales", "hongo", "vela", "gusanos_tubo", "abanico", "pasto", "cristal_techo", "estandarte",
				"candelabro", "cristal_grande", "hongo_gigante", "anemona", "ventanal", "farolillos", "coral_grande"]:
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
	_crear_respiraderos()


## Columnas de burbujas que suben desde algunos adornos del suelo (respiraderos del lecho marino).
## Una sola emisora por trozo; el culling del nivel la apaga fuera de pantalla.
func _crear_respiraderos() -> void:
	var puntos: PackedVector2Array = PackedVector2Array()
	for p in _piezas:
		if String(p[0]) in ["percebes", "gusanos_tubo", "concha", "escombros", "costilla", "ancla", "coral_grande", "anemona"] \
				and int(p[3]) % 3 == 0:
			puntos.append(p[1] + Vector2(0, -2))
	if puntos.is_empty():
		return
	var b: CPUParticles2D = CPUParticles2D.new()
	b.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	b.emission_points = puntos
	b.amount = clampi(puntos.size() * 4, 4, 16)
	b.lifetime = 2.6
	b.preprocess = 2.6
	b.direction = Vector2(0, -1)
	b.spread = 6.0
	b.initial_velocity_min = 10.0
	b.initial_velocity_max = 18.0
	b.gravity = Vector2(0, -6)
	b.tangential_accel_min = -6.0
	b.tangential_accel_max = 6.0
	b.scale_amount_min = 0.7
	b.scale_amount_max = 1.5
	var c: Color = Color(0.8, 0.97, 1.0)
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(c, 0.0))
	g.add_point(0.15, Color(c, 0.7))
	g.add_point(0.8, Color(c, 0.45))
	g.set_color(1, Color(c, 0.0))
	b.color_ramp = g
	add_child(b)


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
		if p.size() > 4 and _especial(tipo, o, r, int(p[4])):
			continue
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


# ---------- Adornos especiales (pedido del 1-dic: templo majestuoso, cueva, algas, superficie) ----------

func _especial(tipo: String, o: Vector2, r: RandomNumberGenerator, ancho: int) -> bool:
	var oro: Color = Color(0.92, 0.74, 0.32)
	var rojo: Color = Color(0.55, 0.08, 0.1)
	var piedra: Color = _col("base", Color(0.4, 0.4, 0.45))
	var claro: Color = _col("claro", Color(0.7, 0.7, 0.75))
	var oscuro: Color = _col("oscuro", Color(0.15, 0.15, 0.2))
	match tipo:
		"alfombra":
			var w: float = maxf(1.0, float(ancho)) * TAM
			var x0: float = o.x - TAM * 0.5
			draw_rect(Rect2(Vector2(x0, o.y - 2.0), Vector2(w, 2.0)), rojo)
			draw_rect(Rect2(Vector2(x0, o.y - 2.0), Vector2(w, 0.6)), oro)
			var x: float = x0 + 4.0
			while x < x0 + w - 4.0:
				draw_rect(Rect2(Vector2(x, o.y - 1.4), Vector2(2, 0.8)), oro.darkened(0.2))
				x += 8.0
		"bandera":
			var largo: float = r.randf_range(34.0, 54.0)
			var c: Color = [rojo, Color(0.15, 0.2, 0.45), Color(0.3, 0.12, 0.35)][r.randi_range(0, 2)]
			draw_line(o + Vector2(-7, 2), o + Vector2(7, 2), Color(0.45, 0.35, 0.2), 1.5)
			draw_line(o + Vector2(0, 0), o + Vector2(0, 2), Color(0.3, 0.25, 0.2), 1.0)
			draw_colored_polygon(PackedVector2Array([o + Vector2(-6, 2), o + Vector2(6, 2), o + Vector2(6, largo),
				o + Vector2(0, largo - 6), o + Vector2(-6, largo)]), c)
			draw_line(o + Vector2(-6, 4), o + Vector2(6, 4), oro, 1.0)
			draw_line(o + Vector2(-5, 3), o + Vector2(-5, largo - 1), c.lightened(0.15), 0.7)
			# Emblema: ojo del abismo dorado
			var em: Vector2 = o + Vector2(0, largo * 0.45)
			draw_circle(em, 3.2, oro)
			draw_circle(em, 1.8, c.darkened(0.3))
			draw_circle(em, 0.8, _brilla(Color(1.0, 0.85, 0.45), 0.8))
		"ventanal":
			# Ventanal gotico con luz que entra en diagonal
			var vw: float = 22.0
			var vh: float = 52.0
			var base_v: Vector2 = o + Vector2(0, -TAM)
			var pts: PackedVector2Array = PackedVector2Array()
			pts.append(base_v + Vector2(-vw * 0.5, vh))
			for k in 9:
				var a: float = PI + PI * float(k) / 8.0
				pts.append(base_v + Vector2(cos(a) * vw * 0.5, sin(a) * vw * 0.5 + 8.0))
			pts.append(base_v + Vector2(vw * 0.5, vh))
			draw_colored_polygon(pts, piedra.darkened(0.4))
			var vidrio: Color = _brilla(Color(0.55, 0.75, 1.0, 0.75), 1.1)
			var inner: PackedVector2Array = PackedVector2Array()
			for q in pts:
				inner.append(base_v + (q - base_v) * 0.82 + Vector2(0, 4))
			draw_colored_polygon(inner, vidrio)
			draw_line(base_v + Vector2(0, -2), base_v + Vector2(0, vh), piedra.darkened(0.5), 1.5)
			draw_line(base_v + Vector2(-vw * 0.4, vh * 0.45), base_v + Vector2(vw * 0.4, vh * 0.45), piedra.darkened(0.5), 1.0)
			draw_circle(base_v + Vector2(0, 6), 3.0, _brilla(Color(1.0, 0.5, 0.6, 0.8), 1.0))
			# Rayo de luz
			draw_colored_polygon(PackedVector2Array([base_v + Vector2(-vw * 0.4, vh * 0.2), base_v + Vector2(vw * 0.4, vh * 0.2),
				base_v + Vector2(vw * 1.6, vh * 1.9), base_v + Vector2(-vw * 0.2, vh * 1.9)]), Color(0.7, 0.85, 1.0, 0.07))
		"candelabro":
			var cl: float = r.randf_range(10.0, 22.0)
			draw_line(o, o + Vector2(0, cl), Color(0.35, 0.32, 0.28), 1.0)
			var cc: Vector2 = o + Vector2(0, cl)
			draw_line(cc + Vector2(-9, 2), cc + Vector2(9, 2), Color(0.55, 0.45, 0.25), 1.5)
			draw_arc(cc + Vector2(0, -2), 9.0, 0.3, PI - 0.3, 10, Color(0.55, 0.45, 0.25), 1.0)
			for k in 5:
				var vx: float = -8.0 + float(k) * 4.0
				draw_rect(Rect2(cc + Vector2(vx - 0.7, -1.5), Vector2(1.4, 3.5)), Color(0.9, 0.86, 0.75))
				draw_circle(cc + Vector2(vx, -2.5), 1.1, _brilla(Color(1.0, 0.8, 0.4), 1.0))
			draw_circle(cc, 16.0, _brilla(Color(1.0, 0.65, 0.25, 0.08)))
		"altar_templo":
			# Losa del altar donde despierta el gusano, con runas
			draw_rect(Rect2(o + Vector2(-26, -3), Vector2(60, 3)), claro.darkened(0.2))
			for k in 6:
				draw_rect(Rect2(o + Vector2(-22 + k * 10, -2.4), Vector2(3, 1.2)), _brilla(Color(0.5, 0.9, 1.0, 0.8), 0.9))
		"arco_santuario":
			var aw: float = 34.0
			var ah: float = 46.0
			draw_rect(Rect2(o + Vector2(-aw * 0.5 - 4, -ah), Vector2(5, ah)), piedra.lightened(0.1))
			draw_rect(Rect2(o + Vector2(aw * 0.5 - 1, -ah), Vector2(5, ah)), piedra.lightened(0.1))
			draw_arc(o + Vector2(0.5, -ah), aw * 0.5 + 1.5, PI, TAU, 14, piedra.lightened(0.1), 4.0)
			draw_circle(o + Vector2(0, -ah - aw * 0.5), 2.5, _brilla(Color(0.6, 0.95, 1.0), 0.9))
			draw_circle(o + Vector2(0, -ah * 0.5), 26.0, _brilla(Color(0.5, 0.9, 1.0, 0.05)))
		"estalactita":
			var sl: float = r.randf_range(6.0, 16.0)
			var sw: float = r.randf_range(3.0, 6.0)
			draw_colored_polygon(PackedVector2Array([o + Vector2(-sw, 0), o + Vector2(sw, 0), o + Vector2(r.randf_range(-1, 1), sl)]), piedra.darkened(0.15))
			draw_line(o + Vector2(-sw * 0.4, 1), o + Vector2(0, sl * 0.8), claro.darkened(0.3), 0.7)
			draw_circle(o + Vector2(0, sl + 1.5), 0.8, _brilla(Color(0.7, 0.85, 1.0, 0.7)))   # gota
		"estalagmita":
			var gl: float = r.randf_range(7.0, 13.0)
			draw_colored_polygon(PackedVector2Array([o + Vector2(-6, 0), o + Vector2(6, 0), o + Vector2(r.randf_range(-1.5, 1.5), -gl)]), piedra.darkened(0.1))
			draw_line(o + Vector2(-2, 0), o + Vector2(0, -gl * 0.8), claro.darkened(0.3), 0.7)
		"cristal_grande":
			var cg: Color = _brilla(_col("brillo", Color(0.5, 0.9, 1.0)), 0.9)
			for k in 5:
				var cx: float = r.randf_range(-8, 8)
				var ch: float = r.randf_range(10, 26)
				var inc: float = r.randf_range(-5, 5)
				draw_colored_polygon(PackedVector2Array([o + Vector2(cx - 3, 0), o + Vector2(cx + inc - 1, -ch), o + Vector2(cx + inc + 1, -ch - 2),
					o + Vector2(cx + 3, 0)]), cg.lerp(Color.WHITE, r.randf() * 0.4))
			draw_circle(o + Vector2(0, -10), 26.0, Color(cg.r, cg.g, cg.b, 0.07))
		"hongo_gigante":
			var hc: Color = _brilla(_col("acento", Color(0.6, 0.3, 0.9)).lerp(Color(0.4, 0.9, 1.0), 0.3), 0.9)
			draw_line(o, o + Vector2(1, -18), claro.darkened(0.2), 3.0)
			draw_colored_polygon(PackedVector2Array([o + Vector2(-13, -16), o + Vector2(-8, -24), o + Vector2(0, -27),
				o + Vector2(8, -24), o + Vector2(13, -16)]), hc)
			for k in 5:
				draw_circle(o + Vector2(-8 + k * 4, -19 + absf(k - 2.0)), 0.9, Color(1, 1, 1, 0.7))
			draw_circle(o + Vector2(0, -20), 22.0, Color(hc.r, hc.g, hc.b, 0.07))
		"pasto_foso":
			for k in 4:
				var px: float = r.randf_range(-6, 22)
				draw_line(o + Vector2(px, 0), o + Vector2(px + r.randf_range(-2, 2), -r.randf_range(5, 10)), _col("vegetal", Color(0.3, 0.7, 0.35)), 1.0)
		"coral_grande":
			var colores: Array[Color] = [Color(1.0, 0.45, 0.5), Color(1.0, 0.65, 0.3), Color(0.75, 0.4, 1.0), Color(0.4, 0.9, 0.85)]
			var cco: Color = colores[r.randi_range(0, 3)]
			_rama(o, -PI / 2.0, 14.0, 3, cco, r)
		"alga_gigante":
			var ah2: float = r.randf_range(40.0, 80.0)
			var vc: Color = _col("vegetal", Color(0.25, 0.7, 0.3))
			var pts2: PackedVector2Array = PackedVector2Array()
			for k in 12:
				var a2: float = float(k) / 11.0
				pts2.append(o + Vector2(sin(a2 * 5.0 + r.randf()) * 3.0, -a2 * ah2))
			draw_polyline(pts2, vc.darkened(0.2), 2.0)
			for k in range(2, 12, 2):
				var hoja: Vector2 = pts2[k]
				var lado: float = 1.0 if k % 4 == 0 else -1.0
				draw_colored_polygon(PackedVector2Array([hoja, hoja + Vector2(lado * 7, -2), hoja + Vector2(lado * 3, -5)]), vc.lightened(0.1))
			draw_circle(pts2[11], 1.5, _brilla(Color(0.9, 1.0, 0.6), 0.8))
		"anemona":
			var an: Color = [Color(1.0, 0.4, 0.6), Color(0.6, 0.5, 1.0), Color(1.0, 0.7, 0.3)][r.randi_range(0, 2)]
			draw_colored_polygon(PackedVector2Array([o + Vector2(-5, 0), o + Vector2(-4, -5), o + Vector2(4, -5), o + Vector2(5, 0)]), an.darkened(0.4))
			for k in 9:
				var a3: float = -PI / 2.0 + (float(k) - 4.0) * 0.28
				var tip: Vector2 = o + Vector2(0, -5) + Vector2(cos(a3), sin(a3)) * r.randf_range(7, 11)
				draw_line(o + Vector2(0, -5), tip, _brilla(an, 0.8), 1.2)
				draw_circle(tip, 1.0, _brilla(an.lightened(0.3), 0.9))
		"naufragio":
			# Casco de un barco hundido medio enterrado
			var mad: Color = Color(0.4, 0.28, 0.18)
			draw_colored_polygon(PackedVector2Array([o + Vector2(-40, 0), o + Vector2(-36, -14), o + Vector2(-10, -20),
				o + Vector2(24, -18), o + Vector2(42, -8), o + Vector2(44, 0)]), mad)
			for k in 5:
				draw_line(o + Vector2(-34 + k * 15, -1), o + Vector2(-30 + k * 15, -17), mad.darkened(0.35), 1.0)
			draw_line(o + Vector2(2, -19), o + Vector2(10, -58), mad.darkened(0.2), 2.5)    # mastil roto
			draw_colored_polygon(PackedVector2Array([o + Vector2(10, -54), o + Vector2(28, -46), o + Vector2(12, -34)]), Color(0.75, 0.7, 0.58, 0.8))
		"palmera":
			var tr: Color = Color(0.45, 0.33, 0.2)
			var top: Vector2 = o + Vector2(r.randf_range(-6, 6), -r.randf_range(34, 50))
			var tronco: PackedVector2Array = PackedVector2Array()
			for k in 8:
				var a4: float = float(k) / 7.0
				tronco.append(o.lerp(top, a4) + Vector2(sin(a4 * PI) * 4.0, 0))
			draw_polyline(tronco, tr, 3.0)
			for k in 6:
				var a5: float = -PI + float(k) * PI / 5.0
				var hoja2: PackedVector2Array = PackedVector2Array()
				for j in 6:
					var t2: float = float(j) / 5.0
					hoja2.append(top + Vector2(cos(a5) * 18.0 * t2, sin(a5) * 6.0 * t2 + t2 * t2 * 9.0))
				draw_polyline(hoja2, Color(0.3, 0.62, 0.25), 2.0)
		"ruina_arco":
			var rp: Color = Color(0.78, 0.72, 0.6)
			draw_rect(Rect2(o + Vector2(-22, -40), Vector2(7, 40)), rp)
			draw_rect(Rect2(o + Vector2(15, -26), Vector2(7, 26)), rp)
			draw_arc(o + Vector2(0, -40), 18.5, PI, PI * 1.55, 8, rp, 7.0)
			draw_line(o + Vector2(-20, -30), o + Vector2(-17, -12), rp.darkened(0.3), 0.8)
		"fardos":
			draw_rect(Rect2(o + Vector2(-6, -7), Vector2(9, 7)), Color(0.5, 0.38, 0.25))
			draw_rect(Rect2(o + Vector2(2, -5), Vector2(7, 5)), Color(0.42, 0.3, 0.2))
			draw_circle(o + Vector2(-2, -10), 3.0, Color(0.6, 0.5, 0.65))
			draw_line(o + Vector2(-6, -4), o + Vector2(3, -4), Color(0.3, 0.2, 0.12), 0.8)
		"farolillos":
			var fw: float = maxf(2.0, float(ancho)) * TAM
			var pts3: PackedVector2Array = PackedVector2Array()
			for k in 9:
				var t3: float = float(k) / 8.0
				pts3.append(o + Vector2(t3 * fw - fw * 0.5, sin(t3 * PI) * 6.0 + 2.0))
			draw_polyline(pts3, Color(0.4, 0.33, 0.25), 0.8)
			for k in range(1, 8, 2):
				var fp: Vector2 = pts3[k] + Vector2(0, 3)
				var fc: Color = [Color(1.0, 0.6, 0.3), Color(1.0, 0.85, 0.4), Color(0.6, 0.9, 1.0)][k % 3]
				draw_circle(fp, 2.0, _brilla(fc, 1.0))
				draw_circle(fp, 7.0, _brilla(Color(fc, 0.08)))
		_:
			return false
	return true


## Rama de coral recursiva (se abre en abanico hacia arriba).
func _rama(o: Vector2, ang: float, largo: float, nivel: int, c: Color, r: RandomNumberGenerator) -> void:
	var fin: Vector2 = o + Vector2(cos(ang), sin(ang)) * largo
	draw_line(o, fin, c.darkened(0.15 * float(3 - nivel)), float(nivel) * 0.9 + 0.6)
	if nivel <= 0:
		draw_circle(fin, 1.2, _brilla(c.lightened(0.3), 0.8))
		return
	_rama(fin, ang - r.randf_range(0.3, 0.6), largo * 0.72, nivel - 1, c, r)
	_rama(fin, ang + r.randf_range(0.3, 0.6), largo * 0.72, nivel - 1, c, r)
