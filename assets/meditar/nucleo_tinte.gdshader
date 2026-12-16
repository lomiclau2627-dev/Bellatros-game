shader_type canvas_item;
// Cambia el color del núcleo sin perder luces, sombras ni detalle: mezcla de "superposición" sobre la
// luminancia original (las sombras se oscurecen hacia el tinte, los brillos siguen casi blancos).

uniform vec4 tinte : source_color = vec4(1.0);
uniform float fuerza = 1.0;    // 0 = colores originales
uniform float brillo = 1.0;    // multiplica el resultado
uniform float destello = 0.0;  // 0..1, se suma al evolucionar

varying vec4 modulado;

void vertex() {
	modulado = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = dot(t.rgb, vec3(0.299, 0.587, 0.114));
	vec3 bajo = 2.0 * l * tinte.rgb;
	vec3 alto = 1.0 - 2.0 * (1.0 - l) * (1.0 - tinte.rgb);
	vec3 sup = mix(bajo, alto, step(0.5, l));
	vec3 c = mix(t.rgb, sup, fuerza) * brillo;
	c = mix(c, vec3(1.0), destello * l);
	COLOR = vec4(c, t.a) * modulado;
}
