# iconos_objetos.gd
# Dibujos procedurales (Polygon2D) de frascos, objetos y fragmentos de luz.
# Los usan el HUD de inventario y los objetos tirados en el suelo, asi se ven iguales en ambos.
class_name IconosObjetos
extends RefCounted

const COLOR_VIDA: Color = Color(1.0, 0.55, 0.18)      # liquido ambar-rojizo, como un Estus
const COLOR_VIDA_HONDO: Color = Color(0.85, 0.18, 0.08)
const COLOR_ESENCIA: Color = Color(0.55, 0.35, 1.0)   # liquido violeta-azul
const COLOR_ESENCIA_HONDO: Color = Color(0.25, 0.12, 0.7)
const COLOR_LUZ: Color = Color(1.0, 0.95, 0.7)


static func _poly(padre: Node, pts: PackedVector2Array, color: Color, pos: Vector2 = Vector2.ZERO) -> Polygon2D:
	var p: Polygon2D = Polygon2D.new()
	p.polygon = pts
	p.color = color
	p.position = pos
	padre.add_child(p)
	return p


static func _v(arr: Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i in range(0, arr.size(), 2):
		out.append(Vector2(float(arr[i]), float(arr[i + 1])))
	return out


static func _circulo(r: float, lados: int = 12) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i in lados:
		var a: float = TAU * i / lados
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


## Frasco con liquido. lleno = 0..1 (en el HUD baja cuando quedan pocos).
static func frasco(esencia: bool, vacio: bool = false) -> Node2D:
	var n: Node2D = Node2D.new()
	var vidrio: Color = Color(0.75, 0.9, 1.0, 0.35)
	var borde: Color = Color(0.9, 0.95, 1.0, 0.9)
	# silueta del frasco (cuello corto, cuerpo redondeado)
	var cuerpo: PackedVector2Array = _v([-2, -9, 2, -9, 2, -6, 5, -3, 6, 1, 5, 5, 2, 7, -2, 7, -5, 5, -6, 1, -5, -3, -2, -6])
	_poly(n, _v([-3, -9.5, 3, -9.5, 3, -6, 6, -3, 7, 1, 6, 6, 2.5, 8, -2.5, 8, -6, 6, -7, 1, -6, -3, -3, -6]), borde)
	_poly(n, cuerpo, vidrio)
	if not vacio:
		var c: Color = COLOR_ESENCIA if esencia else COLOR_VIDA
		var h: Color = COLOR_ESENCIA_HONDO if esencia else COLOR_VIDA_HONDO
		var liquido: Polygon2D = _poly(n, _v([-5.5, 0, 5.5, 0, 5, 5, 2, 7, -2, 7, -5, 5]), h)
		liquido.name = "Liquido"
		_poly(n, _v([-5.5, 0, 5.5, 0, 5.2, 2, -5.2, 2]), c)
		_poly(n, _circulo(1.3, 8), Color(1, 1, 1, 0.8), Vector2(-2.5, -2))
	_poly(n, _v([-2.5, -11, 2.5, -11, 2.5, -9, -2.5, -9]), Color(0.45, 0.3, 0.2)) # tapon
	return n


static func objeto(id: String) -> Node2D:
	var n: Node2D = Node2D.new()
	match id:
		"cuchillo_coral":
			_poly(n, _v([-7, 1, 3, -1, 8, 0, 3, 1.5]), Color(1.0, 0.55, 0.5))
			_poly(n, _v([-9, -1.5, -6, -1.5, -6, 2.5, -9, 2.5]), Color(0.5, 0.25, 0.2))
			_poly(n, _v([-6, 0, 6, -0.5, 6, 0.5]), Color(1, 0.85, 0.8))
			n.rotation = -0.6
		"bomba_tinta":
			_poly(n, _circulo(5.5, 12), Color(0.08, 0.06, 0.14), Vector2(0, 1))
			_poly(n, _circulo(4.0, 10), Color(0.22, 0.12, 0.35), Vector2(-0.5, 0.5))
			_poly(n, _circulo(1.3, 6), Color(0.8, 0.7, 1.0), Vector2(-2, -1.5))
			_poly(n, _v([-1, -4, 1, -4, 2, -8, 0, -7]), Color(0.45, 0.8, 0.6))
		"alga_curativa":
			for k in 3:
				var hoja: Polygon2D = _poly(n, _v([0, 6, -2, 0, 0, -7, 2, 0]), Color(0.25, 0.75 - k * 0.1, 0.4))
				hoja.rotation = (k - 1) * 0.5
			_poly(n, _circulo(1.5, 6), Color(1, 0.6, 0.6), Vector2(0, -3))
		"perla_aliento":
			_poly(n, _v([-7, 3, 0, -2, 7, 3, 0, 6]), Color(0.75, 0.7, 0.85))
			_poly(n, _circulo(3.8, 12), Color(0.82, 0.95, 1.0), Vector2(0, -1))
			_poly(n, _circulo(1.4, 6), Color(1, 1, 1), Vector2(-1.2, -2.2))
		_:
			_poly(n, _circulo(4.0), Color(1, 1, 1))
	return n


static func orbe_luz(radio: float) -> Node2D:
	var n: Node2D = Node2D.new()
	_poly(n, _circulo(radio * 2.0, 14), Color(1.0, 0.9, 0.5, 0.18))
	_poly(n, _circulo(radio, 12), Color(1.0, 0.85, 0.45))
	_poly(n, _circulo(radio * 0.55, 10), COLOR_LUZ)
	return n
