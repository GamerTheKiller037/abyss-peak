# barras_enemigos.gd
# Barras de vida de los enemigos comunes dibujadas POR ENCIMA del filtro ASCII (antes se
# convertian en caracteres y no se leian). Un solo nodo dibuja todas las barras visibles,
# siguiendo a cada enemigo en pantalla: marco oscuro, relleno rojo y un rastro claro del dano.
# Los enemigos se registran solos al recibir el primer golpe (BarrasEnemigos.registrar).
class_name BarrasEnemigos
extends Control

const CAPA: int = 3

var _lista: Array[EnemigoMarino] = []
var _rastro: Dictionary = {}     # EnemigoMarino -> fraccion mostrada en el rastro
var _espera: Dictionary = {}


static func registrar(e: EnemigoMarino) -> void:
	if e == null or not e.is_inside_tree():
		return
	var b: BarrasEnemigos = null
	for n in e.get_tree().get_nodes_in_group(&"barras_enemigos"):
		b = n as BarrasEnemigos
	if b == null:
		var capa: CanvasLayer = CanvasLayer.new()
		capa.layer = CAPA
		var raiz: Node = e.get_tree().current_scene if e.get_tree().current_scene != null else e.get_tree().root
		raiz.add_child(capa)
		b = BarrasEnemigos.new()
		capa.add_child(b)
	if not b._lista.has(e):
		b._lista.append(e)
		b._rastro[e] = 1.0
	b._espera[e] = 0.5


func _ready() -> void:
	add_to_group(&"barras_enemigos")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	for i in range(_lista.size() - 1, -1, -1):
		var e: EnemigoMarino = _lista[i]
		if not is_instance_valid(e) or e.vida <= 0 or e.is_queued_for_deletion():
			_rastro.erase(e)
			_espera.erase(e)
			_lista.remove_at(i)
			continue
		var f: float = clampf(float(e.vida) / float(maxi(1, e.vida_max)), 0.0, 1.0)
		var esp: float = float(_espera.get(e, 0.0)) - delta
		_espera[e] = esp
		if esp <= 0.0:
			_rastro[e] = maxf(f, float(_rastro.get(e, 1.0)) - delta * 0.9)
		if float(_rastro[e]) < f:
			_rastro[e] = f
	queue_redraw()


func _draw() -> void:
	var vista: Rect2 = get_viewport_rect().grow(20.0)
	for e in _lista:
		if not is_instance_valid(e) or e.has_meta(&"es_jefe"):
			continue   # el jefe usa la barra grande de abajo (BarraJefe)
		var punta: Vector2 = e.get_global_transform_with_canvas() * Vector2(0, e.y_barra)
		if not vista.has_point(punta):
			continue
		var ancho: float = e.ancho_barra
		var r: Rect2 = Rect2((punta - Vector2(ancho * 0.5, 0)).round(), Vector2(ancho, 2.0))
		var f: float = clampf(float(e.vida) / float(maxi(1, e.vida_max)), 0.0, 1.0)
		draw_rect(r.grow(1.0), Color(0.05, 0.04, 0.05, 0.85))
		draw_rect(r, Color(0.22, 0.05, 0.06, 0.9))
		var ras: float = float(_rastro.get(e, f))
		if ras > f:
			draw_rect(Rect2(r.position, Vector2(ancho * ras, 2.0)), Color(1.0, 0.85, 0.6, 0.9))
		draw_rect(Rect2(r.position, Vector2(ancho * f, 2.0)), Color(0.92, 0.2, 0.2))
		draw_rect(Rect2(r.position, Vector2(ancho * f, 0.7)), Color(1.0, 0.6, 0.5, 0.8))
