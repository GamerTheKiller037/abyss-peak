# juice.gd
# Efectos de un solo disparo reutilizables (particulas que se borran solas).
#   Juice.polvo(padre, pos, fuerza)          polvo/arena al aterrizar, saltar o correr
#   Juice.chispas(padre, pos, dir, color)    chispas de golpe en la direccion del impacto
#   Juice.burbujas(padre, pos, n)            burbujitas que suben
#   Juice.destello(padre, pos, color, radio) luz breve y suave (sin parpadeo)
class_name Juice
extends RefCounted


static func _base(padre: Node, pos: Vector2, cantidad: int, vida: float) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = cantidad
	p.lifetime = vida
	p.local_coords = false
	p.z_index = 11
	padre.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(vida + 0.3).timeout.connect(p.queue_free)
	return p


static func polvo(padre: Node, pos: Vector2, fuerza: float = 1.0, color: Color = Color(0.75, 0.8, 0.85, 0.7)) -> void:
	if padre == null:
		return
	var p: CPUParticles2D = _base(padre, pos, int(6 + 8 * fuerza), 0.45)
	p.emitting = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(5, 1)
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 10.0 * fuerza
	p.initial_velocity_max = 35.0 * fuerza
	p.gravity = Vector2(0, -10)
	p.damping_min = 40.0
	p.damping_max = 60.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	var r: Gradient = Gradient.new()
	r.set_color(0, color)
	r.set_color(1, Color(color, 0.0))
	p.color_ramp = r
	p.emitting = true


static func chispas(padre: Node, pos: Vector2, dir: Vector2, color: Color) -> void:
	if padre == null:
		return
	var p: CPUParticles2D = _base(padre, pos, 12, 0.35)
	p.emitting = false
	p.explosiveness = 1.0
	p.direction = dir if dir != Vector2.ZERO else Vector2.UP
	p.spread = 40.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 150.0
	p.damping_min = 200.0
	p.damping_max = 300.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var r: Gradient = Gradient.new()
	r.set_color(0, Color(1, 1, 0.95, 1))
	r.add_point(0.3, color)
	r.set_color(1, Color(color, 0.0))
	p.color_ramp = r
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	p.emitting = true
	# Media luna de impacto
	var media: Line2D = Line2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 7:
		var a: float = dir.angle() + PI / 2.0 + PI * i / 6.0
		pts.append(Vector2(cos(a), sin(a)) * 6.0)
	media.points = pts
	media.width = 1.5
	media.default_color = Color(1, 1, 1, 0.9)
	media.z_index = 11
	media.material = m
	padre.add_child(media)
	media.global_position = pos
	var tw: Tween = media.create_tween().set_parallel(true)
	tw.tween_property(media, "scale", Vector2(2.2, 2.2), 0.14)
	tw.tween_property(media, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(media.queue_free)


static func burbujas(padre: Node, pos: Vector2, n: int = 3) -> void:
	if padre == null:
		return
	var p: CPUParticles2D = _base(padre, pos, n, 1.6)
	p.emitting = false
	p.explosiveness = 0.3
	p.direction = Vector2(0, -1)
	p.spread = 20.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 22.0
	p.gravity = Vector2(0, -12)
	p.tangential_accel_min = -8.0
	p.tangential_accel_max = 8.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	var r: Gradient = Gradient.new()
	r.set_color(0, Color(0.8, 0.95, 1.0, 0.8))
	r.set_color(1, Color(0.8, 0.95, 1.0, 0.0))
	p.color_ramp = r
	p.emitting = true


static func destello(padre: Node, pos: Vector2, color: Color, radio: float = 2.0, energia: float = 1.2) -> void:
	if padre == null:
		return
	var l: PointLight2D = PointLight2D.new()
	l.texture = GeneradorTiles.textura_luz()
	l.texture_scale = radio
	l.color = color
	l.energy = energia
	padre.add_child(l)
	l.global_position = pos
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "energy", 0.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## Anillo que se abre y se desvanece (doble salto, pogo, posesion...).
static func anillo(padre: Node, pos: Vector2, color: Color, radio: float = 14.0, duracion: float = 0.3, aplastado: float = 1.0) -> void:
	if padre == null:
		return
	var l: Line2D = Line2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 21:
		var a: float = TAU * float(i) / 20.0
		pts.append(Vector2(cos(a), sin(a) * aplastado) * 4.0)
	l.points = pts
	l.width = 1.5
	l.default_color = color
	l.z_index = 11
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	l.material = m
	padre.add_child(l)
	l.global_position = pos
	var tw: Tween = l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE * (radio / 4.0), duracion).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, duracion)
	tw.tween_property(l, "width", 0.4, duracion)
	tw.chain().tween_callback(l.queue_free)


