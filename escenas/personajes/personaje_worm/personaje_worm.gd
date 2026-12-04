# personaje_worm.gd
class_name PersonajeWorm
extends CharacterBody2D

signal personaje_muerto

# --- Tus nodos de siempre (mismos nombres: tus asignaciones en la escena se conservan) ---
@export var animacion: AnimatedSprite2D
@export var area_2d: Area2D
@export var material_personaje_rojo: ShaderMaterial
@export var area_hitbox: Area2D
@export var pared_hitbox: Area2D
@export var pared_hitbox_colicion: CollisionShape2D

# --- Nuevos (hay que asignarlos en el Inspector) ---
@export_group("Cascarones")
## Area2D hija del personaje con un CollisionShape2D. Es la zona de golpe de la espada.
@export var area_ataque: Area2D
## PointLight2D hija del personaje. Se enciende segun la forma.
@export var luz: PointLight2D
@export var cascaron_pickup_escena: PackedScene
@export var proyectil_oscuro_escena: PackedScene
## Posicion del "centro del cuerpo" respecto al origen del personaje (de ahi salen los ataques).
@export var centro_cuerpo: Vector2 = Vector2(0.0, 14.0)
## Opcional. Indice = valor del enum Forma (0 parasito, 1/2/3 cascarones).
## Todos los SpriteFrames deben usar los mismos nombres de animacion.
@export var frames_por_forma: Array[SpriteFrames] = []

# Costos
const COSTO_DASH: float = 25.0
const COSTO_ATAQUE: float = 15.0
const COSTO_PARED_POR_SEG: float = 6.0   # lento: ~16 s colgado con la estamina llena
const ESTAMINA_MIN_PARED: float = 5.0
const COSTO_MAGIA_ESTAMINA: float = 20.0
const COSTO_MAGIA_ESENCIA: float = 25.0

# Combate
const DANO_ENEMIGO: int = 10
const DISTANCIA_ATAQUE: float = 25.0   # mas alcance (antes 20)
const DURACION_ATAQUE: float = 0.15
const COOLDOWN_ATAQUE: float = 0.25
## Frames de invulnerabilidad tras recibir un golpe (el personaje parpadea mientras duran).
const COOLDOWN_DANO: float = 1.0

# Tiempos de movimiento
const TIEMPO_SALTO_PARED: float = 0.1
const TIEMPO_COYOTE_PARED: float = 0.1
const TIEMPO_COOLDOWN_PARED: float = 0.1
const TIEMPO_COYOTE_SUELO: float = 0.2
const CORTE_SALTO: float = 0.35

const COL_WALL_LEFT: Vector2 = Vector2(-6.0, 14.0)
const COL_WALL_RIGHT: Vector2 = Vector2(2.0, 14.0)

# Forma actual
var forma: FormaStats.Forma = FormaStats.Forma.BASE
var stats: FormaStats = FormaStats.crear(FormaStats.Forma.BASE)
var cascaron_cercano: CascaronPickup = null # lo asigna el propio CascaronPickup
var altar_cercano: Node = null # lo asigna AltarDescanso: con E se descansa en vez de soltar el cascaron
var titere: TitereJugador      # apariencia procedural segun la forma (se crea en _ready)
## true = no responde a los controles (cinematicas, puerta de niebla, pantalla de descanso).
## Sigue cayendo por la gravedad.
var bloqueado: bool = false
## Objeto con el que se interactua con E (mercader, puerta de niebla...). Tiene un metodo interactuar(jugador).
var interactuable_cercano: Node = null
var _poseyendo: bool = false
## Tiempo restante de retroceso (golpe recibido o dado): mientras dura no se controla la X.
var _retroceso: float = 0.0

# Estado general
var _muerto: bool = false
var _can_damage_jugador: bool = true
var invulnerabilidad: bool = true
var dashing: bool = false
## Cayendo en picada por el hechizo de descenso (S + Shift): invulnerable hasta tocar el suelo.
var descendiendo: bool = false
const VEL_DESCENSO: float = 560.0
var direccion: float = 0.0
var gravedad_on: bool = true
var _mirada_x: float = 1.0

# Saltos
var can_double_jump: bool = false
var doble_salto_animacion: bool = false
var floor_coyote: bool = false
var was_on_floor: bool = false
var _timer_coyote_suelo: float = 0.0

# Inventario (frascos y objetos rapidos)
const TIEMPO_BEBER: float = 0.45     # trago: te frena y no puedes atacar (como el Estus)
const VEL_BEBIENDO: float = 0.35
var _bebiendo: float = 0.0
var _beber_esencia: bool = false
var _cura_pendiente: float = 0.0      # la cura se aplica poco a poco tras el trago
var _esencia_pendiente: float = 0.0
var _alga_restante: float = 0.0       # Alga curativa: regeneracion
var _alga_acum: float = 0.0
var _enfriamiento_objeto: float = 0.0

