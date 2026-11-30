# generador_tiles.gd
# Genera POR CODIGO el TileSet (texturas + fisica) que usan los niveles.
# Cada bloque se dibuja pixel a pixel con una paleta, con variaciones de luminancia
# para que el shader ASCII use todo su repertorio de caracteres (. : * o & 8 @ #).
class_name GeneradorTiles
extends RefCounted

const TAM: int = 16
const CAPA_SUELO: int = 1  # capa fisica 1 "Suelo"
const CAPA_PARED: int = 2  # capa fisica 2 "Pared" (el personaje se pega a estas)

# Indices en el atlas. 0..7 son solidos; el resto es decoracion sin colision.
enum T {
	PIEDRA, LADRILLO, MUSGO, CRISTAL, ROCA_DENSA, ARENA, CORAL, PLATAFORMA,
	FONDO_LADRILLO, FONDO_PIEDRA, COLUMNA, ALGA, ALGA_LARGA, ESTALACTITA,
	CORAL_DECOR, CADENA, RAYO_LUZ, FALSA,
}
const TOTAL: int = 18

static var _tex_luz: GradientTexture2D


# ---------- API ----------

static func crear_tileset(paleta: Dictionary) -> TileSet:
	var textura: ImageTexture = ImageTexture.create_from_image(_crear_atlas(paleta))
	var ts: TileSet = TileSet.new()
	ts.tile_size = Vector2i(TAM, TAM)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, CAPA_SUELO)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(1, CAPA_PARED)
	ts.set_physics_layer_collision_mask(1, 0)

	var fuente: TileSetAtlasSource = TileSetAtlasSource.new()
	fuente.texture = textura
	fuente.texture_region_size = Vector2i(TAM, TAM)
	ts.add_source(fuente, 0)

	var cuadro: PackedVector2Array = PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	var losa: PackedVector2Array = PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, -4), Vector2(-8, -4)])

	for i in range(TOTAL):
		var coords: Vector2i = Vector2i(i, 0)
		fuente.create_tile(coords)
		var datos: TileData = fuente.get_tile_data(coords, 0)
		if i == T.PLATAFORMA:
			datos.add_collision_polygon(0)
			datos.set_collision_polygon_points(0, 0, losa)
			datos.set_collision_polygon_one_way(0, 0, true)
		elif i <= T.CORAL:
			datos.add_collision_polygon(0)
			datos.set_collision_polygon_points(0, 0, cuadro)
			if es_escalable(i):
				datos.add_collision_polygon(1)
				datos.set_collision_polygon_points(1, 0, cuadro)
	return ts


## El cristal es resbaloso: el personaje NO se pega a el.
static func es_escalable(indice: int) -> bool:
	return indice != T.CRISTAL


static func es_solido(indice: int) -> bool:
	return indice >= 0 and indice <= T.PLATAFORMA


## Textura radial blanca->negra para PointLight2D (se comparte entre todas las luces).
static func textura_luz() -> GradientTexture2D:
	if _tex_luz == null:
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(0, 0, 0, 1))
		_tex_luz = GradientTexture2D.new()
		_tex_luz.gradient = g
		_tex_luz.fill = GradientTexture2D.FILL_RADIAL
		_tex_luz.fill_from = Vector2(0.5, 0.5)
		_tex_luz.fill_to = Vector2(0.5, 0.0)
		_tex_luz.width = 128
		_tex_luz.height = 128
	return _tex_luz


# ---------- Dibujo ----------

static func _crear_atlas(p: Dictionary) -> Image:
	var img: Image = Image.create_empty(TAM * TOTAL, TAM, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in range(TOTAL):
		for y in range(TAM):
			for x in range(TAM):
				img.set_pixel(i * TAM + x, y, _pixel(i, x, y, p))
	return img


static func _r(x: int, y: int, sem: int) -> float:
	return float(hash(Vector3i(x, y, sem)) & 0xFFFF) / 65535.0


static func _mul(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0), clampf(c.b * f, 0.0, 1.0), c.a)


