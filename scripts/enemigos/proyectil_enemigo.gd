# proyectil_enemigo.gd
# Burbuja de presion (o onda rasante) que lanzan los enemigos. Daña al jugador y se rompe contra el terreno.
class_name ProyectilEnemigo
extends Area2D

var direccion: Vector2 = Vector2.LEFT
var dano: int = 10
var velocidad: float = 110.0
var duracion: float = 3.5
var color: Color = Color(0.6, 0.9, 1.0)
var onda: bool = false  # true = onda aplanada que corre por el suelo


func _ready() -> void:
	collision_layer = 0
	collision_mask = 35 # Suelo (1) + Pared (2) + Jugador (32)
	var forma: CollisionShape2D = CollisionShape2D.new()
	var circulo: CircleShape2D = CircleShape2D.new()
	circulo.radius = 4.0
	forma.shape = circulo
	add_child(forma)

	var burbuja: Polygon2D = Polygon2D.new()
	burbuja.polygon = TitereMarino.elipse(5.0, 5.0, 10)
	burbuja.color = color
	burbuja.z_index = 6
	add_child(burbuja)
	var brillo: Polygon2D = Polygon2D.new()
	brillo.polygon = TitereMarino.elipse(2.0, 2.0, 8, Vector2(-1.2, -1.2))
	brillo.color = Color(1, 1, 1, 0.9)
	brillo.z_index = 7
	add_child(brillo)
	if onda:
		scale = Vector2(1.7, 0.8)

	var luz: PointLight2D = PointLight2D.new()
	luz.texture = GeneradorTiles.textura_luz()
	luz.color = color
	luz.energy = 0.8
	luz.texture_scale = 0.7
	add_child(luz)

	body_entered.connect(_on_body_entered)
	get_tree().create_timer(duracion).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direccion * velocidad * delta
	rotation += delta * 4.0 if not onda else 0.0


func _on_body_entered(body: Node2D) -> void:
	var jugador: PersonajeWorm = body as PersonajeWorm
	if jugador != null:
		EnemigoMarino.danar_jugador(jugador, dano)
		if jugador.dashing:
			return   # el dash lo atraviesa: el proyectil sigue de largo
	queue_free()