## Rafaga de estelas al hacer dash: lineas de velocidad + polvo de agua hacia atras.
static func estela_dash(padre: Node, pos: Vector2, dir: float, color: Color) -> void:
	if padre == null:
		return
	var p: CPUParticles2D = _base(padre, pos, 22, 0.4)
	p.emitting = false
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(4, 8)
	p.direction = Vector2(-dir, 0)
	p.spread = 14.0
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 160.0
	p.damping_min = 250.0
	p.damping_max = 380.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var r: Gradient = Gradient.new()
	r.set_color(0, Color(1, 1, 1, 0.95))
	r.add_point(0.35, color)
	r.set_color(1, Color(color, 0.0))
	p.color_ramp = r
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	p.emitting = true
	# Lineas de velocidad
	for i in 4:
		var l: Line2D = Line2D.new()
		var y: float = randf_range(-9.0, 9.0)
		l.points = PackedVector2Array([Vector2(0, y), Vector2(-dir * randf_range(14.0, 26.0), y)])
		l.width = 1.0
		l.default_color = Color(0.9, 1.0, 1.0, 0.7)
		l.z_index = 9
		padre.add_child(l)
		l.global_position = pos
		var tw: Tween = l.create_tween().set_parallel(true)
		tw.tween_property(l, "position:x", l.position.x - dir * 18.0, 0.25)
		tw.tween_property(l, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(l.queue_free)


## Copia fantasma (silueta) que se desvanece: estela del dash. "origen" es el CanvasItem a copiar.
static func fantasma(padre: Node, origen: CanvasItem, color: Color) -> void:
	if padre == null or origen == null:
		return
	var copia: Node = origen.duplicate(0)
	var ci: CanvasItem = copia as CanvasItem
	if ci == null:
		copia.free()
		return
	ci.set_script(null)
	padre.add_child(ci)
	if ci is Node2D and origen is Node2D:
		(ci as Node2D).global_transform = (origen as Node2D).global_transform
	ci.modulate = Color(color, 0.55)
	ci.z_index = 8
	var tw: Tween = ci.create_tween()
	tw.tween_property(ci, "modulate:a", 0.0, 0.28)
	tw.tween_callback(ci.queue_free)


## Tajo del ataque: media luna brillante que barre en la direccion del golpe y se desvanece.
static func tajo(padre: Node, pos: Vector2, angulo: float, color: Color, radio: float = 20.0) -> void:
	# Tajo al estilo Hollow Knight: una media luna FINA con las dos puntas afiladas (grosor 0 en los
	# extremos y maximo en el centro), mas un filo blanco aun mas delgado por fuera. Barre ~150
	# grados y se desvanece rapido.
	if padre == null:
		return
	var raiz: Node2D = Node2D.new()
	raiz.z_index = 11
	var m: CanvasItemMaterial = CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	raiz.material = m
	padre.add_child(raiz)
	raiz.global_position = pos
	raiz.add_child(_media_luna(radio, 0.16, 1.3, color))
	raiz.add_child(_media_luna(radio * 1.02, 0.05, 1.3, Color(1.0, 1.0, 1.0, minf(1.0, color.a + 0.25))))
	for h in raiz.get_children():
		(h as CanvasItem).use_parent_material = true
	raiz.rotation = angulo - 0.55
	raiz.scale = Vector2(0.8, 0.8)
	var tw: Tween = raiz.create_tween().set_parallel(true)
	tw.tween_property(raiz, "rotation", angulo + 0.3, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(raiz, "scale", Vector2(1.06, 1.06), 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(raiz, "modulate:a", 0.0, 0.14).set_delay(0.05)
	tw.chain().tween_callback(raiz.queue_free)


## Media luna con puntas: borde exterior en "radio", el interior se acerca en el centro (grosor
## maximo = grosor*radio) y toca el exterior en las puntas. "medio_ang" = mitad del arco (rad).
static func _media_luna(radio: float, grosor: float, medio_ang: float, color: Color) -> Polygon2D:
	var p: Polygon2D = Polygon2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	var n: int = 22
	for i in n + 1:
		var a: float = lerpf(-medio_ang, medio_ang, float(i) / n)
		pts.append(Vector2(cos(a), sin(a)) * radio)
	for i in range(n - 1, 0, -1):
		var t: float = float(i) / n
		var a2: float = lerpf(-medio_ang, medio_ang, t)
		var g: float = grosor * pow(sin(t * PI), 0.8)
		pts.append(Vector2(cos(a2), sin(a2)) * radio * (1.0 - g))
	p.polygon = pts
	p.color = color
	return p
