# in_game_data.gd
# Autoload "InGameData"
extends Node

signal updateUI
signal personaje_hurt
signal forma_cambiada(forma: FormaStats.Forma)

const ESTAMINA_MAXIMA: float = 100.0
const REGEN_ESTAMINA: float = 20.0       # puntos por segundo
const DELAY_REGEN_ESTAMINA: float = 0.8  # segundos sin gastar antes de regenerar

# Estas tres banderas ahora las decide la FORMA actual (ver aplicar_forma).
# Se conservan con el mismo nombre para que el HUD y tus otros scripts sigan funcionando.
@export var pegarse_pared_unlock: bool = false:
	set(value):
		pegarse_pared_unlock = value
		updateUI.emit()

@export var dash_unlock: bool = true:
	set(value):
		dash_unlock = value
		updateUI.emit()

@export var double_jump_unlock: bool = false:
	set(value):
		double_jump_unlock = value
		updateUI.emit()

var dash_cooldown: float = 8.0
var can_dash: bool = true

var forma_actual: FormaStats.Forma = FormaStats.Forma.BASE
var vida_max: int = 70
var vida: int = 70
var esencia_max: float = 0.0
var esencia: float = 0.0
var estamina: float = ESTAMINA_MAXIMA

var _delay_regen: float = 0.0


func _ready() -> void:
	reiniciar_partida()


func _process(delta: float) -> void:
	# Estamina: se regenera sola cuando pasa un momento sin gastarla
	if _delay_regen > 0.0:
		_delay_regen -= delta
	elif estamina < ESTAMINA_MAXIMA:
		estamina = minf(ESTAMINA_MAXIMA, estamina + REGEN_ESTAMINA * delta)


# Llamala antes de recargar la escena cuando el jugador muere / empieza partida nueva
func reiniciar_partida() -> void:
	var base: FormaStats = FormaStats.crear(FormaStats.Forma.BASE)
	forma_actual = FormaStats.Forma.BASE
	vida_max = base.vida_max
	vida = vida_max
	esencia_max = base.esencia_max
	esencia = 0.0
	estamina = ESTAMINA_MAXIMA
	can_dash = true
	dash_cooldown = base.dash_cooldown
	dash_unlock = true
	pegarse_pared_unlock = base.puede_pared
	double_jump_unlock = base.doble_salto
	updateUI.emit()


# ---------- FORMAS ----------

func aplicar_forma(forma: FormaStats.Forma, stats: FormaStats, esencia_nueva: float) -> void:
	forma_actual = forma
	vida_max = stats.vida_max
	vida = mini(vida, vida_max) # si la nueva forma tiene menos vida maxima, se recorta
	esencia_max = stats.esencia_max
	esencia = clampf(esencia_nueva, 0.0, esencia_max)
	dash_cooldown = stats.dash_cooldown
	dash_unlock = true
	pegarse_pared_unlock = stats.puede_pared
	double_jump_unlock = stats.doble_salto
	forma_cambiada.emit(forma)
	updateUI.emit()


# ---------- VIDA ----------

# Suma (curar) o resta (dano). Ejemplo: cambiar_vida(-10)
func cambiar_vida(cantidad: int) -> void:
	vida = clampi(vida + cantidad, 0, vida_max)
	updateUI.emit()


# ---------- ESTAMINA ----------

# Gasto puntual (ataque, dash). Devuelve false si no alcanza.
func gastar_estamina(cantidad: float) -> bool:
	if estamina < cantidad:
		return false
	estamina -= cantidad
	_delay_regen = DELAY_REGEN_ESTAMINA
	return true


# Gasto continuo (trepar). Devuelve false cuando se agota.
func drenar_estamina(cantidad: float) -> bool:
	estamina = maxf(0.0, estamina - cantidad)
	_delay_regen = DELAY_REGEN_ESTAMINA
	return estamina > 0.0


# ---------- ESENCIA OSCURA ----------

func gastar_esencia(cantidad: float) -> bool:
	if esencia < cantidad:
		return false
	esencia -= cantidad
	return true


# Solo se llama desde consumibles de mana
func recuperar_esencia(cantidad: float) -> void:
	esencia = minf(esencia_max, esencia + cantidad)
