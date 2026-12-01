# texto_mundo.gd
# Saca un Label que vive en el MUNDO (la "E" de un cascaron, "E: descansar", "E: atravesar la
# niebla"...) a una capa por encima del filtro ASCII, para que se lea nitido. El Label sigue a su
# nodo original cada frame y se borra con el. Quien lo creo puede seguir usando la misma
# referencia del Label (visible, text...) como antes.
#   TextoMundo.elevar(mi_label)
class_name TextoMundo
extends Node

const CAPA: int = 3   # igual que los mensajes del nivel (encima del ASCII y del HUD)

var objetivo: Node2D
var etiqueta: Control
var local: Vector2


## "centro" = punto (en coordenadas del nodo padre) sobre el que se centra el texto. Si no se da,
## se usa el centro de la caja del Label (que puede estar estirada hacia la derecha si el texto
## no cabia; por eso los textos de altar, mercader, niebla y cofre pasan su centro explicito).
static func elevar(etiqueta_: Control, centro: Vector2 = Vector2.INF) -> void:
	if etiqueta_ == null:
		return
	_elevar_diferido.call_deferred(etiqueta_, centro)


static func _elevar_diferido(etiqueta_: Control, centro: Vector2) -> void:
	if not is_instance_valid(etiqueta_) or not etiqueta_.is_inside_tree():
		return
	var padre: Node2D = etiqueta_.get_parent() as Node2D
	if padre == null:
		return
	var arbol: SceneTree = etiqueta_.get_tree()
	var capa: CanvasLayer = null
	for n in arbol.get_nodes_in_group(&"capa_textos_mundo"):
		capa = n as CanvasLayer
	if capa == null:
		capa = CanvasLayer.new()
		capa.layer = CAPA
		capa.add_to_group(&"capa_textos_mundo")
		var raiz: Node = arbol.current_scene if arbol.current_scene != null else arbol.root
		raiz.add_child(capa)
	var t: TextoMundo = TextoMundo.new()
	t.objetivo = padre
	# Se guarda el CENTRO del texto: si el texto es mas largo que la caja, el Label crece hacia la
	# derecha y quedaba descentrado; asi siempre queda centrado sobre el objeto.
	t.local = centro if centro != Vector2.INF else etiqueta_.position + etiqueta_.size * 0.5
	t.etiqueta = etiqueta_
	capa.add_child(t)
	etiqueta_.reparent(capa, false)
	etiqueta_.z_index = 0
	t._process(0.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(objetivo) or not objetivo.is_inside_tree() or objetivo.is_queued_for_deletion():
		if is_instance_valid(etiqueta):
			etiqueta.queue_free()
		queue_free()
		return
	if not is_instance_valid(etiqueta):
		queue_free()
		return
	var xf: Transform2D = objetivo.get_global_transform_with_canvas()
	# Tamano justo del texto (reset_size puede no aplicarse hasta el siguiente frame)
	var tam: Vector2 = etiqueta.get_combined_minimum_size()
	if not etiqueta.size.is_equal_approx(tam):
		etiqueta.size = tam
	etiqueta.position = (xf * local - tam * 0.5).round()
	# Hereda la transparencia del nodo (p. ej. la niebla al disiparse)
	etiqueta.modulate.a = objetivo.modulate.a