# Combate
var atacando: bool = false
var _puede_atacar: bool = true

# Pared
var near_wall: bool = false
var pegado_pared: bool = false
var saltar_pared: bool = false
var coyote_pared: bool = false
var can_pegado_pared: bool = true
var direccion_pared: float = 0.0
var _timer_salto_pared: float = 0.0
var _timer_coyote_pared: float = 0.0
var _timer_cooldown_pared: float = 0.0


func _ready() -> void:
	area_hitbox.body_entered.connect(damage_jugador)
	pared_hitbox.body_entered.connect(tocando_pared.bind(true))
	pared_hitbox.body_exited.connect(tocando_pared.bind(false))
	area_ataque.body_entered.connect(_on_ataque_golpeo)
	area_ataque.monitoring = false
	# Alcance del ataque mas grande (la caja de la escena era de 27x17)
	var caja: CollisionShape2D = area_ataque.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if caja != null and caja.shape is RectangleShape2D:
		var r: RectangleShape2D = (caja.shape as RectangleShape2D).duplicate() as RectangleShape2D
		# x = alcance (no cambia); y = lo que recorre la espada al barrer (mas amplio: 26 -> 36)
		r.size = Vector2(maxf(r.size.x, 38.0), maxf(r.size.y, 36.0))
		caja.shape = r
	add_to_group("personajes")
	# Apariencia procedural: el AnimatedSprite2D se conserva (su flip_h indica hacia donde mira)
	# pero se oculta; lo que se ve es el titere de la forma actual.
	titere = TitereJugador.new()
	titere.name = "TitereJugador"
	titere.position = Vector2(-2.0, 19.0)
	titere.z_index = 10
	add_child(titere)
	if animacion != null:
		animacion.visible = false
	# Conserva la forma/esencia si el autoload ya las tenia (cambio de escena)
	_aplicar_forma(InGameData.forma_actual, InGameData.esencia)


