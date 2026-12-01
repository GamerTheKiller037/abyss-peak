# inventario.gd
# Autoload "Inventario": frascos (estilo Estus), objetos rapidos (consumibles y arrojables)
# y la moneda principal, los Fragmentos de luz (como las almas de Dark Souls).
#
# Teclas (se crean por codigo en Ajustes):
#   Q  beber Frasco de vida        R  beber Frasco de esencia
#   F  usar el objeto rapido       Tab / rueda del raton  cambiar de objeto
#
# Se guarda en el espacio de partida (SaveGame). Al morir NO se pierden los frascos ni los objetos;
# solo los fragmentos de luz, que quedan en un Remanente de luz donde caiste.
extends Node

signal cambiado              # frascos u objetos
signal fragmentos_cambiados(total: int, delta: int)
signal frasco_bebido(tipo: StringName)
signal aviso(texto: String)   # "+1 Frasco de vida", lo muestra el HUD

const MAX_FRASCOS_VIDA: int = 5
const MAX_FRASCOS_ESENCIA: int = 2
## Curacion de cada frasco (se reparte en ~0.6 s con efecto).
const CURA_FRASCO_VIDA: int = 45
const RECARGA_FRASCO_ESENCIA: float = 45.0
## Al descansar en un altar, si tienes menos, se rellena hasta este minimo.
const MINIMO_ALTAR_VIDA: int = 3
const MINIMO_ALTAR_ESENCIA: int = 1

## Catalogo de objetos rapidos. "max" = cuantos se pueden llevar.
const OBJETOS: Dictionary = {
	"cuchillo_coral": {"nombre": "Cuchillo de coral", "tipo": "arrojable", "max": 12,
		"desc": "Arrojable recto. 12 de dano."},
	"bomba_tinta": {"nombre": "Bomba de tinta", "tipo": "arrojable", "max": 5,
		"desc": "Se lanza en arco y estalla: 28 de dano en area."},
	"alga_curativa": {"nombre": "Alga curativa", "tipo": "consumible", "max": 6,
		"desc": "Cura 3 de vida por segundo durante 10 s."},
	"perla_aliento": {"nombre": "Perla de aliento", "tipo": "consumible", "max": 4,
		"desc": "La estamina se recupera mucho mas rapido durante 15 s."},
}
const ORDEN_OBJETOS: Array[String] = ["cuchillo_coral", "bomba_tinta", "alga_curativa", "perla_aliento"]

var frascos_vida: int = 2
var frascos_esencia: int = 1
var objetos: Dictionary = {}   # id -> cantidad
var seleccion: int = 0         # indice en ORDEN_OBJETOS
var fragmentos: int = 0
## Remanente de luz: {"nivel": int, "pos": Vector2, "cantidad": int} o vacio.
var remanente: Dictionary = {}


func reiniciar() -> void:
	frascos_vida = 2
	frascos_esencia = 1
	objetos = {"cuchillo_coral": 4}
	seleccion = 0
	fragmentos = 0
	remanente = {}
	cambiado.emit()
	fragmentos_cambiados.emit(fragmentos, 0)


func _ready() -> void:
	reiniciar()


# ---------- Frascos ----------

func agregar_frasco(esencia: bool) -> bool:
	if esencia:
		if frascos_esencia >= MAX_FRASCOS_ESENCIA:
			return false
		frascos_esencia += 1
	else:
		if frascos_vida >= MAX_FRASCOS_VIDA:
			return false
		frascos_vida += 1
	cambiado.emit()
	return true


## Gasta un frasco si se puede beber ahora (no se desperdicia con la barra llena).
func gastar_frasco(esencia: bool) -> bool:
	if esencia:
		if frascos_esencia <= 0 or InGameData.esencia_max <= 0.0 or InGameData.esencia >= InGameData.esencia_max:
			return false
		frascos_esencia -= 1
	else:
		if frascos_vida <= 0 or InGameData.vida >= InGameData.vida_max:
			return false
		frascos_vida -= 1
	cambiado.emit()
	frasco_bebido.emit(&"esencia" if esencia else &"vida")
	return true


func rellenar_en_altar() -> void:
	frascos_vida = maxi(frascos_vida, MINIMO_ALTAR_VIDA)
	frascos_esencia = maxi(frascos_esencia, MINIMO_ALTAR_ESENCIA)
	cambiado.emit()


