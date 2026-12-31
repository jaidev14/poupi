extends Control

## Pupi (AppPupi en movil_general.tscn, Apps.PUPI): mascota virtual hecha con
## los dibujos de scenes/PupiPouson (traída entera del proyecto neopou).
## - Arriba: monedas, las cuatro necesidades (hambre, salud, felicidad y
##   energía) y el nivel; debajo, las flechas para cambiar de habitación.
## - Habitaciones (PupiCatalogo.CUARTOS), cada una con su fondo y su barra:
##   cocina (nevera, comida, tienda), baño (jabón, manguera, tienda),
##   dormitorio (armario, lámpara, tienda), sala de juegos (juegos, pelota,
##   tienda) y laboratorio (botiquín, pociones, tienda).
## - Frotarla es acariciarla (corazones y risa, ahah.mp3); un toque la
##   aplasta. Tras comer dice "¡qué buena eres!" (kebuenaeres.mp3); al
##   cambiarle la ropa, kewapavas/mencanta; al encender la luz, measenganado.
## - La comida y las pociones se compran en la tienda y se arrastran a su
##   boca. El piti no se come: se lo fuma.
## - Dormir: en el dormitorio, apagando la lámpara; recupera energía,
##   también con la app cerrada.
## - Niveles: la experiencia sale sobre todo de los minijuegos (que tienen
##   su propia dificultad); comer cada cosa, bañarla y acariciarla solo dan
##   la primera vez (PupiStats.dar_xp_primera()). Cada nivel da monedas, desbloquea cosas en la tienda y la hace crecer.
## Las necesidades bajan con el tiempo, también con la app cerrada (más
## despacio y hasta AUSENCIA_MAXIMA). Todo se guarda en GameStats.pupi
## (economía en PupiStats, pupi_stats.gd).
## En neopou no hay bug: el caracol con el putón se come como cualquier comida
## (BUG_ACTIVO).
## Se construye por código; textos en localizacion/textos/app_pupi.csv.

class IconoStat extends Control:
	## Una necesidad: el icono gris y, encima, el verde recortado según el
	## valor.
	const LADO := 113.0
	var hoja_llena: Texture2D
	var hoja_vacia: Texture2D
	var x_hoja := 0.0
	var valor := 1.0:
		set(v):
			if v == valor:
				return
			valor = v
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(func() -> void: pivot_offset = size / 2.0)

	func _draw() -> void:
		draw_texture_rect_region(hoja_vacia, Rect2(Vector2.ZERO, size), Rect2(x_hoja, 0, LADO, LADO))
		draw_texture_rect_region(hoja_llena, Rect2(0, size.y * (1.0 - valor), size.x, size.y * valor),
			Rect2(x_hoja, LADO * (1.0 - valor), LADO, LADO * valor))


