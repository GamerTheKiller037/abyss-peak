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
