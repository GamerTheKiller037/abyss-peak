# hechizos.gd
# Hechizos de esencia del jugador (ronda 10), inspirados en los de Hollow Knight:
#   Shift sola / con A-D : proyectil oscuro horizontal (el de siempre)
#   W + Shift            : "Aullido abisal": una columna de espiritus que estalla HACIA ARRIBA y
#                          golpea a todo lo que haya encima (2 golpes).
#   S + Shift            : "Descenso del abismo": en el aire te lanzas en picada (invulnerable) y
#                          al tocar el suelo sale una onda de choque en area a los lados.
#                          En el suelo la onda sale al instante.
# El costo (25 esencia + 20 estamina) es el mismo que el proyectil. El dano usa stats.dano_magia.
class_name Hechizos
extends RefCounted

const COLOR_OSCURO: Color = Color(0.22, 0.04, 0.32)
const COLOR_BORDE: Color = Color(1.0, 0.25, 0.95)
const COLOR_NUCLEO: Color = Color(0.95, 0.85, 1.0)

const AULLIDO_ANCHO: float = 46.0
const AULLIDO_ALTO: float = 84.0
const ONDA_ANCHO: float = 104.0
const ONDA_ALTO: float = 34.0


## Golpea una sola vez a cada enemigo cuyo centro cae dentro del rectangulo (coordenadas globales).
static func danar_area(arbol: SceneTree, rect: Rect2, dano: int) -> int:
	var n: int = 0
	for nodo in arbol.get_nodes_in_group("enemigos"):
		var e: Node2D = nodo as Node2D
		if e == null or not e.has_method("recibir_dano") or not e.is_inside_tree():
			continue
		if e.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var centro: Vector2 = e.global_position + Vector2(0, -9)
		if rect.grow(6.0).has_point(centro):
			e.call("recibir_dano", dano)
			n += 1
	return n


static func _aditivo() -> CanvasItemMaterial:
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


static func _gradiente(c0: Color, c1: Color, c2: Color) -> Gradient:
	var g: Gradient = Gradient.new()
	g.set_color(0, c0)
	g.add_point(0.35, c1)
	g.set_color(1, c2)
	return g


# ---------- Aullido (arriba) ----------

static func aullido(j: PersonajeWorm, dano: int) -> void:
	var padre: Node = j.get_parent()
	var base: Vector2 = j.global_position + j.centro_cuerpo + Vector2(0, -6)
	var rect: Rect2 = Rect2(base.x - AULLIDO_ANCHO * 0.5, base.y - AULLIDO_ALTO, AULLIDO_ANCHO, AULLIDO_ALTO)
	var raiz: Node2D = Node2D.new()
	raiz.z_index = 12
	raiz.material = _aditivo()
	padre.add_child(raiz)
	raiz.global_position = base
	# Columna: tres llamaradas en forma de lagrima que se estiran hacia arriba
	for k in 3:
		var p: Polygon2D = Polygon2D.new()
		var ancho: float = 15.0 - k * 4.0
		var pts: PackedVector2Array = PackedVector2Array()
		for i in 15:
			var t: float = float(i) / 14.0
			var y: float = -t * AULLIDO_ALTO
			var w: float = ancho * sin(PI * pow(t, 0.55)) * (1.0 - t * 0.35)
			pts.append(Vector2(w + sin(t * 9.0 + k) * 2.0, y))
		for i in range(14, -1, -1):
			var t2: float = float(i) / 14.0
			var w2: float = ancho * sin(PI * pow(t2, 0.55)) * (1.0 - t2 * 0.35)
			pts.append(Vector2(-w2 + sin(t2 * 9.0 + k + 2.0) * 2.0, -t2 * AULLIDO_ALTO))
		p.polygon = pts
		p.color = [Color(COLOR_BORDE, 0.45), Color(0.6, 0.3, 1.0, 0.6), Color(COLOR_NUCLEO, 0.9)][k]
		p.use_parent_material = true
		p.scale = Vector2(0.4, 0.1)
		raiz.add_child(p)
		var tw: Tween = p.create_tween()
		tw.tween_property(p, "scale", Vector2(1.0, 1.0), 0.14 + k * 0.03).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(p, "scale", Vector2(0.25, 1.15), 0.32).set_ease(Tween.EASE_IN)
	# Espiritus: particulas que suben girando
	var es: CPUParticles2D = CPUParticles2D.new()
	es.one_shot = true
	es.explosiveness = 0.7
	es.amount = 36
	es.lifetime = 0.7
	es.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	es.emission_rect_extents = Vector2(8, 4)
	es.direction = Vector2(0, -1)
	es.spread = 18.0
	es.initial_velocity_min = 90.0
	es.initial_velocity_max = 200.0
	es.gravity = Vector2.ZERO
	es.damping_min = 80.0
	es.damping_max = 140.0
	es.tangential_accel_min = -60.0
	es.tangential_accel_max = 60.0
	es.scale_amount_min = 1.5
	es.scale_amount_max = 3.2
	es.color_ramp = _gradiente(Color(COLOR_NUCLEO, 1.0), Color(COLOR_BORDE, 0.9), Color(0.3, 0.05, 0.5, 0.0))
	es.use_parent_material = true
	raiz.add_child(es)
	es.emitting = true
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = COLOR_BORDE
	luz.energy = 2.2
	luz.texture_scale = 2.5
	luz.position = Vector2(0, -AULLIDO_ALTO * 0.5)
	raiz.add_child(luz)
	var tl: Tween = luz.create_tween()
	tl.tween_property(luz, "energy", 0.0, 0.6)
	Juice.anillo(padre, base, Color(COLOR_BORDE, 0.9), 16.0, 0.3, 0.5)
	Juice.anillo(padre, base + Vector2(0, -AULLIDO_ALTO * 0.75), Color(COLOR_NUCLEO, 0.8), 20.0, 0.35, 0.6)
	EfectosCamara.sacudir(j.get_tree(), 2.5, 0.25)
	# Dos golpes: al estallar y un instante despues (como los espiritus del aullido)
	danar_area(j.get_tree(), rect, int(ceil(dano * 0.6)))
	j.get_tree().create_timer(0.16).timeout.connect(func() -> void:
		if is_instance_valid(raiz):
			danar_area(raiz.get_tree(), rect, int(ceil(dano * 0.6))))
	raiz.create_tween().tween_interval(0.9)
	j.get_tree().create_timer(0.95).timeout.connect(raiz.queue_free)


