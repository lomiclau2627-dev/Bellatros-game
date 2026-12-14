shader_type canvas_item;
// Fondo vivo de Meditar: la hierba se mece, las estrellas parpadean y la luz respira.
uniform float suelo = 0.70;   // desde aquí hacia abajo es hierba (en UV)
uniform float cielo = 0.42;   // por encima está el cielo estrellado
uniform float escala_px = 1.0; // 1 = imagen de 420 px; 3.3 = imagen HD (mismo movimiento en pantalla)

float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	vec2 px = TEXTURE_PIXEL_SIZE;
	// hierba: desplazamiento horizontal que crece hacia abajo, en olas que recorren la pantalla
	float h = smoothstep(suelo, 1.0, uv.y);
	uv.x += sin(TIME * 1.6 + uv.x * 24.0 + uv.y * 9.0) * h * px.x * 1.6 * escala_px
		+ sin(TIME * 0.7 + uv.x * 6.0) * h * px.x * 0.9 * escala_px;
	vec4 c = texture(TEXTURE, uv);
	// estrellas: los píxeles claros del cielo parpadean cada uno a su ritmo
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float es_cielo = 1.0 - smoothstep(cielo - 0.08, cielo + 0.04, uv.y);
	vec2 celda = floor(uv / px / max(1.0, escala_px * 2.0));  // una fase por estrella, no por píxel
	float fase = azar(celda) * 6.283;
	float parpadeo = 0.55 + 0.45 * sin(TIME * (1.2 + azar(celda + 3.1) * 2.5) + fase);
	float estrella = smoothstep(0.32, 0.6, lum) * es_cielo;
	c.rgb *= mix(1.0, 0.55 + parpadeo * 0.9, estrella);
	// la noche respira: variación lenta y suave de la intensidad
	c.rgb *= 0.94 + 0.06 * sin(TIME * 0.45);
	COLOR = c;
}
