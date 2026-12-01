# fundido.gd
# Pantalla negra a toda la ventana (como una pantalla de carga corta). Se usa al descansar en un
# altar, al cruzar la niebla del jefe y en las cinematicas, para que no se vea como reaparecen
# los enemigos de golpe.
#   await Fundido.cubrir(get_tree(), 0.4)    -> la pantalla queda en negro
#   await Fundido.descubrir(get_tree(), 0.6) -> vuelve a verse el juego (y el nodo se borra)
class_name Fundido
extends CanvasLayer

var _rect: ColorRect


static func _obtener(arbol: SceneTree) -> Fundido:
	for n in arbol.get_nodes_in_group(&"fundido"):
		if is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			return n as Fundido
	var f: Fundido = Fundido.new()
	arbol.root.add_child(f)
	return f


func _init() -> void:
	layer = 90   # por encima del HUD y del filtro ASCII
	add_to_group(&"fundido")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


static func cubrir(arbol: SceneTree, duracion: float, color: Color = Color.BLACK) -> void:
	var f: Fundido = _obtener(arbol)
	f._rect.color = Color(color, f._rect.color.a)
	var tw: Tween = f.create_tween()
	tw.tween_property(f._rect, "color:a", 1.0, maxf(duracion, 0.01))
	await tw.finished


static func descubrir(arbol: SceneTree, duracion: float) -> void:
	var f: Fundido = _obtener(arbol)
	var tw: Tween = f.create_tween()
	tw.tween_property(f._rect, "color:a", 0.0, maxf(duracion, 0.01))
	await tw.finished
	if is_instance_valid(f):
		f.queue_free()


## Pone la pantalla en negro al instante (p. ej. al empezar una cinematica).
static func negro_ya(arbol: SceneTree, color: Color = Color.BLACK) -> void:
	_obtener(arbol)._rect.color = Color(color, 1.0)