class Insignia extends Control:
	## El nivel: un círculo con el número y, alrededor, lo que lleva de
	## experiencia para el siguiente.
	var nivel := 1
	var progreso := 0.0

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 2.0
		draw_circle(c, r, Color.BLACK)
		draw_circle(c, r - 3.0, Color.WHITE)
		draw_arc(c, r - 6.0, -PI / 2.0, -PI / 2.0 + TAU, 40, Color(0.85, 0.85, 0.85), 5.0, true)
		if progreso > 0.0:
			draw_arc(c, r - 6.0, -PI / 2.0, -PI / 2.0 + TAU * progreso, 40, PupiUI.VERDE_OSCURO, 5.0, true)
		var texto := str(nivel)
		var tam := 20 if nivel < 100 else 15
		var ancho := PupiUI.FUENTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(PupiUI.FUENTE, c + Vector2(-ancho / 2.0, tam * 0.36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.BLACK)


class Cruz extends Control:
	## La casilla de "nada" del armario.
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var m := size * 0.3
		draw_line(m, size - m, Color.BLACK, 5.0, true)
		draw_line(Vector2(size.x - m.x, m.y), Vector2(m.x, size.y - m.y), Color.BLACK, 5.0, true)


class Manguera extends Arm:
	## El tentáculo (Arm, scripts/tentacle.gd) hecho manguera: la misma IK,
	## pero todo en coordenadas locales de la app. La punta va a
	## target_override, que la app pone en local.
	func update_line2d() -> void:
		base_node.clear_points()
		for punto in _segments:
			base_node.add_point(punto - base_node.position)
		if shadow_node:
			shadow_node.clear_points()
			for punto in _segments:
				shadow_node.add_point(punto - shadow_node.position + Vector2(0, 4))

	func punta() -> Vector2:
		return _segments[-1]

	func direccion() -> Vector2:
		return (_segments[-1] - _segments[-3]).normalized()


class Boquilla extends Node2D:
	## La salida de la manguera: el pollofre, con la base pegada a la
	## manguera y la punta hacia +x. Echando agua late; al moverse se
	## bambolea; apuntando a la izquierda se voltea.
	const TEXTURA := preload("res://scenes/PupiPouson/Images/Ducha/pollofre-dithered.png")
	const BASE := Vector2(108, 407)
	const PUNTA_Y := 20.0
	const LARGO := 62.0

	var chorro := false
	var _t := 0.0
	var _bamboleo := 0.0
	var _angulo_antes := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var giro := wrapf(rotation - _angulo_antes, -PI, PI)
		_angulo_antes = rotation
		_bamboleo = lerpf(_bamboleo - giro * 0.6, 0.0, 1.0 - exp(-8.0 * delta))
		queue_redraw()

	func largo() -> float:
		return LARGO

	func _draw() -> void:
		var escala := LARGO / (BASE.y - PUNTA_Y)
		var latido := 1.0 + (0.07 * sin(_t * 30.0) if chorro else 0.0)
		var volteo := -1.0 if cos(rotation) < 0.0 else 1.0
		draw_set_transform(Vector2.ZERO, PI / 2.0 + _bamboleo, Vector2(escala * volteo, escala * latido))
		draw_texture(TEXTURA, -BASE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class Aerografo extends Control:
	## El bote de spray rosa del look blanco de Denebola (PupiGraffiti), de
	## pie con la boquilla arriba echando la pintura hacia la izquierda.
	## Rociando, echa una nubecita de motas.
	const TEXTURA := preload("res://scenes/PupiPouson/Images/Iconos/spray can.png")
	## El bote dentro de la imagen (150x150, con mucho margen transparente).
	const RECORTE := Rect2(50, 8, 50, 132)
	const ESCALA := 0.72
	## Dónde se pinta el bote dentro del control.
	const ORIGEN := Vector2(30, 0)
	## La boquilla: el lado izquierdo del tapón (x 70, y 15 en la imagen).
	const BOQUILLA := ORIGEN + (Vector2(70, 15) - RECORTE.position) * ESCALA
	## Hacia dónde sale la pintura (a la izquierda, un pelín hacia abajo).
	const DIRECCION := Vector2(-0.966, 0.259)
	const ROSA := Color("ff5fb4")
	var rociando := false

	func _init() -> void:
		size = Vector2(ORIGEN.x + RECORTE.size.x * ESCALA + 2.0, RECORTE.size.y * ESCALA)
		pivot_offset = BOQUILLA
		mouse_filter = Control.MOUSE_FILTER_STOP

	## Donde cae la pintura, en coordenadas del aerógrafo.
	func punto_pintura() -> Vector2:
		return BOQUILLA + DIRECCION * 24.0

	func _draw() -> void:
		draw_texture_rect_region(TEXTURA, Rect2(ORIGEN, RECORTE.size * ESCALA), RECORTE)
		if rociando:
			for k in 14:
				var lejos := randf_range(4.0, 22.0)
				var lado := Vector2(-DIRECCION.y, DIRECCION.x) * randf_range(-0.25, 0.25) * lejos
				draw_circle(BOQUILLA + DIRECCION * lejos + lado, randf_range(1.0, 2.5),
					Color(ROSA, randf_range(0.4, 0.9)))


class Parpados extends Control:
	## Los ojos cerrados al dormir: sobre cada ojo, un trozo de su propia
	## piel (del moflete) y la raya del ojo cerrado con pestañas.
	var piel := "pupi"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tex: Texture2D = PupiCatalogo.PIELES[piel][0]
		var tam := tex.get_size()
		for ojo: Vector2 in PupiCatalogo.OJOS[piel]:
			var c := ojo + Vector2(0, PupiCatalogo.BAJADA_CARA)
			var puntos := PackedVector2Array()
			var uvs := PackedVector2Array()
			for k in 28:
				var v := Vector2.from_angle(TAU * k / 28.0)
				puntos.append(c + v * Vector2(58, 40))
				uvs.append((PupiCatalogo.MOFLETE.get_center() + v * PupiCatalogo.MOFLETE.size / 2.0) / tam)
			draw_colored_polygon(puntos, Color.WHITE, uvs, tex)
			var raya := PackedVector2Array()
			for k in 13:
				var a := lerpf(0.2, PI - 0.2, k / 12.0)
				raya.append(c + Vector2(cos(a) * 42.0, sin(a) * 14.0))
			draw_polyline(raya, Color(0.12, 0.04, 0.12), 6.0, true)
			for k: int in [3, 6, 9]:
				draw_line(raya[k], raya[k] + (raya[k] - c).normalized() * 11.0, Color(0.12, 0.04, 0.12), 4.0, true)


class Piti extends Control:
	## El cigarro en la boca (en el lienzo de Pupi), con el sprite de la
	## nevera (cig.png): el filtro dentro de la comisura y hacia fuera el
	## papel y la ceniza. Al fumar se recorta el papel y la ceniza se va
	## pegando al trozo que queda.
	const TEXTURA := preload("res://scenes/PupiPouson/Images/Comida/cig.png")
	## El cigarro dentro de la imagen (150x150), medido sobre el sprite: el
	## final del filtro, hacia dónde va (a la ceniza), lo que mide entero,
	## dónde acaba el filtro, dónde empieza la ceniza y medio grosor (con margen).
	const EXTREMO := Vector2(136.0, 35.2)
	const EJE := Vector2(-0.8402, 0.5422)
	const LARGO_IMAGEN := 144.0
	const FILTRO_IMAGEN := 48.0
	const CENIZA_IMAGEN := 120.0
	const MEDIO_GROSOR := 13.0
	## Lo que mide entero en el lienzo.
	const LARGO := 150.0
	const ESCALA := LARGO / LARGO_IMAGEN
	var origen := Vector2.ZERO
	var direccion := Vector2.from_angle(deg_to_rad(162.0))
	## 1 = entero; va bajando según se fuma.
	var largo := 1.0
	## 0..1: lo que brilla la brasa (al dar una calada).
	var brasa := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Dónde acaba el papel que queda (en la imagen, desde el filtro).
	func _corte() -> float:
		return FILTRO_IMAGEN + (CENIZA_IMAGEN - FILTRO_IMAGEN) * largo

	func punta() -> Vector2:
		return origen + direccion * (_corte() + LARGO_IMAGEN - CENIZA_IMAGEN) * ESCALA

	func _draw() -> void:
		# Se dibuja en coordenadas del cigarro: x a lo largo desde el filtro.
		draw_set_transform(origen, direccion.angle(), Vector2.ONE * ESCALA)
		var corte := _corte()
		_tramo(0.0, corte, 0.0)
		_tramo(CENIZA_IMAGEN, LARGO_IMAGEN, corte - CENIZA_IMAGEN)
		var p := Vector2(corte + LARGO_IMAGEN - CENIZA_IMAGEN - 3.0, 0.0)
		if brasa > 0.05:
			draw_circle(p, MEDIO_GROSOR * (1.4 + brasa), Color(1.0, 0.55, 0.1, 0.35 * brasa))
			draw_circle(p, MEDIO_GROSOR * 0.6, Color(1.0, 0.69, 0.13, brasa))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Un trozo del cigarro (de desde a hasta, medido en la imagen) dibujado
	## movido "mover" a lo largo.
	func _tramo(desde: float, hasta: float, mover: float) -> void:
		var normal := Vector2(-EJE.y, EJE.x)
		var puntos := PackedVector2Array()
		var uvs := PackedVector2Array()
		for esquina: Vector2 in [Vector2(desde, -1), Vector2(hasta, -1), Vector2(hasta, 1), Vector2(desde, 1)]:
			puntos.append(Vector2(esquina.x + mover, esquina.y * MEDIO_GROSOR))
			var en_imagen := EXTREMO + EJE * esquina.x + normal * esquina.y * MEDIO_GROSOR
			uvs.append(en_imagen / TEXTURA.get_size())
		draw_colored_polygon(puntos, Color.WHITE, uvs, TEXTURA)


enum Cara { NORMAL, CERRADA, FELIZ }

## En neopou, apagado: el caracol con el putón no bugea ni cierra la app (en
## tientaculones, sí).
const BUG_ACTIVO := false

## Se ha comido el caracol del bug (_es_el_bug()): movil_manager.gd lanza el
## crasheo, que llama a caer_y_salir().
signal se_bugeo

const GLITCH_SHADER := preload("res://kys/hp_glitch.gdshader")
## El bug: rato quieto con glitch y la salida volando (como la de Sísifo).
const PAUSA_BUG := 0.9
const DURACION_SALIDA := 1.4
const DIRECCION_SALIDA := Vector2(-0.8, -1.0)
const DISTANCIA_SALIDA := 2200.0
const VUELTAS_SALIDA := 2.0
const ESCALA_SALIDA := 2.4

const STATS: Array[String] = ["hambre", "salud", "felicidad", "energia"]
## Cuánto baja cada necesidad por minuto con la app abierta.
const BAJADA := {"hambre": 0.02, "salud": 0.0, "felicidad": 0.015, "energia": 0.01, "limpieza": 0.008}
## Con hambre o suciedad por debajo de esto, la salud baja (por minuto);
## si no, sube despacio.
const HAMBRE_MALA := 0.25
const SUCIEDAD_MALA := 0.25
const SALUD_POR_HAMBRE := 0.015
const SALUD_POR_SUCIEDAD := 0.008
const SALUD_SE_RECUPERA := 0.003
## Durmiendo: energía que gana por minuto (abierta y cerrada) y a qué ritmo
## bajan el hambre y la felicidad.
const SUENO := 0.14
const SUENO_FUERA := 0.012
const RITMO_DORMIDA := 0.4
## Con la app cerrada todo baja a esta fracción de la velocidad, y como
## mucho estos segundos.
const RITMO_AUSENCIA := 0.15
const AUSENCIA_MAXIMA := 12 * 3600.0
## Por debajo, Pupi se queja.
const BAJO := 0.25
const SEGUNDOS_ENTRE_QUEJAS := 9.0
## Con menos energía no puede jugar.
const ENERGIA_PARA_JUGAR := 0.1
## La limpieza no tiene icono: se ve en las manchas.
const OCULTAS: Array[String] = ["limpieza"]
const QUEJAS := {"hambre": "pupi_queja_hambre", "salud": "pupi_queja_salud",
	"felicidad": "pupi_queja_felicidad", "energia": "pupi_queja_energia",
	"limpieza": "pupi_queja_limpieza"}

const LIENZO := PupiCatalogo.LIENZO
const BAJADA_CARA := PupiCatalogo.BAJADA_CARA
const BOCA := Vector2(275, 335 + BAJADA_CARA)
const APOYO := Vector2(275, 499 + BAJADA_CARA)
const CUERPO := Rect2(50, 100 + BAJADA_CARA, 450, 400)
const LIENZO_ARRIBA := 50.0
const RADIO_BOCA := 130.0
const FROTE_POR_CORAZON := 90.0
const VISTA_ARMARIO := Rect2(0, 40, 550, 560)

## Experiencia por cosas que no son comer ni jugar.
## Experiencia de la primera caricia y del primer baño (solo la primera vez:
## lo que sube de nivel son los minijuegos).
const XP_CARICIA := 5.0
const XP_BANO := 8.0

const NEVERA := preload("res://scenes/PupiPouson/Images/UI/nevera.png")
const ARMARIO := preload("res://scenes/PupiPouson/Images/UI/armario.png")
const HOJA_LLENA := preload("res://scenes/PupiPouson/Images/UI/UI pou sano.png")
const HOJA_VACIA := preload("res://scenes/PupiPouson/Images/UI/UI pou.png")
const X_ICONOS: Array[float] = [0.0, 132.0, 264.0, 397.0]
const TIENDA := preload("res://scenes/PupiPouson/Images/Iconos/carrito.png")
const LAMPARA_ON := preload("res://scenes/PupiPouson/Images/Iconos/lampara encendida.png")
const LAMPARA_OFF := preload("res://scenes/PupiPouson/Images/Iconos/lampara.png")
const MANDO := preload("res://scenes/PupiPouson/Images/Iconos/mando.png")
const PELOTA := preload("res://scenes/PupiPouson/Images/Iconos/ball.png")
## La pompa de la espuma (la imagen trae margen: se usa solo el círculo).
const BURBUJA := preload("res://scenes/PupiPouson/Images/Ducha/bubble.png")
const RECORTE_BURBUJA := Rect2(16, 15, 120, 120)
const BOTIQUIN := preload("res://scenes/PupiPouson/Images/Comida/jeringa.png")
const ESPONJA := preload("res://scenes/PupiPouson/Images/Ducha/sponge-dithered.png")
const SONIDO_KEBUENA := preload("res://scenes/PupiPouson/Sounds/kebuenaeres.mp3")
## Voces: al acariciarla, al cambiarle la ropa (una de las dos) y al
## encender la luz.
const SONIDO_AHAH := preload("res://scenes/PupiPouson/Sounds/ahah.mp3")
## Al acabar de acariciarla (con unos cuantos corazones), al azar: "¿qué
## haces, besando?" o "¡qué buena eres!".
const SONIDO_BESANDO := preload("res://scenes/PupiPouson/Sounds/keasesbesando.mp3")
const SONIDO_MENCANTA := preload("res://scenes/PupiPouson/Sounds/mencanta.mp3")
const SONIDO_LUZ := preload("res://scenes/PupiPouson/Sounds/measenganado.mp3")
const SONIDOS_ROPA: Array[AudioStream] = [preload("res://scenes/PupiPouson/Sounds/kewapavas.mp3"), SONIDO_MENCANTA]
## "mencanta" va más grave que las demás voces.
const TONO_MENCANTA := 0.8
## Las voces van más agudas (PupiUI.TONO_VOZ) menos "kebuenaeres" (a su tono) y
## "mencanta" (TONO_MENCANTA); la
## risa "ahah" además cambia de nota (PupiUI.tono_ahah()). Acariciándola se ríe
## cada RISA_CARICIA segundos.
const RISA_CARICIA := Vector2(1.0, 3.0)
## Duchándose: "ahah" o "¡me encanta!", con un respiro entre una y otra.
const ESPERA_VOZ_DUCHA := 1.2
## Como mucho, un "¡qué buena eres!" cada tantos segundos.
const ESPERA_KEBUENA := 6.0

const FONDO_SHADER := preload("res://scenes/movil/apps/pupi/fondo.gdshader")
const MOSAICO := preload("res://scenes/PupiPouson/Images/UI/ascii_mosaic.png")
## Cuánto crece entera al coger aire (2 %).
const HINCHADO := 0.02
const RITMO_RESPIRAR := 2.2

const ANCHO_ESPONJA := 80.0
## Aerógrafo (look blanco de Denebola): radio de la rociada en el lienzo de
## Pupi, motas por fotograma y dónde queda la pintura respecto al dedo.
const RADIO_ROCIADA := 12.0
const GOTAS_ROCIADA := 9
const PINTURA_SOBRE_DEDO := Vector2(-4, -26)
## Jabón: muchas pompas de muchos tamaños (de motitas a pompones).
const MAX_ESPUMA := 700
const FROTE_POR_POMPA := 7.0
const POMPAS_POR_TANDA := Vector2i(9, 18)
const RADIO_POMPA := Vector2(2.5, 42.0)
## Lo que limpia cada pompa al aclararla (el agua sola no limpia).
const LIMPIA_POMPA := 0.012
const VELOCIDAD_AGUA := 320.0
const GRAVEDAD_AGUA := 650.0
const RADIO_ACLARADO := 24.0
const RADIO_AGARRE := 48.0
const MANCHAS := 14

## Fumar: lo que dura el piti y cada cuánto da una calada.
const DURACION_PITI := 8.0
const ENTRE_CALADAS := 2.0

const ALTO_HUD := 100.0
const LADO_ICONO := 44.0
const ALTO_BARRA := 104.0
const ALTO_PANEL := 236.0
const ALTO_PISTA := 30.0

var _iconos := {}
var _insignia: Insignia
var _texto_monedas: Label
var _monedas_mostradas := 0.0
var _nombre_cuarto: Label
var _fondo: ColorRect
var _fondo_material: ShaderMaterial
var _mascota: Control
var _cuerpo: TextureRect
var _traje: TextureRect
var _peluca: TextureRect
var _parpados: Parpados
var _piti: Piti
var _panel: PanelContainer
var _contenido_panel: VBoxContainer
var _barra: Panel
var _ranuras: HBoxContainer
var _boton_lampara: Button
## Carrusel de la barra (cocina y laboratorio).
var _carrusel_inventario := ""
var _carrusel_casilla: Panel
var _carrusel_icono: TextureRect
var _carrusel_texto: Label
## Baño: las casillas de la barra donde descansan el jabón y la manguera.
var _ranura_jabon: Control
var _ranura_manguera: Control
var _manguera: Manguera
var _boquilla: Boquilla
var _agua: CPUParticles2D
var _esponja: TextureRect
var _capa_suciedad: Control
var _capa_peste: Control
var _limpieza_pintada := -1.0
var _capa_espuma: Control
var _espuma: Array = []
var _tex_base_espuma: ImageTexture
var _manchas: Array = []
var _silueta: Image
var _arrastrando_esponja := false
var _aerografo: Aerografo
var _graffiti: TextureRect
var _pintando := false
var _ha_pintado := false
var _proxima_risa_aerografo := 0.0
var _tween_aerografo: Tween
## La ducha ha borrado graffiti y falta guardarlo (al soltar la manguera).
var _graffiti_lavado := false
var _frote_esponja := 0.0
var _ultima_esponja := Vector2.ZERO
var _punta := Vector2.ZERO
var _mojando := false
var _agarrando_manguera := false
var _pulsado_antes := false
var _aclaradas := 0
## Sala de juegos.
var _pelota: Pelota
var _ranura_pelota: Control
var _capa: Control
var _bocadillo: PanelContainer
var _texto_bocadillo: Label
var _sonido_toque: AudioStreamPlayer
var _sonido_kebuena: AudioStreamPlayer
## Las voces (una a la vez: la nueva corta la anterior).
var _voz: AudioStreamPlayer
var _proxima_voz_ducha := 0.0
var _humo_boca: CPUParticles2D
var _humo_punta: CPUParticles2D
## Tienda, selector de juegos o minijuego abiertos encima de todo.
var _encima: Control

## "" (cerrado), "nevera", "botiquin" o "armario".
var _abierto := ""
var _pestana := "peluca"

var _tiempo := 0.0
var _escala := 0.5
var _aplaste := Vector2.ONE
var _tween_colocar: Tween
var _tween_aplaste: Tween
var _tween_panel: Tween
var _tween_bocadillo: Tween
var _tween_noche: Tween
var _noche := 0.0

var _cara_temporal := Cara.NORMAL
var _cara_hasta := 0.0
var _masticar := 0.0
var _proxima_queja := 1.0
var _ultima_kebuena := -100.0
## Fumando: segundos que le quedan y hasta la próxima calada.
var _fumando := 0.0
var _proxima_calada := 0.0
var _efecto_piti := {}
var _proximo_zzz := 0.0

var _pulsando := false
var _acariciando := false
var _movido := 0.0
var _frote := 0.0
var _corazones := 0
## Cuándo se vuelve a reír mientras la acarician.
var _proxima_risa := 0.0

## Desde que se come el caracol del bug: ni se toca ni se queja.
var _bugueada := false

## Comida arrastrándose: {"inventario", "id", "nodo", "desde"}.
var _arrastre := {}
## Deslizar las listas (armario, personajes, tienda).
var _arrastre_listas: ArrastreScroll

## El dedo (o el ratón), en coordenadas del viewport, y si está pulsando.
## Se saca de los eventos: get_local_mouse_position() lee el cursor del
## sistema y con la pantalla táctil no siempre se entera.
var _puntero := Vector2.ZERO
var _raton_pulsado := false


func _ready() -> void:
	clip_contents = true
	_arrastre_listas = ArrastreScroll.activar(self)
	PupiStats.preparar()
	_construir()
	visibility_changed.connect(_al_cambiar_visibilidad)
	resized.connect(func() -> void: _colocar(false))
	# Si cambia la escala de la pantalla sin cambiar de tamaño, también.
	get_viewport().size_changed.connect(func() -> void: _colocar(false))
	LanguageManager.locale_changed.connect(_textos)
	PupiStats.monedas_cambiadas.connect(_refrescar_hud)
	PupiStats.xp_cambiada.connect(_refrescar_hud)
	PupiStats.nivel_subido.connect(_celebrar_nivel)
	_monedas_mostradas = PupiStats.monedas()
	_entrar_cuarto(_cuarto(), false)
	_textos()
	_vestir()
	_colocar(false)
	_refrescar_hud()
	if _dormida():
		_poner_noche(true, false)
	var fuera := clampf(Time.get_unix_time_from_system() - float(GameStats.pupi.fecha), 0.0, AUSENCIA_MAXIMA)
	_pasar_fuera(fuera)
	set_process(visible)


# --- Datos -----------------------------------------------------------------

func _cuarto() -> String:
	return GameStats.pupi.cuarto


func _dormida() -> bool:
	return bool(GameStats.pupi.durmiendo)


## setup_app() no libera la app, solo la esconde. Al irse se guarda; al
## volver, lo que haya pasado fuera cuenta como con la app cerrada (y si la
## partida es otra, se rehace con sus datos).
func _al_cambiar_visibilidad() -> void:
	set_process(visible)
	if visible:
		# Por si se bugeó y el móvil se ha restaurado (app_config.gd).
		_bugueada = false
		_mascota.visible = true
		for capa: CanvasItem in [_cuerpo, _traje, _peluca]:
			capa.material = null
		PupiStats.preparar()
		_entrar_cuarto(_cuarto(), false)
		_vestir()
		_poner_noche(_dormida(), false)
		_refrescar_hud()
		var fuera := clampf(Time.get_unix_time_from_system() - float(GameStats.pupi.fecha), 0.0, AUSENCIA_MAXIMA)
		_pasar_fuera(fuera)
		_proxima_queja = _tiempo + 0.8
	else:
		_cerrar_encima()
		_cerrar_panel(false)
		_soltar_arrastre()
		_pulsando = false
		_acariciando = false
		if _cuarto() == "bano":
			_salir_ducha()
		GameStats.pupi.fecha = Time.get_unix_time_from_system()
		GameStats.save_data()


func _pasar_fuera(segundos: float) -> void:
	var minutos := segundos / 60.0
	if _dormida():
		# Dormida, fuera recupera energía y lo demás baja más despacio.
		var p: Dictionary = GameStats.pupi
		p.energia = clampf(p.energia + SUENO_FUERA * minutos, 0.0, 1.0)
		var energia: float = p.energia
		_pasar_tiempo(minutos * RITMO_AUSENCIA * RITMO_DORMIDA)
		p.energia = energia
	else:
		_pasar_tiempo(minutos * RITMO_AUSENCIA)


## Con la pantalla táctil llegan los toques y, además, el ratón emulado
## (input_devices/pointing/emulate_mouse_from_touch): basta con el ratón.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_puntero = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_puntero = event.position
		_raton_pulsado = event.pressed


## El dedo en coordenadas de la app.
func _raton() -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * _puntero


## Atrás del móvil (movil_manager.gd): cierra lo que haya abierto; si no hay
## nada, false.
func try_close_on_back() -> bool:
	if not visible:
		return false
	if _encima:
		if _encima.has_method("atras") and _encima.atras():
			return true
		_cerrar_encima()
		return true
	if _abierto == "":
		return false
	_cerrar_panel(true)
	return true


func _pasar_tiempo(minutos: float) -> void:
	var p: Dictionary = GameStats.pupi
	var ritmo := RITMO_DORMIDA if _dormida() else 1.0
	for s in STATS + OCULTAS:
		var r := ritmo if s != "energia" else 1.0
		p[s] = clampf(p[s] - BAJADA[s] * minutos * r, 0.0, 1.0)
	if _dormida():
		p.energia = clampf(p.energia + SUENO * minutos, 0.0, 1.0)
	var mala := false
	if p.hambre < HAMBRE_MALA:
		p.salud = clampf(p.salud - SALUD_POR_HAMBRE * minutos, 0.0, 1.0)
		mala = true
	if p.limpieza < SUCIEDAD_MALA:
		p.salud = clampf(p.salud - SALUD_POR_SUCIEDAD * minutos, 0.0, 1.0)
		mala = true
	if not mala:
		p.salud = clampf(p.salud + SALUD_SE_RECUPERA * minutos, 0.0, 1.0)
	p.fecha = Time.get_unix_time_from_system()
	_refrescar_iconos()
	# Las manchas solo se repintan si ha cambiado lo bastante lo sucia que está.
	if _capa_suciedad and absf(float(p.limpieza) - _limpieza_pintada) > 0.004:
		_limpieza_pintada = p.limpieza
		_capa_suciedad.queue_redraw()


func _cambiar(stat: String, cantidad: float) -> void:
	var p: Dictionary = GameStats.pupi
	p[stat] = clampf(p[stat] + cantidad, 0.0, 1.0)
	if cantidad > 0.0 and _iconos.has(stat):
		# Un saltito desde el centro (sin salirse), sin amontonarse si llegan
		# varios seguidos.
		var icono: Control = _iconos[stat]
		icono.pivot_offset = icono.size / 2.0
		if icono.has_meta("tween"):
			(icono.get_meta("tween") as Tween).kill()
		var t := create_tween()
		icono.set_meta("tween", t)
		t.tween_property(icono, "scale", Vector2.ONE * 1.1, 0.08)
		t.tween_property(icono, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refrescar_iconos()


func _aplicar(efecto: Dictionary) -> void:
	for stat: String in efecto:
		if GameStats.pupi.has(stat):
			_cambiar(stat, efecto[stat])


func _refrescar_iconos() -> void:
	for s in STATS:
		if _iconos.has(s):
			_iconos[s].valor = GameStats.pupi[s]


func _peor_stat() -> String:
	var peor := ""
	for s in STATS + OCULTAS:
		if GameStats.pupi[s] < BAJO and (peor == "" or GameStats.pupi[s] < GameStats.pupi[peor]):
			peor = s
	return peor


func _refrescar_hud() -> void:
	if not _insignia:
		return
	var nivel := PupiStats.nivel()
	_insignia.nivel = nivel
	_insignia.progreso = clampf(float(GameStats.pupi.xp) / PupiCatalogo.xp_para(nivel), 0.0, 1.0)
	_insignia.queue_redraw()
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		_monedas_mostradas = v
		_texto_monedas.text = str(int(round(v))), _monedas_mostradas, float(PupiStats.monedas()), 0.4)


# --- Construcción ----------------------------------------------------------

func _construir() -> void:
	_fondo = ColorRect.new()
	_fondo_material = ShaderMaterial.new()
	_fondo_material.shader = FONDO_SHADER
	_fondo_material.set_shader_parameter("mosaico", MOSAICO)
	_fondo.material = _fondo_material
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)

	_mascota = Control.new()
	_mascota.size = LIENZO
	_mascota.pivot_offset = APOYO
	_mascota.mouse_filter = Control.MOUSE_FILTER_STOP
	_mascota.gui_input.connect(_on_mascota_input)
	add_child(_mascota)
	_cuerpo = _capa_mascota()
	_cuerpo.position.y = BAJADA_CARA
	_capa_suciedad = _capa_dibujo(_dibujar_suciedad)
	_capa_peste = _capa_dibujo(_dibujar_peste)
	_parpados = Parpados.new()
	_parpados.size = LIENZO
	_parpados.visible = false
	_mascota.add_child(_parpados)
	_traje = _capa_mascota()
	_graffiti = _capa_mascota()
	_peluca = _capa_mascota()
	_piti = Piti.new()
	_piti.size = LIENZO
	_piti.visible = false
	_mascota.add_child(_piti)
	_capa_espuma = _capa_dibujo(_dibujar_espuma)
	_silueta = (PupiCatalogo.PIELES["pupi"][Cara.NORMAL] as Texture2D).get_image()
	if _silueta and _silueta.is_compressed():
		_silueta.decompress()
	_sembrar_manchas()

	_pelota = Pelota.new()
	_pelota.visible = false
	add_child(_pelota)
	# Al lanzar la pelota: "¡me encanta!".
	_pelota.lanzada.connect(func() -> void: _decir_voz(SONIDO_MENCANTA))

	_construir_hud()

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", PupiUI.caja(Color.WHITE, Color.BLACK, 4, 16, 10))
	PupiUI.tramar(_panel)
	_panel.visible = false
	add_child(_panel)
	_contenido_panel = VBoxContainer.new()
	_contenido_panel.add_theme_constant_override("separation", 6)
	_panel.add_child(_contenido_panel)

	_barra = Panel.new()
	var caja_barra := PupiUI.caja(PupiUI.BARRA, Color.BLACK, 0, 0, 0)
	caja_barra.border_width_top = 4
	_barra.add_theme_stylebox_override("panel", caja_barra)
	PupiUI.tramar(_barra)
	_barra.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_barra.offset_top = -ALTO_BARRA
	add_child(_barra)
	_ranuras = HBoxContainer.new()
	_ranuras.alignment = BoxContainer.ALIGNMENT_CENTER
	_ranuras.add_theme_constant_override("separation", 10)
	_ranuras.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ranuras.offset_top = 8.0
	_ranuras.offset_bottom = -8.0
	_barra.add_child(_ranuras)

	_construir_ducha()
	# El tubo de la manguera, por detrás de la barra: sale de dentro.
	move_child(_manguera, _barra.get_index())

	_capa = Control.new()
	_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_capa)
	_humo_boca = _humo(40, 1.6, Vector2(6, 14))
	_humo_punta = _humo(18, 1.8, Vector2(3, 8))

	_bocadillo = PanelContainer.new()
	_bocadillo.add_theme_stylebox_override("panel", PupiUI.caja(Color.WHITE, Color.BLACK, 3, 14, 10))
	PupiUI.tramar(_bocadillo)
	_bocadillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bocadillo.modulate.a = 0.0
	_bocadillo.visible = false
	_texto_bocadillo = PupiUI.etiqueta(19)
	_texto_bocadillo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_bocadillo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bocadillo.add_child(_texto_bocadillo)
	add_child(_bocadillo)

	_sonido_toque = PupiUI.sonido(self, SONIDO_AHAH)
	_sonido_kebuena = PupiUI.sonido(self, SONIDO_KEBUENA)
	_voz = PupiUI.sonido(self, null)


