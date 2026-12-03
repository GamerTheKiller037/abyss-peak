# acabado.gd
# "Acabado" de los titeres procedurales (jugador, cascarones, enemigos): antes cada pieza era un
# poligono de un solo color, y se veian planos y muy poligonales. Esto, una sola vez al construir:
#   1. Redondea las esquinas (un paso de Chaikin suave) para que no se vean tan facetados.
#   2. Sombrea cada pieza con colores por vertice: luz arriba-izquierda, sombra abajo-derecha.
#   3. Agrega un borde oscuro fino (contorno) para que cada pieza se separe de las demas.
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
