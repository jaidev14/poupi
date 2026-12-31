// Tramado CMYK para lo que la app pinta plano (paneles, botones, fondos de
// las habitaciones y de los minijuegos), para que case con los dibujos, que
// están tramados con la misma paleta: blanco, cian, magenta, amarillo y negro.
// En vez de ruido, un degradado suave (más claro arriba, más oscuro abajo) y
// luego un tramado ordenado (Bayer 8x8) repartiendo las tintas de la más
// clara a la más oscura: queda un patrón tranquilo y no un granulado, y lo
// oscuro del degradado sale con puntos negros (da profundidad). Lo negro
// (bordes, letras) se queda negro.

const vec3 TINTA_C = vec3(0.0, 0.682, 0.937);    // #00aeef
const vec3 TINTA_M = vec3(0.925, 0.0, 0.549);    // #ec008c
const vec3 TINTA_Y = vec3(1.0, 0.949, 0.0);      // #fff200

float tramado_bayer2(vec2 a) {
	a = floor(a);
	return fract(dot(a, vec2(0.5, a.y * 0.75)));
}

// Umbral 0..1 del patrón ordenado 8x8.
float tramado_bayer8(vec2 a) {
	float b4 = tramado_bayer2(0.25 * a) * 0.25 + tramado_bayer2(0.5 * a);
	return b4 * 0.25 + tramado_bayer2(a);
}

// col: el color plano; sombra: lo que se aclara (+) o se oscurece (-) en
// este punto (el degradado); frag: FRAGCOORD.xy; tam: tamaño del punto en px.
vec3 tramar(vec3 col, float sombra, vec2 frag, float tam) {
	// Lo negro (bordes, letras) se queda negro.
	if (length(col) < 0.1) return vec3(0.0);
	col = clamp(col + sombra, 0.0, 1.0);
	// Cuánto de cada tinta (como si fueran cian, magenta y amarillo ideales):
	// lo gris que tenga el color va a negro, el resto a las tintas.
	float k = clamp(min(1.0 - col.r, min(1.0 - col.g, 1.0 - col.b)), 0.0, 1.0);
	float w[5];
	w[0] = 0.0;
	w[1] = max(1.0 - col.r - k, 0.0);
	w[2] = max(1.0 - col.g - k, 0.0);
	w[3] = max(1.0 - col.b - k, 0.0);
	w[4] = k;
	w[0] = max(1.0 - w[1] - w[2] - w[3] - w[4], 0.0);
	// De la más clara a la más oscura: blanco, amarillo, cian, magenta, negro.
	vec3 tinta[5];
	tinta[0] = vec3(1.0);
	tinta[1] = TINTA_Y;
	tinta[2] = TINTA_C;
	tinta[3] = TINTA_M;
	tinta[4] = vec3(0.0);
	float peso[5];
	peso[0] = w[0];
	peso[1] = w[3];
	peso[2] = w[1];
	peso[3] = w[2];
	peso[4] = w[4];
	// Luces limpias y sombras hondas (como Atkinson): fuera lo que es muy poco.
	float total = 0.0;
	for (int i = 0; i < 5; i++) {
		if (peso[i] < 0.05) peso[i] = 0.0;
		total += peso[i];
	}
	if (total <= 0.0) return vec3(1.0);
	float umbral = tramado_bayer8(floor(frag / tam)) * total;
	for (int i = 0; i < 4; i++) {
		if (umbral < peso[i]) return tinta[i];
		umbral -= peso[i];
	}
	return tinta[4];
}
