extends Node2D
## Dibuja el mapa de hexágonos de una batalla, en vista isométrica (como una maqueta vista
## en diagonal), con el arte de assets/batalla/. Solo dibuja: no maneja toques.
##
## Las reglas siguen usando hexágonos planos (reglas/hex.gd). Para la vista, cada punto se
## «aplasta» en vertical (APLASTADO): así el mapa se ve inclinado, igual que las casillas del arte.
## Los objetos que sobresalen (árboles, casas, la bandera) van en otra capa, ordenados de
## atrás hacia adelante junto con las unidades (ver poner_objetos).

const Hex = preload("res://scripts/reglas/hex.gd")
const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")

const RADIO := 56.0
## Los nombres de lugares van encima de árboles y casas, y debajo de las unidades.
const Z_UNIDADES := 2
const Z_ROTULOS := 1
## La marca del objetivo flota encima de todo, para que ninguna unidad la tape.
const Z_MARCA_OBJETIVO := 3
## La marca del objetivo, en píxeles de pantalla (mide lo mismo con cualquier acercamiento):
## un alfiler dorado con una bandera (tomar) o un escudo (resistir), sobre la cabeza de la unidad.
const MARCA_RADIO := 22.0
const MARCA_ALTO := 56.0
## A qué altura de la casilla va la punta del alfiler (en el mapa): sobre las figuras.
const MARCA_SOBRE_CASILLA := 64.0
## Cada cuánto late el aro del objetivo (segundos).
const LATIDO := 1.6
## Si hay una unidad en un lugar con nombre, el nombre baja hasta debajo de su barra de vida.
const ROTULO_BAJO_UNIDAD := 54.0
## Cuánto se aplasta el mapa en vertical. Es el mismo ángulo de las casillas del arte.
const APLASTADO := 0.59
## Alto del borde de tierra que se ve en el frente del mapa.
const ALTO_MURO := 18.0
## Escala de los objetos del arte: en las imágenes, el hexágono mide 74 px de radio.
const ESCALA_OBJETOS := RADIO / 74.0

const COLOR_REJILLA := Color(0.16, 0.2, 0.06, 0.22)
const COLOR_ELEGIDA := Color("#ffd34d")
const COLOR_ALCANCE := Color(1, 1, 1, 0.3)
const COLOR_BLANCO := Color("#ff3b2f")
const COLOR_OBJETIVO := Color("#ffd34d")
const COLOR_TIERRA := Color("#8f6848")
const COLOR_TIERRA_OSCURA := Color("#6e4d34")
const COLOR_FRANJA := Color("#93ae4f")
const COLOR_TINTA := Color("#2b2620")
const COLOR_AGUA := Color("#5ea5cc")
const COLOR_AGUA_BORDE := Color("#2f5f7c")
const COLOR_AGUA_CLARA := Color("#a9d6ec")
const COLOR_HIELO := Color("#dfeaef")
const COLOR_PIEDRA := Color("#b8ab92")
const COLOR_PIEDRA_JUNTA := Color("#8c7f68")
const COLOR_PIEDRA_BARANDA := Color("#7a6d58")

const SUELO_PASTO := preload("res://assets/batalla/suelo_pasto.png")
const SUELO_TRIGO := preload("res://assets/batalla/suelo_trigo.png")
const SUELO_FARDOS := preload("res://assets/batalla/suelo_fardos.png")
const OBJETO_BOSQUE := preload("res://assets/batalla/objeto_bosque.png")
const OBJETO_CASA_ROJA := preload("res://assets/batalla/objeto_casa_roja.png")
const OBJETO_CASA_GRIS := preload("res://assets/batalla/objeto_casa_gris.png")
const OBJETO_IGLESIA := preload("res://assets/batalla/objeto_iglesia.png")
const OBJETO_BANDERA := preload("res://assets/batalla/objeto_bandera.png")
## Punto de cada imagen de objeto que va sobre el centro de la casilla (todas iguales).
const ANCLA_OBJETO := Vector2(105, 160)
## Casillas y objetos de las hojas de Gemini del 2026-12-16 (tools/batalla/recortar_terreno.py).
## Solo cambian cómo se ve la batalla, no las reglas: una loma sigue siendo «llano» o «bosque».
const SUELOS := {
	"arena": preload("res://assets/batalla/suelo_arena.png"),
	"huellas": preload("res://assets/batalla/suelo_huellas.png"),
	"pedregoso": preload("res://assets/batalla/suelo_pedregoso.png"),
	"duna": preload("res://assets/batalla/suelo_duna.png"),
	"matorral": preload("res://assets/batalla/suelo_matorral.png"),
}
## Para cada suelo de batalla («vista»: {"suelo": ...}), qué casillas salen en un llano, con
## cuántas de cada 100. El llano de siempre es pasto (con algo de trigo).
const LLANOS := {
	"desierto": [["arena", 45], ["huellas", 15], ["matorral", 15], ["pedregoso", 15], ["duna", 10]],
	"arido": [["matorral", 45], ["pedregoso", 40], ["arena", 15]],
}
const OBJETOS := {
	"posicion": preload("res://assets/batalla/objeto_posicion.png"),
	"rocas": preload("res://assets/batalla/objeto_rocas.png"),
	"palmeras": preload("res://assets/batalla/objeto_palmeras.png"),
	"carpa": preload("res://assets/batalla/objeto_carpa.png"),
	"bunker": preload("res://assets/batalla/objeto_bunker.png"),
	"casamata": preload("res://assets/batalla/objeto_casamata.png"),
	"trinchera": preload("res://assets/batalla/objeto_trinchera.png"),
	"loma": preload("res://assets/batalla/objeto_loma.png"),
	"loma_rocosa": preload("res://assets/batalla/objeto_loma_rocosa.png"),
	"crateres": preload("res://assets/batalla/objeto_crateres.png"),
	"alambre": preload("res://assets/batalla/objeto_alambre.png"),
	"ruinas": preload("res://assets/batalla/objeto_ruinas.png"),
}
## El borde de tierra del frente del mapa en el desierto (arena en vez de pasto).
const COLOR_ARENA := Color("#a8845a")
const COLOR_ARENA_OSCURA := Color("#86683f")
const COLOR_FRANJA_ARENA := Color("#e0c28a")

