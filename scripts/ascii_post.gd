# ascii_post.gd
# CanvasLayer con un ColorRect a pantalla completa que aplica el shader ASCII (res://shaders/ascii_post.gdshader).
# Se agrega UNA vez por escena; el HUD debe estar en un CanvasLayer con layer mayor para quedar nitido.
#
# Ademas crea por codigo dos SubViewports de baja resolucion (426x240) que comparten el mundo 2D
# de la escena y dibujan SOLO el terreno y SOLO las entidades. El shader usa esas "mascaras" para
# elegir el tamano de glifo de cada capa, marcar la cara superior del terreno y contornear entidades.
# Coste: dos dibujados extra de poca resolucion y una sola pasada de post-proceso.
class_name AsciiPost
extends CanvasLayer

## Capas de visibilidad (CanvasItem.visibility_layer). La 1 es la normal (la ve la camara principal).
const CAPA_NORMAL: int = 1
const CAPA_TERRENO: int = 2
const CAPA_ENTIDAD: int = 4

## Tamanos de celda en pixeles de pantalla con la ventana a 1280x720 (se escalan con la ventana).
const CELDA_FONDO_720: float = 4.0
const CELDA_TERRENO_720: float = 6.0
const CELDA_ENTIDAD_720: float = 11.0

## Ajustes globales (los cambia el menu de Opciones; se aplican a cualquier AsciiPost activo).
static var activo_global: bool = true
static var escala_celda_global: float = 1.0
## Tamano por capa (Opciones > Video). 0.75 = el minimo, que es el valor por defecto.
static var escala_fondo_global: float = 0.75
static var escala_terreno_global: float = 0.75
static var escala_entidad_global: float = 0.75

## Tamano de celda del terreno en pixeles de pantalla a 1280x720 (los otros dos se derivan de este).
@export_range(4.0, 16.0, 1.0) var tamano_celda: float = CELDA_TERRENO_720

## 0 = imagen original, 1 = ASCII completo.
@export_range(0.0, 1.0, 0.01) var intensidad: float = 1.0:
	set(value):
		intensidad = value
		_aplicar_parametro(&"ascii_strength", value)

## Tinte global. Cambialo por nivel: azul abismo, verde algas, dorado superficie.
@export var tinte: Color = Color.WHITE:
	set(value):
		tinte = value
		_aplicar_parametro(&"tint", value)

## Ronda 10: ancla la rejilla del FONDO a la pantalla (para fondos que siguen a la camara; evita
## el parpadeo del horizonte de La Superficie).
var fondo_anclado_pantalla: bool = false:
	set(value):
		fondo_anclado_pantalla = value
		_aplicar_parametro(&"fondo_anclado_pantalla", value)

## Si es false no se crean las mascaras (todo usa la celda del terreno, como antes).
@export var usar_mascaras: bool = true

## Tecla para activar/desactivar el efecto mientras pruebas.
@export var tecla_alternar: Key = KEY_F9

@onready var pantalla: ColorRect = $Pantalla

var _mask_terreno: SubViewport
var _mask_entidad: SubViewport


func _enter_tree() -> void:
	# Etiqueta automaticamente todo lo que entre a la escena (enemigos de oleadas, proyectiles...)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	if RenderingServer.frame_pre_draw.is_connected(_sincronizar):
		RenderingServer.frame_pre_draw.disconnect(_sincronizar)


func _ready() -> void:
	pantalla.visible = activo_global
	_aplicar_parametro(&"ascii_strength", intensidad)
	_aplicar_parametro(&"tint", tinte)
	if usar_mascaras:
		_mask_terreno = _crear_mascara(CAPA_TERRENO)
		_mask_entidad = _crear_mascara(CAPA_ENTIDAD)
		_aplicar_parametro(&"mask_terreno", _mask_terreno.get_texture())
		_aplicar_parametro(&"mask_entidad", _mask_entidad.get_texture())
		# Lo que ya existia antes de este nodo (el nivel crea el ASCII al final)
		var escena: Node = get_parent()
		if escena != null:
			etiquetar_arbol(escena)
	_aplicar_parametro(&"usar_mascaras", usar_mascaras)
	_aplicar_parametro(&"fondo_anclado_pantalla", fondo_anclado_pantalla)
	RenderingServer.frame_pre_draw.connect(_sincronizar)
	_sincronizar()


func _crear_mascara(capa: int) -> SubViewport:
	var sv: SubViewport = SubViewport.new()
	sv.name = "Mascara%d" % capa
	sv.disable_3d = true
	sv.transparent_bg = true
	sv.canvas_cull_mask = capa
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.size = _tam_base()
	sv.world_2d = get_viewport().world_2d
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	return sv


