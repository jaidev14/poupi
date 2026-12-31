shader_type canvas_item;

// Tramado CMYK (tramado.gdshaderinc) para paneles, botones y fondos lisos:
// PupiUI.tramar(nodo). Solo afecta al propio nodo, no a sus hijos, y solo a
// lo liso: lo que lleva imagen (iconos de botones, dibujos) se queda como
// está, que ya viene tramado.

#include "res://scenes/movil/apps/pupi/tramado.gdshaderinc"

uniform float tam_punto = 1.0;
// El degradado de arriba abajo de cada caja: cuánto se aclara arriba y cuánto
// se oscurece abajo.
uniform float claro_arriba = 0.12;
uniform float oscuro_abajo = 0.3;

void fragment() {
	vec3 imagen = texture(TEXTURE, UV).rgb;
	if (min(imagen.r, min(imagen.g, imagen.b)) > 0.98) {
		// Más oscuro sobre todo al final, como un volumen.
		float y = clamp(UV.y, 0.0, 1.0);
		float sombra = mix(claro_arriba, -oscuro_abajo, y * y);
		COLOR.rgb = tramar(COLOR.rgb, sombra, FRAGCOORD.xy, tam_punto);
	}
}