var ancho: int = 0
var alto: int = 0
## Para cada fila, un texto con una letra por casilla (ver data/terrenos.json).
var filas: Array = []
var terrenos: Dictionary = {}
## Nombres de lugares para escribir en el mapa: [{"nombre": "Kutno", "casilla": [x, y]}].
var lugares: Array = []
## Cómo se ve la batalla (campo «vista», opcional): «suelo» («desierto» o «arido»), «ciudad»
## («ruinas») y «objetos» ([{"casilla": [x, y], "objeto": "bunker"}], ver OBJETOS). Un objeto
## de la lista reemplaza lo que la casilla tendría (casas, bosque) o se pone sobre un llano.
var suelo: String = ""
var ciudad: String = ""
var objetos_puestos: Dictionary = {}
## Casillas donde el agua pasa bajo un puente: el terreno «puente» y las ciudades que unen
## dos tramos de un río (Arras, Bergues, la isla de Offard en Saumur, Kalach) o un río con el
## mar. Para cada una, «rio» si el agua es un río o «lago» si cruza un canal ancho o un lago
## (el puente Nuevo de Lese en Sihang, el puente Pegaso), y la dirección del agua ahí.
var _cruces: Dictionary = {}
var _direccion_agua: Dictionary = {}
var _fuente: Font
var _caja_cartel: StyleBoxTexture
var _rotulos: Node2D
## La capa de unidades y objetos (ver poner_objetos) y las casillas con una unidad encima.
var _capa: Node2D
var _ocupadas: Dictionary = {}
## El acercamiento de la cámara. Los nombres se dibujan más grandes cuando el mapa se aleja,
## para verse siempre de TAMANO_ROTULO píxeles en la pantalla.
var zoom_camara: float = 1.0:
	set(valor):
		zoom_camara = maxf(valor, 0.01)
		if _rotulos != null:
			_rotulos.queue_redraw()
		if _marca != null:
			_marca.queue_redraw()
## Tamaño de los nombres de lugares en la pantalla (en píxeles), con cualquier acercamiento.
const TAMANO_ROTULO := 26.0
## La casilla tocada. Vector2i(-1, -1) si no hay ninguna.
var elegida := Vector2i(-1, -1):
	set(valor):
		elegida = valor
		queue_redraw()


## Casillas adonde puede ir la unidad elegida (se pintan más claras).
var alcance: Dictionary = {}:
	set(valor):
		alcance = valor
		queue_redraw()


## Enemigos que la unidad elegida puede atacar (se marcan en rojo).
var blancos: Dictionary = {}:
	set(valor):
		blancos = valor
		queue_redraw()
## La casilla que hay que tomar para ganar.
var objetivo := Vector2i(-1, -1):
	set(valor):
		objetivo = valor
		queue_redraw()
## true si la casilla objetivo hay que defenderla («resistir»): el alfiler lleva un escudo.
var defender: bool = false:
	set(valor):
		defender = valor
		if _marca != null:
			_marca.queue_redraw()
## El objetivo se ve aunque haya una unidad encima: un aro que late en la casilla (debajo de
## las unidades) y un alfiler que flota sobre ellas.
var _latido: Node2D
var _marca: Node2D
var _tiempo: float = 0.0


func cargar(batalla: Dictionary, tipos_de_terreno: Dictionary) -> void:
	ancho = int(batalla.get("ancho", 0))
	alto = int(batalla.get("alto", 0))
	filas = batalla.get("filas", [])
	terrenos = tipos_de_terreno
	lugares = batalla.get("lugares", [])
	var vista: Dictionary = batalla.get("vista", {})
	suelo = str(vista.get("suelo", ""))
	ciudad = str(vista.get("ciudad", ""))
	objetos_puestos = {}
	for o: Dictionary in vista.get("objetos", []):
		var c: Array = o.get("casilla", [0, 0])
		objetos_puestos[Vector2i(int(c[0]), int(c[1]))] = str(o.get("objeto", ""))
	_buscar_cruces()
	_fuente = Tema.fuente(Tema.FUENTE_TEXTO, 700)
	# Los nombres van en una capa propia, debajo de las unidades. Para que una unidad parada
	# en el lugar no tape su nombre, el nombre baja hasta debajo de ella (ver _process).
	if _rotulos == null:
		_rotulos = Node2D.new()
		_rotulos.draw.connect(_dibujar_lugares)
		_rotulos.z_index = Z_ROTULOS
		add_child(_rotulos)
	_rotulos.queue_redraw()
	if _marca == null:
		_latido = Node2D.new()
		_latido.draw.connect(_dibujar_latido)
		_latido.z_index = Z_ROTULOS
		add_child(_latido)
		_marca = Node2D.new()
		_marca.draw.connect(_dibujar_marca)
		_marca.z_index = Z_MARCA_OBJETIVO
		add_child(_marca)
	queue_redraw()


