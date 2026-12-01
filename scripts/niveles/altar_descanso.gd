# altar_descanso.gd
# Punto de descanso (altar sumergido / geiser, como en el GDD). Acercate y pulsa E:
#  - recupera toda la vida,
#  - guarda la partida y lo marca como punto de reaparicion,
#  - hace reaparecer a los enemigos comunes del nivel (los minijefes no).
# Todo (colision, senales, visual y luz) se crea por codigo.
class_name AltarDescanso
extends Area2D

signal descansado(altar: AltarDescanso)

var _jugador: PersonajeWorm = null
var _llama: Polygon2D
var _luz: PointLight2D
var _texto: Label
var _burbujas: CPUParticles2D
var _t: float = 0.0
var _activo: bool = false


func _ready() -> void:
	add_to_group("ascii_entidad")
	add_to_group("altares")
	collision_layer = 4      # Interactuable
	collision_mask = 32      # Jugador
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(34, 30)
	forma.shape = rect
	forma.position = Vector2(0, -15)
	add_child(forma)
	body_entered.connect(_on_entra)
	body_exited.connect(_on_sale)

	# Visual: pedestal de piedra con una boca de geiser que brilla
	var base: Polygon2D = Polygon2D.new()
	base.polygon = TitereMarino.pts([-12, 0, -10, -5, -6, -7, -5, -15, 5, -15, 6, -7, 10, -5, 12, 0])
	base.color = Color(0.38, 0.42, 0.5)
	add_child(base)
	var runas: Polygon2D = Polygon2D.new()
	runas.polygon = TitereMarino.pts([-3, -8, 0, -13, 3, -8, 0, -10])
	runas.color = Color(0.55, 0.95, 1.0)
	add_child(runas)
	_llama = Polygon2D.new()
	_llama.polygon = TitereMarino.pts([0, -30, 4, -21, 3, -16, -3, -16, -4, -21])
	_llama.color = Color(0.6, 0.95, 1.0, 0.85)
	add_child(_llama)
	_luz = PointLight2D.new()
	_luz.texture = GeneradorTiles.textura_luz()
	_luz.color = Color(0.5, 0.9, 1.0)
	_luz.energy = 1.2
	_luz.texture_scale = 2.2
	_luz.position = Vector2(0, -18)
	add_child(_luz)

	_burbujas = CPUParticles2D.new()
	_burbujas.amount = 10
	_burbujas.lifetime = 2.2
	_burbujas.position = Vector2(0, -16)
	_burbujas.direction = Vector2(0, -1)
	_burbujas.spread = 12.0
	_burbujas.gravity = Vector2(0, -12)
	_burbujas.initial_velocity_min = 8.0
	_burbujas.initial_velocity_max = 18.0
	_burbujas.scale_amount_min = 1.0
	_burbujas.scale_amount_max = 2.0
	_burbujas.color = Color(0.7, 0.95, 1.0, 0.8)
	add_child(_burbujas)

	_texto = Label.new()
	_texto.text = "E: descansar"
	_texto.position = Vector2(-28, -46)
	_texto.size = Vector2(56, 10)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.add_theme_font_size_override("font_size", 7)
	_texto.add_theme_constant_override("outline_size", 3)
	_texto.add_theme_color_override("font_outline_color", Color.BLACK)
	_texto.visible = false
	_texto.z_index = 20
	add_child(_texto)
	TextoMundo.elevar(_texto, Vector2(0, -41))   # sin filtro ASCII


func _process(delta: float) -> void:
	_t += delta
	var pulso: float = 1.0 + sin(_t * 3.0) * 0.12 + (0.5 if _activo else 0.0)
	_llama.scale = Vector2(1.0 + sin(_t * 7.0) * 0.08, pulso)
	_luz.energy = 1.0 + sin(_t * 2.5) * 0.15 + (0.8 if _activo else 0.0)
	if _jugador != null and Input.is_action_just_pressed("interactuar") and _jugador.cascaron_cercano == null \
			and _jugador.interactuable_cercano == null and not _jugador.bloqueado and not _descansando:
		intentar_descansar()


const RADIO_ENEMIGOS: float = 160.0   # no se puede descansar con un enemigo vivo a menos de esto
var _descansando: bool = false


## Devuelve true si hay un enemigo vivo (no remanentes ni cosas inofensivas) cerca del altar.
func hay_enemigos_cerca() -> bool:
	for n in get_tree().get_nodes_in_group("enemigos"):
		var e: EnemigoMarino = n as EnemigoMarino
		if e == null or e.is_in_group("inofensivo") or e.estado == EnemigoMarino.Estado.MUERTO:
			continue
		if e.global_position.distance_to(global_position) < RADIO_ENEMIGOS:
			return true
	return false


## Con E: si hay enemigos cerca avisa; si no, pantalla en negro, descanso y vuelta.
func intentar_descansar() -> void:
	if _jugador == null or _jugador._muerto:
		return
	if hay_enemigos_cerca():
		Inventario.aviso.emit("No puedes descansar con enemigos cerca")
		Sonidos.reproducir(&"dano", -14.0, 0.0)
		var tw: Tween = create_tween()
		tw.tween_property(_llama, "modulate", Color(1.0, 0.3, 0.3), 0.08)
		tw.tween_property(_llama, "modulate", Color.WHITE, 0.3)
		return
	_descansando = true
	var j: PersonajeWorm = _jugador
	j.bloqueado = true
	Sonidos.reproducir(&"altar", -2.0, 0.0)
	await Fundido.cubrir(get_tree(), 0.45)
	descansar()       # con la pantalla en negro: cura, guarda y reaparecen los enemigos
	await get_tree().create_timer(0.7).timeout
	await Fundido.descubrir(get_tree(), 0.6)
	if is_instance_valid(j):
		j.bloqueado = false
	_descansando = false


## Descanso inmediato (sin fundido). Lo usa intentar_descansar y las pruebas.
func descansar() -> void:
	if _jugador == null or _jugador._muerto:
		return
	InGameData.cambiar_vida(InGameData.vida_max)
	for a in get_tree().get_nodes_in_group("altares"):
		(a as AltarDescanso)._activo = false
	_activo = true
	descansado.emit(self)


func _on_entra(body: Node2D) -> void:
	if body is PersonajeWorm:
		_jugador = body as PersonajeWorm
		_jugador.altar_cercano = self
		_texto.visible = true


func _on_sale(body: Node2D) -> void:
	if body == _jugador:
		if _jugador.altar_cercano == self:
			_jugador.altar_cercano = null
		_jugador = null
		_texto.visible = false
