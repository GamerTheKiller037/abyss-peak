// ascii_post.gdshader
// Post-procesado ASCII para 2D en UNA sola pasada (pensado para graficos integrados).
// Lee la pantalla ya renderizada (incluye PointLight2D, particulas y CanvasModulate) y la
// convierte en caracteres conservando el color de cada zona.
//
// Novedades (peticiones 2, 3 y 4):
//  - Rejilla ANCLADA AL MUNDO: los caracteres se mueven con el escenario y no "nadan".
//  - 3 TAMANOS de glifo segun la capa: fondo = pequenos, terreno = medianos, entidades = grandes.
//    La capa se sabe por dos mascaras de baja resolucion (SubViewports) que dibujan solo el
//    terreno y solo las entidades (ver ascii_post.gd).
//  - BORDE PISABLE: la cara superior del terreno se dibuja con "=" blanco-cian (con un toque del
//    color de la zona), visible incluso en salas oscuras.
//  - ENTIDADES: juego de caracteres propio (x v A W M X $ B), mas brillo y contorno luminoso.
//  - Parpadeo suave (seno por celda) en vez de cambios bruscos de caracter.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D mask_terreno : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D mask_entidad : hint_default_black, filter_linear, repeat_disable;
uniform bool usar_mascaras = false;
// Ronda 10: en niveles cuyo fondo se mueve con la camara (La Superficie) la rejilla del FONDO se
// ancla a la pantalla: asi el fondo no "parpadea" al deslizarse bajo una rejilla fija al mundo.
uniform bool fondo_anclado_pantalla = false;

// --- Geometria (la actualiza ascii_post.gd cada frame) ---
uniform float escala_px = 3.0;          // pixeles de pantalla por pixel del juego
uniform vec2 origen_px = vec2(0.0);     // desplazamiento de las barras negras (si las hay)
uniform vec2 camara = vec2(0.0);        // origen del canvas_transform (pixeles del juego)
uniform vec2 tam_base = vec2(426.0, 240.0);

// Tamano de celda en PIXELES DE PANTALLA para cada capa
uniform float cs_fondo = 4.0;
uniform float cs_terreno = 6.0;
uniform float cs_entidad = 11.0;

// --- Aspecto ---
uniform float ascii_strength : hint_range(0.0, 1.0) = 1.0;
uniform float brightness : hint_range(0.5, 3.0) = 1.5;
uniform float color_lift : hint_range(0.0, 1.0) = 0.35;
uniform float background_mix : hint_range(0.0, 1.0) = 0.10;
uniform float contrast : hint_range(0.5, 2.0) = 1.2;
uniform float dark_cutoff : hint_range(0.0, 0.3) = 0.03;
uniform float shimmer : hint_range(0.0, 1.0) = 0.10;
uniform float shimmer_speed : hint_range(0.0, 10.0) = 1.5;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);

uniform float brillo_fondo : hint_range(0.0, 2.0) = 0.70;
uniform float brillo_entidad : hint_range(0.5, 3.0) = 2.0;
uniform vec3 color_borde : source_color = vec3(0.78, 1.0, 1.0);
uniform float tinte_borde : hint_range(0.0, 1.0) = 0.25;
uniform float brillo_borde : hint_range(0.0, 3.0) = 1.7;
uniform vec3 color_contorno : source_color = vec3(1.0, 0.95, 0.85);
uniform float fuerza_contorno : hint_range(0.0, 1.0) = 0.85;

// --- Falso 3D (ronda 7) ---
// Cada caracter tiene volumen: cara iluminada arriba, sombra abajo y un "canto" extruido hacia
// abajo-derecha (como letras en relieve). El terreno se oscurece cuanto mas adentro de la roca
// (oclusion), asi la cara superior parece la de un bloque con profundidad.
uniform float relieve : hint_range(0.0, 1.0) = 1.0;
uniform float fuerza_canto : hint_range(0.0, 1.0) = 0.45;
uniform float profundidad_roca : hint_range(0.0, 0.5) = 0.16;
uniform float vineta : hint_range(0.0, 1.0) = 0.28;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Glifo 5x5 codificado en un entero. lp = pixel dentro de la celda (0..cs), Y hacia abajo.
float glyph5(int n, vec2 lp, float cs) {
	float sp = max(1.0, floor(cs / 6.0));
	float g = cs - sp;
	vec2 q = floor(lp) - floor(sp * 0.5);
	if (q.x < 0.0 || q.y < 0.0 || q.x >= g || q.y >= g) {
		return 0.0;
	}
	int c = int(floor(q.x * 5.0 / g));
	int r = int(floor(q.y * 5.0 / g));
	int a = (4 - c) + 5 * (4 - r);
	return float((n >> a) & 1);
}