# ---------- Descenso (abajo) ----------

## La onda de choque al tocar el suelo (o al instante si ya estaba en el suelo).
static func onda_descenso(j: PersonajeWorm, dano: int, caida: float = 0.0) -> void:
	var padre: Node = j.get_parent()
	var pie: Vector2 = j.global_position + Vector2(0, 19.5)
	var fuerza: float = clampf(0.7 + caida / 600.0, 0.7, 1.3)
	var rect: Rect2 = Rect2(pie.x - ONDA_ANCHO * 0.5, pie.y - ONDA_ALTO, ONDA_ANCHO, ONDA_ALTO + 6.0)
	danar_area(j.get_tree(), rect, int(ceil(dano * 1.2)))
	var raiz: Node2D = Node2D.new()
	raiz.z_index = 12
	raiz.material = _aditivo()
	padre.add_child(raiz)
	raiz.global_position = pie
	# Media luna aplastada que se abre a los lados (la onda) + columna de humo oscuro
	for lado in [-1.0, 1.0]:
		var o: Polygon2D = Polygon2D.new()
		var pts: PackedVector2Array = PackedVector2Array()
		for i in 13:
			var t: float = float(i) / 12.0
			pts.append(Vector2(t * ONDA_ANCHO * 0.5, -sin(t * PI) * 14.0 * (1.0 - t * 0.5)))
		for i in range(12, -1, -1):
			var t2: float = float(i) / 12.0
			pts.append(Vector2(t2 * ONDA_ANCHO * 0.5, -sin(t2 * PI) * 5.0 * (1.0 - t2 * 0.5)))
		o.polygon = pts
		o.color = Color(COLOR_BORDE, 0.75)
		o.scale = Vector2(lado * 0.2, 0.6 * fuerza)
		o.use_parent_material = true
		raiz.add_child(o)
		var tw: Tween = o.create_tween().set_parallel(true)
		tw.tween_property(o, "scale", Vector2(lado * 1.0, 1.0 * fuerza), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(o, "modulate:a", 0.0, 0.35).set_delay(0.12)
	var humo: CPUParticles2D = CPUParticles2D.new()
	humo.one_shot = true
	humo.explosiveness = 0.95
	humo.amount = 40
	humo.lifetime = 0.75
	humo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	humo.emission_rect_extents = Vector2(10, 2)
	humo.direction = Vector2(0, -1)
	humo.spread = 80.0
	humo.initial_velocity_min = 60.0
	humo.initial_velocity_max = 170.0
	humo.gravity = Vector2(0, 160)
	humo.damping_min = 40.0
	humo.damping_max = 90.0
	humo.scale_amount_min = 1.5
	humo.scale_amount_max = 3.5
	humo.color_ramp = _gradiente(Color(COLOR_NUCLEO, 1.0), Color(COLOR_BORDE, 0.85), Color(0.25, 0.05, 0.4, 0.0))
	humo.use_parent_material = true
	raiz.add_child(humo)
	humo.emitting = true
	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = COLOR_BORDE
	luz.energy = 2.6
	luz.texture_scale = 3.0
	luz.position = Vector2(0, -8)
	raiz.add_child(luz)
	luz.create_tween().tween_property(luz, "energy", 0.0, 0.55)
	Juice.anillo(padre, pie + Vector2(0, -2), Color(COLOR_BORDE, 0.95), 26.0 * fuerza, 0.35, 0.3)
	Juice.anillo(padre, pie + Vector2(0, -2), Color(COLOR_NUCLEO, 0.8), 16.0 * fuerza, 0.25, 0.35)
	Juice.polvo(padre, pie, 1.8 * fuerza, Color(0.7, 0.5, 0.95, 0.75))
	Juice.destello(padre, pie + Vector2(0, -6), COLOR_BORDE, 3.0, 1.5)
	EfectosCamara.sacudir(j.get_tree(), 4.5 * fuerza, 0.35)
	EfectosCamara.pausa_golpe(j.get_tree(), 0.06)
	j.get_tree().create_timer(0.9).timeout.connect(raiz.queue_free)


## Estela mientras cae en picada (se llama cada frame del descenso).
static func estela_descenso(j: PersonajeWorm) -> void:
	if j.titere != null and Engine.get_physics_frames() % 2 == 0:
		Juice.fantasma(j.get_parent(), j.titere, Color(0.75, 0.35, 1.0))