func _tam_base() -> Vector2i:
	return Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 426)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 240)))


# Corre justo antes de dibujar cada frame: copia la camara a las mascaras y actualiza el shader.
func _sincronizar() -> void:
	if not is_inside_tree() or pantalla == null:
		return
	if pantalla.visible != activo_global:
		pantalla.visible = activo_global
	var vp: Viewport = get_viewport()
	var ct: Transform2D = vp.canvas_transform
	var final: Transform2D = vp.get_final_transform()
	var escala: float = maxf(final.x.x, 0.01)
	if _mask_terreno != null:
		_mask_terreno.canvas_transform = ct
		_mask_entidad.canvas_transform = ct
	var f: float = escala / 3.0 * escala_celda_global * (tamano_celda / CELDA_TERRENO_720)
	_aplicar_parametro(&"escala_px", escala)
	_aplicar_parametro(&"origen_px", final.origin)
	_aplicar_parametro(&"camara", ct.origin)
	_aplicar_parametro(&"tam_base", Vector2(_tam_base()))
	_aplicar_parametro(&"cs_fondo", maxf(3.0, roundf(CELDA_FONDO_720 * f * escala_fondo_global)))
	_aplicar_parametro(&"cs_terreno", maxf(4.0, roundf(CELDA_TERRENO_720 * f * escala_terreno_global)))
	_aplicar_parametro(&"cs_entidad", maxf(6.0, roundf(CELDA_ENTIDAD_720 * f * escala_entidad_global)))


func alternar() -> void:
	activo_global = not activo_global
	pantalla.visible = activo_global
	var ajustes: Node = get_node_or_null("/root/Ajustes")
	if ajustes != null:
		ajustes.call("sincronizar_ascii")


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla: InputEventKey = event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == tecla_alternar:
		alternar()


func _aplicar_parametro(nombre: StringName, valor: Variant) -> void:
	if pantalla == null:
		return # los setters corren antes de que el nodo este listo
	var material_ascii: ShaderMaterial = pantalla.material as ShaderMaterial
	if material_ascii != null:
		material_ascii.set_shader_parameter(nombre, valor)


# ---------- Etiquetado de capas de visibilidad ----------

## Marca un nodo (y todo lo que cuelga de el) para que aparezca en la mascara indicada.
## Tambien marca a sus padres, porque Godot solo dibuja un CanvasItem en un Viewport si el
## y TODOS sus padres comparten una capa con el canvas_cull_mask de ese Viewport.
static func marcar(nodo: Node, capa: int) -> void:
	_marcar_rec(nodo, capa)
	var p: Node = nodo.get_parent()
	while p != null:
		var ci: CanvasItem = p as CanvasItem
		if ci != null:
			ci.visibility_layer |= capa
		p = p.get_parent()


static func _marcar_rec(nodo: Node, capa: int) -> void:
	if nodo.has_meta(&"ascii_excluir"):
		return # p. ej. el ambiente (niebla, plancton) que cuelga de la camara del jugador
	var ci: CanvasItem = nodo as CanvasItem
	if ci != null:
		ci.visibility_layer |= capa
		ci.set_meta(&"ascii_capa", int(ci.get_meta(&"ascii_capa", 0)) | capa)
	for h in nodo.get_children():
		_marcar_rec(h, capa)


## Recorre un arbol ya existente y marca las entidades conocidas.
static func etiquetar_arbol(raiz: Node) -> void:
	if es_entidad(raiz):
		marcar(raiz, CAPA_ENTIDAD)
		return
	for h in raiz.get_children():
		etiquetar_arbol(h)


## Que nodos cuentan como "entidad" (glifos grandes, mas brillo y contorno).
static func es_entidad(n: Node) -> bool:
	return n is PersonajeWorm or n is EnemigoMarino or n is CascaronPickup \
		or n is Consumible or n is ProyectilOscuro or n is ProyectilEnemigo or n is PortalNivel \
		or n.is_in_group("ascii_entidad")


func _on_node_added(n: Node) -> void:
	var ci: CanvasItem = n as CanvasItem
	if ci == null or n.has_meta(&"ascii_excluir"):
		return
	if es_entidad(n):
		marcar(n, CAPA_ENTIDAD)
		return
	# Hijo nuevo de algo ya marcado (p. ej. las piezas del titere que se crean en _ready)
	# (solo se hereda de nodos marcados como entidad, no de los padres "contenedores" como el nivel)
	var padre: Node = n.get_parent()
	if padre != null and padre.has_meta(&"ascii_capa") and not ci.top_level:
		var heredadas: int = int(padre.get_meta(&"ascii_capa"))
		ci.visibility_layer |= heredadas
		ci.set_meta(&"ascii_capa", heredadas)
