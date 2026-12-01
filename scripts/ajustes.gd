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
var escala_celda: float = 1.0       # 0.75 = caracteres pequenos (mas detalle), 1.5 = grandes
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
	escala_celda = float(cfg.get_value("video", "escala_celda", escala_celda))
	temblor_pantalla = bool(cfg.get_value("accesibilidad", "temblor", temblor_pantalla))
	hit_stop = bool(cfg.get_value("accesibilidad", "hit_stop", hit_stop))


func guardar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "maestro", vol_maestro)
	cfg.set_value("audio", "musica", vol_musica)
	cfg.set_value("audio", "efectos", vol_efectos)
	cfg.set_value("video", "pantalla_completa", pantalla_completa)
	cfg.set_value("video", "ascii", ascii_activo)
	cfg.set_value("video", "escala_celda", escala_celda)
	cfg.set_value("accesibilidad", "temblor", temblor_pantalla)
	cfg.set_value("accesibilidad", "hit_stop", hit_stop)
	cfg.save(RUTA)


## Aplica todos los valores al motor. Llamala despues de cambiar cualquier opcion.
func aplicar() -> void:
	_volumen(&"Master", vol_maestro)
	_volumen(BUS_MUSICA, vol_musica)
	_volumen(BUS_EFECTOS, vol_efectos)
	if DisplayServer.get_name() != "headless":
		var modo: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa \
			else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo:
			DisplayServer.window_set_mode(modo)
	AsciiPost.activo_global = ascii_activo
	AsciiPost.escala_celda_global = escala_celda
	cambiado.emit()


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
