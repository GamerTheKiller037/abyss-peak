# acabado.gd
# "Acabado" de los titeres procedurales (jugador, cascarones, enemigos): antes cada pieza era un
# poligono de un solo color, y se veian planos y muy poligonales. Esto, una sola vez al construir:
#   1. Redondea las esquinas (un paso de Chaikin suave) para que no se vean tan facetados.
#   2. Sombrea cada pieza con colores por vertice: luz arriba-izquierda, sombra abajo-derecha.
#   3. Agrega un borde oscuro fino (contorno) para que cada pieza se separe de las demas.
#   4. (ronda 10) Brillo: una copia reducida y clara de la pieza, arriba a la izquierda, que
#      le da volumen "humedo"; y en piezas grandes unas manchitas/poros que rompen lo plano.
# No cuesta nada por frame: solo cambia los datos de los Polygon2D (y un Line2D por pieza grande).
class_name Acabado
extends RefCounted

const LUZ: float = 1.22        # multiplicador del color en la parte iluminada
const SOMBRA: float = 0.68     # multiplicador en la parte en sombra
const AREA_MIN: float = 5.0    # piezas mas pequenas (ojos, brillos) se dejan como estan


static func aplicar(raiz: Node, contorno: bool = true) -> void:
	for n in raiz.find_children("*", "Polygon2D", true, false):
		var p: Polygon2D = n as Polygon2D
		if p == null or p.has_meta(&"sin_acabado") or p.polygon.size() < 3:
			continue
		if maxf(p.color.r, maxf(p.color.g, p.color.b)) > 1.0 or p.vertex_colors.size() > 0:
			continue   # piezas que brillan (ojos, luces) o ya sombreadas
		var area: float = absf(_area(p.polygon))
		if area < AREA_MIN or p.z_index >= 3:
			continue
		if p.polygon.size() <= 14:
			p.polygon = _redondear(p.polygon, 0.2)
		_sombrear(p)
		if area > 22.0:
			_brillo(p)
		if area > 70.0:
			_manchas(p, area)
		if contorno and area > 10.0:
			_contorno(p)


static func _area(pts: PackedVector2Array) -> float:
	var a: float = 0.0
	for i in pts.size():
		var j: int = (i + 1) % pts.size()
		a += pts[i].x * pts[j].y - pts[j].x * pts[i].y
	return a * 0.5


## Chaikin con un corte pequeno (k): las esquinas se redondean un poco pero las puntas siguen
## leyendose como puntas (pinzas, espinas).
static func _redondear(pts: PackedVector2Array, k: float) -> PackedVector2Array:
	var res: PackedVector2Array = PackedVector2Array()
	var n: int = pts.size()
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		res.append(a.lerp(b, k))
		res.append(a.lerp(b, 1.0 - k))
	return res


static func _sombrear(p: Polygon2D) -> void:
	var r: Rect2 = Rect2(p.polygon[0], Vector2.ZERO)
	for v in p.polygon:
		r = r.expand(v)
	var alto: float = maxf(r.size.y, 0.001)
	var ancho: float = maxf(r.size.x, 0.001)
	var colores: PackedColorArray = PackedColorArray()
	var base: Color = p.color
	for v in p.polygon:
		var ty: float = (v.y - r.position.y) / alto
		var tx: float = (v.x - r.position.x) / ancho
		var f: float = lerpf(LUZ, SOMBRA, ty) * lerpf(1.06, 0.94, tx)
		colores.append(Color(base.r * f, base.g * f, base.b * f, base.a))
	p.vertex_colors = colores
	p.color = Color.WHITE   # con vertex_colors el color se multiplica: blanco = sin cambio


static func _contorno(p: Polygon2D) -> void:
	var l: Line2D = Line2D.new()
	var puntos: PackedVector2Array = p.polygon.duplicate()
	puntos.append(p.polygon[0])
	l.points = puntos
	l.width = 0.55
	var c: Color = p.vertex_colors[0] if p.vertex_colors.size() > 0 else p.color
	l.default_color = Color(c.r * 0.3, c.g * 0.3, c.b * 0.35, minf(0.85, c.a))
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.antialiased = false
	p.add_child(l)


static func _caja(pts: PackedVector2Array) -> Rect2:
	var r: Rect2 = Rect2(pts[0], Vector2.ZERO)
	for v in pts:
		r = r.expand(v)
	return r


## Reflejo: la misma forma al 55%, desplazada hacia la luz, clara y casi transparente.
static func _brillo(p: Polygon2D) -> void:
	var r: Rect2 = _caja(p.polygon)
	var c: Vector2 = r.get_center()
	var foco: Vector2 = c + Vector2(-r.size.x * 0.14, -r.size.y * 0.2)
	var pts: PackedVector2Array = PackedVector2Array()
	for v in p.polygon:
		pts.append(foco + (v - c) * Vector2(0.55, 0.42))
	var b: Polygon2D = Polygon2D.new()
	b.polygon = pts
	var base: Color = p.vertex_colors[0] if p.vertex_colors.size() > 0 else Color.WHITE
	var claro: Color = base.lerp(Color.WHITE, 0.55)
	var cols: PackedColorArray = PackedColorArray()
	for v in pts:
		var ty: float = clampf((v.y - (foco.y - r.size.y * 0.21)) / maxf(r.size.y * 0.42, 0.001), 0.0, 1.0)
		cols.append(Color(claro.r, claro.g, claro.b, 0.30 * (1.0 - ty) * minf(base.a, 1.0)))
	b.vertex_colors = cols
	b.set_meta(&"sin_acabado", true)
	p.add_child(b)


## Manchitas oscuras deterministas (misma pieza = mismas manchas) dentro de la pieza.
static func _manchas(p: Polygon2D, area: float) -> void:
	var r: Rect2 = _caja(p.polygon)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(r.position.x * 31.0 + r.position.y * 17.0 + area)
	var n: int = clampi(int(area / 60.0), 1, 4)
	var base: Color = p.vertex_colors[p.vertex_colors.size() - 1] if p.vertex_colors.size() > 0 else Color.BLACK
	var hechas: int = 0
	for intento in n * 4:
		if hechas >= n:
			break
		var q: Vector2 = Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y + r.size.y * 0.3, r.end.y))
		if not Geometry2D.is_point_in_polygon(q, p.polygon):
			continue
		var m: Polygon2D = Polygon2D.new()
		var rad: float = rng.randf_range(0.5, 1.1)
		m.polygon = PackedVector2Array([q + Vector2(-rad, 0), q + Vector2(0, -rad * 0.8), q + Vector2(rad, 0), q + Vector2(0, rad * 0.8)])
		m.color = Color(base.r * 0.55, base.g * 0.55, base.b * 0.6, 0.55 * minf(base.a, 1.0))
		m.set_meta(&"sin_acabado", true)
		p.add_child(m)
		hechas += 1
