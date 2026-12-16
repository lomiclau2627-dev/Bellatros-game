shader_type canvas_item;
render_mode blend_add;
// Aura de la silueta que medita: la luz recorre el contorno en bucle y el resplandor respira.
// Textura (tools/preparar_fondo_meditar.py): R = posición a lo largo del contorno, G = trazo, B = resplandor.

uniform vec4 tinte : source_color = vec4(0.55, 0.8, 1.0, 1.0);
uniform float velocidad = 0.09;  // vueltas por segundo
uniform float intensidad = 1.0;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float fase = t.r - TIME * velocidad;
	// dos destellos que circulan (uno grande y otro a media vuelta, más pequeño)
	float b1 = pow(0.5 + 0.5 * cos(6.2832 * fase), 10.0);
	float b2 = pow(0.5 + 0.5 * cos(6.2832 * (fase + 0.5)), 16.0) * 0.6;
	float banda = b1 + b2;
	float pulso = 0.78 + 0.22 * sin(TIME * 1.25);
	float a = t.g * (0.12 + 0.9 * banda) * pulso + t.b * (0.08 + 0.5 * banda) * pulso;
	vec3 c = mix(tinte.rgb, vec3(1.0), t.g * banda * 0.6);
	COLOR = vec4(c, clamp(a * intensidad, 0.0, 1.0));
}
