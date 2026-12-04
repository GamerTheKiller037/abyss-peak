# menu_pausa.gd
# Menu de pausa (Esc). Detiene el juego y ofrece: Continuar, Opciones, Salir al menu principal.
# Lo crea NivelBase por codigo; vive en un CanvasLayer por encima de todo y funciona en pausa.
class_name MenuPausa
extends CanvasLayer

const MENU: String = "res://escenas/ui/menu_principal.tscn"

var _caja: PanelContainer
var _botones: VBoxContainer
var _opciones: PanelOpciones
var _fondo: ColorRect
var _consejo: Label

const CONSEJOS: Array[String] = [
	"W + Shift: Aullido abisal, golpea todo lo que hay encima.",
	"S + Shift en el aire: te lanzas en picada sin recibir dano y estallas al caer.",
	"El dash te hace invulnerable: usalo para atravesar ataques.",
	"La perla de aliento llena tu estamina y la recupera mucho mas rapido por 15 s.",
	"El alga curativa cura 3 de vida por segundo durante 10 s.",
	"La bomba de tinta dana en area: lanzala contra grupos.",
	"Golpea hacia abajo en el aire (pogo) para rebotar sobre enemigos.",
]


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fondo = ColorRect.new()
	_fondo.color = Color(0, 0, 0, 0.55)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fondo)

	_caja = PanelContainer.new()
	_caja.add_theme_stylebox_override("panel", MenuEstilo.caja())
	_caja.set_anchors_preset(Control.PRESET_CENTER)
	_caja.position = Vector2(-72, -64)
	add_child(_caja)
	_botones = VBoxContainer.new()
	_botones.add_theme_constant_override("separation", 4)
	_caja.add_child(_botones)
	_botones.add_child(MenuEstilo.titulo("PAUSA", 14))
	_boton("Continuar", cerrar)
	_boton("Opciones", _abrir_opciones)
	_boton("Salir al menu", _salir)
	_botones.add_child(MarcoAbisal.separador(120.0))
	_consejo = MenuEstilo.etiqueta("", 7)
	_consejo.add_theme_color_override("font_color", Color(0.6, 0.85, 0.9, 0.85))
	_consejo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_consejo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consejo.custom_minimum_size = Vector2(130, 0)
	_botones.add_child(_consejo)
	MarcoAbisal.enmarcar(_caja)

	_opciones = PanelOpciones.new()
	_opciones.set_anchors_preset(Control.PRESET_CENTER)
	_opciones.position = Vector2(-150, -75)
	_opciones.visible = false
	_opciones.cerrado.connect(_cerrar_opciones)
	add_child(_opciones)


func _boton(texto: String, accion: Callable) -> void:
	var b: Button = MenuEstilo.boton(texto)
	b.pressed.connect(func() -> void:
		Sonidos.reproducir(&"ui_aceptar", -4.0, 0.0)
		accion.call())
	_botones.add_child(b)


func abrir() -> void:
	visible = true
	_caja.visible = true
	_opciones.visible = false
	_consejo.text = "Consejo: " + CONSEJOS[randi() % CONSEJOS.size()]
	get_tree().paused = true
	(_botones.get_child(1) as Button).grab_focus.call_deferred()


func cerrar() -> void:
	visible = false
	get_tree().paused = false


func _abrir_opciones() -> void:
	_caja.visible = false
	_opciones.visible = true
	_opciones.enfocar.call_deferred()


func _cerrar_opciones() -> void:
	_opciones.visible = false
	_caja.visible = true
	(_botones.get_child(2) as Button).grab_focus.call_deferred()


func _salir() -> void:
	SaveGame.guardar()
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		if not visible:
			abrir()
		elif _opciones.visible:
			_cerrar_opciones()
		else:
			cerrar()
