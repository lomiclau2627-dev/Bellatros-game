shader_type canvas_item;
// Niebla baja que se desliza despacio sobre la hierba (dos capas de ruido a distinta velocidad).

uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec4 color : source_color = vec4(0.45, 0.65, 0.75, 1.0);
uniform float opacidad = 0.16;

void fragment() {
	vec2 uv = UV;
	float n1 = texture(ruido, vec2(uv.x * 1.4 + TIME * 0.012, uv.y * 0.8)).r;
	float n2 = texture(ruido, vec2(uv.x * 2.3 - TIME * 0.02, uv.y * 1.3 + 0.37)).r;
	float n = n1 * 0.6 + n2 * 0.4;
	// banda: nace suave arriba, más densa en el centro y se pierde abajo
	float banda = smoothstep(0.0, 0.45, uv.y) * (1.0 - smoothstep(0.65, 1.0, uv.y));
	float a = smoothstep(0.35, 0.8, n) * banda * opacidad * (0.85 + 0.15 * sin(TIME * 0.3));
	COLOR = vec4(color.rgb, a);
}