## Centro de una casilla en la vista (aplastado).
static func centro_vista(casilla: Vector2i) -> Vector2:
	var c := Hex.centro(casilla, RADIO)
	return Vector2(c.x, c.y * APLASTADO)


## Las 6 esquinas de una casilla en la vista. «tamano» permite dibujarla más chica.
static func esquinas_vista(casilla: Vector2i, tamano_hex: float = RADIO) -> PackedVector2Array:
	var c := centro_vista(casilla)
	var puntos := PackedVector2Array()
	for i in 6:
		var angulo := deg_to_rad(60.0 * i)
		puntos.append(c + Vector2(cos(angulo), sin(angulo) * APLASTADO) * tamano_hex)
	return puntos


func tamano() -> Vector2:
	var t := Hex.tamano_mapa(ancho, alto, RADIO)
	return Vector2(t.x, t.y * APLASTADO + ALTO_MURO)


func dentro(casilla: Vector2i) -> bool:
	return casilla.x >= 0 and casilla.y >= 0 and casilla.x < ancho and casilla.y < alto


## Datos del terreno de una casilla ({} si está fuera del mapa).
func terreno(casilla: Vector2i) -> Dictionary:
	if not dentro(casilla):
		return {}
	var fila: String = filas[casilla.y]
	return terrenos.get(fila[casilla.x], {})


func _id_terreno(casilla: Vector2i) -> String:
	return str(terreno(casilla).get("id", ""))


## Cuánto cuesta entrar a cada casilla del mapa (0 = no se puede).
func costos() -> Dictionary:
	var resultado: Dictionary = {}
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			resultado[c] = int(terreno(c).get("movimiento", 0))
	return resultado


func casilla_en(punto: Vector2) -> Vector2i:
	return Hex.desde_punto(Vector2(punto.x, punto.y / APLASTADO), RADIO)


func centro_de(casilla: Vector2i) -> Vector2:
	return centro_vista(casilla)


## Un número fijo por casilla (0 a 99), para elegir variantes (trigo, espejo) siempre igual.
static func _azar(casilla: Vector2i, semilla: int = 0) -> int:
	var h := (casilla.x * 73856093) ^ (casilla.y * 19349663) ^ (semilla * 83492791)
	return absi(h) % 100


# --- Puentes ---------------------------------------------------------------------

func _buscar_cruces() -> void:
	_cruces = {}
	_direccion_agua = {}
	# Tramos de río (con los puentes) separados, para saber si una ciudad une dos.
	var tramo: Dictionary = {}
	var numero := 0
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			if tramo.has(c) or not _id_terreno(c) in ["rio", "puente"]:
				continue
			var pila: Array[Vector2i] = [c]
			tramo[c] = numero
			while not pila.is_empty():
				var a: Vector2i = pila.pop_back()
				for v in Hex.vecinos(a):
					if not tramo.has(v) and _id_terreno(v) in ["rio", "puente"]:
						tramo[v] = numero
						pila.append(v)
			numero += 1
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			var id := _id_terreno(c)
			if id != "puente" and id != "ciudad":
				continue
			var vecinos := Hex.vecinos(c)
			var rios: Array[Vector2i] = []
			var tramos_vecinos: Dictionary = {}
			var lagos: Array[int] = []
			for i in 6:
				var v := vecinos[i]
				if tramo.has(v) and _id_terreno(v) == "rio" or id == "ciudad" and tramo.has(v):
					rios.append(v)
					tramos_vecinos[tramo[v]] = true
				elif _id_terreno(v) == "lago":
					lagos.append(i)
			var opuestos := -1
			for i in lagos:
				if (i + 3) % 6 in lagos:
					opuestos = i
			var tipo := ""
			if id == "puente":
				tipo = "rio" if not rios.is_empty() else ("lago" if not lagos.is_empty() else "")
			elif tramos_vecinos.size() >= 2:
				tipo = "rio"
			elif rios.size() >= 1 and not lagos.is_empty() and _punta_suelta(rios[0]):
				tipo = "rio"
			elif rios.is_empty() and opuestos >= 0:
				tipo = "lago"
			if tipo == "":
				continue
			_cruces[c] = tipo
			# Por dónde corre el agua: entre dos vecinos de agua (los más separados).
			var aguas: Array[Vector2] = []
			for v in rios:
				aguas.append(Hex.centro(v, RADIO))
			if tipo == "lago" and opuestos >= 0:
				aguas = [Hex.centro(vecinos[opuestos], RADIO), Hex.centro(vecinos[(opuestos + 3) % 6], RADIO)]
			elif aguas.size() < 2:
				for i in lagos:
					aguas.append(Hex.centro(vecinos[i], RADIO))
			var centro := Hex.centro(c, RADIO)
			var direccion := Vector2.DOWN
			if aguas.size() >= 2:
				var mejor := -1.0
				for i in aguas.size():
					for j in range(i + 1, aguas.size()):
						if aguas[i].distance_to(aguas[j]) > mejor:
							mejor = aguas[i].distance_to(aguas[j])
							direccion = (aguas[j] - aguas[i]).normalized()
			elif aguas.size() == 1:
				direccion = (aguas[0] - centro).normalized()
			_direccion_agua[c] = direccion


func _toca_rio(c: Vector2i) -> bool:
	for v in Hex.vecinos(c):
		if _id_terreno(v) == "rio" or _cruces.get(v, "") == "rio":
			return true
	return false


## Un río que termina en esta casilla (tiene un solo vecino de río y no toca el mar).
func _punta_suelta(c: Vector2i) -> bool:
	var agua := 0
	for v in Hex.vecinos(c):
		var id := _id_terreno(v)
		if id == "rio" or id == "puente":
			agua += 1
		elif id == "lago":
			return false
	return agua <= 1


