shader_type canvas_item;

// Fondo de las habitaciones (PupiCatalogo.FONDOS): un patrón de dos colores
// que se mueve despacio y el suelo abajo.

// 0 lunares, 1 rayas, 2 cuadros, 3 espiral, 4 ondas, 5 zigzag, 6 rombos,
// 7 arcoíris, 8 mosaico (textura).
// Al final, tramado CMYK como los dibujos (tramado.gdshaderinc).

#include "res://scenes/movil/apps/pupi/tramado.gdshaderinc"

uniform int patron = 0;
uniform vec4 color_a : source_color = vec4(1.0, 0.56, 0.64, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.76, 0.81, 1.0);
uniform float escala = 34.0;
// Tamaño del rectángulo en px de la app (para que el patrón no se estire).
uniform vec2 tamano = vec2(360.0, 640.0);
uniform sampler2D mosaico : repeat_enable, filter_linear;
// Suelo: desde esta altura (px de la app) hacia abajo. 0 = sin suelo.
uniform float suelo_y = 0.0;
uniform vec4 suelo_a : source_color = vec4(0.85, 0.29, 0.29, 1.0);
uniform vec4 suelo_b : source_color = vec4(1.0, 0.96, 0.96, 1.0);
uniform int suelo_patron = 2;
// Oscuridad (0 = luz, 1 = noche) para cuando duerme.
uniform float noche = 0.0;

vec3 arcoiris(float t) {
	return 0.55 + 0.45 * cos(6.2831 * (t + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
	vec2 px = UV * tamano;
	float t = TIME * 0.25;
	vec2 p = px / escala;
	float m = 0.0;
	vec3 col;
	if (patron == 0) {
		// Lunares al tresbolillo, que bajan despacio.
		vec2 q = p + vec2(0.0, t * 0.6);
		q.x += step(1.0, mod(q.y, 2.0)) * 0.5;
		m = step(length(fract(q) - 0.5), 0.27);
	} else if (patron == 1) {
		m = step(0.5, fract((p.x + p.y) * 0.5 + t * 0.3));
	} else if (patron == 2) {
		vec2 q = floor(p);
		m = mod(q.x + q.y, 2.0);
	} else if (patron == 3) {
		vec2 c = (px - tamano * vec2(0.5, 0.42)) / escala;
		float a = atan(c.y, c.x);
		float r = length(c);
		m = step(0.5, fract(a / 6.2831 * 8.0 + log(r + 0.2) * 1.4 - t));
	} else if (patron == 4) {
		m = step(0.5, fract(p.y * 0.5 + sin(p.x * 1.3 + t * 3.0) * 0.25));
	} else if (patron == 5) {
		m = step(0.5, fract(p.y * 0.5 + abs(fract(p.x * 0.5) - 0.5) - t * 0.3));
	} else if (patron == 6) {
		vec2 q = fract(p) - 0.5;
		m = step(abs(q.x) + abs(q.y), 0.32);
	}
	if (patron == 7) {
		col = arcoiris(p.y * 0.25 + p.x * 0.08 - t * 0.3);
	} else if (patron == 8) {
		col = texture(mosaico, px / vec2(textureSize(mosaico, 0)) * 1.4).rgb;
	} else {
		col = mix(color_a.rgb, color_b.rgb, m);
	}

	if (suelo_y > 0.0 && px.y > suelo_y) {
		vec2 s = vec2(px.x / 30.0, (px.y - suelo_y) / 15.0);
		float ms = suelo_patron == 2 ? mod(floor(s.x) + floor(s.y), 2.0) : step(0.5, fract(s.y * 0.5));
		col = mix(suelo_a.rgb, suelo_b.rgb, ms);
		// Sombra donde se junta con la pared.
		col *= 1.0 - 0.35 * exp(-(px.y - suelo_y) / 6.0);
	}

	// En neopou, sin tramado CMYK en el fondo (en tientaculones, sí):
	// col = tramar(col, 0.06 - 0.12 * UV.y, FRAGCOORD.xy, 1.0);
	col *= 1.0 - noche * 0.72;
	col = mix(col, col * vec3(0.55, 0.6, 1.0), noche * 0.6);
	COLOR = vec4(col, 1.0);
}
