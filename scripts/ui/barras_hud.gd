# barras_hud.gd
# Barras de Vida, Estamina y Esencia dibujadas a mano (estilo Dark Souls / Hollow Knight):
#  - emblema circular a la izquierda (ojo del gusano) que late y cambia con la forma,
#  - marco biselado, relleno con degradado y brillo, marcas cada 10 puntos,
#  - "rastro" del dano: un tramo claro que se queda y luego baja (se ve cuanto perdiste),
#  - destello al curarte, temblor al recibir dano y latido cuando queda poca vida,
#  - la barra de estamina se pone roja-naranja cuando se agota del todo.
# Lo crea ui_controler.gd encima de las ProgressBar de la escena (que se conservan pero no se ven).
class_name BarrasHud
extends Control

const X0: float = 24.0                # donde empiezan las barras (a la derecha del emblema)
const ALTO_VIDA: float = 6.0
const ALTO_OTRA: float = 4.0
const PX_POR_VIDA: float = 0.62      # la barra de vida crece con la vida maxima (como en Dark Souls)

const C_VIDA: Color = Color(0.86, 0.12, 0.14)
const C_VIDA_CLARO: Color = Color(1.0, 0.45, 0.35)
const C_EST: Color = Color(0.2, 0.78, 0.6)
const C_EST_CLARO: Color = Color(0.6, 1.0, 0.85)
const C_EST_AGOTADA: Color = Color(0.95, 0.45, 0.2)
const C_ESE: Color = Color(0.5, 0.25, 0.9)
const C_ESE_CLARO: Color = Color(0.8, 0.65, 1.0)
const C_MARCO: Color = Color(0.62, 0.6, 0.52)
const C_MARCO_OSCURO: Color = Color(0.12, 0.11, 0.1)

var _t: float = 0.0
var _rastro_vida: float = -1.0
var _rastro_ese: float = -1.0
var _espera_rastro: float = 0.0
var _vida_ant: int = -1
var _temblor: float = 0.0
var _destello_cura: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func ancho_vida() -> float:
	return clampf(float(InGameData.vida_max) * PX_POR_VIDA + 30.0, 60.0, 150.0)


func ancho_estamina() -> float:
	return 70.0


func ancho_esencia() -> float:
	return clampf(InGameData.esencia_max * 0.6 + 20.0, 40.0, 90.0)


func _process(delta: float) -> void:
	_t += delta
	var vida: int = InGameData.vida
	if _vida_ant < 0:
		_vida_ant = vida
		_rastro_vida = float(vida)
	if vida < _vida_ant:
		_temblor = 0.3
		_espera_rastro = 0.55
	elif vida > _vida_ant:
		_destello_cura = 0.5
		_rastro_vida = float(vida)
	_vida_ant = vida
	_espera_rastro = maxf(0.0, _espera_rastro - delta)
	if _espera_rastro <= 0.0:
		_rastro_vida = move_toward(_rastro_vida, float(vida), delta * maxf(25.0, float(InGameData.vida_max) * 0.6))
	if _rastro_ese < 0.0 or InGameData.esencia > _rastro_ese:
		_rastro_ese = InGameData.esencia
	else:
		_rastro_ese = move_toward(_rastro_ese, InGameData.esencia, delta * 40.0)
	_temblor = maxf(0.0, _temblor - delta)
	_destello_cura = maxf(0.0, _destello_cura - delta)
	queue_redraw()


func _draw() -> void:
	var off: Vector2 = Vector2(6, 4)
	if _temblor > 0.0:
		off += Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0)) * (_temblor / 0.3)
	# --- Barras ---
	var vmax: float = maxf(1.0, float(InGameData.vida_max))
	var poca: bool = float(InGameData.vida) <= vmax * 0.25 and InGameData.vida > 0
	var c_vida: Color = C_VIDA
	if poca:
		c_vida = C_VIDA.lerp(Color(1.0, 0.35, 0.3), 0.5 + 0.5 * sin(_t * 6.0))
	_barra(off + Vector2(X0, 1), ancho_vida(), ALTO_VIDA, float(InGameData.vida) / vmax,
		_rastro_vida / vmax, c_vida, C_VIDA_CLARO, int(vmax), _destello_cura)
	var c_est: Color = C_EST_AGOTADA if InGameData._agotada else C_EST
	var c_est_claro: Color = Color(1.0, 0.75, 0.5) if InGameData._agotada else C_EST_CLARO
	_barra(off + Vector2(X0, 10), ancho_estamina(), ALTO_OTRA, InGameData.estamina / InGameData.ESTAMINA_MAXIMA,
		-1.0, c_est, c_est_claro, 0, 0.0)
	if InGameData.esencia_max > 0.0:
		_barra(off + Vector2(X0, 17), ancho_esencia(), ALTO_OTRA, InGameData.esencia / InGameData.esencia_max,
			_rastro_ese / InGameData.esencia_max, C_ESE, C_ESE_CLARO, 0, 0.0)
	# --- Emblema ---
	_emblema(off + Vector2(9, 10), poca)