## El agua ancha bajo un puente que cruza un canal o un lago: una franja de lado a lado.
func _dibujar_agua_ancha(casilla: Vector2i) -> void:
	var c := Hex.centro(casilla, RADIO)
	var d: Vector2 = _direccion_agua[casilla]
	var n := Vector2(-d.y, d.x)
	var largo := RADIO * 1.0
	var ancho_agua := RADIO * 0.86
	var franja := PackedVector2Array()
	for p: Vector2 in [c - d * largo - n * ancho_agua, c + d * largo - n * ancho_agua, c + d * largo + n * ancho_agua, c - d * largo + n * ancho_agua]:
		franja.append(Vector2(p.x, p.y * APLASTADO))
	if _id_terreno(casilla) == "puente":
		draw_colored_polygon(esquinas_vista(casilla), COLOR_AGUA)
	else:
		draw_colored_polygon(franja, COLOR_AGUA)


## El puente de piedra sobre el agua, atravesado a la corriente.
func _dibujar_puente(casilla: Vector2i) -> void:
	var c := Hex.centro(casilla, RADIO)
	var d: Vector2 = _direccion_agua[casilla]
	var n := Vector2(-d.y, d.x)
	if n.x < 0.0:
		n = -n
	var largo := RADIO * (0.86 if _cruces[casilla] == "lago" else 0.72)
	var ancho_puente := 15.0
	var aplastar := func(p: Vector2) -> Vector2: return Vector2(p.x, p.y * APLASTADO)
	var tablero := PackedVector2Array()
	for p: Vector2 in [c - n * largo - d * ancho_puente, c + n * largo - d * ancho_puente, c + n * largo + d * ancho_puente, c - n * largo + d * ancho_puente]:
		tablero.append(aplastar.call(p))
	var sombra := PackedVector2Array()
	for p in tablero:
		sombra.append(p + Vector2(0, 6))
	draw_colored_polygon(sombra, Color(0.1, 0.16, 0.2, 0.45))
	draw_colored_polygon(tablero, COLOR_PIEDRA)
	# Juntas de las piedras, cruzadas al camino.
	for i in range(1, 6):
		var t := -1.0 + i / 3.0
		var a: Vector2 = aplastar.call(c + n * largo * t - d * ancho_puente)
		var b: Vector2 = aplastar.call(c + n * largo * t + d * ancho_puente)
		draw_line(a, b, COLOR_PIEDRA_JUNTA, 1.5, true)
	# Barandas a los dos lados.
	for lado in [-1.0, 1.0]:
		var a: Vector2 = aplastar.call(c - n * (largo + 2.0) + d * ancho_puente * lado)
		var b: Vector2 = aplastar.call(c + n * (largo + 2.0) + d * ancho_puente * lado)
		draw_line(a, b, COLOR_PIEDRA_BARANDA, 5.0, true)
	tablero.append(tablero[0])
	draw_polyline(tablero, COLOR_TINTA, 2.0, true)


## Dónde van las casas de una ciudad partida por el agua: a cada orilla.
func _orillas(casilla: Vector2i) -> Array[Vector2]:
	var d: Vector2 = _direccion_agua[casilla]
	var n := Vector2(d.y, -d.x)
	if n.y < 0.0:
		n = -n
	var lejos := RADIO * 0.5
	var lado := Vector2(n.x * lejos, n.y * lejos * APLASTADO)
	# Si el agua corre casi de lado a lado, las casas quedan una arriba y otra abajo.
	return [-lado, lado]


# --- Suelo -----------------------------------------------------------------------

func _draw() -> void:
	for y in alto:
		for x in ancho:
			_dibujar_muros(Vector2i(x, y))
	for y in alto:
		for x in ancho:
			_dibujar_suelo(Vector2i(x, y))
	for c: Vector2i in _cruces:
		if _cruces[c] == "lago":
			_dibujar_agua_ancha(c)
	_dibujar_rios()
	# El río entra al lago o al mar: el agua quieta va encima, así la boca no deja un borde.
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			if _id_terreno(c) == "lago" and _toca_rio(c):
				draw_colored_polygon(esquinas_vista(c), COLOR_AGUA)
				_dibujar_olas(centro_vista(c))
	for c: Vector2i in _cruces:
		_dibujar_puente(c)
	for y in alto:
		for x in ancho:
			var borde := esquinas_vista(Vector2i(x, y))
			borde.append(borde[0])
			draw_polyline(borde, COLOR_REJILLA, 1.5, true)
	for c: Vector2i in alcance:
		draw_colored_polygon(esquinas_vista(c, RADIO - 4), COLOR_ALCANCE)
	if dentro(objetivo):
		var aro := esquinas_vista(objetivo, RADIO - 8)
		aro.append(aro[0])
		draw_polyline(aro, COLOR_OBJETIVO, 4.0, true)
	for c: Vector2i in blancos:
		var aro := esquinas_vista(c, RADIO - 4)
		draw_colored_polygon(aro, Color(COLOR_BLANCO, 0.3))
		aro.append(aro[0])
		draw_polyline(aro, COLOR_BLANCO, 5.0, true)
	if dentro(elegida):
		var borde := esquinas_vista(elegida, RADIO - 3)
		borde.append(borde[0])
		draw_polyline(borde, COLOR_ELEGIDA, 6.0, true)