## Arriba: monedas, necesidades y nivel; debajo, idioma, habitación y ayuda.
func _construir_hud() -> void:
	var franja := Panel.new()
	var caja_franja := PupiUI.caja(Color(1, 1, 1, 0.72), Color.BLACK, 0, 0, 0)
	caja_franja.border_width_bottom = 3
	franja.add_theme_stylebox_override("panel", caja_franja)
	PupiUI.tramar(franja)
	franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	franja.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	franja.offset_bottom = 56.0
	add_child(franja)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	fila.offset_left = 6.0
	fila.offset_right = -6.0
	fila.offset_top = 5.0
	fila.offset_bottom = 51.0
	add_child(fila)

	var monedas := PanelContainer.new()
	monedas.add_theme_stylebox_override("panel", PupiUI.caja(Color.WHITE, Color.BLACK, 3, 20, 3))
	PupiUI.tramar(monedas)
	monedas.custom_minimum_size = Vector2(76, 0)
	monedas.mouse_filter = Control.MOUSE_FILTER_STOP
	monedas.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_abrir_tienda("comida"))
	var fila_monedas := HBoxContainer.new()
	fila_monedas.add_theme_constant_override("separation", 2)
	fila_monedas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_monedas.add_child(PupiUI.imagen(PupiUI.MONEDA, 28))
	_texto_monedas = PupiUI.etiqueta(17)
	fila_monedas.add_child(_texto_monedas)
	monedas.add_child(fila_monedas)
	fila.add_child(monedas)

	var hueco_izq := Control.new()
	hueco_izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hueco_izq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(hueco_izq)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 5)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(stats)
	for i in STATS.size():
		var icono := IconoStat.new()
		icono.hoja_llena = HOJA_LLENA
		icono.hoja_vacia = HOJA_VACIA
		icono.x_hoja = X_ICONOS[i]
		icono.custom_minimum_size = Vector2.ONE * LADO_ICONO
		icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stats.add_child(icono)
		_iconos[STATS[i]] = icono
	var hueco_der := Control.new()
	hueco_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hueco_der.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(hueco_der)

	_insignia = Insignia.new()
	_insignia.custom_minimum_size = Vector2(46, 46)
	_insignia.mouse_filter = Control.MOUSE_FILTER_STOP
	_insignia.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			var n := PupiStats.nivel()
			_decir_texto(tr("pupi_nivel_xp") % [n, int(GameStats.pupi.xp), PupiCatalogo.xp_para(n)]))
	fila.add_child(_insignia)

	var fila2 := HBoxContainer.new()
	fila2.add_theme_constant_override("separation", 6)
	fila2.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	fila2.offset_left = 6.0
	fila2.offset_right = -6.0
	fila2.offset_top = 62.0
	fila2.offset_bottom = 96.0
	add_child(fila2)
	# Del ancho de la ayuda, para que las flechas queden centradas.
	var hueco_ayuda := Control.new()
	hueco_ayuda.custom_minimum_size = Vector2(38, 34)
	hueco_ayuda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila2.add_child(hueco_ayuda)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila2.add_child(hueco)
	var izquierda := PupiUI.Flecha.new(false, 34)
	izquierda.pressed.connect(_cambiar_cuarto.bind(-1))
	fila2.add_child(izquierda)
	_nombre_cuarto = PupiUI.etiqueta(20, Color.WHITE, 7)
	_nombre_cuarto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre_cuarto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nombre_cuarto.custom_minimum_size = Vector2(150, 0)
	fila2.add_child(_nombre_cuarto)
	var derecha := PupiUI.Flecha.new(true, 34)
	derecha.pressed.connect(_cambiar_cuarto.bind(1))
	fila2.add_child(derecha)
	var hueco2 := Control.new()
	hueco2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hueco2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila2.add_child(hueco2)
	var ayuda := PupiUI.boton("?", 20, Color.WHITE)
	PupiUI.pintar_boton(ayuda, Color.WHITE, 3, 8)
	ayuda.custom_minimum_size = Vector2(38, 34)
	ayuda.pressed.connect(func() -> void:
		_decir("pupi_ayuda_" + _cuarto(), 3.5))
	fila2.add_child(ayuda)


func _capa_dibujo(dibujar: Callable) -> Control:
	var capa := Control.new()
	capa.size = LIENZO
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.draw.connect(dibujar.bind(capa))
	_mascota.add_child(capa)
	return capa


func _capa_mascota() -> TextureRect:
	var capa := TextureRect.new()
	capa.size = LIENZO
	capa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	capa.stretch_mode = TextureRect.STRETCH_SCALE
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mascota.add_child(capa)
	return capa


func _humo(cantidad: int, vida: float, tamano: Vector2) -> CPUParticles2D:
	var humo := CPUParticles2D.new()
	humo.emitting = false
	humo.amount = cantidad
	humo.lifetime = vida
	humo.local_coords = false
	humo.direction = Vector2(-0.3, -1)
	humo.spread = 25.0
	humo.initial_velocity_min = 18.0
	humo.initial_velocity_max = 45.0
	humo.gravity = Vector2(6, -30)
	humo.damping_min = 4.0
	humo.damping_max = 8.0
	humo.scale_amount_min = tamano.x
	humo.scale_amount_max = tamano.y
	var crecer := Curve.new()
	crecer.add_point(Vector2(0, 0.4))
	crecer.add_point(Vector2(1, 1.6))
	humo.scale_amount_curve = crecer
	var color := Gradient.new()
	color.set_color(0, Color(0.85, 0.85, 0.88, 0.55))
	color.set_color(1, Color(0.7, 0.7, 0.75, 0.0))
	humo.color_ramp = color
	_capa.add_child(humo)
	return humo


