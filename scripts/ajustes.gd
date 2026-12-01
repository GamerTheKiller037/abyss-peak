# ajustes.gd
# Autoload "Ajustes": opciones del jugador guardadas en user://ajustes.cfg.
# Audio (Maestro / Musica / Efectos), pantalla completa, ASCII (on/off y tamano de celda),
# temblor de pantalla y hit-stop (se pueden apagar: hay jugadores que se marean).
# Tambien crea por codigo los buses de audio y la accion de pausa (Esc), sin tocar el Inspector.
extends Node

signal cambiado

const RUTA: String = "user://ajustes.cfg"
const BUS_MUSICA: StringName = &"Musica"
const BUS_EFECTOS: StringName = &"Efectos"

var vol_maestro: float = 0.8
var vol_musica: float = 0.6
var vol_efectos: float = 0.8
var pantalla_completa: bool = false
var ascii_activo: bool = true
var escala_celda: float = 1.0       # (antiguo, ya no se usa: ahora hay un tamano por capa)
## Tamano de los caracteres ASCII por capa. 0.75 = minimo (mas detalle, el valor por defecto).
const ESCALA_MIN: float = 0.75
const ESCALA_MAX: float = 1.6
var escala_fondo: float = ESCALA_MIN      # fondo lejano
var escala_terreno: float = ESCALA_MIN    # paredes, suelo y plataformas
var escala_entidad: float = ESCALA_MIN    # personaje, enemigos y objetos
var temblor_pantalla: bool = true
var hit_stop: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_buses()
	_crear_acciones()
	cargar()
	aplicar()


func _crear_buses() -> void:
	for nombre in [BUS_MUSICA, BUS_EFECTOS]:
		if AudioServer.get_bus_index(nombre) == -1:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nombre)
			AudioServer.set_bus_send(i, &"Master")


## Acciones creadas por codigo (no hace falta tocar Proyecto > Configuracion > Mapa de entrada).
const ACCIONES_EXTRA: Dictionary = {
	"pausa": [KEY_ESCAPE],
	"frasco_vida": [KEY_Q],
	"frasco_esencia": [KEY_R],
	"usar_objeto": [KEY_F],
	"cambiar_objeto": [KEY_TAB],
	"pantalla_completa": [KEY_F11],
}


func _crear_acciones() -> void:
	for accion in ACCIONES_EXTRA.keys():
		if InputMap.has_action(accion):
			continue
		InputMap.add_action(accion)
		for k in ACCIONES_EXTRA[accion]:
			var tecla: InputEventKey = InputEventKey.new()
			tecla.physical_keycode = k
			InputMap.action_add_event(accion, tecla)
	var alt_enter: InputEventKey = InputEventKey.new()
	alt_enter.physical_keycode = KEY_ENTER
	alt_enter.alt_pressed = true
	InputMap.action_add_event("pantalla_completa", alt_enter)
	# La rueda del raton tambien cambia de objeto
	var rueda: InputEventMouseButton = InputEventMouseButton.new()
	rueda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	InputMap.action_add_event("cambiar_objeto", rueda)


func cargar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(RUTA) != OK:
		return
	vol_maestro = float(cfg.get_value("audio", "maestro", vol_maestro))
	vol_musica = float(cfg.get_value("audio", "musica", vol_musica))
	vol_efectos = float(cfg.get_value("audio", "efectos", vol_efectos))
	pantalla_completa = bool(cfg.get_value("video", "pantalla_completa", pantalla_completa))
	ascii_activo = bool(cfg.get_value("video", "ascii", ascii_activo))
	escala_fondo = float(cfg.get_value("video", "escala_fondo", escala_fondo))
	escala_terreno = float(cfg.get_value("video", "escala_terreno", escala_terreno))
	escala_entidad = float(cfg.get_value("video", "escala_entidad", escala_entidad))
	temblor_pantalla = bool(cfg.get_value("accesibilidad", "temblor", temblor_pantalla))
	hit_stop = bool(cfg.get_value("accesibilidad", "hit_stop", hit_stop))


func guardar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "maestro", vol_maestro)
	cfg.set_value("audio", "musica", vol_musica)
	cfg.set_value("audio", "efectos", vol_efectos)
	cfg.set_value("video", "pantalla_completa", pantalla_completa)
	cfg.set_value("video", "ascii", ascii_activo)
	cfg.set_value("video", "escala_fondo", escala_fondo)
	cfg.set_value("video", "escala_terreno", escala_terreno)
	cfg.set_value("video", "escala_entidad", escala_entidad)
	cfg.set_value("accesibilidad", "temblor", temblor_pantalla)
	cfg.set_value("accesibilidad", "hit_stop", hit_stop)
	cfg.save(RUTA)


## Aplica todos los valores al motor. Llamala despues de cambiar cualquier opcion.
func aplicar() -> void:
	_volumen(&"Master", vol_maestro)
	_volumen(BUS_MUSICA, vol_musica)
	_volumen(BUS_EFECTOS, vol_efectos)
	_aplicar_pantalla()
	AsciiPost.activo_global = ascii_activo
	AsciiPost.escala_celda_global = 1.0
	AsciiPost.escala_fondo_global = escala_fondo
	AsciiPost.escala_terreno_global = escala_terreno
	AsciiPost.escala_entidad_global = escala_entidad
	cambiado.emit()


## Pantalla completa. Se cambia en la ventana raiz (get_window), que es lo que Godot 4.7
## respeta mejor. Ojo: si el juego corre INCRUSTADO en el editor (pestana "Juego"), Godot ignora
## el cambio de modo de ventana; ver en_editor_incrustado().
func _aplicar_pantalla() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var w: Window = get_tree().root
	if pantalla_completa:
		if w.mode != Window.MODE_FULLSCREEN and w.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
			w.mode = Window.MODE_FULLSCREEN
	elif w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		w.mode = Window.MODE_WINDOWED


static func en_editor_incrustado() -> bool:
	return Engine.is_embedded_in_editor()


func _unhandled_input(event: InputEvent) -> void:
	# F11 o Alt+Enter: alternar pantalla completa desde cualquier parte
	if event.is_action_pressed("pantalla_completa"):
		pantalla_completa = not pantalla_completa
		aplicar()
		guardar()
		get_viewport().set_input_as_handled()


func _volumen(bus: StringName, lineal: float) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, lineal <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(lineal, 0.001)))


## F9 dentro del juego tambien cambia esta opcion (para que el menu la refleje).
func sincronizar_ascii() -> void:
	if ascii_activo != AsciiPost.activo_global:
		ascii_activo = AsciiPost.activo_global
		guardar()