// Glifo 3x3 (fondo lejano, celdas pequenas).
float glyph3(int n, vec2 lp, float cs) {
	float sp = max(1.0, floor(cs / 4.0));
	float g = cs - sp;
	vec2 q = floor(lp);
	if (q.x < 0.0 || q.y < 0.0 || q.x >= g || q.y >= g) {
		return 0.0;
	}
	int c = int(floor(q.x * 3.0 / g));
	int r = int(floor(q.y * 3.0 / g));
	return float((n >> (c + 3 * r)) & 1);
}

// Glifo de la capa (5x5 para terreno/entidades, 3x3 para el fondo).
float glifo(int capa_g, int n, vec2 lp, float cs) {
	if (capa_g == 0) {
		return glyph3(n, lp, cs);
	}
	return glyph5(n, lp, cs);
}

// Terreno: . : - + * o % 8 @ #
int rampa_terreno(float g) {
	int n = 128;
	if (g > 0.15) { n = 131200; }
	if (g > 0.24) { n = 14336; }
	if (g > 0.33) { n = 145536; }
	if (g > 0.42) { n = 22511061; }
	if (g > 0.51) { n = 476718; }
	if (g > 0.60) { n = 27070835; }
	if (g > 0.69) { n = 15252014; }
	if (g > 0.78) { n = 15455950; }
	if (g > 0.87) { n = 11512810; }
	return n;
}

// Entidades: x v A W M X $ B
int rampa_entidad(float g) {
	int n = 18157905;
	if (g > 0.18) { n = 574788; }
	if (g > 0.30) { n = 15269425; }
	if (g > 0.42) { n = 18405354; }
	if (g > 0.54) { n = 18732593; }
	if (g > 0.66) { n = 18725745; }
	if (g > 0.78) { n = 16398526; }
	if (g > 0.88) { n = 32045630; }
	return n;
}

// Fondo: . : + x #
int rampa_fondo(float g) {
	int n = 16;
	if (g > 0.25) { n = 130; }
	if (g > 0.40) { n = 186; }
	if (g > 0.55) { n = 341; }
	if (g > 0.70) { n = 495; }
	return n;
}

vec2 a_mascara(vec2 s) {
	return ((s - origen_px) / escala_px) / tam_base;
}

