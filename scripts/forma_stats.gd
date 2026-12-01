# forma_stats.gd
# Estadisticas y habilidades de cada forma. Para balancear el juego edita SOLO este archivo.
class_name FormaStats
extends RefCounted

enum Forma { BASE, CASCARON_1, CASCARON_2, CASCARON_3 }

# Valores por defecto = forma base (parasito)
var nombre: String = "Parasito"
var vida_max: int = 70
var esencia_max: float = 0.0
var velocidad: float = 75.0
var velocidad_salto: float = -220.0
var doble_salto: bool = false
var puede_pared: bool = false
var puede_atacar: bool = false
var puede_magia: bool = false
var tiene_luz: bool = false
var dash_speed: float = 300.0
var dash_time: float = 0.10
var dash_cooldown: float = 0.75 # enfriamiento corto, al estilo Hollow Knight (antes 8 s)
var dano_ataque: int = 0
var dano_magia: int = 0


static func crear(forma: Forma) -> FormaStats:
	var s: FormaStats = FormaStats.new()
	match forma:
		Forma.BASE:
			pass
		Forma.CASCARON_1:
			s.nombre = "Cascaron 1"
			s.vida_max = 100
			s.esencia_max = 50.0
			s.velocidad = 100.0
			s.velocidad_salto = -300.0
			s.puede_atacar = true
			s.puede_magia = true
			s.tiene_luz = true
			s.dash_speed = 450.0
			s.dash_time = 0.15
			s.dash_cooldown = 0.6 # antes 5 s
			s.dano_ataque = 10
			s.dano_magia = 25
		Forma.CASCARON_2:
			s.nombre = "Cascaron 2"
			s.vida_max = 130
			s.esencia_max = 75.0
			s.velocidad = 100.0
			s.velocidad_salto = -300.0
			s.doble_salto = true
			s.puede_pared = true
			s.puede_atacar = true
			s.puede_magia = true
			s.tiene_luz = false
			s.dash_speed = 450.0
			s.dash_time = 0.15
			s.dash_cooldown = 0.6 # antes 5 s
			s.dano_ataque = 14
			s.dano_magia = 32
		Forma.CASCARON_3:
			s.nombre = "Cascaron 3"
			s.vida_max = 160
			s.esencia_max = 100.0
			s.velocidad = 100.0
			s.velocidad_salto = -300.0
			s.doble_salto = true
			s.puede_pared = true
			s.puede_atacar = true
			s.puede_magia = true
			s.tiene_luz = true
			s.dash_speed = 450.0
			s.dash_time = 0.15
			s.dash_cooldown = 0.6 # antes 5 s
			s.dano_ataque = 18
			s.dano_magia = 40
	return s
