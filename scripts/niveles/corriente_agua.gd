# corriente_agua.gd
# Zona de corriente ascendente: empuja hacia arriba al jugador (Bosque de Algas).
class_name CorrienteAgua
extends Area2D

var fuerza: float = 1800.0
var vel_max: float = 150.0
var tam: Vector2 = Vector2(32, 96)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 32
	var forma: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = tam
	forma.shape = rect
	forma.position = tam * 0.5
	add_child(forma)

	var velo: Polygon2D = Polygon2D.new()
	velo.polygon = TitereMarino.caja(0, 0, tam.x, tam.y)
	velo.color = Color(0.5, 0.95, 1.0, 0.10)
	velo.z_index = -3
	add_child(velo)

	var burbujas: CPUParticles2D = CPUParticles2D.new()
	burbujas.texture = GeneradorTiles.textura_luz()
	burbujas.amount = int(tam.x * tam.y / 120.0) + 6
	burbujas.lifetime = tam.y / 60.0
	burbujas.preprocess = burbujas.lifetime
	burbujas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	burbujas.emission_rect_extents = Vector2(tam.x * 0.5, 2.0)
	burbujas.position = Vector2(tam.x * 0.5, tam.y)
	burbujas.direction = Vector2(0, -1)
	burbujas.spread = 6.0
	burbujas.gravity = Vector2.ZERO
	burbujas.initial_velocity_min = 50.0
	burbujas.initial_velocity_max = 70.0
	burbujas.scale_amount_min = 0.04
	burbujas.scale_amount_max = 0.09
	burbujas.color = Color(0.7, 1.0, 1.0, 0.9)
	burbujas.z_index = 2
	add_child(burbujas)


func _physics_process(delta: float) -> void:
	if not monitoring:
		return
	for cuerpo in get_overlapping_bodies():
		var j: PersonajeWorm = cuerpo as PersonajeWorm
		if j != null:
			j.velocity.y = maxf(j.velocity.y - fuerza * delta, -vel_max)