void fragment() {
	vec2 s = FRAGCOORD.xy;
	vec2 ancla = origen_px + camara * escala_px; // pixel de pantalla donde cae el (0,0) del mundo
	vec2 w = s - ancla;

	// 0 = fondo, 1 = terreno, 2 = entidad
	int capa = 1;
	bool borde = false;
	float cs = cs_terreno;
	vec2 cell = floor(w / cs_terreno);

	// Mascara de entidades leida UNA vez en este pixel (sirve para la capa y para el contorno).
	// Ronda 9: la capa de entidad se decide POR PIXEL (antes por celda). Asi los caracteres de un
	// personaje quedan recortados exactamente a su silueta y no "se salen" hacia un lado de la
	// rejilla: antes se veian desplazados respecto al personaje real.
	float me = 0.0;
	bool borde_entidad = false;   // celda de entidad cuyo centro cae fuera de la silueta
	if (usar_mascaras) {
		me = texture(mask_entidad, a_mascara(s)).a;
		if (me > 0.5) {
			capa = 2;
			cs = cs_entidad;
			cell = floor(w / cs_entidad);
			vec2 centro_e = (cell + 0.5) * cs_entidad + ancla;
			borde_entidad = texture(mask_entidad, a_mascara(centro_e)).a < 0.5;
		} else {
			vec2 centro_t = (cell + 0.5) * cs_terreno + ancla;
			if (texture(mask_terreno, a_mascara(centro_t)).a > 0.5) {
				capa = 1;
				borde = texture(mask_terreno, a_mascara(centro_t - vec2(0.0, cs_terreno))).a < 0.5;
			} else {
				capa = 0;
				cs = cs_fondo;
				if (fondo_anclado_pantalla) {
					ancla = origen_px;
					w = s - ancla;
				}
				cell = floor(w / cs_fondo);
			}
		}
	}

	vec2 centro = (cell + 0.5) * cs + ancla;
	vec3 here = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	// En el borde de la silueta el centro de la celda cae en el fondo: se usa el color del pixel
	vec3 src = borde_entidad ? here : textureLod(screen_tex, centro * SCREEN_PIXEL_SIZE, 0.0).rgb;
	float gray = dot(src, vec3(0.299, 0.587, 0.114));

	// Luminancia con contraste y un parpadeo SUAVE (cada celda oscila con su propia fase)
	float g = clamp((gray - 0.15) * contrast + 0.15, 0.0, 1.0);
	float fase = hash21(cell) * 6.2831;
	g += sin(TIME * shimmer_speed + fase) * shimmer * 0.06;
	g = clamp(g, 0.0, 1.0);

	vec2 lp = w - cell * cs; // pixel dentro de la celda

	float peak = max(max(src.r, src.g), max(src.b, 0.001));
	vec3 hue = src / peak;
	vec3 glyph_col = mix(src, hue * max(gray, 0.35), color_lift) * brightness;

	float m = 0.0;
	vec3 col = glyph_col;
	float mezcla = background_mix;
	int gid = 0;          // glifo elegido (0 = nada)
	float oclusion = 1.0;

	if (capa == 2) {
		// Entidades: siempre se dibujan (aunque esten en sombra) y con mas brillo
		vec3 base = peak < 0.12 ? vec3(0.62, 0.56, 0.95) : hue;
		col = mix(src, base * max(gray, 0.55), 0.6) * brillo_entidad;
		gid = rampa_entidad(max(g, 0.2));
		mezcla = background_mix * 1.5;
	} else if (capa == 1) {
		if (borde) {
			// Cara superior pisable: "=" blanco-cian con un toque del color de la zona
			vec3 c_borde = mix(color_borde, hue, tinte_borde);
			col = c_borde * brillo_borde * mix(0.55, 1.0, clamp(gray * 2.5, 0.0, 1.0));
			gid = 32537600;
		} else {
			if (gray >= dark_cutoff) {
				gid = rampa_terreno(g);
			}
			// Oclusion: cuanta roca hay encima (2 y 4 celdas) -> mas adentro, mas oscuro
			if (usar_mascaras) {
				vec2 centro_t = (cell + 0.5) * cs + ancla;
				// Una sola lectura (3 celdas arriba) en vez de dos: mismo efecto, menos coste
				float a1 = texture(mask_terreno, a_mascara(centro_t - vec2(0.0, cs * 3.0))).a;
				oclusion = 1.0 - profundidad_roca * 2.0 * step(0.5, a1) * relieve;
			}
		}
	} else {
		if (gray >= dark_cutoff) {
			gid = rampa_fondo(g);
		}
		col = glyph_col * brillo_fondo;
		mezcla = background_mix * 0.5;
	}

	if (gid != 0) {
		m = glifo(capa, gid, lp, cs);
	}
	// Relieve: luz arriba-izquierda, sombra abajo-derecha dentro de cada caracter
	vec2 rel = lp / cs;
	float luz_glifo = mix(1.0, mix(1.28, 0.72, rel.y) * mix(1.08, 0.94, rel.x), relieve);
	col *= luz_glifo * oclusion;
	// Canto extruido: donde NO hay caracter pero si lo hay 1-2 pixeles arriba-izquierda, se pinta
	// el "lado" del caracter mas oscuro (sensacion de letras con grosor)
	float canto = 0.0;
	if (gid != 0 && capa != 0 && m < 0.5 && relieve > 0.0) {
		float o = max(1.0, floor(cs / 6.0));
		// Solo hacia ABAJO (antes tambien a la derecha: corria el peso visual de cada letra a la derecha)
		canto = glifo(capa, gid, lp - vec2(0.0, o), cs);
	}
	vec3 result = (col * m + col * canto * fuerza_canto * 0.45 * relieve + here * mezcla) * tint;

	// Contorno luminoso alrededor de las entidades (banda de ~1 pixel del juego)
	if (usar_mascaras && capa != 2) {
		if (me > 0.08) {
			result = mix(result, color_contorno * tint, fuerza_contorno);
		}
	}

	// Vineta suave (enfoca el centro, da profundidad); no afecta al HUD, que va en otra capa
	vec2 uvc = SCREEN_UV - 0.5;
	result *= 1.0 - vineta * smoothstep(0.18, 0.75, dot(uvc, uvc) * 2.0);

	COLOR = vec4(mix(here, result, ascii_strength), 1.0);
}
