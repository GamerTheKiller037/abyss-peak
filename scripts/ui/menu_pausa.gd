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
	_caja.position = Vector2(-72, -50)
	add_child(_caja)
	_botones = VBoxContainer.new()
	_botones.add_theme_constant_override("separation", 4)
	_caja.add_child(_botones)
	_botones.add_child(MenuEstilo.titulo("PAUSA", 14))
	_boton("Continuar", cerrar)
	_boton("Opciones", _abrir_opciones)
	_boton("Salir al menu", _salir)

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
