# borde_pisable.gd
# Dibuja una linea brillante blanco-cian (con un toque del color de la zona) en la cara superior
# de todo bloque o plataforma que se puede pisar. Se ve con el ASCII apagado (F9) y tambien
# refuerza los caracteres "=" que el shader ASCII pone en esas mismas caras.
# Es un unico _draw() estatico: practicamente no cuesta rendimiento.
class_name BordePisable
extends Node2D

const TAM: int = 16

## Color base del borde (fijo en todo el juego para que el jugador aprenda que "lo brillante se pisa").
@export var color_borde: Color = Color(0.78, 1.0, 1.0)
## Cuanto se mezcla con el color de la zona (0 = blanco-cian puro).
@export_range(0.0, 1.0) var tinte_zona: float = 0.25
## Oscuridad del CanvasModulate del nivel: se compensa para que el borde no se apague en salas oscuras.
var oscuridad: Color = Color.WHITE
var color_zona: Color = Color.WHITE

var _tramos: Array[Rect2] = []


## celdas: Dictionary Vector2i -> indice de tile (mapa.solidos)
func configurar(celdas: Dictionary, zona: Color, modulo: Color) -> void:
	color_zona = zona
	oscuridad = modulo
	_tramos.clear()
	# Agrupa celdas contiguas en tramos horizontales para dibujar pocos rectangulos
	var tops: Array[Vector2i] = []
	for c in celdas.keys():
		var v: Vector2i = c
		if not celdas.has(v + Vector2i(0, -1)):
			tops.append(v)
	tops.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	var i: int = 0
	while i < tops.size():
		var ini: Vector2i = tops[i]
		var fin: int = ini.x
		while i + 1 < tops.size() and tops[i + 1].y == ini.y and tops[i + 1].x == fin + 1:
			i += 1
			fin += 1
		_tramos.append(Rect2(float(ini.x * TAM), float(ini.y * TAM), float((fin - ini.x + 1) * TAM), 1.0))
		i += 1
	queue_redraw()


func _draw() -> void:
	var base: Color = color_borde.lerp(color_zona, tinte_zona)
	# Compensa el CanvasModulate (multiplica todo el canvas) para conservar el brillo
	var comp: Color = Color(
		base.r / maxf(oscuridad.r, 0.25),
		base.g / maxf(oscuridad.g, 0.25),
		base.b / maxf(oscuridad.b, 0.25), 1.0)
	var halo: Color = Color(comp.r, comp.g, comp.b, 0.28)
	for r in _tramos:
		draw_rect(Rect2(r.position + Vector2(0, -1), Vector2(r.size.x, 1.0)), halo)
		draw_rect(r, comp)
		draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, 1.0)), Color(comp.r, comp.g, comp.b, 0.45))
