# save_game.gd
# Autoload "SaveGame": 3 espacios de guardado (user://partida_0.json .. partida_2.json) y el
# punto de control en memoria.
#
# Cuando se guarda:
#  - Al ENTRAR a un nivel (autoguardado, lo llama NivelBase).
#  - Al DESCANSAR en un altar / geiser (AltarDescanso): ademas cura y reaparecen los enemigos comunes.
#  - Al derrotar a un jefe (se recuerda para no tener que vencerlo otra vez).
# Al morir se recarga el ultimo punto de control con la forma y la esencia que tenias en ese momento.
extends Node

const NUM_ESPACIOS: int = 3
const VERSION: int = 2 # 2: inventario, frascos y fragmentos de luz

## Espacio activo (0..2). -1 = partida sin espacio (p. ej. lanzar un nivel desde el editor con F6).
var espacio: int = -1
## Punto de control actual: donde reapareces al morir.
var punto: Dictionary = {}
## Progreso de la partida.
var jefes_derrotados: Array[bool] = [false, false, false, false]
var tiempo_jugado: float = 0.0
## false = falta ver la cinematica del despertar (se pone en false al empezar una partida nueva).
var intro_vista: bool = true


func _process(delta: float) -> void:
	if espacio >= 0 and not get_tree().paused:
		tiempo_jugado += delta


# ---------- Espacios ----------

func ruta(i: int) -> String:
	return "user://partida_%d.json" % i


func existe(i: int) -> bool:
	return FileAccess.file_exists(ruta(i))


## Resumen de un espacio para el menu (vacio si no existe).
func resumen(i: int) -> Dictionary:
	if not existe(i):
		return {}
	var f: FileAccess = FileAccess.open(ruta(i), FileAccess.READ)
	if f == null:
		return {}
	var datos: Variant = JSON.parse_string(f.get_as_text())
	return datos if datos is Dictionary else {}


func borrar(i: int) -> void:
	if espacio == i:
		espacio = -1   # que no se vuelva a escribir el espacio borrado
	if existe(i):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta(i)))


# ---------- Partida ----------

func nueva_partida(i: int) -> void:
	espacio = i
	jefes_derrotados = [false, false, false, false]
	tiempo_jugado = 0.0
	intro_vista = false
	InGameData.reiniciar_partida()
	Inventario.reiniciar()
	punto = {"nivel": 0, "forma": int(FormaStats.Forma.BASE), "esencia": 0.0, "pos": null}
	guardar()
	get_tree().change_scene_to_file(NivelBase.RUTAS_NIVELES[0])


func cargar_partida(i: int) -> bool:
	var d: Dictionary = resumen(i)
	if d.is_empty():
		return false
	espacio = i
	var j: Array = d.get("jefes", [false, false, false, false])
	jefes_derrotados = [false, false, false, false]
	for k in mini(j.size(), 4):
		jefes_derrotados[k] = bool(j[k])
	tiempo_jugado = float(d.get("tiempo", 0.0))
	intro_vista = bool(d.get("intro", true))
	Inventario.desde_diccionario(d.get("inventario", {}))
	var pos: Variant = null
	var p: Array = d.get("pos", [])
	if p.size() == 2:
		pos = Vector2(float(p[0]), float(p[1]))
	punto = {"nivel": int(d.get("nivel", 0)), "forma": int(d.get("forma", 0)),
		"esencia": float(d.get("esencia", 0.0)), "pos": pos}
	aplicar_punto_a_datos()
	get_tree().change_scene_to_file(NivelBase.RUTAS_NIVELES[clampi(int(punto["nivel"]), 0, 3)])
	return true


## Copia el punto de control al autoload InGameData (forma, esencia y vida llena).
func aplicar_punto_a_datos() -> void:
	var forma: FormaStats.Forma = int(punto.get("forma", 0)) as FormaStats.Forma
	var st: FormaStats = FormaStats.crear(forma)
	InGameData.reiniciar_partida()
	InGameData.vida = st.vida_max
	InGameData.aplicar_forma(forma, st, float(punto.get("esencia", 0.0)))
	InGameData.vida = InGameData.vida_max
	InGameData.updateUI.emit()


## Marca un nuevo punto de control con el estado actual del jugador y guarda en disco.
func marcar_punto(nivel: int, pos: Variant) -> void:
	punto = {"nivel": nivel, "forma": int(InGameData.forma_actual), "esencia": InGameData.esencia, "pos": pos}
	guardar()


func jefe_derrotado(nivel: int) -> void:
	if nivel >= 0 and nivel < 4:
		jefes_derrotados[nivel] = true
		guardar()


func guardar() -> void:
	if espacio < 0:
		return
	var pos: Variant = punto.get("pos", null)
	var datos: Dictionary = {
		"version": VERSION,
		"nivel": int(punto.get("nivel", 0)),
		"forma": int(punto.get("forma", 0)),
		"esencia": float(punto.get("esencia", 0.0)),
		"pos": [pos.x, pos.y] if pos is Vector2 else [],
		"jefes": jefes_derrotados,
		"tiempo": tiempo_jugado,
		"intro": intro_vista,
		"inventario": Inventario.a_diccionario(),
		"fecha": Time.get_datetime_string_from_system(false, true),
	}
	var f: FileAccess = FileAccess.open(ruta(espacio), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(datos, "\t"))
