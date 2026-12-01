# in_game_data.gd
# Autoload "InGameData"
extends Node

signal updateUI
signal personaje_hurt
signal forma_cambiada(forma: FormaStats.Forma)

const ESTAMINA_MAXIMA: float = 100.0
# Estamina estilo Dark Souls: se recupera rapido tras una pausa corta. Mientras quede algo
# (> 0) se puede actuar aunque no alcance; la accion deja la barra en 0. Si se vacia del todo,
# la recuperacion arranca un poquito mas tarde y un poco mas lenta (casi imperceptible).
const REGEN_ESTAMINA: float = 65.0           # puntos por segundo (antes 20)
const REGEN_ESTAMINA_AGOTADA: float = 60.0   # si se vacio del todo
const DELAY_REGEN_ESTAMINA: float = 0.45     # segundos sin gastar antes de regenerar (antes 0.8)
const DELAY_REGEN_AGOTADA: float = 0.55
const MULT_REGEN_BONUS: float = 1.6          # efecto de la Perla de aliento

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
var _agotada: bool = false
var _dash_restante: float = 0.0
var bonus_regen: float = 0.0 # segundos restantes del efecto de la Perla de aliento


func _ready() -> void:
	reiniciar_partida()


func _process(delta: float) -> void:
	# Estamina: se regenera sola cuando pasa un momento sin gastarla
	if bonus_regen > 0.0:
		bonus_regen -= delta
	if _delay_regen > 0.0:
		_delay_regen -= delta
	elif estamina < ESTAMINA_MAXIMA:
		var regen: float = REGEN_ESTAMINA_AGOTADA if _agotada else REGEN_ESTAMINA
		if bonus_regen > 0.0:
			regen *= MULT_REGEN_BONUS
		estamina = minf(ESTAMINA_MAXIMA, estamina + regen * delta)
		if estamina >= ESTAMINA_MAXIMA * 0.25:
			_agotada = false
	# Enfriamiento del dash (antes dependia del HUD). Corto, como en Hollow Knight.
	if not can_dash:
		_dash_restante -= delta
		if _dash_restante <= 0.0:
			can_dash = true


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

# Gasto puntual (ataque, dash). Como en Dark Souls: basta con tener algo de estamina (> 0);
# si no alcanza, la accion se hace igual y la barra queda en 0. Devuelve false si esta vacia.
func gastar_estamina(cantidad: float) -> bool:
	if estamina <= 0.0:
		return false
	estamina -= cantidad
	if estamina <= 0.0:
		estamina = 0.0
		_agotada = true
		_delay_regen = DELAY_REGEN_AGOTADA
	else:
		_delay_regen = DELAY_REGEN_ESTAMINA
	return true


func iniciar_cooldown_dash() -> void:
	can_dash = false
	_dash_restante = dash_cooldown


# Gasto continuo (trepar). Devuelve false cuando se agota.
func drenar_estamina(cantidad: float) -> bool:
	estamina = maxf(0.0, estamina - cantidad)
	if estamina <= 0.0:
		_agotada = true
		_delay_regen = DELAY_REGEN_AGOTADA
	else:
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
