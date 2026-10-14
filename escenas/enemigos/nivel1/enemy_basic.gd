# enemy_basic.gd

extends CharacterBody2D

@export var animacion: AnimatedSprite2D
@export var area_2d: Area2D
@export var vida: int = 30

const velocidad: float = 80.0
var direction = Vector2.LEFT

func _ready():
	add_to_group("enemigos")
	area_2d.body_entered.connect(change_direction)
	InGameData.personaje_hurt.connect(change_direction)

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	if direction.x > 0:
		animacion.flip_h = true
	else:
		animacion.flip_h = false
		
	velocity.x = direction.x * velocidad

	move_and_slide()
	
	#ANIMACIONES
	if velocity.x != 0:
		animacion.play("swim")
	else:
		pass
	
func change_direction(_body = null):
		direction = Vector2(-direction.x, direction.y)
		

func recibir_dano(cantidad: int) -> void:
	vida -= cantidad
	if vida <= 0:
		queue_free()