## El borde de tierra del frente del mapa (como el costado de las casillas del arte).
func _dibujar_muros(casilla: Vector2i) -> void:
	var esquinas := esquinas_vista(casilla)
	var vecinos := Hex.vecinos(casilla)
	# Lados de abajo: abajo a la derecha (vecino 0), abajo (vecino 5), abajo a la izquierda (vecino 4).
	for lado: Array in [[0, 1, 0], [1, 2, 5], [2, 3, 4]]:
		if dentro(vecinos[lado[2]]):
			continue
		var a := esquinas[lado[0]]
		var b := esquinas[lado[1]]
		var abajo := Vector2(0, ALTO_MURO)
		var cara := PackedVector2Array([a, b, b + abajo, a + abajo])
		var seco := LLANOS.has(suelo)
		var tierra := (COLOR_ARENA if seco else COLOR_TIERRA) if lado[0] != 0 else (COLOR_ARENA_OSCURA if seco else COLOR_TIERRA_OSCURA)
		draw_colored_polygon(cara, tierra)
		draw_colored_polygon(PackedVector2Array([a, b, b + Vector2(0, 4), a + Vector2(0, 4)]), COLOR_FRANJA_ARENA if seco else COLOR_FRANJA)
		cara.append(cara[0])
		draw_polyline(cara, COLOR_TINTA, 2.0, true)


func _dibujar_suelo(casilla: Vector2i) -> void:
	var id := _id_terreno(casilla)
	var esquinas := esquinas_vista(casilla)
	match id:
		"lago":
			draw_colored_polygon(esquinas, COLOR_AGUA)
			_dibujar_olas(centro_vista(casilla))
		"hielo":
			draw_colored_polygon(esquinas, COLOR_HIELO)
			_dibujar_grietas(centro_vista(casilla), casilla)
		_:
			var textura := SUELO_PASTO
			var tinte := Color.WHITE
			if LLANOS.has(suelo) and id != "pantano":
				textura = _suelo_seco(casilla, id)
			elif id == "llano":
				# Algunos llanos son campos de trigo, solo para que el campo se vea vivo.
				var n := _azar(casilla)
				if n < 12:
					textura = SUELO_TRIGO
				elif n < 17:
					textura = SUELO_FARDOS
			elif id == "pantano":
				tinte = Color(0.78, 0.86, 0.8)
			var espejo := _azar(casilla, 1) < 50
			var uvs := PackedVector2Array()
			var c := centro_vista(casilla)
			for p in esquinas:
				var local := p - c
				var u := local.x / (2.0 * RADIO) + 0.5
				uvs.append(Vector2(1.0 - u if espejo else u, local.y / (2.0 * 0.866 * RADIO * APLASTADO) + 0.5))
			draw_polygon(esquinas, PackedColorArray([tinte]), uvs, textura)
			if id == "pantano":
				_dibujar_pantano(c)


## La casilla de un suelo seco: los llanos varían (ver LLANOS); bajo las rocas, lomas y casas,
## suelo pedregoso o arena.
func _suelo_seco(casilla: Vector2i, id: String) -> Texture2D:
	if id == "bosque":
		return SUELOS["pedregoso"] if suelo == "desierto" else SUELOS["matorral"]
	if id != "llano":
		return SUELOS["arena"]
	var n := _azar(casilla)
	for opcion: Array in LLANOS[suelo]:
		n -= int(opcion[1])
		if n < 0:
			return SUELOS[opcion[0]]
	return SUELOS["arena"]


func _dibujar_olas(c: Vector2) -> void:
	for d: Vector2 in [Vector2(-16, -8), Vector2(10, 6)]:
		var p := c + d
		draw_polyline(PackedVector2Array([p, p + Vector2(7, -3), p + Vector2(14, 0), p + Vector2(21, -3)]),
			COLOR_AGUA_CLARA, 2.0, true)


func _dibujar_grietas(c: Vector2, casilla: Vector2i) -> void:
	var giro := float(_azar(casilla, 2)) / 100.0 * TAU
	for i in 3:
		var a := giro + TAU * i / 3.0
		var fin := c + Vector2(cos(a), sin(a) * APLASTADO) * 34.0
		var medio := c.lerp(fin, 0.5) + Vector2(4, -2)
		draw_polyline(PackedVector2Array([c, medio, fin]), Color("#9fb6c4"), 1.5, true)


## Charquitos y juncos.
func _dibujar_pantano(c: Vector2) -> void:
	for d: Vector2 in [Vector2(-18, -6), Vector2(16, 8)]:
		var charco := PackedVector2Array()
		for i in 16:
			var a := TAU * i / 16.0
			charco.append(c + d + Vector2(cos(a) * 13.0, sin(a) * 6.0))
		draw_colored_polygon(charco, Color("#6f9aa6"))
		charco.append(charco[0])
		draw_polyline(charco, Color("#3f5f5f"), 1.5, true)
	for d: Vector2 in [Vector2(-2, -10), Vector2(4, -12), Vector2(-26, 6), Vector2(28, -2)]:
		draw_line(c + d, c + d + Vector2(-2, -12), Color("#4d6a2c"), 2.0, true)
		draw_line(c + d, c + d + Vector2(4, -10), Color("#4d6a2c"), 2.0, true)


