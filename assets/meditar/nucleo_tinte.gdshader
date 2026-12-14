shader_type canvas_item;
// Cambia el color del núcleo sin perder luces, sombras ni detalle: mezcla de "superposición" sobre la
// luminancia original (las sombras se oscurecen hacia el tinte, los brillos siguen casi blancos).

uniform vec4 tinte : source_color = vec4(1.0);
uniform float fuerza = 1.0;    // 0 = colores originales
uniform float brillo = 1.0;    // multiplica el resultado
uniform float destello = 0.0;  // 0..1, se suma al evolucionar
uniform float giro = 0.0;      // ángulo del remolino (radianes), crece con el tiempo
uniform float torsion = 0.0;   // cuánto más gira el centro que el borde
uniform float radio_orbe = 0.485; // radio del cuerpo del orbe en UV

varying vec4 modulado;

void vertex() {
	modulado = COLOR;
}

void fragment() {
	// remolino: la energía del núcleo circula sin parar
	vec2 d = UV - vec2(0.5);
	float r = length(d) / radio_orbe;
	// giro rígido (sin límite) + torsión acotada que hace girar el centro algo más que el borde
	float peso = 1.0 - smoothstep(0.0, 0.95, r);
	float ang = giro + torsion * peso * sin(giro * 6.0);
	vec2 uv = vec2(0.5) + mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * d;
	vec4 t = texture(TEXTURE, uv);
	float l = dot(t.rgb, vec3(0.299, 0.587, 0.114));
	vec3 bajo = 2.0 * l * tinte.rgb;
	vec3 alto = 1.0 - 2.0 * (1.0 - l) * (1.0 - tinte.rgb);
	vec3 sup = mix(bajo, alto, step(0.5, l));
	vec3 c = mix(t.rgb, sup, fuerza) * brillo;
	c = mix(c, vec3(1.0), destello * l);
	COLOR = vec4(c, t.a) * modulado;
}
