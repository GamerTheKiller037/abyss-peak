# ui_controler.gd
# Controla el HUD: Vida (roja), Estamina (verde azulada, se regenera sola) y Esencia Oscura (morada).
# Funciona con TextureProgressBar Y con ProgressBar: ambos heredan de Range.
extends Control

@export_group("Barras")
@export var progress_life: Range
@export var progress_stamine: Range
@export var progress_esencia: Range

@export_group("Iconos")
@export var dash_icon_timer: TextureProgressBar
@export var pegarse_pared_icon: TextureRect
@export var double_jump_icon: TextureRect

@export_group("Colores")
## Desactivalo si tus texturas de barra ya vienen coloreadas.
@export var aplicar_colores: bool = true
@export var color_vida: Color = Color(0.85, 0.10, 0.10)
@export var color_estamina: Color = Color(0.15, 0.75, 0.60)
@export var color_esencia: Color = Color(0.45, 0.15, 0.75)
## Oculta la barra de esencia cuando la forma actual no tiene mana (el parasito).
@export var ocultar_esencia_sin_mana: bool = true

const COLOR_BLOQUEADO: Color = Color(0.2, 0.2, 0.2)
const COLOR_DESBLOQUEADO: Color = Color(1.0, 1.0, 1.0)

var dash_timer: float = 0.0
## Barras dibujadas a mano (BarrasHud). Si lo desactivas vuelven las ProgressBar simples.
@export var usar_barras_nuevas: bool = true
var _barras: BarrasHud


func _ready() -> void:
	if aplicar_colores:
		_configurar_barra(progress_life, color_vida)
		_configurar_barra(progress_stamine, color_estamina)
		_configurar_barra(progress_esencia, color_esencia)
	else:
		_ocultar_porcentaje(progress_life)
		_ocultar_porcentaje(progress_stamine)
		_ocultar_porcentaje(progress_esencia)

	InGameData.updateUI.connect(actualizarUI)
	# Barras nuevas dibujadas a mano. Las ProgressBar de la escena se conservan (los @export
	# siguen funcionando) pero se hacen invisibles: las BarrasHud leen InGameData directamente.
	if usar_barras_nuevas:
		for b in [progress_life, progress_stamine, progress_esencia]:
			if b != null:
				(b as CanvasItem).self_modulate.a = 0.0
		_barras = BarrasHud.new()
		add_child(_barras)
		move_child(_barras, 0)
	actualizarUI()


func _process(delta: float) -> void:
	# Estamina y esencia cambian cada frame: se leen directo del autoload
	if progress_stamine != null:
		progress_stamine.max_value = InGameData.ESTAMINA_MAXIMA
		progress_stamine.value = InGameData.estamina
	if progress_esencia != null and InGameData.esencia_max > 0.0:
		progress_esencia.value = InGameData.esencia

	_actualizar_cooldown_dash(delta)


func _actualizar_cooldown_dash(_delta: float) -> void:
	# El icono del dash se coloca a la derecha de la barra mas larga
	if dash_icon_timer != null and _barras != null:
		dash_icon_timer.position = Vector2(6.0 + BarrasHud.X0 + maxf(_barras.ancho_vida(), 70.0) + 8.0, 4.0)
	# El enfriamiento lo lleva InGameData; aqui solo se dibuja el progreso del icono
	if dash_icon_timer == null or not InGameData.dash_unlock:
		return
	if InGameData.can_dash:
		dash_icon_timer.value = 100.0
		return
	var restante: float = clampf(InGameData._dash_restante / maxf(InGameData.dash_cooldown, 0.01), 0.0, 1.0)
	dash_icon_timer.value = (1.0 - restante) * 100.0


# Se ejecuta al cambiar vida, forma o habilidades
func actualizarUI() -> void:
	if progress_life != null:
		progress_life.max_value = InGameData.vida_max
		progress_life.value = InGameData.vida

	if progress_esencia != null:
		var tiene_mana: bool = InGameData.esencia_max > 0.0
		progress_esencia.max_value = maxf(InGameData.esencia_max, 1.0)
		progress_esencia.value = InGameData.esencia
		if ocultar_esencia_sin_mana:
			progress_esencia.visible = tiene_mana

	if dash_icon_timer != null:
		if InGameData.dash_unlock and InGameData.can_dash:
			dash_icon_timer.value = 100.0
		actualizar_icono(dash_icon_timer, InGameData.dash_unlock)
	if pegarse_pared_icon != null:
		actualizar_icono(pegarse_pared_icon, InGameData.pegarse_pared_unlock)
	if double_jump_icon != null:
		actualizar_icono(double_jump_icon, InGameData.double_jump_unlock)


func actualizar_icono(icon: Control, is_unlock: bool) -> void:
	# AGREGAR ANIMACION O COLOR AL ICON
	icon.self_modulate = COLOR_DESBLOQUEADO if is_unlock else COLOR_BLOQUEADO


# ---------- Colores / estilo de barras ----------

func _configurar_barra(barra: Range, color: Color) -> void:
	if barra == null:
		return
	if barra is TextureProgressBar:
		(barra as TextureProgressBar).tint_progress = color
	elif barra is ProgressBar:
		var relleno: StyleBoxFlat = StyleBoxFlat.new()
		relleno.bg_color = color
		(barra as ProgressBar).add_theme_stylebox_override("fill", relleno)
		(barra as ProgressBar).show_percentage = false


func _ocultar_porcentaje(barra: Range) -> void:
	if barra is ProgressBar:
		(barra as ProgressBar).show_percentage = false