## Los ríos: en cada casilla de río, el agua entra por el medio de un lado y sale por el
## medio de otro, con una curva que pasa por el centro. Así el río corre seguido de casilla
## en casilla. Si tres casillas de río se tocan entre sí, se une solo una vez cada una (para
## que no se armen triángulos). Un río que llega al borde del mapa sigue hasta el borde (y
## cae por el borde de tierra si es el de abajo); uno que llega a un lago entra en él.
func _dibujar_rios() -> void:
	var curvas := _curvas_de_rios()
	var puntas: Array[Vector2] = []
	for curva: PackedVector2Array in curvas:
		puntas.append(curva[0])
		puntas.append(curva[curva.size() - 1])
	# Donde el río cae por el borde de tierra de abajo, el agua llega justo hasta el final.
	var cascadas: Array[PackedVector2Array] = []
	for p in puntas:
		if _casilla_debajo_fuera(p):
			cascadas.append(PackedVector2Array([p, p + Vector2(0, ALTO_MURO)]))
	for paso: Array in [[30.0, COLOR_AGUA_BORDE], [22.0, COLOR_AGUA]]:
		var grosor: float = paso[0]
		var tinta: Color = paso[1]
		for curva: PackedVector2Array in curvas:
			draw_polyline(curva, tinta, grosor, true)
		for p in puntas:
			draw_circle(p, grosor / 2.0, tinta, true, -1.0, true)
		for cascada in cascadas:
			draw_polyline(cascada, tinta, grosor, true)
	# Reflejos: rayitas claras a lo largo del agua.
	for curva: PackedVector2Array in curvas:
		for i in range(2, curva.size() - 2, 5):
			var dir := (curva[i + 1] - curva[i - 1]).normalized()
			var lado := Vector2(-dir.y, dir.x) * 4.0
			draw_line(curva[i] - dir * 5.0 + lado, curva[i] + dir * 5.0 + lado, COLOR_AGUA_CLARA, 2.0, true)


## Las curvas de agua de todos los ríos, ya aplastadas para la vista.
func _curvas_de_rios() -> Array[PackedVector2Array]:
	var rios: Array[Vector2i] = []
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			if _id_terreno(c) == "rio" or _cruces.get(c, "") == "rio":
				rios.append(c)
	# Tramos entre ríos vecinos, sin cerrar vueltas (como un árbol): primero los de las
	# casillas con menos vecinos de río, que son los que siguen el curso del río.
	var vecinos_rio: Dictionary = {}
	for c in rios:
		var lista: Array[Vector2i] = []
		for v in Hex.vecinos(c):
			if _id_terreno(v) == "rio" or _cruces.get(v, "") == "rio":
				lista.append(v)
		vecinos_rio[c] = lista
	var tramos: Array = []
	for c in rios:
		for v: Vector2i in vecinos_rio[c]:
			if v.y * ancho + v.x > c.y * ancho + c.x:
				tramos.append([c, v])
	tramos.sort_custom(func(t1: Array, t2: Array) -> bool:
		var a1: int = vecinos_rio[t1[0]].size() + vecinos_rio[t1[1]].size()
		var a2: int = vecinos_rio[t2[0]].size() + vecinos_rio[t2[1]].size()
		return a1 < a2)
	var grupo: Dictionary = {}
	for c in rios:
		grupo[c] = c
	var puertas: Dictionary = {}
	for c in rios:
		puertas[c] = []
	for t: Array in tramos:
		var g1: Vector2i = _raiz(grupo, t[0])
		var g2: Vector2i = _raiz(grupo, t[1])
		if g1 == g2:
			continue
		grupo[g1] = g2
		var medio := (Hex.centro(t[0], RADIO) + Hex.centro(t[1], RADIO)) * 0.5
		puertas[t[0]].append(medio)
		puertas[t[1]].append(medio)
	# Lagos y bordes del mapa.
	for c in rios:
		var centro := Hex.centro(c, RADIO)
		if _cruces.has(c):
			# Una ciudad en la boca del río (Gravelinas, Nieuport): el agua sale al mar por
			# un solo lado, el más derecho desde donde llega el río.
			var llega_rio: Vector2 = (puertas[c][0] - centro).normalized() if puertas[c].size() == 1 else Vector2.ZERO
			var mejor_lago := Vector2i(-99, -99)
			var mejor_recto := 2.0
			for v in Hex.vecinos(c):
				if _id_terreno(v) == "lago":
					var recto := (Hex.centro(v, RADIO) - centro).normalized().dot(llega_rio)
					if recto < mejor_recto:
						mejor_recto = recto
						mejor_lago = v
			if mejor_lago != Vector2i(-99, -99) and puertas[c].size() < 2:
				puertas[c].append(centro.lerp(Hex.centro(mejor_lago, RADIO), 0.65))
		else:
			for v in Hex.vecinos(c):
				if _id_terreno(v) == "lago":
					puertas[c].append(centro.lerp(Hex.centro(v, RADIO), 0.65))
		if puertas[c].size() >= 2:
			continue
		# Un extremo del río: si está en el borde del mapa, sigue hasta el borde, del lado
		# más opuesto a por donde llega el agua.
		var llega: Vector2 = (puertas[c][0] - centro).normalized() if puertas[c].size() == 1 else Vector2.ZERO
		var mejor := Vector2i(-99, -99)
		var mejor_valor := 2.0
		for v in Hex.vecinos(c):
			if dentro(v):
				continue
			var valor := (Hex.centro(v, RADIO) - centro).normalized().dot(llega)
			if valor < mejor_valor:
				mejor_valor = valor
				mejor = v
		if mejor != Vector2i(-99, -99) and mejor_valor < 0.6:
			puertas[c].append((centro + Hex.centro(mejor, RADIO)) * 0.5)
	var curvas: Array[PackedVector2Array] = []
	for c in rios:
		var centro := Hex.centro(c, RADIO)
		var lista: Array = puertas[c]
		if lista.size() == 2:
			curvas.append(_curva(lista[0], centro, lista[1]))
		else:
			# Nacimiento, cruce de ríos o casilla de río suelta: cada puerta va al centro.
			for p: Vector2 in lista:
				curvas.append(_curva(p, centro.lerp(p, 0.3), centro))
			if lista.is_empty():
				curvas.append(_curva(centro + Vector2(-RADIO * 0.4, 0), centro, centro + Vector2(RADIO * 0.4, 0)))
	return curvas


