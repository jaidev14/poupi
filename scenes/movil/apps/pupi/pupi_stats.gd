extends Node

## Economía de Pupi (autoload PupiStats), sobre GameStats.pupi (se guarda
## con el resto de la partida):
## - "hambre", "salud", "felicidad", "energia", "limpieza": 0..1 (1 = bien).
## - "fecha": Unix de la última actualización (para lo que pasa fuera).
## - "personaje": la cara elegida en el armario ("" = la del idioma).
## - "peluca", "traje": puestos ("" = nada); "ropa": comprada ("peluca_ana"...).
## - "monedas", "nivel", "xp" (dentro del nivel).
## - "comida", "pociones": {id: cuántas}.
## - "fondos": {cuarto: fondo}; "fondos_comprados": [ids].
## - "cuarto": la habitación en la que está; "durmiendo".
## - "comida_elegida", "pocion_elegida": lo que sale en el carrusel.
## - "records": {juego: puntos}.
## - "dificultad": {juego: nivel del minijuego} (sube al superarlo).
## - "hecho": lo que ya ha dado experiencia (solo da la primera vez).
## - "graffiti": lo pintado con el aerógrafo en el look blanco de Denebola
##   (PNG en base64, PupiGraffiti).

signal monedas_cambiadas
signal xp_cambiada
signal nivel_subido(nivel: int)

const MONEDAS_INICIALES := 300
## Bebidas que antes estaban en la nevera y ahora son pociones: id viejo -> id nuevo.
const BEBIDA_A_POCION := {"champan": "alegria", "energetica": "energia", "dyc": "dyc"}
## Nivel con el que deja el truco pou_cheat (ya ha crecido del todo).
const NIVEL_TRUCO := 15
## Monedas al subir de nivel (por nivel).
const PREMIO_NIVEL := 25
## Ropa que se tiene desde el principio (no el putón: es la del bug).
const ROPA_INICIAL: Array[String] = ["peluca_ana", "traje_ana", "peluca_ru1", "traje_ru1", "peluca_katia",
	"traje_katia", "peluca_trixxie", "traje_trixxie"]


## Rellena lo que falte (partida nueva o guardado de la app vieja) y corrige
## lo que no cuadre.
func preparar() -> void:
	var p: Dictionary = GameStats.pupi
	var inicial := {"hambre": 0.6, "salud": 0.9, "felicidad": 0.5, "energia": 0.7, "limpieza": 0.8,
		"personaje": "", "peluca": "", "traje": "", "ropa": [], "monedas": MONEDAS_INICIALES, "nivel": 1, "xp": 0.0,
		"comida": PupiCatalogo.NEVERA_INICIAL.duplicate(), "pociones": {"salud": 1},
		"fondos": {}, "fondos_comprados": [], "cuarto": "cocina", "durmiendo": false,
		"comida_elegida": "macarron", "pocion_elegida": "salud", "records": {}, "dificultad": {}, "hecho": [], "graffiti": "",
		"fecha": Time.get_unix_time_from_system()}
	for clave: String in inicial:
		if not p.has(clave) or not _mismo_tipo(p[clave], inicial[clave]):
			p[clave] = inicial[clave]
	for s: String in ["hambre", "salud", "felicidad", "energia", "limpieza"]:
		p[s] = clampf(float(p[s]), 0.0, 1.0)
	p.monedas = int(p.monedas)
	p.nivel = maxi(int(p.nivel), 1)
	p.xp = float(p.xp)
	p.fecha = float(p.fecha)
	if not PupiCatalogo.PIELES.has(p.personaje):
		p.personaje = ""
	for prenda: String in ROPA_INICIAL:
		if prenda not in p.ropa:
			p.ropa.append(prenda)
	# La ropa que ya llevaba puesta de antes cuenta como suya.
	for tipo: String in ["peluca", "traje"]:
		if p[tipo] != "" and not PupiCatalogo.ropa(tipo).has(p[tipo]):
			p[tipo] = ""
		if p[tipo] != "" and not tiene_ropa(tipo, p[tipo]):
			p.ropa.append(tipo + "_" + p[tipo])
	for cuarto: String in PupiCatalogo.CUARTOS:
		if not p.fondos.has(cuarto) or not PupiCatalogo.FONDOS.has(p.fondos[cuarto]):
			p.fondos[cuarto] = PupiCatalogo.CUARTO[cuarto].fondo
	if p.cuarto not in PupiCatalogo.CUARTOS:
		p.cuarto = "cocina"
	# Las cantidades del JSON vuelven como float.
	for inventario: String in ["comida", "pociones"]:
		for id: String in p[inventario].keys():
			p[inventario][id] = int(p[inventario][id])
	# Las bebidas que antes eran comida ahora son pociones.
	for viejo: String in BEBIDA_A_POCION:
		if p.comida.has(viejo):
			var nuevo: String = BEBIDA_A_POCION[viejo]
			p.pociones[nuevo] = int(p.pociones.get(nuevo, 0)) + int(p.comida[viejo])
			p.comida.erase(viejo)
	for id: String in p.comida.keys():
		if not PupiCatalogo.COMIDA.has(id):
			p.comida.erase(id)
	for id: String in p.pociones.keys():
		if not PupiCatalogo.POCIONES.has(id):
			p.pociones.erase(id)
	if not PupiCatalogo.COMIDA.has(p.comida_elegida):
		p.comida_elegida = "macarron"
	if not PupiCatalogo.POCIONES.has(p.pocion_elegida):
		p.pocion_elegida = "salud"


