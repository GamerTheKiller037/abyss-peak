// ascii_post.gdshader
// Post-procesado ASCII para 2D. Se aplica sobre un ColorRect a pantalla completa.
// Lee la pantalla ya renderizada (incluye PointLight2D, particulas y CanvasModulate),
// la divide en una cuadricula y dibuja en cada celda un caracter segun la luminancia,
// conservando el color original de esa zona.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;

// Tamano de cada celda en PIXELES DE PANTALLA (el juego se escala x3: 6 = 2 pixeles del juego)
uniform float cell_size : hint_range(4.0, 16.0, 1.0) = 6.0;
// 0 = imagen original, 1 = ASCII completo
uniform float ascii_strength : hint_range(0.0, 1.0) = 1.0;
// Brillo de los caracteres
uniform float brightness : hint_range(0.5, 3.0) = 1.5;
// Cuanto sube el color de los caracteres hacia su tono puro (para que se lean en zonas oscuras)
uniform float color_lift : hint_range(0.0, 1.0) = 0.35;
// Cuanto de la imagen original se ve detras de los caracteres
uniform float background_mix : hint_range(0.0, 1.0) = 0.10;
uniform float contrast : hint_range(0.5, 2.0) = 1.2;
// Por debajo de esta luminancia no se dibuja ningun caracter (negro profundo)
uniform float dark_cutoff : hint_range(0.0, 0.3) = 0.03;
// Parpadeo de los caracteres (da vida a las zonas ruidosas: agua, algas, niebla)
uniform float shimmer : hint_range(0.0, 1.0) = 0.15;
uniform float shimmer_speed : hint_range(0.0, 20.0) = 6.0;
// Tinte global (ajustalo por nivel: azul abismo, verde algas, dorado superficie)
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Dibuja un glifo de 5x5 codificado en un entero. p va de -1 a 1 dentro de la celda.
float glyph(int n, vec2 p) {
	p = floor(p * vec2(-4.0, 4.0) + 2.5);
	if (clamp(p.x, 0.0, 4.0) == p.x && clamp(p.y, 0.0, 4.0) == p.y) {
		int a = int(round(p.x) + 5.0 * round(p.y));
		if (((n >> a) & 1) == 1) {
			return 1.0;
		}
	}
	return 0.0;
}

// Rampa de caracteres de menor a mayor densidad: . : * o & 8 @ #
int pick_glyph(float g) {
	int n = 4096;                    // .
	if (g > 0.20) { n = 65600; }     // :
	if (g > 0.30) { n = 332772; }    // *
	if (g > 0.40) { n = 15255086; }  // o
	if (g > 0.50) { n = 23385164; }  // &
	if (g > 0.60) { n = 15252014; }  // 8
	if (g > 0.70) { n = 13199452; }  // @
	if (g > 0.80) { n = 11512810; }  // #
	return n;
}

void fragment() {
	vec2 frag = FRAGCOORD.xy;
	vec2 cell = floor(frag / cell_size);
	vec2 center_uv = (cell + 0.5) * cell_size * SCREEN_PIXEL_SIZE;

	vec3 src = textureLod(screen_tex, center_uv, 0.0).rgb;
	vec3 here = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;

	float gray = dot(src, vec3(0.299, 0.587, 0.114));

	// Luminancia con contraste y un poco de parpadeo, usada para elegir el caracter
	float g = clamp((gray - 0.15) * contrast + 0.15, 0.0, 1.0);
	g += (hash21(cell + floor(TIME * shimmer_speed)) - 0.5) * shimmer * 0.15;
	g = clamp(g, 0.0, 1.0);

	// Posicion dentro de la celda (-1..1), con la Y invertida (FRAGCOORD crece hacia abajo)
	vec2 local = fract(frag / cell_size);
	vec2 p = (local - 0.5) * 2.0;
	p.y = -p.y;

	float m = 0.0;
	if (gray >= dark_cutoff) {
		m = glyph(pick_glyph(g), p);
	}

	// Color del caracter: el de la zona, levantado hacia su tono puro
	float peak = max(max(src.r, src.g), max(src.b, 0.001));
	vec3 hue = src / peak;
	vec3 glyph_col = mix(src, hue * max(gray, 0.35), color_lift) * brightness;

	vec3 result = (glyph_col * m + here * background_mix) * tint;
	COLOR = vec4(mix(here, result, ascii_strength), 1.0);
}