# ---------- Objetos rapidos ----------

func cantidad(id: String) -> int:
	return int(objetos.get(id, 0))


func agregar_objeto(id: String, n: int = 1) -> bool:
	if not OBJETOS.has(id):
		return false
	var maximo: int = int((OBJETOS[id] as Dictionary)["max"])
	if cantidad(id) >= maximo:
		return false
	objetos[id] = mini(cantidad(id) + n, maximo)
	if cantidad(objeto_seleccionado()) <= 0:
		seleccion = ORDEN_OBJETOS.find(id)
	cambiado.emit()
	return true


func objeto_seleccionado() -> String:
	return ORDEN_OBJETOS[clampi(seleccion, 0, ORDEN_OBJETOS.size() - 1)]


## Pasa al siguiente objeto que tengas (si no tienes ninguno, se queda donde esta).
func ciclar(paso: int = 1) -> void:
	for k in range(1, ORDEN_OBJETOS.size() + 1):
		var i: int = posmod(seleccion + k * paso, ORDEN_OBJETOS.size())
		if cantidad(ORDEN_OBJETOS[i]) > 0:
			seleccion = i
			cambiado.emit()
			return


func gastar_objeto(id: String) -> bool:
	if cantidad(id) <= 0:
		return false
	objetos[id] = cantidad(id) - 1
	if cantidad(id) <= 0:
		objetos.erase(id)
		ciclar(1)
	cambiado.emit()
	return true


# ---------- Fragmentos de luz ----------

func sumar_fragmentos(n: int) -> void:
	if n == 0:
		return
	fragmentos = maxi(0, fragmentos + n)
	fragmentos_cambiados.emit(fragmentos, n)


## Paga con fragmentos de luz (mercader). Devuelve false si no alcanza.
func gastar_fragmentos(n: int) -> bool:
	if n <= 0 or fragmentos < n:
		return false
	sumar_fragmentos(-n)
	return true


## Al morir: los fragmentos quedan en un Remanente donde caiste. Si ya habia uno sin recoger,
## ese se pierde para siempre (como en Dark Souls).
func dejar_remanente(nivel: int, pos: Vector2) -> void:
	if fragmentos > 0:
		remanente = {"nivel": nivel, "pos": pos, "cantidad": fragmentos}
	else:
		remanente = {}
	var antes: int = fragmentos
	fragmentos = 0
	fragmentos_cambiados.emit(0, -antes)


func recuperar_remanente() -> int:
	var n: int = int(remanente.get("cantidad", 0))
	remanente = {}
	sumar_fragmentos(n)
	return n


# ---------- Guardado ----------

func a_diccionario() -> Dictionary:
	var rem: Dictionary = {}
	if not remanente.is_empty():
		var p: Vector2 = remanente["pos"]
		rem = {"nivel": int(remanente["nivel"]), "pos": [p.x, p.y], "cantidad": int(remanente["cantidad"])}
	return {"frascos_vida": frascos_vida, "frascos_esencia": frascos_esencia, "objetos": objetos.duplicate(),
		"seleccion": seleccion, "fragmentos": fragmentos, "remanente": rem}


func desde_diccionario(d: Dictionary) -> void:
	if d.is_empty():
		reiniciar()
		return
	frascos_vida = clampi(int(d.get("frascos_vida", 2)), 0, MAX_FRASCOS_VIDA)
	frascos_esencia = clampi(int(d.get("frascos_esencia", 1)), 0, MAX_FRASCOS_ESENCIA)
	objetos = {}
	var o: Dictionary = d.get("objetos", {})
	for k in o.keys():
		if OBJETOS.has(String(k)) and int(o[k]) > 0:
			objetos[String(k)] = int(o[k])
	seleccion = clampi(int(d.get("seleccion", 0)), 0, ORDEN_OBJETOS.size() - 1)
	fragmentos = maxi(0, int(d.get("fragmentos", 0)))
	remanente = {}
	var r: Dictionary = d.get("remanente", {})
	var p: Array = r.get("pos", [])
	if p.size() == 2 and int(r.get("cantidad", 0)) > 0:
		remanente = {"nivel": int(r.get("nivel", 0)), "pos": Vector2(float(p[0]), float(p[1])), "cantidad": int(r["cantidad"])}
	cambiado.emit()
	fragmentos_cambiados.emit(fragmentos, 0)
