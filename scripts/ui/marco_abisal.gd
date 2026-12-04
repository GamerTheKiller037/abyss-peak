# marco_abisal.gd
# Adorno de los menus (ronda 10, "que no se vean tan minimalistas"): dibuja alrededor de un
# Control un marco doble con esquinas en forma de garra, rombos, un "ojo" en el centro de arriba
# con dos tentaculos, y un destello que recorre el borde (como luz que pasa por el agua).
# Tambien sirve de separador horizontal (modo SEPARADOR): linea - rombo - linea.
# Solo dibuja lineas (barato); se redibuja cada frame por el destello.
class_name MarcoAbisal
extends Control

enum Modo { MARCO, SEPARADOR }

var objetivo: Control = null     # el control a enmarcar (si es null, se enmarca a si mismo)
var modo: Modo = Modo.MARCO
var margen: float = 3.0
var color: Color = MenuEstilo.CIAN
var _t: float = 0.0


static func enmarcar(control: Control, margen_px: float = 3.0) -> MarcoAbisal:
	var m: MarcoAbisal = MarcoAbisal.new()
	m.objetivo = control
	m.margen = margen_px
	control.add_child(m)
	return m


static func separador(ancho: float = 120.0) -> MarcoAbisal:
	var m: MarcoAbisal = MarcoAbisal.new()
	m.modo = Modo.SEPARADOR
	m.custom_minimum_size = Vector2(ancho, 7)
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return m


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _process(delta: float) -> void:
	_t += delta
	if objetivo != null and objetivo != get_parent():
		visible = objetivo.is_visible_in_tree()
	queue_redraw()


func _rect() -> Rect2:
	if objetivo == null:
		return Rect2(Vector2.ZERO, size)
	return Rect2(objetivo.global_position - global_position, objetivo.size)


func _draw() -> void:
	if modo == Modo.SEPARADOR:
		_dibujar_separador()
		return
	var r: Rect2 = _rect().grow(margen)
	var c: Color = color
	var tenue: Color = Color(c, 0.3)
	# Marco exterior fino (doble borde)
	draw_rect(r.grow(2.0), tenue, false, 1.0)
	# Esquinas en forma de garra + rombo
	var esquinas: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var dirs: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i in 4:
		var e: Vector2 = esquinas[i]
		var d: Vector2 = dirs[i]
		var largo: float = 9.0
		draw_line(e, e + Vector2(d.x * largo, 0), c, 2.0)
		draw_line(e, e + Vector2(0, d.y * largo), c, 2.0)
		draw_line(e + Vector2(d.x * largo, 0), e + Vector2(d.x * (largo + 2.0), d.y * 2.0), c, 1.0)
		draw_line(e + Vector2(0, d.y * largo), e + Vector2(d.x * 2.0, d.y * (largo + 2.0)), c, 1.0)
		_rombo(e - d * 2.0, 2.2, Color(c, 0.9))
	# "Ojo" arriba al centro con dos tentaculos que se mecen
	var arriba: Vector2 = Vector2(r.get_center().x, r.position.y)
	var pulso: float = 0.5 + 0.5 * sin(_t * 2.0)
	_rombo(arriba, 3.5, Color(0.02, 0.06, 0.1, 1.0))
	_rombo(arriba, 3.5, c, false)
	_rombo(arriba, 1.3, Color(1.0, 0.95, 0.7, 0.6 + 0.4 * pulso))
	for lado in [-1.0, 1.0]:
		var pts: PackedVector2Array = PackedVector2Array()
		for k in 7:
			var t: float = float(k) / 6.0
			pts.append(arriba + Vector2(lado * (5.0 + t * 22.0), -sin(t * PI) * 3.0 + sin(_t * 1.5 + t * 4.0) * 0.8 * t))
		draw_polyline(pts, Color(c, 0.75), 1.0)
	# Rombo abajo al centro
	_rombo(Vector2(r.get_center().x, r.end.y), 2.5, Color(c, 0.8))
	# Destello que recorre el borde
	var per: float = 2.0 * (r.size.x + r.size.y)
	var pos: float = fmod(_t * 70.0, per)
	for k in 5:
		var p0: Vector2 = _punto_borde(r, pos - k * 2.0)
		var p1: Vector2 = _punto_borde(r, pos - k * 2.0 - 2.0)
		draw_line(p0, p1, Color(1, 1, 1, 0.8 * (1.0 - k / 5.0)), 1.0)


func _punto_borde(r: Rect2, d: float) -> Vector2:
	var per: float = 2.0 * (r.size.x + r.size.y)
	d = fposmod(d, per)
	if d < r.size.x:
		return r.position + Vector2(d, 0)
	d -= r.size.x
	if d < r.size.y:
		return Vector2(r.end.x, r.position.y + d)
	d -= r.size.y
	if d < r.size.x:
		return Vector2(r.end.x - d, r.end.y)
	d -= r.size.x
	return Vector2(r.position.x, r.end.y - d)


func _rombo(c: Vector2, rad: float, col: Color, relleno: bool = true) -> void:
	var pts: PackedVector2Array = PackedVector2Array([c + Vector2(0, -rad), c + Vector2(rad, 0), c + Vector2(0, rad), c + Vector2(-rad, 0)])
	if relleno:
		draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		draw_polyline(pts, col, 1.0)


func _dibujar_separador() -> void:
	var y: float = size.y * 0.5
	var cx: float = size.x * 0.5
	var brillo: float = 0.6 + 0.4 * sin(_t * 1.6)
	for lado in [-1.0, 1.0]:
		var pts: PackedVector2Array = PackedVector2Array()
		for k in 9:
			var t: float = float(k) / 8.0
			pts.append(Vector2(cx + lado * (6.0 + t * (cx - 8.0)), y + sin(t * 9.0 + _t * 1.2) * 0.8 * t))
		draw_polyline(pts, Color(color, 0.55), 1.0)
		_rombo(Vector2(cx + lado * (cx - 2.0), y), 1.3, Color(color, 0.7))
	_rombo(Vector2(cx, y), 3.0, Color(color, 0.9), false)
	_rombo(Vector2(cx, y), 1.4, Color(1.0, 0.95, 0.7, brillo))