static func _pixel(i: int, x: int, y: int, p: Dictionary) -> Color:
	var base: Color = p["base"]
	var claro: Color = p["claro"]
	var oscuro: Color = p["oscuro"]
	var acento: Color = p["acento"]
	var vegetal: Color = p["vegetal"]
	var brillo: Color = p["brillo"]
	var n: float = _r(x, y, i)
	var vacio: Color = Color(0, 0, 0, 0)

	match i:
		T.PIEDRA, T.FALSA:
			var c: Color = _mul(base, 0.72 + 0.45 * n)
			if y == 0:
				c = _mul(claro, 0.85 + 0.25 * n)
			elif y == TAM - 1:
				c = _mul(oscuro, 1.0)
			if x == 0 or x == TAM - 1:
				c = _mul(c, 0.8)
			if (x * 7 + y * 3) % 23 == 0 and _r(x, y, 99) > 0.5:
				c = _mul(oscuro, 0.7)
			return c
		T.LADRILLO:
			var fila: int = y >> 3
			var desp: int = 0 if fila % 2 == 0 else 4
			var bx: int = (x + desp) % 8
			var tono: float = 0.65 + 0.55 * _r((x + desp) >> 3, fila, 5)
			var c: Color = _mul(base, tono * (0.9 + 0.2 * n))
			if y % 8 == 0 or bx == 0:
				c = _mul(oscuro, 0.8)
			elif y % 8 == 1:
				c = _mul(claro, 0.8 + 0.3 * n)
			return c
		T.MUSGO:
			var c: Color = _mul(base, 0.7 + 0.4 * n)
			var moho: float = _r(x >> 1, y >> 1, 7) + (1.0 - float(y) / 16.0) * 0.45
			if moho > 0.95 or y < 2:
				c = _mul(vegetal, 0.7 + 0.5 * n)
			elif y == TAM - 1:
				c = _mul(oscuro, 1.0)
			return c
		T.CRISTAL:
			var t: float = float((x + y) % 8) / 7.0
			var c: Color = brillo.lerp(_mul(acento, 0.45), t)
			if x == 0 or y == 0 or x == TAM - 1 or y == TAM - 1:
				c = _mul(acento, 0.35)
			return c
		T.ROCA_DENSA:
			return _mul(base, 0.40 + 0.50 * n)
		T.ARENA:
			var c: Color = _mul(claro, 0.5 + 0.3 * n)
			if _r(x, y, 11) > 0.93:
				c = _mul(base, 0.8)
			if y == 0:
				c = _mul(claro, 1.0)
			return c
		T.CORAL:
			var d: float = Vector2(float(x % 8) - 3.5, float(y % 8) - 3.5).length()
			var c: Color = _mul(acento, 0.55 + 0.5 * _r(x >> 1, y >> 1, 3))
			if d < 2.5:
				c = _mul(claro, 0.95)
			return c
		T.PLATAFORMA:
			if y >= 5:
				return vacio
			var c: Color = _mul(base, 0.85 + 0.35 * n)
			if y == 0:
				c = _mul(claro, 1.0)
			elif y == 4:
				c = _mul(oscuro, 1.0)
			return c
		T.FONDO_LADRILLO:
			return _mul(_pixel(T.LADRILLO, x, y, p), 0.55)
		T.FONDO_PIEDRA:
			return _mul(_pixel(T.PIEDRA, x, y, p), 0.5)
		T.COLUMNA:
			var t: float = absf(float(x) - 7.5) / 8.0
			var c: Color = _mul(claro, 0.12 + 0.40 * (1.0 - t * t))
			if y == 0 or y == TAM - 1:
				c = _mul(oscuro, 1.2)
			return c
		T.ALGA, T.ALGA_LARGA:
			var ancho_h: float = 1.4 if i == T.ALGA else 2.2
			var cx: float = 7.5 + sin(float(y) * TAU / 15.0) * 3.0
			if absf(float(x) - cx) < ancho_h:
				return _mul(vegetal, (0.55 if i == T.ALGA_LARGA else 0.85) + 0.5 * n)
			return vacio
		T.ESTALACTITA:
			var w: float = 7.0 * (1.0 - float(y) / 15.0)
			if absf(float(x) - 7.5) < w:
				return _mul(oscuro, 0.8 + 0.6 * n)
			return vacio
		T.CORAL_DECOR:
			var en_abanico: bool = ((x + y) % 3 == 0 or (x - y + 16) % 3 == 0) \
				and absf(float(x) - 7.5) <= float(15 - y) * 0.6 + 0.5 and y >= 1
			if en_abanico or (x >= 7 and x <= 8 and y >= 8):
				return _mul(acento, 0.7 + 0.5 * n)
			return vacio
		T.CADENA:
			if (x == 7 or x == 8) and y % 4 != 3:
				return _mul(claro, 0.55 + 0.3 * n)
			if (x == 6 or x == 9) and y % 4 == 0:
				return _mul(claro, 0.5)
			return vacio
		T.RAYO_LUZ:
			var borde: float = 1.0 - absf(float(x) - 7.5) / 8.0
			return Color(brillo.r, brillo.g, brillo.b, 0.10 + 0.14 * borde)
	return vacio
