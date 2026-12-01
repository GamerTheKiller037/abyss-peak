# catalogo_enemigos.gd
# Datos de todos los enemigos marinos. Para balancear o agregar uno nuevo, edita SOLO este archivo.
# forma: gusano | cangrejo | medusa | calamar | pez | tiburon | tortuga
class_name CatalogoEnemigos
extends RefCounted

enum Comp { PATRULLA, EMBESTIDA, FLOTANTE, TIRADOR, SALTADOR, JEFE }

const DATOS: Dictionary = {
	# ---------- NIVEL 0: Refugio en ruinas ----------
	"gusano_abisal": {"nombre": "Gusano Abisal", "forma": "gusano", "comp": Comp.PATRULLA,
		"vida": 20, "dano": 10, "vel": 32.0, "escala": 1.0, "caja": Vector2(22, 14), "vision": 90.0,
		"c1": Color(0.42, 0.34, 0.58), "c2": Color(0.8, 0.7, 0.95), "ojos": Color(1, 0.95, 0.6), "arma": "ninguna"},
	"cangrejo_centinela": {"nombre": "Cangrejo Centinela", "forma": "cangrejo", "comp": Comp.EMBESTIDA,
		"vida": 36, "dano": 12, "vel": 34.0, "escala": 1.0, "caja": Vector2(18, 20), "vision": 120.0,
		"c1": Color(0.6, 0.3, 0.28), "c2": Color(0.95, 0.65, 0.4), "ojos": Color(1, 0.95, 0.7), "arma": "ninguna"},
	"medusa_votiva": {"nombre": "Medusa Votiva", "forma": "medusa", "comp": Comp.FLOTANTE,
		"vida": 22, "dano": 10, "vel": 26.0, "escala": 1.0, "caja": Vector2(18, 22), "vision": 140.0, "flota": true, "cadencia": 3.2,
		"c1": Color(0.45, 0.65, 1.0), "c2": Color(0.9, 0.95, 1.0), "ojos": Color(0.1, 0.1, 0.3), "arma": "ninguna"},
	"guardian_hundido": {"nombre": "Guardian Hundido", "forma": "cangrejo", "comp": Comp.JEFE,
		"vida": 240, "dano": 18, "vel": 38.0, "escala": 1.9, "caja": Vector2(16, 22), "vision": 220.0,
		"patron": ["embestir", "saltar", "rafaga"],
		"c1": Color(0.32, 0.38, 0.55), "c2": Color(0.9, 0.78, 0.4), "ojos": Color(1, 0.9, 0.5), "arma": "espada"},
	"sacerdote_abisal": {"nombre": "Sacerdote Abisal", "forma": "calamar", "comp": Comp.JEFE,
		"vida": 200, "dano": 16, "vel": 34.0, "escala": 1.7, "caja": Vector2(14, 24), "vision": 220.0,
		"patron": ["rafaga", "radial", "rafaga", "saltar"],
		"c1": Color(0.35, 0.3, 0.6), "c2": Color(0.85, 0.7, 1.0), "ojos": Color(1, 0.9, 0.4), "arma": "ninguna"},

	# Nuevos (ronda 7): mismo rango de dano que los demas del nivel
	"acolito_hundido": {"nombre": "Acolito Hundido", "forma": "calamar", "comp": Comp.TIRADOR,
		"vida": 22, "dano": 10, "vel": 26.0, "escala": 0.95, "caja": Vector2(14, 22), "vision": 160.0, "cadencia": 3.2,
		"c1": Color(0.3, 0.26, 0.42), "c2": Color(0.95, 0.8, 0.5), "ojos": Color(1, 0.8, 0.3), "arma": "ninguna"},
	"anguila_votiva": {"nombre": "Anguila Votiva", "forma": "gusano", "comp": Comp.SALTADOR,
		"vida": 22, "dano": 10, "vel": 34.0, "escala": 1.0, "caja": Vector2(22, 14), "vision": 110.0, "salto": 240.0,
		"c1": Color(0.25, 0.4, 0.5), "c2": Color(0.7, 0.95, 0.9), "ojos": Color(1, 0.6, 0.4), "arma": "ninguna"},

	# ---------- NIVEL 1: El Abismo ----------
	"pez_linterna": {"nombre": "Pez Linterna", "forma": "pez", "comp": Comp.FLOTANTE,
		"vida": 24, "dano": 10, "vel": 30.0, "escala": 1.0, "caja": Vector2(16, 24), "vision": 120.0, "flota": true, "luz": true,
		"c1": Color(0.12, 0.28, 0.45), "c2": Color(0.4, 0.95, 1.0), "ojos": Color(1, 1, 0.7), "arma": "ninguna"},
	"calamar_sombra": {"nombre": "Calamar de Sombra", "forma": "calamar", "comp": Comp.EMBESTIDA,
		"vida": 32, "dano": 12, "vel": 30.0, "escala": 1.0, "caja": Vector2(14, 22), "vision": 130.0,
		"c1": Color(0.25, 0.12, 0.42), "c2": Color(0.75, 0.35, 1.0), "ojos": Color(1, 0.95, 0.5), "arma": "ninguna"},
	"cazador_fosa": {"nombre": "Cazador de la Fosa", "forma": "tiburon", "comp": Comp.PATRULLA,
		"vida": 48, "dano": 16, "vel": 36.0, "escala": 1.1, "caja": Vector2(20, 26), "vision": 130.0,
		"c1": Color(0.2, 0.26, 0.38), "c2": Color(0.65, 0.75, 0.85), "ojos": Color(1, 0.4, 0.3), "arma": "ninguna"},
	"reina_anemona": {"nombre": "Reina Anemona", "forma": "medusa", "comp": Comp.JEFE,
		"vida": 260, "dano": 16, "vel": 40.0, "escala": 2.4, "caja": Vector2(18, 22), "vision": 240.0, "flota": true,
		"patron": ["radial", "rafaga", "embestir"],
		"c1": Color(0.7, 0.2, 0.55), "c2": Color(1.0, 0.7, 0.9), "ojos": Color(0.1, 0.0, 0.2), "arma": "ninguna"},
	"colosal_tiburon": {"nombre": "Tiburon Colosal", "forma": "tiburon", "comp": Comp.JEFE,
		"vida": 280, "dano": 20, "vel": 42.0, "escala": 1.8, "caja": Vector2(20, 26), "vision": 240.0,
		"patron": ["embestir", "embestir", "saltar"],
		"c1": Color(0.15, 0.2, 0.32), "c2": Color(0.55, 0.65, 0.8), "ojos": Color(1, 0.3, 0.2), "arma": "ninguna"},

	"rape_abisal": {"nombre": "Rape Abisal", "forma": "pez", "comp": Comp.FLOTANTE,
		"vida": 28, "dano": 12, "vel": 28.0, "escala": 1.15, "caja": Vector2(16, 22), "vision": 140.0, "flota": true, "luz": true, "cadencia": 3.4,
		"c1": Color(0.18, 0.16, 0.22), "c2": Color(1.0, 0.75, 0.35), "ojos": Color(1, 1, 0.6), "arma": "ninguna"},
	"cangrejo_ciego": {"nombre": "Cangrejo Ciego", "forma": "cangrejo", "comp": Comp.EMBESTIDA,
		"vida": 34, "dano": 12, "vel": 36.0, "escala": 0.95, "caja": Vector2(18, 20), "vision": 90.0,
		"c1": Color(0.75, 0.75, 0.8), "c2": Color(0.5, 0.95, 1.0), "ojos": Color(0.9, 0.9, 1.0), "arma": "ninguna"},

	# ---------- NIVEL 2: Bosque de Algas ----------
	"lancero_sargazo": {"nombre": "Lancero de Sargazo", "forma": "pez", "comp": Comp.PATRULLA,
		"vida": 34, "dano": 14, "vel": 38.0, "escala": 1.0, "caja": Vector2(16, 22), "vision": 110.0,
		"c1": Color(0.2, 0.5, 0.25), "c2": Color(0.9, 0.85, 0.3), "ojos": Color(1, 1, 0.8), "arma": "lanza"},
	"tortuga_acorazada": {"nombre": "Tortuga Acorazada", "forma": "tortuga", "comp": Comp.PATRULLA,
		"vida": 70, "dano": 16, "vel": 22.0, "escala": 1.1, "caja": Vector2(22, 22), "vision": 100.0,
		"c1": Color(0.25, 0.45, 0.2), "c2": Color(0.65, 0.55, 0.3), "ojos": Color(1, 0.95, 0.6), "arma": "ninguna"},
	"calamar_saltador": {"nombre": "Calamar Saltador", "forma": "calamar", "comp": Comp.SALTADOR,
		"vida": 30, "dano": 12, "vel": 34.0, "escala": 1.0, "caja": Vector2(14, 22), "vision": 130.0, "salto": 280.0,
		"c1": Color(0.35, 0.55, 0.2), "c2": Color(0.95, 0.9, 0.4), "ojos": Color(1, 1, 0.8), "arma": "ninguna"},
	"guardian_kelp": {"nombre": "Guardian del Kelp", "forma": "tortuga", "comp": Comp.JEFE,
		"vida": 300, "dano": 18, "vel": 36.0, "escala": 1.9, "caja": Vector2(22, 22), "vision": 220.0,
		"patron": ["saltar", "rafaga", "embestir"],
		"c1": Color(0.2, 0.42, 0.18), "c2": Color(0.75, 0.65, 0.25), "ojos": Color(1, 0.9, 0.4), "arma": "ninguna"},
	"barbaro_sargazo": {"nombre": "Barbaro del Sargazo", "forma": "pez", "comp": Comp.JEFE,
		"vida": 260, "dano": 18, "vel": 44.0, "escala": 1.9, "caja": Vector2(16, 22), "vision": 220.0,
		"patron": ["embestir", "rafaga", "saltar"],
		"c1": Color(0.15, 0.45, 0.3), "c2": Color(1.0, 0.8, 0.3), "ojos": Color(1, 0.4, 0.3), "arma": "tridente"},

	"medusa_kelp": {"nombre": "Medusa del Kelp", "forma": "medusa", "comp": Comp.FLOTANTE,
		"vida": 26, "dano": 12, "vel": 28.0, "escala": 1.0, "caja": Vector2(18, 22), "vision": 140.0, "flota": true, "cadencia": 3.0,
		"c1": Color(0.4, 0.8, 0.45), "c2": Color(0.9, 1.0, 0.7), "ojos": Color(0.1, 0.25, 0.1), "arma": "ninguna"},
	"arponero_sargazo": {"nombre": "Arponero de Sargazo", "forma": "pez", "comp": Comp.TIRADOR,
		"vida": 30, "dano": 12, "vel": 30.0, "escala": 1.0, "caja": Vector2(16, 22), "vision": 180.0, "cadencia": 2.6,
		"c1": Color(0.3, 0.42, 0.18), "c2": Color(1.0, 0.7, 0.35), "ojos": Color(1, 0.95, 0.7), "arma": "lanza"},

	# ---------- NIVEL 3: La Superficie ----------
	"cascaron_corrupto": {"nombre": "Cascaron Corrupto", "forma": "cangrejo", "comp": Comp.EMBESTIDA,
		"vida": 50, "dano": 16, "vel": 38.0, "escala": 1.1, "caja": Vector2(18, 20), "vision": 140.0,
		"c1": Color(0.5, 0.1, 0.15), "c2": Color(0.95, 0.5, 0.2), "ojos": Color(1, 0.85, 0.3), "arma": "ninguna"},
	"arquero_coral": {"nombre": "Arquero de Coral", "forma": "pez", "comp": Comp.TIRADOR,
		"vida": 32, "dano": 12, "vel": 32.0, "escala": 1.0, "caja": Vector2(16, 22), "vision": 190.0, "cadencia": 2.2,
		"c1": Color(0.9, 0.45, 0.4), "c2": Color(1.0, 0.92, 0.7), "ojos": Color(1, 1, 0.8), "arma": "ninguna"},
	"medusa_solar": {"nombre": "Medusa Solar", "forma": "medusa", "comp": Comp.FLOTANTE,
		"vida": 28, "dano": 12, "vel": 30.0, "escala": 1.2, "caja": Vector2(18, 22), "vision": 160.0, "flota": true, "cadencia": 2.8,
		"c1": Color(1.0, 0.85, 0.4), "c2": Color(1.0, 1.0, 0.85), "ojos": Color(0.4, 0.2, 0.0), "arma": "ninguna"},
	"hechicera_marea": {"nombre": "Hechicera de la Marea", "forma": "calamar", "comp": Comp.JEFE,
		"vida": 220, "dano": 16, "vel": 36.0, "escala": 1.8, "caja": Vector2(14, 24), "vision": 240.0,
		"patron": ["radial", "rafaga", "radial"],
		"c1": Color(0.2, 0.55, 0.65), "c2": Color(0.7, 1.0, 0.95), "ojos": Color(1, 0.95, 0.5), "arma": "ninguna"},
	"tortuga_marea": {"nombre": "Tortuga de Marea", "forma": "tortuga", "comp": Comp.PATRULLA,
		"vida": 60, "dano": 14, "vel": 26.0, "escala": 1.05, "caja": Vector2(22, 22), "vision": 110.0,
		"c1": Color(0.2, 0.5, 0.55), "c2": Color(0.95, 0.85, 0.55), "ojos": Color(1, 0.95, 0.7), "arma": "ninguna"},
	"calamar_espuma": {"nombre": "Calamar de Espuma", "forma": "calamar", "comp": Comp.SALTADOR,
		"vida": 30, "dano": 12, "vel": 36.0, "escala": 1.0, "caja": Vector2(14, 22), "vision": 140.0, "salto": 290.0,
		"c1": Color(0.85, 0.9, 0.95), "c2": Color(0.4, 0.8, 1.0), "ojos": Color(0.1, 0.2, 0.4), "arma": "ninguna"},
	"rey_cascaron": {"nombre": "Rey Cascaron Corrupto", "forma": "cangrejo", "comp": Comp.JEFE,
		"vida": 420, "dano": 22, "vel": 42.0, "escala": 2.3, "caja": Vector2(16, 22), "vision": 260.0,
		"patron": ["embestir", "saltar", "rafaga", "radial"],
		"c1": Color(0.45, 0.08, 0.12), "c2": Color(1.0, 0.7, 0.2), "ojos": Color(1, 0.9, 0.3), "arma": "espada"},
}


## Enemigos comunes de cada zona (para repartir en los tramos nuevos de cada nivel).
const ZONAS: Array = [
	["gusano_abisal", "cangrejo_centinela", "medusa_votiva", "acolito_hundido", "anguila_votiva"],
	["pez_linterna", "calamar_sombra", "cazador_fosa", "rape_abisal", "cangrejo_ciego"],
	["lancero_sargazo", "tortuga_acorazada", "calamar_saltador", "medusa_kelp", "arponero_sargazo"],
	["cascaron_corrupto", "arquero_coral", "medusa_solar", "tortuga_marea", "calamar_espuma"],
]


static func datos(id: String) -> Dictionary:
	if DATOS.has(id):
		return DATOS[id]
	push_warning("CatalogoEnemigos: id desconocido '%s', uso gusano_abisal" % id)
	return DATOS["gusano_abisal"]


## Crea el enemigo (o minijefe) listo para agregar a la escena.
static func crear(id: String) -> EnemigoMarino:
	var d: Dictionary = datos(id)
	var e: EnemigoMarino
	if int(d["comp"]) == Comp.JEFE:
		e = MiniJefe.new()
	else:
		e = EnemigoMarino.new()
	e.id_enemigo = id
	return e