func _construir_ducha() -> void:
	_manguera = Manguera.new()
	_manguera.num__segments = 22
	_manguera.max_length = 520.0
	_manguera.constraint_iterations = 12
	_manguera.tenso = true
	_manguera.holgura = 1.25
	_manguera.largo_minimo = 120.0
	_manguera.wave_amplitude = 1.0
	_manguera.wave_frequency = 1.5
	_manguera.wave_speed = 2.0
	var sombra := Line2D.new()
	sombra.default_color = Color(0, 0, 0, 0.35)
	var tubo := Line2D.new()
	tubo.default_color = Color("2f9e44")
	for linea: Line2D in [sombra, tubo]:
		linea.joint_mode = Line2D.LINE_JOINT_ROUND
		linea.begin_cap_mode = Line2D.LINE_CAP_ROUND
		linea.end_cap_mode = Line2D.LINE_CAP_ROUND
		_manguera.add_child(linea)
	_manguera.shadow_node = sombra
	_manguera.base_node = tubo
	_manguera.line_width = 15.0
	_manguera.visible = false
	_manguera.set_physics_process(false)
	add_child(_manguera)

	_boquilla = Boquilla.new()
	_boquilla.visible = false
	add_child(_boquilla)

	_agua = CPUParticles2D.new()
	_agua.emitting = false
	_agua.amount = 140
	_agua.lifetime = 0.75
	_agua.local_coords = false
	_agua.spread = 7.0
	_agua.initial_velocity_min = VELOCIDAD_AGUA * 0.85
	_agua.initial_velocity_max = VELOCIDAD_AGUA * 1.1
	_agua.gravity = Vector2(0, GRAVEDAD_AGUA)
	_agua.scale_amount_min = 4.0
	_agua.scale_amount_max = 7.0
	var color_agua := Gradient.new()
	color_agua.set_color(0, Color(1, 1, 1, 0.95))
	color_agua.set_color(1, Color(0.95, 0.95, 0.95, 0.0))
	_agua.color_ramp = color_agua
	add_child(_agua)

	_esponja = TextureRect.new()
	_esponja.texture = ESPONJA
	_esponja.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_esponja.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_esponja.size = Vector2(ANCHO_ESPONJA, ANCHO_ESPONJA * ESPONJA.get_height() / ESPONJA.get_width())
	_esponja.pivot_offset = _esponja.size / 2.0
	_esponja.gui_input.connect(_on_esponja_input)
	_esponja.visible = false
	add_child(_esponja)

	_aerografo = Aerografo.new()
	_aerografo.gui_input.connect(_on_aerografo_input)
	_aerografo.visible = false
	add_child(_aerografo)


func _textos() -> void:
	_nombre_cuarto.text = tr(PupiCatalogo.CUARTO[_cuarto()].nombre)
	_parpados.piel = PupiCatalogo.piel()
	_parpados.queue_redraw()
	if _cuerpo:
		_vestir()
	_construir_barra()
	if _abierto != "":
		_llenar_panel()


# --- Habitaciones ---------------------------------------------------------

func _cambiar_cuarto(paso: int) -> void:
	if _encima:
		return
	var i := PupiCatalogo.CUARTOS.find(_cuarto())
	_entrar_cuarto(PupiCatalogo.CUARTOS[posmod(i + paso, PupiCatalogo.CUARTOS.size())], true)


func _entrar_cuarto(cuarto: String, animado: bool) -> void:
	var antes := _cuarto()
	if animado and antes == "bano":
		_salir_ducha()
	if _dormida() and animado:
		_despertar()
	_cerrar_panel(false)
	_soltar_arrastre()
	GameStats.pupi.cuarto = cuarto
	_nombre_cuarto.text = tr(PupiCatalogo.CUARTO[cuarto].nombre)
	_poner_fondo()
	_construir_barra()
	_pelota.visible = cuarto == "juegos"
	if cuarto == "bano":
		_entrar_ducha()
	if animado:
		_aplastar(Vector2(1.1, 0.9))
		_fondo.modulate = Color(1, 1, 1, 0.0)
		create_tween().tween_property(_fondo, "modulate:a", 1.0, 0.25)


func _poner_fondo() -> void:
	var cuarto := _cuarto()
	var fondo: Dictionary = PupiCatalogo.FONDOS[GameStats.pupi.fondos[cuarto]]
	var m := _fondo_material
	m.set_shader_parameter("patron", fondo.patron)
	m.set_shader_parameter("color_a", fondo.a)
	m.set_shader_parameter("color_b", fondo.b)
	m.set_shader_parameter("escala", fondo.escala)
	var suelo: Array = PupiCatalogo.CUARTO[cuarto].suelo
	m.set_shader_parameter("suelo_a", suelo[0])
	m.set_shader_parameter("suelo_b", suelo[1])
	m.set_shader_parameter("suelo_patron", suelo[2])


## Lo llama la tienda al comprar o poner un fondo.
func fondo_cambiado() -> void:
	_poner_fondo()


# --- Barra de abajo ---------------------------------------------------------

func _construir_barra() -> void:
	if not _ranuras:
		return
	for hijo in _ranuras.get_children():
		_ranuras.remove_child(hijo)
		hijo.queue_free()
	_carrusel_inventario = ""
	_ranura_jabon = null
	_ranura_manguera = null
	_ranura_pelota = null
	_boton_lampara = null
	match _cuarto():
		"cocina":
			_ranuras.add_child(_boton_barra(NEVERA, "pupi_nevera", func() -> void: _alternar_panel("nevera")))
			_ranuras.add_child(_carrusel("comida"))
		"bano":
			_ranura_jabon = _ranura_herramienta("pupi_jabon")
			_ranuras.add_child(_ranura_jabon)
			_ranura_manguera = _ranura_herramienta("pupi_manguera")
			_ranuras.add_child(_ranura_manguera)
		"dormitorio":
			_ranuras.add_child(_boton_barra(ARMARIO, "pupi_armario", func() -> void: _alternar_panel("armario")))
			_boton_lampara = _boton_barra(LAMPARA_OFF if _dormida() else LAMPARA_ON, "pupi_lampara", _alternar_lampara)
			_ranuras.add_child(_boton_lampara)
		"juegos":
			_ranuras.add_child(_boton_barra(MANDO, "pupi_juegos", _abrir_juegos))
			var boton_pelota := _boton_barra(PELOTA, "pupi_pelota", _sacar_pelota)
			_ranura_pelota = boton_pelota
			_ranuras.add_child(boton_pelota)
		"laboratorio":
			_ranuras.add_child(_boton_barra(BOTIQUIN, "pupi_botiquin", func() -> void: _alternar_panel("botiquin")))
			_ranuras.add_child(_carrusel("pociones"))
	_ranuras.add_child(_boton_barra(TIENDA, "pupi_tienda", func() -> void: _abrir_tienda(_pestana_tienda())))


func _pestana_tienda() -> String:
	match _cuarto():
		"laboratorio":
			return "pociones"
		"dormitorio":
			return "pelucas"
		"juegos", "bano":
			return "fondos"
	return "comida"


func _boton_barra(icono: Texture2D, texto: String, al_pulsar: Callable) -> Button:
	var boton := PupiUI.boton(tr(texto), 15)
	boton.icon = icono
	boton.expand_icon = true
	boton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boton.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	boton.custom_minimum_size = Vector2(98, 0)
	boton.pressed.connect(func() -> void:
		al_pulsar.call())
	return boton


## Casilla del baño donde descansa una herramienta (no es botón: la
## herramienta se agarra encima).
func _ranura_herramienta(texto: String) -> Control:
	var ranura := Panel.new()
	ranura.add_theme_stylebox_override("panel", PupiUI.caja(PupiUI.VERDE, Color.BLACK, 4, 12, 4))
	PupiUI.tramar(ranura)
	ranura.custom_minimum_size = Vector2(98, 0)
	ranura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nombre := PupiUI.etiqueta(15)
	nombre.text = tr(texto)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	nombre.offset_top = -24.0
	nombre.offset_bottom = -3.0
	ranura.add_child(nombre)
	return ranura


func _centro_de(nodo: Control) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * nodo.get_global_rect().get_center()


## El carrusel: < cosa xN >. La cosa se arrastra a la boca.
func _carrusel(inventario: String) -> Control:
	_carrusel_inventario = inventario
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 0)
	caja.custom_minimum_size = Vector2(128, 0)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 3)
	var izquierda := PupiUI.Flecha.new(false, 30)
	izquierda.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	izquierda.pressed.connect(_girar_carrusel.bind(-1))
	fila.add_child(izquierda)
	_carrusel_casilla = Panel.new()
	_carrusel_casilla.custom_minimum_size = Vector2(58, 58)
	_carrusel_casilla.add_theme_stylebox_override("panel", PupiUI.caja(PupiUI.ROSA_CLARO, Color.BLACK, 3, 10, 0))
	PupiUI.tramar(_carrusel_casilla)
	_carrusel_icono = PupiUI.imagen(null, 50)
	_carrusel_icono.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_carrusel_icono.offset_left = 4.0
	_carrusel_icono.offset_top = 4.0
	_carrusel_icono.offset_right = -4.0
	_carrusel_icono.offset_bottom = -4.0
	_carrusel_casilla.add_child(_carrusel_icono)
	_carrusel_casilla.gui_input.connect(func(event: InputEvent) -> void:
		var id := _elegido(inventario)
		if id == "":
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
				_abrir_tienda(inventario)
			return
		_on_comida_input(event, inventario, id))
	fila.add_child(_carrusel_casilla)
	var derecha := PupiUI.Flecha.new(true, 30)
	derecha.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	derecha.pressed.connect(_girar_carrusel.bind(1))
	fila.add_child(derecha)
	caja.add_child(fila)
	_carrusel_texto = PupiUI.etiqueta(14, Color.WHITE, 5)
	_carrusel_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_carrusel_texto.clip_text = true
	_carrusel_texto.custom_minimum_size.x = 128
	caja.add_child(_carrusel_texto)
	_refrescar_carrusel()
	return caja


## Lo que hay de un inventario (con alguna unidad), en el orden del catálogo.
func _lista(inventario: String) -> Array[String]:
	var orden: Array[String] = PupiCatalogo.ORDEN_COMIDA if inventario == "comida" else PupiCatalogo.ORDEN_POCIONES
	var lista: Array[String] = []
	for id in orden:
		if PupiStats.cantidad(inventario, id) > 0:
			lista.append(id)
	return lista


func _clave_elegida(inventario: String) -> String:
	return "comida_elegida" if inventario == "comida" else "pocion_elegida"


func _elegido(inventario: String) -> String:
	var lista := _lista(inventario)
	if lista.is_empty():
		return ""
	var id: String = GameStats.pupi[_clave_elegida(inventario)]
	if id not in lista:
		id = lista[0]
		GameStats.pupi[_clave_elegida(inventario)] = id
	return id


func _datos(inventario: String, id: String) -> Dictionary:
	return PupiCatalogo.COMIDA[id] if inventario == "comida" else PupiCatalogo.POCIONES[id]