## Si un punto (ya aplastado) está en un lado de abajo del mapa, donde se ve el borde de tierra.
func _casilla_debajo_fuera(p: Vector2) -> bool:
	var arriba := casilla_en(p + Vector2(0, -4))
	var abajo := casilla_en(p + Vector2(0, 4))
	return dentro(arriba) and not dentro(abajo)


static func _raiz(grupo: Dictionary, c: Vector2i) -> Vector2i:
	while grupo[c] != c:
		c = grupo[c]
	return c


## Curva suave de «desde» a «hasta» que pasa cerca de «por», aplastada para la vista.
static func _curva(desde: Vector2, por: Vector2, hasta: Vector2) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var p := desde * (1.0 - t) * (1.0 - t) + por * 2.0 * t * (1.0 - t) + hasta * t * t
		puntos.append(Vector2(p.x, p.y * APLASTADO))
	return puntos


# --- Objetos que sobresalen (árboles, casas, bandera) ---------------------------------

## Pone los objetos del mapa en «capa», que ordena de atrás hacia adelante (y_sort) junto
## con las unidades. Cada objeto queda un pelito más atrás que el centro de su casilla:
## así una unidad parada ahí se dibuja encima.
func poner_objetos(capa: Node2D) -> void:
	_capa = capa
	var con_nombre: Dictionary = {}
	for lugar: Dictionary in lugares:
		var c: Array = lugar.get("casilla", [0, 0])
		con_nombre[Vector2i(int(c[0]), int(c[1]))] = true
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			if objetos_puestos.has(c) and OBJETOS.has(objetos_puestos[c]):
				_objeto(capa, c, OBJETOS[objetos_puestos[c]], Vector2.ZERO, 1.0, _azar(c, 3) < 50)
				continue
			match _id_terreno(c):
				"bosque" when suelo == "desierto":
					_objeto(capa, c, OBJETOS["rocas"], Vector2.ZERO, 0.9, _azar(c, 3) < 50)
				"bosque" when suelo == "arido":
					var cual: String = "loma" if _azar(c, 6) < 50 else "loma_rocosa"
					_objeto(capa, c, OBJETOS[cual], Vector2.ZERO, 1.0, _azar(c, 3) < 50)
				"ciudad" when ciudad == "ruinas":
					var espejo := _azar(c, 4) < 50
					var lado := -1.0 if espejo else 1.0
					_objeto(capa, c, OBJETOS["ruinas"], Vector2(-12 * lado, -6), 0.8, espejo)
					_objeto(capa, c, OBJETOS["ruinas"], Vector2(16 * lado, 8), 0.62, not espejo)
				"bosque":
					_objeto(capa, c, OBJETO_BOSQUE, Vector2.ZERO, 1.0, _azar(c, 3) < 50)
				"ciudad":
					var espejo := _azar(c, 4) < 50
					var lado := -1.0 if espejo else 1.0
					# Las ciudades con nombre tienen iglesia.
					var atras: Texture2D = OBJETO_IGLESIA if con_nombre.has(c) else OBJETO_CASA_ROJA
					var adelante: Texture2D = OBJETO_CASA_GRIS if con_nombre.has(c) or _azar(c, 5) < 50 else OBJETO_CASA_ROJA
					if _cruces.has(c):
						var orillas := _orillas(c)
						_objeto(capa, c, atras, orillas[0], 0.56, espejo)
						_objeto(capa, c, adelante, orillas[1], 0.5, not espejo)
						continue
					_objeto(capa, c, atras, Vector2(-18 * lado, -8), 0.62, espejo)
					_objeto(capa, c, adelante, Vector2(20 * lado, 7), 0.56, not espejo)
	if dentro(objetivo):
		_objeto(capa, objetivo, OBJETO_BANDERA, Vector2(30, -14), 0.62, false)


func _objeto(capa: Node2D, casilla: Vector2i, textura: Texture2D, desplazado: Vector2, escala: float, espejo: bool) -> void:
	var nodo := Node2D.new()
	# Para el orden: casi el centro de la casilla (un poco antes que las unidades).
	var orden_y := minf(desplazado.y, 0.0) - 2.0
	nodo.position = centro_vista(casilla) + Vector2(desplazado.x, orden_y)
	var dibujo := Sprite2D.new()
	dibujo.texture = textura
	dibujo.centered = false
	dibujo.flip_h = espejo
	var ancla := ANCLA_OBJETO
	if espejo:
		ancla.x = textura.get_width() - ancla.x
	dibujo.offset = -ancla
	dibujo.scale = Vector2.ONE * ESCALA_OBJETOS * escala
	dibujo.position = Vector2(0, desplazado.y - orden_y)
	nodo.add_child(dibujo)
	capa.add_child(nodo)


# --- Nombres de lugares ------------------------------------------------------------

## Si cambiaron las casillas con unidades, vuelve a acomodar los nombres.
func _process(delta: float) -> void:
	if _marca != null and dentro(objetivo):
		_tiempo += delta
		_latido.queue_redraw()
		_marca.queue_redraw()
	if _capa == null:
		return
	var ahora: Dictionary = {}
	for hijo in _capa.get_children():
		var c: Variant = hijo.get("casilla")
		if c is Vector2i and not hijo.is_queued_for_deletion():
			ahora[c] = true
	if ahora != _ocupadas:
		_ocupadas = ahora
		_rotulos.queue_redraw()


