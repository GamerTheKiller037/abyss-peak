# proyectil_oscuro.gd
# Escena: Area2D (proyectil_oscuro.tscn)
class_name ProyectilOscuro
extends Area2D

const VELOCIDAD: float = 260.0
const DURACION: float = 1.5

# El personaje los asigna antes de agregar el proyectil a la escena
var direccion: Vector2 = Vector2.RIGHT
var dano: int = 25


func _ready() -> void:
	rotation = direccion.angle()
	body_entered.connect(_on_body_entered)
	# Si el nodo ya fue liberado, Godot cancela la conexion solo
	get_tree().create_timer(DURACION).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direccion * VELOCIDAD * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("personajes"):
		return
	if body.has_method("recibir_dano"):
		body.call("recibir_dano", dano)
	queue_free()