## Del JSON los números vuelven siempre como float: int y float valen igual.
func _mismo_tipo(a: Variant, b: Variant) -> bool:
	var numero := [TYPE_INT, TYPE_FLOAT]
	if typeof(a) in numero and typeof(b) in numero:
		return true
	return typeof(a) == typeof(b)


# --- Truco ---------------------------------------------------------------

## El comando de desarrollador pou_cheat (Ajustes, app_config.gd): toda la
## ropa y los fondos, monedas de sobra, nivel NIVEL_TRUCO, la nevera y el
## botiquín llenos y las necesidades a tope.
func desbloquear_todo() -> void:
	preparar()
	var p: Dictionary = GameStats.pupi
	for tipo: String in ["peluca", "traje"]:
		for id: String in PupiCatalogo.ropa(tipo):
			if not tiene_ropa(tipo, id):
				p.ropa.append(tipo + "_" + id)
	for id: String in PupiCatalogo.FONDOS:
		if id not in p.fondos_comprados:
			p.fondos_comprados.append(id)
	for id: String in PupiCatalogo.COMIDA:
		p.comida[id] = maxi(cantidad("comida", id), 20)
	for id: String in PupiCatalogo.POCIONES:
		p.pociones[id] = maxi(cantidad("pociones", id), 10)
	for s: String in ["hambre", "salud", "felicidad", "energia", "limpieza"]:
		p[s] = 1.0
	if nivel() < NIVEL_TRUCO:
		p.nivel = NIVEL_TRUCO
		p.xp = 0.0
		nivel_subido.emit(nivel())
	xp_cambiada.emit()
	GameStats.pupi.monedas = maxi(monedas(), 99999)
	monedas_cambiadas.emit()
	GameStats.save_data()


# --- Monedas --------------------------------------------------------------

func monedas() -> int:
	return int(GameStats.pupi.monedas)


func ganar(cantidad: int) -> void:
	if cantidad == 0:
		return
	GameStats.pupi.monedas = maxi(monedas() + cantidad, 0)
	monedas_cambiadas.emit()


func gastar(cantidad: int) -> bool:
	if monedas() < cantidad:
		return false
	GameStats.pupi.monedas = monedas() - cantidad
	monedas_cambiadas.emit()
	return true


# --- Experiencia ----------------------------------------------------------

func nivel() -> int:
	return int(GameStats.pupi.nivel)


func dar_xp(cantidad: float) -> void:
	if cantidad <= 0.0:
		return
	var p: Dictionary = GameStats.pupi
	p.xp = float(p.xp) + cantidad
	while p.xp >= PupiCatalogo.xp_para(nivel()):
		p.xp -= PupiCatalogo.xp_para(nivel())
		p.nivel = nivel() + 1
		ganar(PREMIO_NIVEL * nivel())
		nivel_subido.emit(nivel())
	xp_cambiada.emit()


## Experiencia solo la primera vez que hace algo ("clave"): dar de comer
## cada comida, ducharla, acariciarla... Lo que sube de nivel de verdad son
## los minijuegos.
func dar_xp_primera(clave: String, cantidad: float) -> void:
	var hecho: Array = GameStats.pupi.hecho
	if clave in hecho:
		return
	hecho.append(clave)
	dar_xp(cantidad)


## Sube "n" niveles de golpe (dando la XP que falta), con sus premios.
func subir_niveles(n: int) -> void:
	var falta := PupiCatalogo.xp_para(nivel()) - float(GameStats.pupi.xp)
	for k in range(1, n):
		falta += PupiCatalogo.xp_para(nivel() + k)
	dar_xp(falta + 0.01)


# --- Inventario -----------------------------------------------------------

func cantidad(inventario: String, id: String) -> int:
	return int(GameStats.pupi[inventario].get(id, 0))


func sumar(inventario: String, id: String, n: int) -> void:
	GameStats.pupi[inventario][id] = maxi(cantidad(inventario, id) + n, 0)


func tiene_ropa(tipo: String, id: String) -> bool:
	return (tipo + "_" + id) in GameStats.pupi.ropa


func tiene_fondo(id: String) -> bool:
	return PupiCatalogo.FONDOS[id].precio == 0 or id in GameStats.pupi.fondos_comprados


func record(juego: String) -> int:
	return int(GameStats.pupi.records.get(juego, 0))


## Nivel de dificultad de un minijuego (1, 2, 3...). Conecta ya iba por
## niveles con el récord: se respeta.
func dificultad(juego: String) -> int:
	var d := int(GameStats.pupi.dificultad.get(juego, 1))
	if juego == "conecta":
		d = maxi(d, record(juego) + 1)
	return maxi(d, 1)


func subir_dificultad(juego: String) -> void:
	GameStats.pupi.dificultad[juego] = dificultad(juego) + 1


## Devuelve true si es récord nuevo.
func apuntar_record(juego: String, puntos: int) -> bool:
	if puntos <= record(juego):
		return false
	GameStats.pupi.records[juego] = puntos
	return true
