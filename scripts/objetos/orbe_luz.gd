# orbe_luz.gd
# Fragmento de luz (la moneda del juego, como las almas de Dark Souls).
# Salen regados del enemigo, flotan (estamos bajo el agua) y, cuando el jugador se acerca un poco,
# vuelan solos hacia el y se suman al contador.
class_name OrbeLuz
extends Node2D

const RADIO_IMAN: float = 56.0   # "al acercarse (no mucho)"
const ACELERACION: float = 900.0

var valor: int = 1
var _vel: Vector2 = Vector2.ZERO
var _atraido: bool = false
var _espera: float = 0.35         # al salir no se recogen de inmediato (se ve el reguero)
var _t: float = 0.0
var _visual: Node2D
var _jugador: Node2D


## Esparce "total" fragmentos en varios orbes alrededor de "pos".
static func regar(padre: Node, pos: Vector2, total: int) -> void:
	if total <= 0 or padre == null:
		return
	var n: int = clampi(3 + total / 12, 3, 14)
	var resto: int = total
	for i in n:
		var v: int = total / n if i < n - 1 else resto
		resto -= v
		if v <= 0:
			continue
		var o: OrbeLuz = OrbeLuz.new()
		o.valor = v
		var ang: float = randf_range(-PI, 0.0) if randf() < 0.75 else randf() * TAU
		o._vel = Vector2(cos(ang), sin(ang)) * randf_range(35.0, 85.0)
		o._espera = randf_range(0.35, 0.6)
		padre.add_child(o)
		o.global_position = pos


func _ready() -> void:
	add_to_group("ascii_entidad")
	z_index = 9
	_t = randf() * TAU
	var r: float = clampf(1.2 + sqrt(float(maxi(valor, 4))) * 0.35, 1.4, 3.2)
	_visual = IconosObjetos.orbe_luz(r)
	add_child(_visual)
	var jugadores: Array[Node] = get_tree().get_nodes_in_group("personajes")
	if not jugadores.is_empty():
		_jugador = jugadores[0] as Node2D


func _process(delta: float) -> void:
	_t += delta
	_visual.scale = Vector2.ONE * (0.9 + 0.12 * sin(_t * 5.0))
	if _jugador == null or not is_instance_valid(_jugador):
		_vel = _vel.move_toward(Vector2.ZERO, 120.0 * delta)
		position += _vel * delta
		return
	var objetivo: Vector2 = _jugador.global_position + Vector2(0, 14)
	var d: Vector2 = objetivo - global_position
	if _espera > 0.0:
		_espera -= delta
	elif not _atraido and d.length() < RADIO_IMAN:
		_atraido = true
	if _atraido:
		_vel = _vel.move_toward(d.normalized() * 260.0, ACELERACION * delta)
		if d.length() < 7.0:
			if valor > 0:
				Inventario.sumar_fragmentos(valor)
			Sonidos.reproducir(&"fragmento", -14.0, 0.08)
			queue_free()
			return
	else:
		# Frenan y quedan flotando con un vaiven suave
		_vel = _vel.move_toward(Vector2.ZERO, 140.0 * delta)
		_vel.y += sin(_t * 2.0) * 4.0 * delta
	position += _vel * delta