func _girar_carrusel(paso: int) -> void:
	var lista := _lista(_carrusel_inventario)
	if lista.is_empty():
		return
	var i := lista.find(_elegido(_carrusel_inventario))
	GameStats.pupi[_clave_elegida(_carrusel_inventario)] = lista[posmod(i + paso, lista.size())]
	_refrescar_carrusel()
	var t := create_tween()
	_carrusel_icono.pivot_offset = _carrusel_icono.size / 2.0
	t.tween_property(_carrusel_icono, "scale", Vector2(1.2, 0.85), 0.06)
	t.tween_property(_carrusel_icono, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refrescar_carrusel() -> void:
	if _carrusel_inventario == "" or not is_instance_valid(_carrusel_icono):
		return
	var id := _elegido(_carrusel_inventario)
	if id == "":
		_carrusel_icono.texture = TIENDA
		_carrusel_icono.modulate = Color(1, 1, 1, 0.5)
		_carrusel_texto.text = tr("pupi_tienda")
		return
	var datos := _datos(_carrusel_inventario, id)
	_carrusel_icono.texture = datos.tex
	_carrusel_icono.modulate = Color.WHITE
	_carrusel_texto.text = "%s x%d" % [tr(datos.nombre), PupiStats.cantidad(_carrusel_inventario, id)]


## Lo llama la tienda al comprar algo.
func inventario_cambiado() -> void:
	_refrescar_carrusel()
	_vestir()
	if _abierto != "":
		_llenar_panel()


# --- Colocación ------------------------------------------------------------

## Pupi en el hueco entre la barra de arriba y la de abajo (o el panel), con
## los pies siempre en el mismo sitio aunque crezca: más grande cuanto más
## nivel (PupiCatalogo.tamano()).
func _colocar(animado: bool) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var alto_lienzo := LIENZO.y - LIENZO_ARRIBA
	var abajo := size.y - ALTO_BARRA - (ALTO_PANEL if _con_panel() else ALTO_PISTA)
	var alto := maxf(abajo - ALTO_HUD, 40.0)
	var escala_max := minf((size.x - 6.0) / LIENZO.x, alto / alto_lienzo)
	var escala := escala_max * PupiCatalogo.tamano(PupiStats.nivel())
	var pies_y := ALTO_HUD + (alto + alto_lienzo * escala_max) / 2.0 - (LIENZO.y - APOYO.y) * escala_max
	# Con el pivote en APOYO, ese punto queda en position + APOYO a
	# cualquier escala.
	var posicion := Vector2(size.x / 2.0, pies_y) - APOYO
	# (La app se pinta suavizada con mipmaps, texture_filter del .tscn: Pupi
	# puede ir a cualquier escala sin que la trama del dibujo haga cosas raras.)
	# El suelo, siempre donde quedan los pies con el panel cerrado.
	var abajo_cerrado := size.y - ALTO_BARRA - ALTO_PISTA
	var alto_cerrado := maxf(abajo_cerrado - ALTO_HUD, 40.0)
	var escala_cerrado := minf((size.x - 6.0) / LIENZO.x, alto_cerrado / alto_lienzo)
	var pies_cerrado := ALTO_HUD + (alto_cerrado + alto_lienzo * escala_cerrado) / 2.0 - (LIENZO.y - APOYO.y) * escala_cerrado
	_fondo_material.set_shader_parameter("tamano", size)
	_fondo_material.set_shader_parameter("suelo_y", pies_cerrado - 46.0 * escala_cerrado / 0.6)
	if _tween_colocar:
		_tween_colocar.kill()
	if not animado:
		_escala = escala
		_mascota.position = posicion
		_colocar_panel(false)
		return
	_tween_colocar = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween_colocar.tween_property(self, "_escala", escala, 0.35)
	_tween_colocar.tween_property(_mascota, "position", posicion, 0.35)


func _colocar_panel(animado: bool) -> void:
	_panel.size = Vector2(size.x - 16.0, ALTO_PANEL + 16.0)
	var abierto_y := size.y - ALTO_BARRA - ALTO_PANEL
	var cerrado_y := size.y - ALTO_BARRA + 20.0
	var destino := abierto_y if _con_panel() else cerrado_y
	_panel.position.x = 8.0
	if _tween_panel:
		_tween_panel.kill()
	if not animado:
		_panel.position.y = destino
		_panel.visible = _con_panel()
		return
	_panel.visible = true
	_tween_panel = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween_panel.tween_property(_panel, "position:y", destino, 0.28)
	if not _con_panel():
		_tween_panel.tween_callback(_panel.hide)


func _con_panel() -> bool:
	return _abierto != ""


# --- Paneles: nevera, botiquín y armario ----------------------------------

func _alternar_panel(cual: String) -> void:
	if _abierto == cual:
		_cerrar_panel(true)
	else:
		_abrir_panel(cual)


func _abrir_panel(cual: String) -> void:
	var tenia_panel := _con_panel()
	_abierto = cual
	_llenar_panel()
	if not tenia_panel:
		_panel.position.y = size.y - ALTO_BARRA + 20.0
	_colocar_panel(true)
	_colocar(true)


func _cerrar_panel(animado: bool) -> void:
	if _abierto == "":
		return
	_abierto = ""
	_colocar_panel(animado)
	_colocar(animado)


func _llenar_panel() -> void:
	for hijo in _contenido_panel.get_children():
		_contenido_panel.remove_child(hijo)
		hijo.queue_free()
	match _abierto:
		"nevera":
			_llenar_inventario("comida", "pupi_nevera_pista", "pupi_nevera_vacia")
		"botiquin":
			_llenar_inventario("pociones", "pupi_nevera_pista", "pupi_botiquin_vacio")
		"armario":
			_llenar_armario()


func _llenar_inventario(inventario: String, pista: String, vacio: String) -> void:
	var lista := _lista(inventario)
	var titulo := PupiUI.etiqueta(17)
	titulo.text = tr(pista if not lista.is_empty() else vacio)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenido_panel.add_child(titulo)
	if lista.is_empty():
		var ir := PupiUI.boton(tr("pupi_tienda"), 18)
		ir.icon = TIENDA
		ir.expand_icon = true
		ir.custom_minimum_size = Vector2(160, 70)
		ir.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ir.pressed.connect(func() -> void:
			_abrir_tienda(inventario))
		_contenido_panel.add_child(ir)
		return
	var deslizar := ScrollContainer.new()
	# Aquí arrastrar es sacar la comida.
	deslizar.add_to_group(ArrastreScroll.GRUPO_SIN_ARRASTRE)
	deslizar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	deslizar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rejilla := _rejilla()
	for id in lista:
		var datos := _datos(inventario, id)
		var hueco := VBoxContainer.new()
		hueco.add_theme_constant_override("separation", 0)
		var casilla := _casilla(datos.tex, false)
		casilla.gui_input.connect(_on_comida_input.bind(inventario, id))
		var cuantas := PupiUI.etiqueta(14, Color.WHITE, 5)
		cuantas.text = "x%d" % PupiStats.cantidad(inventario, id)
		cuantas.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		cuantas.offset_left = -30.0
		cuantas.offset_top = -22.0
		cuantas.offset_right = -4.0
		cuantas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		casilla.add_child(cuantas)
		hueco.add_child(casilla)
		var nombre := PupiUI.etiqueta(13)
		nombre.text = tr(datos.nombre)
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nombre.clip_text = true
		nombre.custom_minimum_size.x = 66.0
		hueco.add_child(nombre)
		rejilla.add_child(hueco)
	deslizar.add_child(rejilla)
	_contenido_panel.add_child(deslizar)


func _llenar_armario() -> void:
	var pestanas := HBoxContainer.new()
	pestanas.alignment = BoxContainer.ALIGNMENT_CENTER
	pestanas.add_theme_constant_override("separation", 6)
	for p: Array in [["peluca", "pupi_pelucas"], ["traje", "pupi_trajes"], ["personaje", "pupi_personaje"]]:
		var activa: bool = _pestana == p[0]
		var boton := PupiUI.boton(tr(p[1]), 16, PupiUI.VERDE if activa else PupiUI.GRIS)
		PupiUI.pintar_boton(boton, PupiUI.VERDE if activa else PupiUI.GRIS, 3, 10)
		boton.custom_minimum_size = Vector2(84, 30)
		var clave: String = p[0]
		boton.pressed.connect(func() -> void:
			_pestana = clave
			_llenar_panel())
		pestanas.add_child(boton)
	_contenido_panel.add_child(pestanas)

	var rejilla := _rejilla()
	if _pestana == "personaje":
		for id in PupiCatalogo.PERSONAJES:
			_casilla_personaje(rejilla, id)
		# Con los nombres enteros no caben todos: se desliza.
		var deslizar_personajes := ScrollContainer.new()
		deslizar_personajes.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		deslizar_personajes.size_flags_vertical = Control.SIZE_EXPAND_FILL
		deslizar_personajes.add_child(rejilla)
		_contenido_panel.add_child(deslizar_personajes)
		return
	var puesto: String = GameStats.pupi[_pestana]
	var ropa := PupiCatalogo.ropa(_pestana)
	_casilla_armario(rejilla, "", null, puesto == "")
	for clave in PupiCatalogo.orden_ropa(_pestana):
		_casilla_armario(rejilla, clave, ropa[clave].tex, clave == puesto)
	# Con toda la ropa no cabe en el panel: se desliza, como la nevera.
	var deslizar := ScrollContainer.new()
	deslizar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	deslizar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deslizar.add_child(rejilla)
	_contenido_panel.add_child(deslizar)


## Una cara para elegir personaje, con su nombre entero debajo (en dos
## líneas si no cabe).
func _casilla_personaje(rejilla: GridContainer, id: String) -> void:
	var hueco := VBoxContainer.new()
	hueco.add_theme_constant_override("separation", 2)
	var casilla := _casilla(PupiCatalogo.PIELES[id][Cara.NORMAL], id == PupiCatalogo.piel())
	casilla.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			casilla.accept_event()
			if not _arrastre_listas.pulsacion_arrastrada:
				_elegir_personaje(id))
	hueco.add_child(casilla)
	var nombre := PupiUI.etiqueta(12)
	nombre.text = PupiCatalogo.NOMBRE_PERSONAJE[id]
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.custom_minimum_size.x = 66.0
	hueco.add_child(nombre)
	rejilla.add_child(hueco)


func _elegir_personaje(id: String) -> void:
	if PupiCatalogo.piel() == id:
		return
	GameStats.pupi.personaje = id
	_parpados.piel = id
	_parpados.queue_redraw()
	_vestir()
	_llenar_panel()
	_poner_cara(Cara.FELIZ, 0.6)
	_decir_texto(PupiCatalogo.NOMBRE_PERSONAJE[id])
	_aplastar(Vector2(1.12, 0.88))
	GameStats.save_data()


func _rejilla() -> GridContainer:
	var rejilla := GridContainer.new()
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 8)
	rejilla.add_theme_constant_override("v_separation", 6)
	rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	return rejilla


func _casilla(tex: Texture2D, elegida: bool) -> Panel:
	var casilla := Panel.new()
	casilla.custom_minimum_size = Vector2(66, 66)
	casilla.mouse_filter = Control.MOUSE_FILTER_STOP
	casilla.add_theme_stylebox_override("panel",
		PupiUI.caja(PupiUI.ROSA_CLARO, PupiUI.VERDE_OSCURO if elegida else Color.BLACK, 5 if elegida else 3, 10, 0))
	PupiUI.tramar(casilla)
	var dibujo: Control
	if tex:
		dibujo = PupiUI.imagen(tex, 54)
	else:
		dibujo = Cruz.new()
	dibujo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dibujo.offset_left = 6.0
	dibujo.offset_top = 6.0
	dibujo.offset_right = -6.0
	dibujo.offset_bottom = -6.0
	casilla.add_child(dibujo)
	return casilla


func _casilla_armario(rejilla: GridContainer, clave: String, tex: Texture2D, elegida: bool) -> void:
	var casilla := _casilla(null, elegida)
	var tiene := clave == "" or PupiStats.tiene_ropa(_pestana, clave)
	if tex:
		for hijo in casilla.get_children():
			hijo.queue_free()
		var mini := _miniatura(tex)
		casilla.add_child(mini)
		if not tiene:
			mini.modulate = Color(1, 1, 1, 0.35)
			var precio := PupiUI.precio(PupiCatalogo.ropa(_pestana)[clave].precio, 12)
			precio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			precio.offset_top = -20.0
			casilla.add_child(precio)
	casilla.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			casilla.accept_event()
			if _arrastre_listas.pulsacion_arrastrada:
				return
			if tiene:
				_poner(clave)
			else:
				_abrir_tienda("pelucas" if _pestana == "peluca" else "trajes"))
	rejilla.add_child(casilla)


func _miniatura(tex: Texture2D) -> Control:
	var marco := Control.new()
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.clip_contents = true
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.offset_left = 4.0
	marco.offset_top = 4.0
	marco.offset_right = -4.0
	marco.offset_bottom = -4.0
	var lienzo := Control.new()
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.size = LIENZO
	var lado := 58.0
	var escala := lado / maxf(VISTA_ARMARIO.size.x, VISTA_ARMARIO.size.y)
	lienzo.scale = Vector2.ONE * escala
	lienzo.position = Vector2((lado - VISTA_ARMARIO.size.x * escala) / 2.0, 0.0) - VISTA_ARMARIO.position * escala
	marco.add_child(lienzo)
	var silueta := _capa_miniatura(PupiCatalogo.PIELES[PupiCatalogo.piel()][Cara.NORMAL])
	silueta.position.y = BAJADA_CARA
	silueta.modulate = Color(1, 1, 1, 0.35)
	lienzo.add_child(silueta)
	lienzo.add_child(_capa_miniatura(tex))
	return marco