## Una barra: marco biselado, fondo oscuro, rastro, relleno con degradado, brillo y marcas.
func _barra(pos: Vector2, ancho: float, alto: float, k: float, rastro: float, c: Color, claro: Color, marcas_de: int, destello: float) -> void:
	k = clampf(k, 0.0, 1.0)
	var r: Rect2 = Rect2(pos, Vector2(ancho, alto))
	# sombra y marco
	draw_rect(Rect2(r.position + Vector2(1, 1), r.size + Vector2(2, 2)), Color(0, 0, 0, 0.55))
	draw_rect(r.grow(1.0), C_MARCO_OSCURO)
	draw_rect(Rect2(r.position + Vector2(-1, -1), Vector2(r.size.x + 2, 1)), C_MARCO)        # bisel claro arriba
	draw_rect(Rect2(r.position + Vector2(-1, r.size.y), Vector2(r.size.x + 2, 1)), C_MARCO.darkened(0.5))
	# fondo hundido
	draw_rect(r, Color(0.04, 0.03, 0.05, 0.92))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(0, 0, 0, 0.6))
	# rastro (lo que acabas de perder)
	if rastro > k:
		var rr: Rect2 = Rect2(r.position + Vector2(r.size.x * k, 0), Vector2(r.size.x * (clampf(rastro, 0.0, 1.0) - k), alto))
		draw_rect(rr, Color(1.0, 0.92, 0.7, 0.85))
	# relleno: dos tonos (arriba claro, abajo oscuro) + brillo
	var w: float = r.size.x * k
	if w > 0.0:
		draw_rect(Rect2(r.position, Vector2(w, alto)), c.darkened(0.25))
		draw_rect(Rect2(r.position, Vector2(w, ceilf(alto * 0.55))), c)
		draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(w, 1)), Color(claro, 0.75))
		# brillo que recorre la barra
		var bx: float = fmod(_t * 40.0, r.size.x + 30.0) - 15.0
		if bx > 0.0 and bx < w:
			draw_rect(Rect2(r.position + Vector2(bx, 0), Vector2(minf(3.0, w - bx), alto)), Color(1, 1, 1, 0.18))
		# punta encendida
		draw_rect(Rect2(r.position + Vector2(w - 1.0, 0), Vector2(1, alto)), Color(claro, 0.95))
	# destello al curarse
	if destello > 0.0:
		draw_rect(r, Color(1.0, 0.95, 0.8, destello * 0.8))
	# marcas cada 10 puntos
	if marcas_de > 0:
		var paso: float = r.size.x * 10.0 / float(marcas_de)
		var x: float = paso
		while x < r.size.x - 1.0:
			draw_rect(Rect2(r.position + Vector2(x, alto - 2.0), Vector2(1, 2)), Color(0, 0, 0, 0.45))
			x += paso
	# remate metalico al final
	draw_rect(Rect2(r.position + Vector2(r.size.x + 1, -2), Vector2(2, alto + 4)), C_MARCO)
	draw_rect(Rect2(r.position + Vector2(r.size.x + 1, -2), Vector2(1, alto + 4)), C_MARCO.lightened(0.3))


## Emblema: anillo de metal con el "ojo" del gusano. Late con la vida y toma el color de la forma.
func _emblema(c: Vector2, poca: bool) -> void:
	var forma: int = clampi(int(InGameData.forma_actual), 0, 3)
	var color_forma: Color = TitereJugador.COLORES[forma]
	var latido: float = 1.0 + (0.12 if poca else 0.04) * sin(_t * (6.0 if poca else 2.2))
	draw_circle(c + Vector2(1, 1), 10.0, Color(0, 0, 0, 0.5))
	draw_circle(c, 10.0, C_MARCO_OSCURO)
	draw_arc(c, 9.5, 0.0, TAU, 24, C_MARCO, 1.5)
	draw_arc(c, 9.5, PI * 1.1, PI * 1.6, 8, C_MARCO.lightened(0.4), 1.0)
	draw_circle(c, 7.5, color_forma.darkened(0.6))
	# Aro de vida alrededor del ojo
	var k: float = clampf(float(InGameData.vida) / maxf(1.0, float(InGameData.vida_max)), 0.0, 1.0)
	draw_arc(c, 7.0, -PI / 2.0, -PI / 2.0 + TAU * k, 24, Color(C_VIDA, 0.9), 1.2)
	# Ojo
	draw_circle(c, 4.0 * latido, Color(0.95, 0.9, 0.75))
	draw_circle(c + Vector2(0.5, 0), 2.2 * latido, color_forma.lightened(0.2))
	draw_circle(c + Vector2(0.8, 0), 1.0, Color(0.02, 0.02, 0.03))
	draw_circle(c + Vector2(-1.2, -1.4), 0.8, Color(1, 1, 1, 0.9))
