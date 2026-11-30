// algas_vaiven.gdshader
// Mece suavemente las algas de las capas de fondo/frente (peticion 5).
// El desplazamiento depende de la posicion en el mundo, asi que los tiles apilados
// de un alga larga se mueven juntos sin abrir huecos. Sin parpadeos: solo seno lento.
shader_type canvas_item;

uniform float amplitud = 2.2;
uniform float velocidad = 1.1;

void vertex() {
	vec2 mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float fase = mundo.x * 0.045 + mundo.y * 0.06;
	VERTEX.x += sin(TIME * velocidad + fase) * amplitud + sin(TIME * velocidad * 0.43 + fase * 1.7) * amplitud * 0.4;
}
