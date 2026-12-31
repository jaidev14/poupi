shader_type canvas_item;

// Glitch de HP para "Not all code paths return a value" (kys_manager.gd):
// franjas horizontales que saltan de golpe, separación RGB, scanlines y
// alguna franja invertida de vez en cuando. Todo a saltos (TIME cuantizado),
// no suave, para que parezca un fallo de verdad.

uniform float intensidad : hint_range(0.0, 1.0) = 1.0;
// Cuánto se desplazan las franjas (fracción del ancho del sprite).
uniform float desplazamiento = 0.08;
uniform float separacion_rgb = 0.015;
// Número de franjas horizontales.
uniform float franjas = 18.0;
// Cambios de glitch por segundo.
uniform float velocidad = 14.0;

varying vec4 modulate;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	modulate = COLOR;
}

void fragment() {
	float t = floor(TIME * velocidad);
	float franja = floor(UV.y * franjas);

	// Solo algunas franjas saltan en cada "paso", más un temblor general.
	float salta = step(0.7, hash(vec2(franja, t)));
	float dx = salta * (hash(vec2(t, franja + 3.0)) - 0.5) * 2.0 * desplazamiento;
	dx += (hash(vec2(t, 7.0)) - 0.5) * 0.015;
	vec2 uv = UV + vec2(dx * intensidad, 0.0);

	float sep = separacion_rgb * intensidad * (0.5 + hash(vec2(t, 1.0)));
	vec4 c = texture(TEXTURE, uv);
	vec4 cr = texture(TEXTURE, uv + vec2(sep, 0.0));
	vec4 cb = texture(TEXTURE, uv - vec2(sep, 0.0));
	vec3 col = vec3(cr.r, c.g, cb.b);
	float a = max(c.a, max(cr.a, cb.a));

	// Scanlines que corren hacia abajo.
	col *= 1.0 - 0.18 * intensidad * step(0.5, fract(UV.y * 110.0 - TIME * 25.0));

	// De vez en cuando una franja se invierte.
	float invertir = step(0.92, hash(vec2(franja * 1.7, t + 11.0))) * intensidad;
	col = mix(col, vec3(1.0) - col, invertir);

	COLOR = vec4(col, a) * modulate;
}