func _physics_process(delta: float) -> void:
	_actualizar_temporizadores(delta)

	# Estado del suelo + coyote de suelo
	if is_on_floor():
		if not was_on_floor and _vel_caida > 140.0:
			# Aterrizaje: polvo proporcional a la caida
			Juice.polvo(get_parent(), global_position + Vector2(0, 19.5), clampf(_vel_caida / 300.0, 0.6, 1.8))
			if titere != null and not _poseyendo:
				# Aplastamiento al aterrizar
				var k: float = clampf(_vel_caida / 400.0, 0.3, 1.0)
				titere.scale = Vector2(1.0 + 0.3 * k, 1.0 - 0.28 * k)
				create_tween().tween_property(titere, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		can_double_jump = true
		doble_salto_animacion = false
	elif was_on_floor and velocity.y >= 0.0:
		floor_coyote = true
		_timer_coyote_suelo = TIEMPO_COYOTE_SUELO
	was_on_floor = is_on_floor()

	if _muerto:
		return

	if bloqueado or _poseyendo:
		if not _poseyendo:
			if not is_on_floor() and gravedad_on:
				velocity += get_gravity() * delta
			velocity.x = 0.0
			move_and_slide()
		_actualizar_animacion()
		return

	# GRAVEDAD
	if not is_on_floor() and gravedad_on:
		velocity += get_gravity() * delta

	# INTERACCION (E): recoger / descansar con un toque; SOLTAR el cascaron hay que mantenerla
	if Input.is_action_just_pressed("interactuar"):
		_interactuar()
	_actualizar_soltar(delta)

	# INVENTARIO: frascos (Q / R), objeto rapido (F) y cambiar objeto (Tab / rueda)
	_actualizar_inventario(delta)

	# BAJAR DE UNA PLATAFORMA DELGADA (S): se atraviesa hacia abajo
	if Input.is_action_just_pressed("abajo") and is_on_floor() and not dashing and sobre_plataforma():
		bajar_plataforma()

	# SALTO
	if Input.is_action_just_pressed("saltar") and not dashing:
		_intentar_salto()
	if Input.is_action_just_released("arriba") and velocity.y < 0.0 and not dashing and not saltar_pared:
		velocity.y *= CORTE_SALTO

	# DASH
	if Input.is_action_just_pressed("dash") and InGameData.can_dash and InGameData.dash_unlock \
			and not dashing and direccion != 0.0 and InGameData.gastar_estamina(COSTO_DASH):
		start_dash()

	# ATAQUES
	if Input.is_action_just_pressed("atacar"):
		_intentar_ataque()
	if Input.is_action_just_pressed("cast"):
		_intentar_magia()

	# DIRECCION
	if not dashing:
		direccion = Input.get_axis("izquierda", "derecha")
	if direccion != 0.0:
		_mirada_x = direccion

	# PARED (solo si la forma puede)
	if stats.puede_pared:
		if near_wall:
			if direccion != 0.0 and direccion == direccion_pared and can_pegado_pared \
					and not pegado_pared and InGameData.estamina >= ESTAMINA_MIN_PARED:
				attach_to_wall()
		elif pegado_pared:
			release_wall()

	# Colgado de la pared: consume estamina poco a poco; si se agota, se suelta
	if pegado_pared and not InGameData.drenar_estamina(COSTO_PARED_POR_SEG * delta):
		release_wall()

	# MOVIMIENTO X
	if _retroceso > 0.0:
		_retroceso -= delta
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	elif direccion == 0.0:
		velocity.x = 0.0
		if pegado_pared:
			release_wall()
	else:
		change_wall_collision()
		direccion_pared = direccion
		if not pegado_pared and not saltar_pared:
			if dashing:
				velocity.x = direccion * stats.dash_speed
			else:
				velocity.x = direccion * stats.velocidad * (VEL_BEBIENDO if _bebiendo > 0.0 else 1.0)
				if not atacando:
					animacion.flip_h = direccion < 0.0

	if descendiendo:
		velocity = Vector2(0.0, VEL_DESCENSO)
		Hechizos.estela_descenso(self)
	_vel_caida = velocity.y
	move_and_slide()
	if descendiendo and is_on_floor():
		descendiendo = false
		Hechizos.onda_descenso(self, stats.dano_magia, VEL_DESCENSO)
	_juice_movimiento(delta)

	_actualizar_animacion()


# ---------- JUICE DE MOVIMIENTO ----------

var _vel_caida: float = 0.0
var _t_pasos: float = 0.0
var _t_burbuja: float = 2.0


func _juice_movimiento(delta: float) -> void:
	var padre: Node = get_parent()
	# Polvo al correr (suave, cada pocos pasos)
	if is_on_floor() and absf(velocity.x) > 10.0 and not dashing:
		_t_pasos -= delta
		if _t_pasos <= 0.0:
			_t_pasos = 0.28
			Juice.polvo(padre, global_position + Vector2(-signf(velocity.x) * 4.0, 19.5), 0.35)
	# Polvo cayendo por la pared mientras estas pegado
	if pegado_pared:
		_t_pasos -= delta
		if _t_pasos <= 0.0:
			_t_pasos = 0.18
			Juice.polvo(padre, global_position + Vector2(direccion_pared * 6.0, 10.0), 0.3)
	# Respiracion: burbujitas de vez en cuando (estamos bajo el agua)
	_t_burbuja -= delta
	if _t_burbuja <= 0.0:
		_t_burbuja = randf_range(2.5, 4.5)
		Juice.burbujas(padre, global_position + Vector2(_mirada_x * 4.0, 4.0), randi_range(1, 3))


# ---------- TEMPORIZADORES (reemplazan los await del bucle fisico) ----------

func _actualizar_temporizadores(delta: float) -> void:
	if _timer_salto_pared > 0.0:
		_timer_salto_pared -= delta
		if _timer_salto_pared <= 0.0:
			saltar_pared = false
	if _timer_coyote_pared > 0.0:
		_timer_coyote_pared -= delta
		if _timer_coyote_pared <= 0.0:
			coyote_pared = false
	if _timer_cooldown_pared > 0.0:
		_timer_cooldown_pared -= delta
		if _timer_cooldown_pared <= 0.0:
			can_pegado_pared = true
	if _timer_coyote_suelo > 0.0:
		_timer_coyote_suelo -= delta
		if _timer_coyote_suelo <= 0.0:
			floor_coyote = false


# ---------- ANIMACION ----------

func _tiene_animacion(nombre: StringName) -> bool:
	return animacion.sprite_frames != null and animacion.sprite_frames.has_animation(nombre)


func _reproducir(nombre: StringName) -> void:
	if _tiene_animacion(nombre):
		animacion.play(nombre)


func _actualizar_animacion() -> void:
	if atacando and _tiene_animacion(&"atacar"):
		animacion.play(&"atacar")
	elif dashing:
		_reproducir(&"dash")
	elif pegado_pared:
		_reproducir(&"pared")
	elif not is_on_floor():
		if doble_salto_animacion:
			_reproducir(&"doble_salto")
		else:
			_reproducir(&"saltar")
	elif velocity.x != 0.0:
		_reproducir(&"moverse")
	else:
		_reproducir(&"idle")


# ---------- FORMAS / CASCARONES ----------

func _aplicar_forma(nueva: FormaStats.Forma, esencia_nueva: float) -> void:
	forma = nueva
	stats = FormaStats.crear(nueva)
	InGameData.aplicar_forma(nueva, stats, esencia_nueva)

	if luz != null:
		luz.enabled = stats.tiene_luz
	if pegado_pared and not stats.puede_pared:
		release_wall()

	var idx: int = int(nueva)
	if idx < frames_por_forma.size() and frames_por_forma[idx] != null:
		animacion.sprite_frames = frames_por_forma[idx]
	if titere != null:
		titere.construir(idx)


func _interactuar() -> void:
	if dashing or atacando:
		return
	if altar_cercano != null and cascaron_cercano == null and interactuable_cercano == null:
		return # el altar se encarga de la E

	if cascaron_cercano != null:
		_poseer(cascaron_cercano)
	elif interactuable_cercano != null and is_instance_valid(interactuable_cercano):
		interactuable_cercano.call(&"interactuar", self)
	elif forma != FormaStats.Forma.BASE:
		# Soltar el cascaron ya no es inmediato: se empieza a cargar y hay que MANTENER E
		# (evita quedarse como parasito por accidente en sitios a los que no puede volver).
		_soltando = 0.001


## POSESION: el gusano se arrastra hasta el cascaron, se mete dentro y el cascaron "despierta".
## Si ya llevaba uno, el anterior queda en el suelo donde estaba.
func _poseer(pickup: CascaronPickup) -> void:
	var nueva: FormaStats.Forma = pickup.forma
	var esencia_nueva: float = pickup.esencia_guardada
	if esencia_nueva < 0.0:
		esencia_nueva = FormaStats.crear(nueva).esencia_max # cascaron nuevo: mana lleno
	var anterior: FormaStats.Forma = forma
	var esencia_anterior: float = InGameData.esencia
	cascaron_cercano = null
	_soltando = 0.0
	_poseyendo = true
	velocity = Vector2.ZERO
	if pegado_pared:
		release_wall()
	if anterior != FormaStats.Forma.BASE:
		_soltar_cascaron(anterior, esencia_anterior)
		_aplicar_forma(FormaStats.Forma.BASE, 0.0)
	var destino: Vector2 = pickup.global_position + Vector2(11.0, 10.0) # mismo apoyo que al soltarlo
	pickup.set_deferred(&"monitoring", false)
	EfectoPosesion.crear(get_parent(), destino + centro_cuerpo)
	Sonidos.reproducir(&"cascaron", -4.0, 0.0)
	var tw: Tween = create_tween()
	tw.tween_property(self, "global_position", destino, EfectoPosesion.DURACION_ENTRADA) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if titere != null:
		tw.parallel().tween_property(titere, "scale", Vector2(0.35, 0.35), EfectoPosesion.DURACION_ENTRADA)
	await tw.finished
	if is_instance_valid(pickup):
		pickup.queue_free()
	_aplicar_forma(nueva, esencia_nueva)
	if titere != null:
		titere.scale = Vector2(1.35, 0.7)
		var tw2: Tween = create_tween()
		tw2.tween_property(titere, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		titere.destello_color(Color(0.75, 0.5, 1.0))
	Juice.destello(get_parent(), global_position + centro_cuerpo, Color(0.7, 0.45, 1.0), 2.5, 1.6)
	Juice.polvo(get_parent(), global_position + Vector2(0, 19.5), 1.2)
	Sonidos.reproducir(&"altar", -8.0, 0.05)
	EfectosCamara.sacudir(get_tree(), 2.5, 0.18)
	EfectosCamara.pausa_golpe(get_tree(), 0.06)
	_poseyendo = false


const TIEMPO_SOLTAR: float = 0.6
var _soltando: float = 0.0
var _anillo_soltar: Line2D


func _actualizar_soltar(delta: float) -> void:
	if _soltando <= 0.0:
		return
	if not Input.is_action_pressed("interactuar") or forma == FormaStats.Forma.BASE or dashing or atacando:
		_soltando = 0.0
		_dibujar_anillo_soltar(0.0)
		return
	_soltando += delta
	_dibujar_anillo_soltar(_soltando / TIEMPO_SOLTAR)
	if _soltando >= TIEMPO_SOLTAR:
		_soltando = 0.0
		_dibujar_anillo_soltar(0.0)
		_soltar_cascaron(forma, InGameData.esencia)
		_aplicar_forma(FormaStats.Forma.BASE, 0.0)
		Sonidos.reproducir(&"cascaron", -6.0, 0.05)


## Anillo que se llena alrededor del jugador mientras se mantiene E para soltar el cascaron.
func _dibujar_anillo_soltar(k: float) -> void:
	if _anillo_soltar == null:
		_anillo_soltar = Line2D.new()
		_anillo_soltar.width = 1.5
		_anillo_soltar.default_color = Color(1.0, 0.85, 0.5, 0.9)
		_anillo_soltar.z_index = 12
		_anillo_soltar.position = centro_cuerpo
		add_child(_anillo_soltar)
	var pts: PackedVector2Array = PackedVector2Array()
	if k > 0.0:
		var pasos: int = maxi(2, int(28 * clampf(k, 0.0, 1.0)))
		for i in pasos + 1:
			var a: float = -PI / 2.0 + TAU * clampf(k, 0.0, 1.0) * float(i) / pasos
			pts.append(Vector2(cos(a), sin(a)) * 14.0)
	_anillo_soltar.points = pts


func _soltar_cascaron(forma_a_soltar: FormaStats.Forma, esencia_guardada: float) -> void:
	if cascaron_pickup_escena == null:
		push_warning("PersonajeWorm: falta asignar cascaron_pickup_escena")
		return
	var pickup: CascaronPickup = cascaron_pickup_escena.instantiate() as CascaronPickup
	pickup.forma = forma_a_soltar
	pickup.esencia_guardada = esencia_guardada # el cascaron conserva su mana
	get_parent().add_child(pickup)
	pickup.global_position = global_position + Vector2(-11.0, -10.0) # mismo apoyo que los del nivel


# ---------- SALTO ----------

func _intentar_salto() -> void:
	if pegado_pared or coyote_pared:
		saltar_desde_pared()
	elif is_on_floor() or floor_coyote:
		Juice.polvo(get_parent(), global_position + Vector2(0, 19.5), 0.6)
		velocity.y = stats.velocidad_salto
		floor_coyote = false
		_timer_coyote_suelo = 0.0
		Sonidos.reproducir(&"salto", -6.0)
	elif can_double_jump and stats.doble_salto:
		Juice.burbujas(get_parent(), global_position + Vector2(0, 16.0), 9)
		Juice.anillo(get_parent(), global_position + Vector2(0, 20.0), Color(0.75, 1.0, 1.0, 0.9), 15.0, 0.3, 0.4)
		Juice.anillo(get_parent(), global_position + Vector2(0, 22.0), Color(0.5, 0.8, 1.0, 0.6), 22.0, 0.45, 0.35)
		Juice.polvo(get_parent(), global_position + Vector2(0, 20.0), 0.8, Color(0.75, 0.95, 1.0, 0.6))
		if titere != null:
			titere.scale = Vector2(0.75, 1.3)
			create_tween().tween_property(titere, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		velocity.y = stats.velocidad_salto
		can_double_jump = false
		doble_salto_animacion = true
		Sonidos.reproducir(&"salto", -6.0, 0.02)
		if direccion != 0.0:
			velocity.x = direccion * stats.velocidad


# ---------- PARED ----------

func tocando_pared(_body: Node2D, is_touching: bool) -> void:
	near_wall = is_touching


func attach_to_wall() -> void:
	can_pegado_pared = false
	gravedad_on = false
	velocity.y = 0.0
	pegado_pared = true
	can_double_jump = false


func release_wall() -> void:
	gravedad_on = true
	if pegado_pared:
		pegado_pared = false
		coyote_pared = true
		_timer_coyote_pared = TIEMPO_COYOTE_PARED
	if not can_pegado_pared:
		_timer_cooldown_pared = TIEMPO_COOLDOWN_PARED


func saltar_desde_pared() -> void:
	Sonidos.reproducir(&"salto", -6.0)
	velocity.y = stats.velocidad_salto
	velocity.x = -direccion_pared * (stats.velocidad * 2.0)
	saltar_pared = true
	_timer_salto_pared = TIEMPO_SALTO_PARED
	release_wall()
	# Evita encadenar otro salto de pared con el coyote time
	coyote_pared = false
	_timer_coyote_pared = 0.0


func change_wall_collision() -> void:
	if direccion < 0.0:
		pared_hitbox_colicion.position = COL_WALL_LEFT
		direccion_pared = -1.0
	elif direccion > 0.0:
		pared_hitbox_colicion.position = COL_WALL_RIGHT
		direccion_pared = 1.0


# ---------- DASH ----------

func start_dash() -> void:
	dashing = true
	gravedad_on = false
	InGameData.iniciar_cooldown_dash()
	Sonidos.reproducir(&"dash", -4.0)
	Juice.burbujas(get_parent(), global_position + centro_cuerpo, 8)
	Juice.estela_dash(get_parent(), global_position + centro_cuerpo, direccion, Color(0.55, 0.9, 1.0))
	Juice.anillo(get_parent(), global_position + centro_cuerpo, Color(0.7, 0.95, 1.0, 0.8), 12.0, 0.22, 1.6)
	_fantasmas_dash()
	await get_tree().create_timer(stats.dash_time).timeout
	dashing = false
	gravedad_on = not pegado_pared


## Siluetas que se quedan atras durante el dash.
func _fantasmas_dash() -> void:
	for i in 4:
		if not dashing or titere == null:
			return
		Juice.fantasma(get_parent(), titere, Color(0.45, 0.85, 1.0))
		await get_tree().create_timer(0.035).timeout


# ---------- ATAQUES ----------

# Direccion segun la tecla presionada. Vertical tiene prioridad; sin tecla, hacia donde mira.
func _obtener_direccion_ataque() -> Vector2:
	var input_dir: Vector2 = Input.get_vector("izquierda", "derecha", "arriba", "abajo")
	if input_dir.y != 0.0:
		return Vector2(0.0, signf(input_dir.y))
	if input_dir.x != 0.0:
		return Vector2(signf(input_dir.x), 0.0)
	return Vector2(_mirada_x, 0.0)


func _intentar_ataque() -> void:
	if _bebiendo > 0.0:
		return
	if not stats.puede_atacar or not _puede_atacar or dashing or pegado_pared:
		return
	if not InGameData.gastar_estamina(COSTO_ATAQUE):
		return
	_ejecutar_ataque(_obtener_direccion_ataque())


func _ejecutar_ataque(dir: Vector2) -> void:
	_puede_atacar = false
	atacando = true
	if dir.x != 0.0:
		animacion.flip_h = dir.x < 0.0
	area_ataque.position = centro_cuerpo + dir * DISTANCIA_ATAQUE
	area_ataque.rotation = dir.angle()
	area_ataque.set_deferred("monitoring", true)
	Sonidos.reproducir(&"golpe", -8.0)
	Juice.tajo(get_parent(), global_position + centro_cuerpo + dir * 4.0, dir.angle(), Color(0.78, 0.96, 1.0, 0.75), DISTANCIA_ATAQUE * 1.0)

	await get_tree().create_timer(DURACION_ATAQUE).timeout
	area_ataque.set_deferred("monitoring", false)
	atacando = false

	await get_tree().create_timer(COOLDOWN_ATAQUE).timeout
	_puede_atacar = true


func _on_ataque_golpeo(body: Node2D) -> void:
	if body.has_method("recibir_dano"):
		body.call("recibir_dano", stats.dano_ataque)
		Sonidos.reproducir(&"impacto", -3.0)
		# GOLPE POGO: atacando hacia abajo en el aire rebotas sobre lo que golpeas (como en Hollow Knight)
		if absf(area_ataque.rotation - PI / 2.0) < 0.1 and not is_on_floor():
			pogo()
		elif area_ataque.rotation == 0.0 or absf(absf(area_ataque.rotation) - PI) < 0.1:
			# Pequeno retroceso propio al golpear de lado (se siente el impacto)
			_retroceso = 0.08
			velocity.x = -cos(area_ataque.rotation) * 70.0


const VEL_POGO: float = -260.0


## true si lo que pisa ahora mismo es una plataforma delgada (las que se suben desde abajo).
func sobre_plataforma() -> bool:
	for i in get_slide_collision_count():
		var col: KinematicCollision2D = get_slide_collision(i)
		var capa: TileMapLayer = col.get_collider() as TileMapLayer
		if capa == null or col.get_normal().y > -0.5:
			continue
		# (la capa agrupa la colision por cuadrantes: la celda se saca del punto de contacto)
		var celda: Vector2i = capa.local_to_map(capa.to_local(col.get_position() + Vector2(0, 2)))
		if capa.get_cell_atlas_coords(celda).x == GeneradorTiles.T.PLATAFORMA:
			return true
	return false


## Atraviesa la plataforma: baja unos pixeles (la losa mide 4 px y solo bloquea desde arriba).
func bajar_plataforma() -> void:
	position.y += 6.0
	velocity.y = maxf(velocity.y, 90.0)
	was_on_floor = false
	floor_coyote = false
	Juice.polvo(get_parent(), global_position + Vector2(0, 14.0), 0.5)
	if titere != null:
		titere.scale = Vector2(0.85, 1.15)
		create_tween().tween_property(titere, "scale", Vector2.ONE, 0.2)


## Rebote del golpe hacia abajo: impulso hacia arriba y recupera el doble salto y el dash.
func pogo() -> void:
	velocity.y = minf(VEL_POGO, stats.velocidad_salto * 0.9)
	can_double_jump = true
	InGameData.can_dash = true
	InGameData._dash_restante = 0.0
	Juice.anillo(get_parent(), global_position + Vector2(0, 22.0), Color(0.8, 1.0, 1.0, 0.9), 16.0, 0.25, 0.45)
	Juice.chispas(get_parent(), global_position + Vector2(0, 24.0), Vector2.DOWN, Color(0.7, 1.0, 1.0))
	Sonidos.reproducir(&"salto", -8.0, 0.05)


func _intentar_magia() -> void:
	if _bebiendo > 0.0:
		return
	if not stats.puede_magia or dashing or pegado_pared or proyectil_oscuro_escena == null:
		return
	if InGameData.esencia < COSTO_MAGIA_ESENCIA or InGameData.estamina <= 0.0:
		return
	InGameData.gastar_esencia(COSTO_MAGIA_ESENCIA)
	InGameData.gastar_estamina(COSTO_MAGIA_ESTAMINA)

	# Hechizos estilo Hollow Knight: W + Shift = aullido hacia arriba; S + Shift = descenso en area
	if Input.is_action_pressed("arriba") and not Input.is_action_pressed("abajo"):
		Sonidos.reproducir(&"magia", -3.0, 0.0)
		Hechizos.aullido(self, stats.dano_magia)
		return
	if Input.is_action_pressed("abajo"):
		Sonidos.reproducir(&"magia", -3.0, 0.0)
		if is_on_floor():
			Hechizos.onda_descenso(self, stats.dano_magia)
		else:
			descendiendo = true
			velocity = Vector2(0.0, VEL_DESCENSO)
			Juice.anillo(get_parent(), global_position + centro_cuerpo, Color(Hechizos.COLOR_BORDE, 0.9), 14.0, 0.2, 0.8)
		return
	var dir: Vector2 = Vector2(_mirada_x, 0.0)
	Sonidos.reproducir(&"magia", -4.0)
	var proyectil: ProyectilOscuro = proyectil_oscuro_escena.instantiate() as ProyectilOscuro
	proyectil.direccion = dir
	proyectil.dano = stats.dano_magia
	get_parent().add_child(proyectil)
	proyectil.global_position = global_position + centro_cuerpo + dir * 16.0


# ---------- INVENTARIO ----------

func _actualizar_inventario(delta: float) -> void:
	if _enfriamiento_objeto > 0.0:
		_enfriamiento_objeto -= delta
	if _bebiendo > 0.0:
		_bebiendo -= delta
		if _bebiendo <= 0.0:
			_terminar_trago()
	# Cura y esencia del frasco: se suman en ~0.6 s (se ve subir la barra)
	if _cura_pendiente > 0.0:
		var paso: float = minf(_cura_pendiente, Inventario.CURA_FRASCO_VIDA / 0.6 * delta)
		_cura_pendiente -= paso
		_aplicar_cura(paso)
	if _esencia_pendiente > 0.0:
		var paso2: float = minf(_esencia_pendiente, Inventario.RECARGA_FRASCO_ESENCIA / 0.6 * delta)
		_esencia_pendiente -= paso2
		InGameData.recuperar_esencia(paso2)
		InGameData.updateUI.emit()
	if _alga_restante > 0.0:
		_alga_restante -= delta
		_aplicar_cura(3.0 * delta)

	if dashing or atacando or _bebiendo > 0.0:
		return
	if Input.is_action_just_pressed("frasco_vida"):
		_beber(false)
	elif Input.is_action_just_pressed("frasco_esencia"):
		_beber(true)
	elif Input.is_action_just_pressed("usar_objeto"):
		usar_objeto()
	if Input.is_action_just_pressed("cambiar_objeto"):
		Inventario.ciclar(1)
		Sonidos.reproducir(&"ui_mover", -10.0, 0.0)


func _aplicar_cura(cantidad: float) -> void:
	_alga_acum += cantidad
	var entero: int = int(_alga_acum)
	if entero > 0:
		_alga_acum -= entero
		InGameData.cambiar_vida(entero)


func _beber(esencia: bool) -> void:
	if not Inventario.gastar_frasco(esencia):
		Sonidos.reproducir(&"ui_mover", -12.0, 0.0) # vacio o barra llena: un "clic" sordo
		return
	_bebiendo = TIEMPO_BEBER
	_beber_esencia = esencia
	Sonidos.reproducir(&"beber", -4.0)


func _terminar_trago() -> void:
	if _beber_esencia:
		_esencia_pendiente += Inventario.RECARGA_FRASCO_ESENCIA
		Sonidos.reproducir(&"frasco_esencia", -3.0)
	else:
		_cura_pendiente += Inventario.CURA_FRASCO_VIDA
		Sonidos.reproducir(&"frasco_vida", -3.0)
	var efecto: EfectoFrasco = EfectoFrasco.crear(_beber_esencia)
	efecto.position = centro_cuerpo
	add_child(efecto)
	if titere != null:
		titere.destello_color(IconosObjetos.COLOR_ESENCIA if _beber_esencia else IconosObjetos.COLOR_VIDA)


## Usa el objeto rapido seleccionado. Devuelve true si se uso.
func usar_objeto() -> bool:
	if _enfriamiento_objeto > 0.0:
		return false
	var id: String = Inventario.objeto_seleccionado()
	if Inventario.cantidad(id) <= 0:
		return false
	match id:
		"cuchillo_coral", "bomba_tinta":
			var dir: Vector2 = _obtener_direccion_ataque()
			var a: Arrojable = Arrojable.crear(id, dir)
			get_parent().add_child(a)
			a.global_position = global_position + centro_cuerpo + dir * 10.0
			Sonidos.reproducir(&"lanzar", -5.0)
			_enfriamiento_objeto = 0.35
		"alga_curativa":
			if InGameData.vida >= InGameData.vida_max and _alga_restante <= 0.0:
				return false
			_alga_restante = 10.0
			Sonidos.reproducir(&"frasco_vida", -9.0, 0.05)
			EfectoAura.aplicar(self, "alga", 10.0, centro_cuerpo)
			if titere != null:
				titere.destello_color(EfectoAura.COLOR_ALGA)
			_enfriamiento_objeto = 0.5
		"perla_aliento":
			InGameData.bonus_regen = 15.0
			InGameData.estamina = InGameData.ESTAMINA_MAXIMA
			Sonidos.reproducir(&"frasco_esencia", -9.0, 0.05)
			EfectoAura.aplicar(self, "perla", 15.0, centro_cuerpo)
			if titere != null:
				titere.destello_color(EfectoAura.COLOR_PERLA)
			_enfriamiento_objeto = 0.5
	Inventario.gastar_objeto(id)
	return true


# ---------- DANO RECIBIDO ----------

## true mientras no puede recibir dano: frames de invulnerabilidad tras un golpe o durante el dash.
func es_invulnerable() -> bool:
	return not _can_damage_jugador or dashing or descendiendo


func damage_jugador(_body: Node2D) -> void:
	if _body != null and _body.is_in_group("inofensivo"):
		return
	if dashing or descendiendo:
		_esquiva()
		return
	if not _can_damage_jugador:
		return
	InGameData.cambiar_vida(-DANO_ENEMIGO)
	InGameData.personaje_hurt.emit()
	Sonidos.reproducir(&"dano", -2.0)
	# Que se SIENTA el golpe: sacudida fuerte, pausa corta (como en Hollow Knight) y retroceso
	EfectosCamara.sacudir(get_tree(), 5.0, 0.35)
	EfectosCamara.pausa_golpe(get_tree(), 0.12)
	var lado: float = -_mirada_x
	if _body != null:
		lado = signf(global_position.x - _body.global_position.x)
		if lado == 0.0:
			lado = -_mirada_x
	if not pegado_pared and not dashing:
		_retroceso = 0.18
		velocity = Vector2(lado * 170.0, -150.0)
	Juice.chispas(get_parent(), global_position + centro_cuerpo, Vector2(lado, -0.4), Color(1.0, 0.3, 0.25))
	Juice.anillo(get_parent(), global_position + centro_cuerpo, Color(1.0, 0.35, 0.3, 0.9), 22.0, 0.3)
	cooldown_damage()
	if InGameData.vida <= 0:
		_muerto = true
		personaje_muerto.emit()


func cooldown_damage() -> void:
	_can_damage_jugador = false
	# El titere parpadea durante todo el tiempo de invulnerabilidad (TitereJugador._destello)
	await get_tree().create_timer(COOLDOWN_DANO).timeout
	_can_damage_jugador = true


## Un golpe que llega durante el dash no hace dano: se marca con un destello cian ("esquiva").
var _ultima_esquiva: float = -10.0
func _esquiva() -> void:
	var ahora: float = Time.get_ticks_msec() / 1000.0
	if ahora - _ultima_esquiva < 0.3:
		return
	_ultima_esquiva = ahora
	Sonidos.reproducir(&"ui_mover", -8.0, 0.0)
	Juice.anillo(get_parent(), global_position + centro_cuerpo, Color(0.6, 1.0, 1.0, 0.95), 18.0, 0.25)
	Juice.chispas(get_parent(), global_position + centro_cuerpo, Vector2(-direccion, -0.3), Color(0.6, 1.0, 1.0))
	Juice.fantasma(get_parent(), titere, Color(0.8, 1.0, 1.0))