## El aro que late en la casilla objetivo: la casilla se tiñe de dorado y un aro crece y se
## apaga, una y otra vez. Va debajo de las unidades.
func _dibujar_latido() -> void:
	if not dentro(objetivo):
		return
	_latido.draw_colored_polygon(esquinas_vista(objetivo, RADIO - 4), Color(COLOR_OBJETIVO, 0.22))
	var fase := fmod(_tiempo, LATIDO) / LATIDO
	var aro := esquinas_vista(objetivo, lerpf(RADIO * 0.55, RADIO * 1.15, fase))
	aro.append(aro[0])
	_latido.draw_polyline(aro, Color(COLOR_OBJETIVO, 0.9 * (1.0 - fase)), 5.0, true)


## El alfiler dorado sobre la casilla objetivo: se ve siempre del mismo tamaño en la pantalla y
## sube y baja un poco, para que se note aunque haya una unidad (o varias figuras) encima.
func _dibujar_marca() -> void:
	if not dentro(objetivo):
		return
	var a_mundo := 1.0 / zoom_camara
	var punta := centro_vista(objetivo) - Vector2(0, MARCA_SOBRE_CASILLA)
	var vaiven := sin(_tiempo * TAU / LATIDO) * 4.0
	_marca.draw_set_transform(punta, 0.0, Vector2(a_mundo, a_mundo))
	var centro := Vector2(0, -MARCA_ALTO + MARCA_RADIO + vaiven)
	# Sombra, punta y círculo con borde oscuro.
	_marca.draw_circle(centro + Vector2(2, 3), MARCA_RADIO + 3.0, Color(0, 0, 0, 0.35))
	var pico := PackedVector2Array([centro + Vector2(-MARCA_RADIO * 0.62, MARCA_RADIO * 0.62),
		centro + Vector2(MARCA_RADIO * 0.62, MARCA_RADIO * 0.62), Vector2(0, vaiven)])
	_marca.draw_colored_polygon(pico, COLOR_TINTA)
	_marca.draw_circle(centro, MARCA_RADIO + 3.0, COLOR_TINTA)
	_marca.draw_circle(centro, MARCA_RADIO, COLOR_OBJETIVO)
	if defender:
		var escudo := PackedVector2Array([centro + Vector2(-11, -12), centro + Vector2(11, -12),
			centro + Vector2(11, 1), centro + Vector2(0, 13), centro + Vector2(-11, 1)])
		_marca.draw_colored_polygon(escudo, COLOR_TINTA)
	else:
		_marca.draw_line(centro + Vector2(-8, -13), centro + Vector2(-8, 13), COLOR_TINTA, 3.5)
		_marca.draw_colored_polygon(PackedVector2Array([centro + Vector2(-8, -13),
			centro + Vector2(12, -7), centro + Vector2(-8, -1)]), COLOR_TINTA)
	_marca.draw_set_transform(Vector2.ZERO)


## El nombre de cada lugar, sobre el borde de abajo de su casilla, en un cartelito de metal
## (assets/interfaz/cartel.png). Se ve siempre del mismo tamaño en la pantalla, aunque se aleje
## o acerque el mapa: se calcula en pixeles de pantalla y se dibuja achicado por el zoom.
func _dibujar_lugares() -> void:
	if _caja_cartel == null:
		_caja_cartel = Marcos.caja("cartel")
	# En la pantalla: TAMANO_ROTULO al acercar; algo menos con el mapa entero, para que no se pisen.
	var tamano_letra := int(round(minf(TAMANO_ROTULO, TAMANO_ROTULO * 1.4 * zoom_camara)))
	var a_mundo := 1.0 / zoom_camara
	var margen := Vector2(24, 7)
	var puestas: Array[Rect2] = []
	for lugar: Dictionary in lugares:
		var c: Array = lugar.get("casilla", [0, 0])
		var casilla := Vector2i(int(c[0]), int(c[1]))
		var centro := centro_vista(casilla)
		var nombre: String = lugar.get("nombre", "")
		var medida := _fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_letra)
		var tam := (medida + margen * 2.0) * a_mundo
		var caja := Rect2(centro + Vector2(-tam.x / 2.0, RADIO * 0.87 * APLASTADO - tam.y / 2.0), tam)
		if _ocupadas.has(casilla):
			caja.position.y = centro.y + ROTULO_BAJO_UNIDAD
		# Que no se salga por los costados del mapa (por ejemplo, un lugar en la última columna).
		caja.position.x = clampf(caja.position.x, 0.0, maxf(0.0, tamano().x - caja.size.x))
		# Si choca con un nombre ya puesto, baja hasta quedar libre.
		var choca := true
		while choca:
			choca = false
			for otra in puestas:
				if otra.intersects(caja):
					caja.position.y = otra.end.y + 2.0 * a_mundo
					choca = true
		puestas.append(caja)
		_rotulos.draw_set_transform(caja.position, 0.0, Vector2(a_mundo, a_mundo))
		_rotulos.draw_style_box(_caja_cartel, Rect2(Vector2.ZERO, medida + margen * 2.0))
		var base := Vector2(margen.x, margen.y + _fuente.get_ascent(tamano_letra))
		_rotulos.draw_string(_fuente, base + Vector2(0, 2), nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_letra, Color(0, 0, 0, 0.7))
		_rotulos.draw_string(_fuente, base, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_letra, Marcos.TEXTO_CLARO)
	_rotulos.draw_set_transform(Vector2.ZERO)