func _capa_miniatura(tex: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = tex
	rect.size = LIENZO
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _poner(clave: String) -> void:
	if GameStats.pupi[_pestana] == clave:
		return
	GameStats.pupi[_pestana] = clave
	_vestir()
	_llenar_panel()
	_poner_cara(Cara.FELIZ, 0.6)
	ropa_cambiada()
	_aplastar(Vector2(1.12, 0.88))
	_cambiar("felicidad", 0.03)
	GameStats.save_data()


## Al cambiarle la ropa (armario o tienda), al azar: "¡qué guapa vas!" o
## "¡me encanta!";
## recién comprada en la tienda, nada (al comprar no suena nada).
func ropa_cambiada(comprada := false) -> void:
	if comprada:
		return
	_decir_voz(SONIDOS_ROPA.pick_random())


## La risa "ahah" (al tocarla, al comer): si ya se está riendo, no empieza otra.
func _reir() -> void:
	if not _sonido_toque.playing and not (_voz.playing and _voz.stream == SONIDO_AHAH):
		_sonido_toque.pitch_scale = PupiUI.tono_ahah()
		_sonido_toque.play()


## En la ducha (enjabonándola o mojándola): "ahah" o "¡me encanta!", sin
## pisarse ni repetirse sin parar.
func _voz_ducha() -> void:
	if _voz.playing or _sonido_toque.playing or _tiempo < _proxima_voz_ducha:
		return
	_proxima_voz_ducha = _tiempo + ESPERA_VOZ_DUCHA
	_decir_voz([SONIDO_AHAH, SONIDO_MENCANTA].pick_random())


## Una voz de Pupi (corta la que estuviera sonando, también el "kebuena").
func _decir_voz(sonido: AudioStream) -> void:
	_sonido_kebuena.stop()
	_voz.stream = sonido
	if sonido == SONIDO_AHAH:
		_voz.pitch_scale = PupiUI.tono_ahah()
	else:
		_voz.pitch_scale = TONO_MENCANTA if sonido == SONIDO_MENCANTA else PupiUI.TONO_VOZ
	_voz.play()


func _vestir() -> void:
	var p: Dictionary = GameStats.pupi
	_cuerpo.texture = PupiCatalogo.PIELES[PupiCatalogo.piel()][Cara.NORMAL]
	_peluca.texture = PupiCatalogo.PELUCAS[p.peluca].tex if p.peluca != "" else null
	_traje.texture = PupiCatalogo.TRAJES[p.traje].tex if p.traje != "" else null
	_graffiti.texture = PupiGraffiti.textura() if p.traje == PupiGraffiti.TRAJE else null


# --- Tienda y juegos (encima de todo) --------------------------------------

func _abrir_tienda(pestana: String) -> void:
	if _encima:
		return
	_cerrar_panel(true)
	var tienda := Tienda.new()
	tienda.app = self
	tienda.cuarto = _cuarto()
	tienda.pestana = pestana
	_poner_encima(tienda)


func _abrir_juegos() -> void:
	if _encima:
		return
	if _dormida():
		return
	if GameStats.pupi.energia < ENERGIA_PARA_JUGAR:
		_decir("pupi_cansada", 2.5)
		_aplastar(Vector2(1.15, 0.85))
		return
	var selector := SelectorJuegos.new()
	selector.elegido.connect(_empezar_juego)
	_poner_encima(selector)


func _empezar_juego(id: String) -> void:
	_cerrar_encima()
	var juego: Minijuego = load(PupiCatalogo.JUEGO[id].script).new()
	juego.id = id
	juego.ronda.connect(_al_acabar_ronda)
	_poner_encima(juego)


## Cada partida: monedas, experiencia (la calcula el minijuego, según su
## nivel), felicidad, y cansa y da hambre.
func _al_acabar_ronda(puntos: int, monedas: int, xp: float) -> void:
	PupiStats.ganar(monedas)
	_cambiar("felicidad", 0.12 + minf(puntos, 50) * 0.003)
	_cambiar("energia", -0.07)
	_cambiar("hambre", -0.04)
	PupiStats.dar_xp(xp)
	GameStats.save_data()


func _poner_encima(nodo: Control) -> void:
	_soltar_arrastre()
	_pulsando = false
	_acariciando = false
	_agarrando_manguera = false
	_encima = nodo
	nodo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if nodo.has_signal("cerrar"):
		nodo.connect("cerrar", _cerrar_encima)
	add_child(nodo)
	nodo.modulate.a = 0.0
	nodo.scale = Vector2.ONE * 0.96
	nodo.pivot_offset = size / 2.0
	var t := create_tween().set_parallel()
	t.tween_property(nodo, "modulate:a", 1.0, 0.15)
	t.tween_property(nodo, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cerrar_encima() -> void:
	if not _encima:
		return
	var nodo := _encima
	_encima = null
	_refrescar_carrusel()
	_vestir()
	GameStats.save_data()
	var t := create_tween()
	t.tween_property(nodo, "modulate:a", 0.0, 0.12)
	t.tween_callback(nodo.queue_free)


# --- Dormir ----------------------------------------------------------------

func _alternar_lampara() -> void:
	if _dormida():
		_despertar()
	else:
		_dormir()


func _dormir() -> void:
	GameStats.pupi.durmiendo = true
	_poner_noche(true, true)
	_decir("pupi_dormida")
	GameStats.save_data()


func _despertar() -> void:
	if not _dormida():
		return
	GameStats.pupi.durmiendo = false
	_poner_noche(false, true)
	_decir_voz(SONIDO_LUZ)
	_aplastar(Vector2(0.9, 1.1))
	if GameStats.pupi.energia > 0.6:
		_decir("pupi_despierta")
	GameStats.save_data()


func _poner_noche(noche: bool, animado: bool) -> void:
	if _boton_lampara:
		_boton_lampara.icon = LAMPARA_OFF if noche else LAMPARA_ON
	_parpados.visible = noche
	if _tween_noche:
		_tween_noche.kill()
	var destino := 1.0 if noche else 0.0
	if not animado:
		_aplicar_noche(destino)
		return
	_tween_noche = create_tween()
	_tween_noche.tween_method(_aplicar_noche, _noche, destino, 0.5)


func _aplicar_noche(v: float) -> void:
	_noche = v
	_fondo_material.set_shader_parameter("noche", v)
	_mascota.modulate = Color(1, 1, 1).lerp(Color(0.42, 0.42, 0.62), v)


func _zzz() -> void:
	var z := PupiUI.etiqueta(randi_range(20, 30), Color.WHITE, 5)
	z.text = "Z"
	var cabeza := _mascota.get_transform() * Vector2(LIENZO.x * 0.62, CUERPO.position.y + 40.0)
	z.position = cabeza
	_capa.add_child(z)
	var t := create_tween().set_parallel()
	t.tween_property(z, "position", cabeza + Vector2(randf_range(20, 60), -randf_range(60, 100)), 1.8)
	t.tween_property(z, "modulate:a", 0.0, 0.8).set_delay(1.0)
	t.chain().tween_callback(z.queue_free)


# --- Aerógrafo (look blanco de Denebola) --------------------------------------

## Sale con el traje blanco de Denebola puesto, en cualquier cuarto menos el
## baño (ahí está la ducha), y no si duerme.
func _hay_aerografo() -> bool:
	return GameStats.pupi.traje == PupiGraffiti.TRAJE and _cuarto() != "bano" and not _dormida() \
		and not _bugueada and _encima == null


func _sitio_aerografo() -> Vector2:
	return Vector2(size.x - _aerografo.size.x - 6.0, ALTO_HUD + 6.0)


func _on_aerografo_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	_aerografo.accept_event()
	if event.pressed:
		_pintando = true
		_ha_pintado = false
		_aerografo.rociando = true
		create_tween().tween_property(_aerografo, "scale", Vector2.ONE * 1.12, 0.1)
	else:
		_soltar_aerografo()


func _soltar_aerografo() -> void:
	if not _pintando:
		return
	_pintando = false
	_aerografo.rociando = false
	_aerografo.queue_redraw()
	_tween_aerografo = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween_aerografo.tween_property(_aerografo, "position", _sitio_aerografo(), 0.35)
	_tween_aerografo.tween_property(_aerografo, "scale", Vector2.ONE, 0.35)
	if _ha_pintado:
		PupiGraffiti.guardar()
		_poner_cara(Cara.FELIZ, 0.8)
		_aplastar(Vector2(1.08, 0.92))


## Agarrado, sigue al dedo (la pintura cae un poco por encima de él) y rocía
## el traje; suelto, descansa arriba a la derecha.
func _procesar_aerografo() -> void:
	var hay := _hay_aerografo()
	if not hay and _pintando:
		_soltar_aerografo()
	_aerografo.visible = hay
	if not hay:
		return
	if not _pintando:
		if not (_tween_aerografo and _tween_aerografo.is_running()):
			_aerografo.position = _sitio_aerografo()
		return
	if not _raton_pulsado:
		_soltar_aerografo()
		return
	var pintura := _raton() + PINTURA_SOBRE_DEDO
	_aerografo.position = pintura - _aerografo.punto_pintura()
	_aerografo.queue_redraw()
	if PupiGraffiti.rociar(_en_lienzo(pintura), RADIO_ROCIADA, GOTAS_ROCIADA):
		PupiGraffiti.actualizar()
		_ha_pintado = true
		if _tiempo >= _proxima_risa_aerografo:
			_proxima_risa_aerografo = _tiempo + randf_range(1.5, 3.0)
			_reir()
			_poner_cara(Cara.CERRADA, 0.3)


# --- Ducha -----------------------------------------------------------------

func _entrar_ducha() -> void:
	_espuma.clear()
	_aclaradas = 0
	_capa_espuma.queue_redraw()
	_agarrando_manguera = false
	_pulsado_antes = true
	_manguera.visible = true
	_manguera.set_physics_process(true)
	_boquilla.visible = true
	_esponja.visible = true
	_esponja.modulate.a = 0.0
	create_tween().tween_property(_esponja, "modulate:a", 1.0, 0.2)
	# Hasta que la barra se coloque, la manguera sale de abajo.
	_punta = Vector2(size.x / 2.0, size.y - ALTO_BARRA / 2.0)
	_manguera.target_override = _punta


func _salir_ducha() -> void:
	if _graffiti_lavado:
		_guardar_graffiti_lavado()
	_manguera.visible = false
	_manguera.set_physics_process(false)
	_boquilla.visible = false
	_agua.emitting = false
	_esponja.visible = false
	_arrastrando_esponja = false
	_agarrando_manguera = false
	_mojando = false
	_espuma.clear()
	_capa_espuma.queue_redraw()


## La manguera sale de abajo, por debajo de su casilla, y descansa dentro
## de ella (de pie, con el tubo escondido tras la barra); la esponja, en la
## suya.
func _colocar_ducha() -> void:
	if not _ranura_manguera or not is_instance_valid(_ranura_manguera):
		return
	var base := Vector2(_centro_de(_ranura_manguera).x, size.y + 50.0)
	_manguera.base_node.position = base
	_manguera._base_position = base
	if not _arrastrando_esponja and is_instance_valid(_ranura_jabon):
		_esponja.position = _sitio_esponja()


func _reposo_manguera() -> Vector2:
	if not is_instance_valid(_ranura_manguera):
		return Vector2(size.x / 2.0, size.y - ALTO_BARRA / 2.0)
	# La boquilla va de la punta hacia arriba: la punta, abajo en la casilla.
	return _centro_de(_ranura_manguera) + Vector2(0.0, 18.0)


func _sitio_esponja() -> Vector2:
	return _centro_de(_ranura_jabon) - _esponja.size / 2.0 + Vector2(0, -10.0)


func _on_esponja_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	_esponja.accept_event()
	if event.pressed:
		_arrastrando_esponja = true
		_frote_esponja = 0.0
		_ultima_esponja = _en_lienzo(_raton())
		create_tween().tween_property(_esponja, "scale", Vector2.ONE * 1.15, 0.1)
	else:
		_arrastrando_esponja = false
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_esponja, "position", _sitio_esponja(), 0.35)
		t.tween_property(_esponja, "scale", Vector2.ONE, 0.35)
		t.tween_property(_esponja, "rotation", 0.0, 0.35)


func _en_lienzo(punto: Vector2) -> Vector2:
	return _mascota.get_transform().affine_inverse() * punto


## Sobre el cuerpo de verdad (no sobre el hueco transparente del lienzo).
func _sobre_cuerpo(en_lienzo: Vector2) -> bool:
	if not CUERPO.has_point(en_lienzo):
		return false
	if not _silueta:
		return true
	var p := Vector2i(en_lienzo - Vector2(0, BAJADA_CARA)).clamp(Vector2i.ZERO, Vector2i(_silueta.get_size()) - Vector2i.ONE)
	return _silueta.get_pixelv(p).a > 0.5


func _procesar_ducha(delta: float) -> void:
	_colocar_ducha()
	var raton := _raton()
	if _arrastrando_esponja:
		_esponja.position = raton - _esponja.size / 2.0
		var en_lienzo := _en_lienzo(raton)
		var paso := en_lienzo.distance_to(_ultima_esponja)
		_ultima_esponja = en_lienzo
		_esponja.rotation = lerpf(_esponja.rotation, clampf(paso * 0.01, -0.3, 0.3) * signf(sin(_tiempo * 18.0)), 0.3)
		if _sobre_cuerpo(en_lienzo):
			_frote_esponja += paso
			if _frote_esponja >= FROTE_POR_POMPA:
				_frote_esponja = 0.0
				_echar_espuma(en_lienzo)

	# Manguera: se agarra pulsando cerca de la boquilla y se suelta al
	# levantar el dedo. Agarrada, sigue al dedo y echa agua.
	var pulsado := _raton_pulsado and _encima == null
	if pulsado and not _pulsado_antes and not _arrastrando_esponja \
			and raton.distance_to(_manguera.punta() + _manguera.direccion() * _boquilla.largo() / 2.0) < RADIO_AGARRE:
		_agarrando_manguera = true
	if not pulsado:
		_agarrando_manguera = false
	_pulsado_antes = pulsado
	var objetivo := _reposo_manguera()
	if _agarrando_manguera:
		objetivo = raton.clamp(Vector2(10, ALTO_HUD), Vector2(size.x - 10, size.y - 10))
	_punta = _punta.lerp(objetivo, 1.0 - exp(-(14.0 if _agarrando_manguera else 7.0) * delta))
	_manguera.target_override = _punta
	var punta := _manguera.punta()
	var dir := _manguera.direccion()
	_boquilla.position = punta
	_boquilla.rotation = dir.angle()
	var chorro := _agarrando_manguera
	var salida := punta + dir * _boquilla.largo()
	_boquilla.chorro = chorro
	_agua.position = salida
	_agua.direction = dir
	_agua.emitting = chorro
	_mojando = false
	if chorro:
		_aclarar(salida, dir, delta)
	elif _graffiti_lavado:
		_guardar_graffiti_lavado()


func _guardar_graffiti_lavado() -> void:
	_graffiti_lavado = false
	PupiGraffiti.guardar()


## Una tanda de jabón donde frota la esponja: pompas de todos los tamaños
## (muchas motitas, bastantes medianas y algún pompón), apelotonadas.
func _echar_espuma(en_lienzo: Vector2) -> void:
	if _espuma.size() >= MAX_ESPUMA:
		return
	for k in randi_range(POMPAS_POR_TANDA.x, POMPAS_POR_TANDA.y):
		if _espuma.size() >= MAX_ESPUMA:
			break
		var r := lerpf(RADIO_POMPA.x, RADIO_POMPA.y, pow(randf(), 2.6))
		var lejos := randf_range(0.0, 46.0) * (1.0 - r / RADIO_POMPA.y * 0.6)
		_espuma.append({"pos": en_lienzo + Vector2.from_angle(randf() * TAU) * lejos * Vector2(1.0, 0.85),
			"r": r,
			"tinte": Color.WHITE.lerp(Color.from_hsv(randf(), 0.25, 1.0), randf() * 0.5)})
	_capa_espuma.queue_redraw()
	_poner_cara(Cara.CERRADA, 0.3)
	_voz_ducha()


## El agua quita las pompas que toca, y solo eso limpia: sin jabón, el
## agua no hace nada.
func _aclarar(desde: Vector2, dir: Vector2, _delta: float) -> void:
	var transformacion := _mascota.get_transform()
	var radio_lienzo := RADIO_ACLARADO / maxf(_mascota.scale.x, 0.01)
	var quitadas := 0
	# Por dónde va el chorro (en el lienzo de Pupi) y la caja que lo abarca:
	# las pompas fuera de la caja ni se miran.
	var chorro := PackedVector2Array()
	var caja := Rect2()
	for k in range(1, 14):
		var t := k * 0.05
		var punto := desde + dir * VELOCIDAD_AGUA * t + Vector2(0, 0.5 * GRAVEDAD_AGUA * t * t)
		var en_lienzo := transformacion.affine_inverse() * punto
		chorro.append(en_lienzo)
		caja = Rect2(en_lienzo, Vector2.ZERO) if k == 1 else caja.expand(en_lienzo)
		if not _mojando and _sobre_cuerpo(en_lienzo):
			_mojando = true
			_voz_ducha()
	caja = caja.grow(radio_lienzo + RADIO_POMPA.y)
	# El agua también quita el graffiti del look blanco de Denebola.
	if GameStats.pupi.traje == PupiGraffiti.TRAJE and PupiGraffiti.lavar(chorro, radio_lienzo):
		PupiGraffiti.actualizar()
		_graffiti_lavado = true
	for i in range(_espuma.size() - 1, -1, -1):
		var pos: Vector2 = _espuma[i].pos
		if not caja.has_point(pos):
			continue
		var alcance := radio_lienzo + float(_espuma[i].r) * 0.5
		for punto in chorro:
			if pos.distance_squared_to(punto) < alcance * alcance:
				_espuma.remove_at(i)
				quitadas += 1
				break
	if quitadas == 0:
		return
	_aclaradas += quitadas
	_cambiar("limpieza", LIMPIA_POMPA * quitadas)
	_capa_espuma.queue_redraw()
	_capa_suciedad.queue_redraw()
	if _espuma.is_empty() and _aclaradas >= 20 and GameStats.pupi.limpieza >= 0.99:
		_aclaradas = 0
		_cambiar("felicidad", 0.15)
		_cambiar("salud", 0.05)
		PupiStats.dar_xp_primera("bano", XP_BANO)
		_decir("pupi_limpia")
		_aplastar(Vector2(1.1, 0.9))
		_kebuena(1.2)
		GameStats.save_data()


## Las manchas: cada una es un pegote de barro con salpicones y, a veces,
## un chorretón; salen según lo sucia que esté (umbral).
func _sembrar_manchas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 12345
	var intentos := 0
	while _manchas.size() < MANCHAS and intentos < 500:
		intentos += 1
		var p := Vector2(azar.randf_range(CUERPO.position.x + 40, CUERPO.end.x - 40),
			azar.randf_range(CUERPO.position.y + 60, CUERPO.end.y - 50))
		if Rect2(150, 150 + BAJADA_CARA, 250, 230).has_point(p) or not _sobre_cuerpo(p):
			continue
		var r := azar.randf_range(16.0, 34.0)
		var lobulos: Array = []
		for k in azar.randi_range(5, 8):
			var a := TAU * k / 7.0 + azar.randf_range(-0.4, 0.4)
			lobulos.append([Vector2.from_angle(a) * r * azar.randf_range(0.45, 0.8), r * azar.randf_range(0.3, 0.55)])
		var gotas: Array = []
		for k in azar.randi_range(3, 6):
			gotas.append([Vector2.from_angle(azar.randf() * TAU) * r * azar.randf_range(1.2, 1.9), azar.randf_range(2.5, 6.0)])
		var chorreton := r * azar.randf_range(0.9, 1.8) if azar.randf() < 0.5 else 0.0
		_manchas.append({"pos": p, "r": r, "lobulos": lobulos, "gotas": gotas, "chorreton": chorreton,
			"tinte": azar.randf(), "umbral": float(_manchas.size()) / MANCHAS * 0.85})


func _dibujar_suciedad(capa: Control) -> void:
	_limpieza_pintada = GameStats.pupi.get("limpieza", 1.0)
	var suciedad: float = 1.0 - GameStats.pupi.get("limpieza", 1.0)
	for mancha: Dictionary in _manchas:
		var fuerza := clampf((suciedad - float(mancha.umbral)) / 0.15, 0.0, 1.0)
		if fuerza <= 0.0:
			continue
		var c: Vector2 = mancha.pos
		var r: float = mancha.r
		var barro := Color("5a3a1a").lerp(Color("4a4a22"), float(mancha.tinte))
		var borde := Color(barro.darkened(0.45), 0.8 * fuerza)
		var cuerpo := Color(barro, 0.82 * fuerza)
		var brillo := Color(barro.lightened(0.35), 0.6 * fuerza)
		# Primero el borde oscuro de todo, luego el relleno y un brillo.
		for pasada in 2:
			var extra := 2.5 if pasada == 0 else 0.0
			var color := borde if pasada == 0 else cuerpo
			capa.draw_circle(c, r * 0.62 + extra, color)
			for l: Array in mancha.lobulos:
				capa.draw_circle(c + l[0], l[1] + extra, color)
			if mancha.chorreton > 0.0:
				var fin := c + Vector2(0, r * 0.4 + float(mancha.chorreton))
				capa.draw_line(c, fin, color, r * 0.32 + extra * 2.0)
				capa.draw_circle(fin, r * 0.24 + extra, color)
			for g: Array in mancha.gotas:
				capa.draw_circle(c + g[0], g[1] + extra * 0.6, color)
		capa.draw_circle(c + Vector2(-r, -r) * 0.22, r * 0.16, brillo)


## Muy sucia: rayas de peste que suben ondulando por encima de la cabeza (en
## su propia capa, que se repinta cada fotograma; las manchas no).
func _dibujar_peste(capa: Control) -> void:
	var suciedad: float = 1.0 - GameStats.pupi.get("limpieza", 1.0)
	if suciedad > 0.65:
		var olor := clampf((suciedad - 0.65) / 0.2, 0.0, 1.0)
		for k in 3:
			var x := LIENZO.x / 2.0 + (k - 1) * 95.0
			var fase := _tiempo * 2.2 + k * 2.1
			var subida := fmod(_tiempo * 30.0 + k * 40.0, 120.0)
			var puntos := PackedVector2Array()
			for i in 14:
				var y := CUERPO.position.y + 20.0 - subida - i * 9.0
				puntos.append(Vector2(x + sin(fase + i * 0.7) * 12.0, y))
			var alfa := olor * (1.0 - subida / 120.0) * 0.9
			capa.draw_polyline(puntos, Color(0.1, 0.3, 0.05, alfa), 9.0, true)
			capa.draw_polyline(puntos, Color(0.55, 0.85, 0.2, alfa), 5.0, true)


## La espuma: por detrás de cada pompa un disco blanco (_texturas_espuma)
## que la une con las de al lado, para que parezca espuma y no pelotas
## sueltas, y encima la burbuja dibujada (BURBUJA). Solo se repinta cuando
## cambia la espuma.
func _dibujar_espuma(capa: Control) -> void:
	if _espuma.is_empty():
		return
	if not _tex_base_espuma:
		_texturas_espuma()
	for pompa: Dictionary in _espuma:
		var r: float = float(pompa.r) * 1.3 + 3.0
		capa.draw_texture_rect(_tex_base_espuma, Rect2(pompa.pos - Vector2(r, r), Vector2(r, r) * 2.0), false)
	for pompa: Dictionary in _espuma:
		var r: float = pompa.r
		capa.draw_texture_rect_region(BURBUJA, Rect2(pompa.pos - Vector2(r, r), Vector2(r, r) * 2.0),
			RECORTE_BURBUJA, pompa.get("tinte", Color.WHITE))


## Dibuja (una vez) el disco blanco de debajo de la espuma, con borde suave.
func _texturas_espuma() -> void:
	const N := 96
	var base := Image.create(N, N, true, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / (N / 2.0) - Vector2.ONE
			var d := p.length()
			var c := Color.WHITE.lerp(Color(0.8, 0.85, 0.93), smoothstep(0.86, 0.96, d))
			c.a = clampf((1.0 - d) * N / 2.0, 0.0, 1.0) * 0.95
			base.set_pixel(x, y, c)
	base.generate_mipmaps()
	_tex_base_espuma = ImageTexture.create_from_image(base)


# --- Pelota ----------------------------------------------------------------

func _sacar_pelota() -> void:
	var desde := _centro_de(_ranura_pelota) if is_instance_valid(_ranura_pelota) else Vector2(size.x / 2.0, size.y - ALTO_BARRA)
	_pelota.lanzar(Vector2(desde.x, size.y - ALTO_BARRA - Pelota.RADIO - 2.0),
		Vector2.from_angle(randf_range(-PI * 0.8, -PI * 0.2)) * Pelota.VELOCIDAD_SALIDA)


func _procesar_pelota(delta: float) -> void:
	_pelota.dedo = _raton()
	var limites := Rect2(0, ALTO_HUD - 40.0, size.x, size.y - ALTO_BARRA - (ALTO_HUD - 40.0))
	_pelota.paso(delta, limites)


# --- Comer y fumar -------------------------------------------------------

func _on_comida_input(event: InputEvent, inventario: String, id: String) -> void:
	if _bugueada or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.pressed:
		_soltar_arrastre()
		GameStats.pupi[_clave_elegida(inventario)] = id
		var nodo := PupiUI.imagen(_datos(inventario, id).tex, 84)
		nodo.size = Vector2(84, 84)
		nodo.pivot_offset = nodo.size / 2.0
		nodo.position = _raton() - nodo.size / 2.0
		_capa.add_child(nodo)
		_arrastre = {"inventario": inventario, "id": id, "nodo": nodo, "desde": _raton()}
		nodo.scale = Vector2.ONE * 0.6
		create_tween().tween_property(nodo, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif not _arrastre.is_empty():
		var nodo: TextureRect = _arrastre.nodo
		var datos := _arrastre.duplicate()
		_arrastre = {}
		if _cerca_de_la_boca(_raton()):
			_dar_de_comer(datos.inventario, datos.id, nodo)
		else:
			_tirar(nodo)
		_refrescar_carrusel()


func _cerca_de_la_boca(punto: Vector2) -> bool:
	return _en_lienzo(punto).distance_to(BOCA) < RADIO_BOCA


func _boca_en_pantalla() -> Vector2:
	return _mascota.get_transform() * BOCA


func _comisura() -> Vector2:
	return PupiCatalogo.COMISURA[PupiCatalogo.piel()] + Vector2(0, BAJADA_CARA)


func _dar_de_comer(inventario: String, id: String, nodo: TextureRect) -> void:
	var datos := _datos(inventario, id)
	if _dormida():
		_decir("pupi_dormida")
		_tirar(nodo)
		return
	if _fumando > 0.0:
		_tirar(nodo)
		return
	if PupiStats.cantidad(inventario, id) <= 0:
		_tirar(nodo)
		return
	if _es_el_bug(id):
		PupiStats.sumar(inventario, id, -1)
		_comer_bug(nodo)
		return
	# Llena no come (las pociones y el piti sí).
	if inventario == "comida" and not datos.get("fumar", false) and GameStats.pupi.hambre >= 0.97:
		_decir("pupi_llena")
		_aplastar(Vector2(0.9, 1.1))
		_tirar(nodo)
		return
	PupiStats.sumar(inventario, id, -1)
	_refrescar_carrusel()
	if _abierto != "":
		_llenar_panel()
	if datos.get("fumar", false):
		var t := create_tween().set_parallel()
		t.tween_property(nodo, "position", _mascota.get_transform() * _comisura() - nodo.size / 2.0, 0.2)
		t.tween_property(nodo, "scale", Vector2.ONE * 0.3, 0.2)
		t.chain().tween_callback(func() -> void:
			nodo.queue_free()
			_fumar(datos))
		return
	var t := create_tween().set_parallel()
	t.tween_property(nodo, "position", _boca_en_pantalla() - nodo.size / 2.0, 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(nodo, "scale", Vector2.ONE * 0.25, 0.18)
	t.chain().tween_callback(func() -> void:
		nodo.queue_free()
		_masticar = 0.75
		_migas(datos.color)
		_aplastar(Vector2(1.14, 0.86))
		_reir()
		_aplicar(datos.efecto)
		# La poción de crecer siempre (es para subir de nivel); lo demás,
		# solo la primera vez que lo prueba.
		if id == "crece":
			PupiStats.dar_xp(float(datos.xp))
		else:
			PupiStats.dar_xp_primera(inventario + "_" + id, float(datos.xp))
		if id == "crece":
			_decir("pupi_crece")
		_kebuena(1.0)
		GameStats.save_data())


## El bug: un caracol con el putón verbenero entero puesto (peluca y traje).
func _es_el_bug(id: String) -> bool:
	return BUG_ACTIVO and id == "caracol" and GameStats.pupi.peluca == "puton" and GameStats.pupi.traje == "puton"


## Se lo come (aunque esté llena) y se bugea: movil_manager.gd lanza el
## crasheo, que llama a caer_y_salir().
func _comer_bug(nodo: TextureRect) -> void:
	_bugueada = true
	_cerrar_panel(true)
	var t := create_tween().set_parallel()
	t.tween_property(nodo, "position", _boca_en_pantalla() - nodo.size / 2.0, 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(nodo, "scale", Vector2.ONE * 0.25, 0.18)
	t.chain().tween_callback(func() -> void:
		nodo.queue_free()
		_masticar = 0.75
		_migas(PupiCatalogo.COMIDA.caracol.color)
		_aplastar(Vector2(1.14, 0.86))
		GameStats.save_data()
		se_bugeo.emit())


## Lo que hace Pupi al bugearse, antes de que crashee el móvil (lo llama
## crash_movil.gd, como el de app_sisifo.gd): mastica, se queda quieta con
## glitch y sale volando del móvil gritando, girando y creciendo, por encima
## de todo (una copia en una capa fuera de la app, en el mismo sitio).
func caer_y_salir() -> void:
	var glitch := ShaderMaterial.new()
	glitch.shader = GLITCH_SHADER
	glitch.set_shader_parameter("intensidad", 0.6)
	for capa: CanvasItem in [_cuerpo, _traje, _peluca]:
		capa.material = glitch
	await get_tree().create_timer(PAUSA_BUG).timeout

	var capa := CanvasLayer.new()
	capa.layer = 100
	get_tree().current_scene.add_child(capa)
	# viaje se mueve y crece; giro, dentro, da vueltas sobre la barriga.
	var viaje := Node2D.new()
	capa.add_child(viaje)
	viaje.transform = _mascota.get_global_transform_with_canvas() * Transform2D(0.0, CUERPO.get_center())
	var giro := Node2D.new()
	viaje.add_child(giro)
	for origen: TextureRect in [_cuerpo, _traje, _peluca]:
		var copia := origen.duplicate() as TextureRect
		copia.position -= CUERPO.get_center()
		giro.add_child(copia)
	_mascota.visible = false
	glitch.set_shader_parameter("intensidad", 1.0)
	_decir_voz(SONIDO_MENCANTA)

	# El grito va derecho (no gira), encima de su cabeza.
	var grito := PanelContainer.new()
	grito.add_theme_stylebox_override("panel", PupiUI.caja(Color.WHITE, Color.BLACK, 3, 14, 10))
	PupiUI.tramar(grito)
	var texto: Label = PupiUI.etiqueta(22)
	texto.text = tr("pupi_bug_grito")
	grito.add_child(texto)
	capa.add_child(grito)
	grito.reset_size()

	var destino := viaje.position + DIRECCION_SALIDA.normalized() * DISTANCIA_SALIDA
	var t := capa.create_tween().set_parallel()
	t.tween_property(viaje, "position", destino, DURACION_SALIDA) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(viaje, "scale", viaje.scale * ESCALA_SALIDA, DURACION_SALIDA) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(giro, "rotation", -TAU * VUELTAS_SALIDA, DURACION_SALIDA)
	t.tween_method(func(_v: float) -> void:
		grito.position = viaje.position - Vector2(grito.size.x / 2.0, grito.size.y + 220.0 * viaje.scale.y),
		0.0, 1.0, DURACION_SALIDA)
	t.chain().tween_callback(capa.queue_free)


## El piti: se le pone en la comisura y se lo fuma a caladas. Al acabar, la
## colilla se cae y le hace efecto.
func _fumar(datos: Dictionary) -> void:
	_fumando = DURACION_PITI
	_proxima_calada = 0.6
	_efecto_piti = datos
	_piti.origen = _comisura()
	_piti.largo = 1.0
	_piti.brasa = 0.0
	_piti.rotation = 0.0
	_piti.position = Vector2.ZERO
	_piti.modulate.a = 1.0
	_piti.visible = true
	_piti.queue_redraw()
	_humo_punta.emitting = true
	_aplastar(Vector2(1.08, 0.92))


func _procesar_piti(delta: float) -> void:
	if _fumando <= 0.0:
		return
	_fumando -= delta
	_piti.largo = lerpf(0.25, 1.0, clampf(_fumando / DURACION_PITI, 0.0, 1.0))
	_proxima_calada -= delta
	if _proxima_calada <= 0.0:
		_proxima_calada = ENTRE_CALADAS
		_calada()
	_piti.brasa = maxf(_piti.brasa - delta * 1.2, 0.0)
	_piti.queue_redraw()
	var xform := _mascota.get_transform()
	_humo_punta.position = xform * _piti.punta()
	_humo_boca.position = xform * _comisura()
	if _fumando <= 0.0:
		_acabar_piti()


func _calada() -> void:
	# Chupa (la brasa se enciende y se hincha) y luego echa el humo.
	var t := create_tween()
	t.tween_property(_piti, "brasa", 1.0, 0.35)
	_aplastar(Vector2(0.96, 1.05))
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if not is_instance_valid(self):
			return
		_humo_boca.restart()
		_humo_boca.emitting = true
		get_tree().create_timer(0.6).timeout.connect(func() -> void: _humo_boca.emitting = false))


func _acabar_piti() -> void:
	_fumando = 0.0
	_humo_punta.emitting = false
	var t := create_tween().set_parallel()
	t.tween_property(_piti, "position:y", 260.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_piti, "rotation", 0.9, 0.6)
	t.tween_property(_piti, "modulate:a", 0.0, 0.6).set_delay(0.2)
	t.chain().tween_callback(func() -> void: _piti.visible = false)
	_aplicar(_efecto_piti.efecto)
	PupiStats.dar_xp_primera("comida_piti", float(_efecto_piti.xp))
	_decir("pupi_tos" if randf() < 0.35 else "pupi_fumar")
	_kebuena(2.2)
	GameStats.save_data()


func _tirar(nodo: TextureRect) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(nodo, "position:y", nodo.position.y + 60.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(nodo, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(nodo.queue_free)


func _soltar_arrastre() -> void:
	if _arrastre.is_empty():
		return
	(_arrastre.nodo as Node).queue_free()
	_arrastre = {}


func _migas(color: Color) -> void:
	var boca := _boca_en_pantalla()
	for k in 10:
		var miga := ColorRect.new()
		var lado := randf_range(3.0, 6.0)
		miga.size = Vector2.ONE * lado
		miga.color = color.lightened(randf_range(-0.15, 0.15))
		miga.mouse_filter = Control.MOUSE_FILTER_IGNORE
		miga.position = boca + Vector2(randf_range(-12.0, 12.0), randf_range(0.0, 8.0))
		_capa.add_child(miga)
		var destino := miga.position + Vector2(randf_range(-45.0, 45.0), randf_range(30.0, 70.0))
		var t := create_tween().set_parallel()
		t.tween_property(miga, "position:x", destino.x, 0.55)
		t.tween_property(miga, "position:y", destino.y, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_property(miga, "modulate:a", 0.0, 0.55).set_delay(0.15)
		t.chain().tween_callback(miga.queue_free)


## "¡Qué buena eres!" (tras comer o mimarla), sin repetirse demasiado.
func _kebuena(retraso: float) -> void:
	if _tiempo - _ultima_kebuena < ESPERA_KEBUENA:
		return
	_ultima_kebuena = _tiempo + retraso
	get_tree().create_timer(retraso).timeout.connect(func() -> void:
		if is_instance_valid(self) and not _dormida():
			_voz.stop()
			_sonido_kebuena.play())


# --- Acariciar -------------------------------------------------------------

func _on_mascota_input(event: InputEvent) -> void:
	if _bugueada:
		return
	if _dormida():
		if event is InputEventMouseButton and event.pressed:
			_decir("pupi_dormida")
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			# Un toque en la barra, el panel (armario, nevera...) o algo abierto
			# encima no es tocarla a ella.
			var en_pantalla: Vector2 = _mascota.get_global_transform() * (event.position as Vector2)
			var en_panel: bool = _panel.visible and _panel.get_global_rect().has_point(en_pantalla)
			if _encima or en_panel or _barra.get_global_rect().has_point(en_pantalla):
				return
			if not CUERPO.has_point(event.position):
				return
			_pulsando = true
			_movido = 0.0
			_frote = 0.0
			_corazones = 0
			_proxima_risa = 0.0
			_mascota.accept_event()
		elif _pulsando:
			if not _acariciando:
				_toque()
			elif _corazones >= 3:
				# (Si "kebuena" acaba de sonar, toca "besando".)
				if randf() < 0.5 or _tiempo - _ultima_kebuena < ESPERA_KEBUENA:
					_decir_voz(SONIDO_BESANDO)
				else:
					_kebuena(0.0)
			_pulsando = false
			_acariciando = false
	elif event is InputEventMouseMotion and _pulsando:
		var paso: float = event.relative.length()
		_movido += paso
		if _movido > 12.0:
			_acariciando = true
		if not _acariciando:
			return
		# Mientras la acarician se ríe cada 1-3 s (la primera, nada más empezar).
		if _tiempo >= _proxima_risa:
			_proxima_risa = _tiempo + randf_range(RISA_CARICIA.x, RISA_CARICIA.y)
			_decir_voz(SONIDO_AHAH)
		_frote += paso
		if _frote >= FROTE_POR_CORAZON:
			_frote -= FROTE_POR_CORAZON
			_corazones += 1
			_corazon(_mascota.get_transform() * (event.position as Vector2))
			_cambiar("felicidad", 0.015)
			PupiStats.dar_xp_primera("caricia", XP_CARICIA)


func _toque() -> void:
	_aplastar(Vector2(1.18, 0.82))
	_poner_cara(Cara.FELIZ, 0.35)
	_cambiar("felicidad", 0.01)
	_reir()


func _corazon(donde: Vector2) -> void:
	var corazon := PupiUI.Corazon.new()
	var lado := randf_range(18.0, 28.0)
	corazon.size = Vector2.ONE * lado
	corazon.pivot_offset = corazon.size / 2.0
	corazon.position = donde - corazon.size / 2.0
	_capa.add_child(corazon)
	var t := create_tween().set_parallel()
	t.tween_property(corazon, "position:y", corazon.position.y - randf_range(50.0, 80.0), 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(corazon, "position:x", corazon.position.x + randf_range(-20.0, 20.0), 0.8)
	t.tween_property(corazon, "scale", Vector2.ONE * 1.3, 0.8).from(Vector2.ONE * 0.4)
	t.tween_property(corazon, "modulate:a", 0.0, 0.4).set_delay(0.4)
	t.chain().tween_callback(corazon.queue_free)


# --- Niveles ---------------------------------------------------------------

func _celebrar_nivel(nivel: int) -> void:
	var cartel := PanelContainer.new()
	cartel.add_theme_stylebox_override("panel", PupiUI.caja(PupiUI.VERDE, Color.BLACK, 5, 20, 14))
	PupiUI.tramar(cartel)
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caja := VBoxContainer.new()
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	var titulo := PupiUI.etiqueta(34, Color.WHITE, 8)
	titulo.text = tr("pupi_nivel") % nivel
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var premio := PupiUI.etiqueta(20)
	premio.text = tr("pupi_mas_monedas") % (PupiStats.PREMIO_NIVEL * nivel)
	premio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(premio)
	cartel.add_child(caja)
	_capa.add_child(cartel)
	cartel.reset_size()
	cartel.position = Vector2((size.x - cartel.size.x) / 2.0, size.y * 0.3)
	cartel.pivot_offset = cartel.size / 2.0
	cartel.scale = Vector2.ZERO
	var t := create_tween()
	t.tween_property(cartel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.8)
	t.tween_property(cartel, "modulate:a", 0.0, 0.4)
	t.tween_callback(cartel.queue_free)
	for k in 14:
		_corazon(Vector2(size.x / 2.0 + randf_range(-140, 140), size.y * 0.42 + randf_range(-60, 60)))
	_poner_cara(Cara.FELIZ, 1.5)
	# Crece.
	_colocar(true)


# --- Animación -------------------------------------------------------------

func _poner_cara(cara: Cara, segundos: float) -> void:
	_cara_temporal = cara
	_cara_hasta = _tiempo + segundos


func _aplastar(forma: Vector2) -> void:
	if _tween_aplaste:
		_tween_aplaste.kill()
	_aplaste = forma
	_tween_aplaste = create_tween()
	_tween_aplaste.tween_property(self, "_aplaste", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _decir(clave: String, segundos := 1.8) -> void:
	_decir_texto(tr(clave), segundos)


func _decir_texto(texto: String, segundos := 1.8) -> void:
	_texto_bocadillo.text = texto
	# En una línea si cabe; si no, en varias con el ancho de la pantalla.
	var ancho := PupiUI.FUENTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 4.0
	var maximo := size.x - 60.0
	if ancho <= maximo:
		_texto_bocadillo.autowrap_mode = TextServer.AUTOWRAP_OFF
		_texto_bocadillo.custom_minimum_size.x = 0.0
	else:
		_texto_bocadillo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_texto_bocadillo.custom_minimum_size.x = maximo
	_texto_bocadillo.size = Vector2.ZERO
	_bocadillo.visible = true
	_bocadillo.size = Vector2.ZERO
	_bocadillo.reset_size()
	var cabeza := _mascota.get_transform() * Vector2(LIENZO.x / 2.0, CUERPO.position.y)
	_bocadillo.position = Vector2(
		clampf(cabeza.x - _bocadillo.size.x / 2.0, 8.0, size.x - _bocadillo.size.x - 8.0),
		maxf(cabeza.y - _bocadillo.size.y - 4.0, ALTO_HUD))
	if _tween_bocadillo:
		_tween_bocadillo.kill()
	_tween_bocadillo = create_tween()
	_tween_bocadillo.tween_property(_bocadillo, "modulate:a", 1.0, 0.15)
	_tween_bocadillo.tween_interval(segundos)
	_tween_bocadillo.tween_property(_bocadillo, "modulate:a", 0.0, 0.3)
	_tween_bocadillo.tween_callback(_bocadillo.hide)


func _process(delta: float) -> void:
	_tiempo += delta
	_pasar_tiempo(delta / 60.0)
	# Las rayas de peste se mueven.
	if GameStats.pupi.limpieza < 0.35:
		_capa_peste.queue_redraw()

	if not _arrastre.is_empty():
		var nodo: TextureRect = _arrastre.nodo
		nodo.position = _raton() - nodo.size / 2.0

	if _encima == null and not _bugueada and _tiempo >= _proxima_queja:
		_proxima_queja = _tiempo + SEGUNDOS_ENTRE_QUEJAS
		var peor := _peor_stat()
		if peor != "" and _masticar <= 0.0 and not _acariciando and not _dormida() and _fumando <= 0.0:
			_decir(QUEJAS[peor])

	if _dormida() and _tiempo >= _proximo_zzz:
		_proximo_zzz = _tiempo + 1.3
		_zzz()

	if _cuarto() == "bano":
		_procesar_ducha(delta)
	elif _cuarto() == "juegos":
		_procesar_pelota(delta)
	_procesar_piti(delta)
	_procesar_aerografo()

	var cara := Cara.NORMAL
	if _dormida() or _fumando > 0.0:
		cara = Cara.NORMAL
	elif _masticar > 0.0:
		_masticar -= delta
		cara = Cara.FELIZ if fmod(_masticar, 0.24) > 0.12 else Cara.CERRADA
	elif _mojando:
		cara = Cara.FELIZ
	elif not _arrastre.is_empty() and _cerca_de_la_boca(_raton()):
		cara = Cara.FELIZ
	elif _acariciando:
		cara = Cara.FELIZ
	elif _tiempo < _cara_hasta:
		cara = _cara_temporal
	var textura: Texture2D = PupiCatalogo.PIELES[PupiCatalogo.piel()][cara]
	if _cuerpo.texture != textura:
		_cuerpo.texture = textura

	# Respira creciendo entera desde los pies (que no se mueven); dormida,
	# más despacio y más hondo. Solo crece (nunca por debajo del tamaño real,
	# que estropearía la trama).
	var ritmo := RITMO_RESPIRAR * (0.55 if _dormida() else 1.0)
	var aire := (1.0 - cos(_tiempo * ritmo)) / 2.0 * (1.6 if _dormida() else 1.0)
	_mascota.scale = (1.0 + HINCHADO * aire) * _aplaste * _escala
