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

const RADIO := 56.0
## Las unidades van encima de los nombres de lugares, que van encima de árboles y casas.
const Z_UNIDADES := 2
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

var ancho: int = 0
var alto: int = 0
## Para cada fila, un texto con una letra por casilla (ver data/terrenos.json).
var filas: Array = []
var terrenos: Dictionary = {}
## Nombres de lugares para escribir en el mapa: [{"nombre": "Kutno", "casilla": [x, y]}].
var lugares: Array = []
var _fuente: Font
var _rotulos: Node2D
## El acercamiento de la cámara. Los nombres se dibujan más grandes cuando el mapa se aleja,
## para verse siempre de TAMANO_ROTULO píxeles en la pantalla.
var zoom_camara: float = 1.0:
	set(valor):
		zoom_camara = maxf(valor, 0.01)
		if _rotulos != null:
			_rotulos.queue_redraw()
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


func cargar(batalla: Dictionary, tipos_de_terreno: Dictionary) -> void:
	ancho = int(batalla.get("ancho", 0))
	alto = int(batalla.get("alto", 0))
	filas = batalla.get("filas", [])
	terrenos = tipos_de_terreno
	lugares = batalla.get("lugares", [])
	_fuente = Tema.fuente(Tema.FUENTE_TEXTO, 700)
	# Los nombres van en una capa propia, encima del terreno y de los objetos pero debajo de
	# las unidades: las unidades siempre se ven enteras (los nombres podrían taparlas).
	if _rotulos == null:
		_rotulos = Node2D.new()
		_rotulos.draw.connect(_dibujar_lugares)
		# Encima de los árboles y casas (z 0), debajo de las unidades (Z_UNIDADES).
		_rotulos.z_index = 1
		add_child(_rotulos)
	_rotulos.queue_redraw()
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


# --- Suelo -----------------------------------------------------------------------

func _draw() -> void:
	for y in alto:
		for x in ancho:
			_dibujar_muros(Vector2i(x, y))
	for y in alto:
		for x in ancho:
			_dibujar_suelo(Vector2i(x, y))
	_dibujar_rios()
	for y in alto:
		for x in ancho:
			var borde := esquinas_vista(Vector2i(x, y))
			borde.append(borde[0])
			draw_polyline(borde, COLOR_REJILLA, 1.5, true)
	for c: Vector2i in alcance:
		draw_colored_polygon(esquinas_vista(c, RADIO - 4), COLOR_ALCANCE)
	if dentro(objetivo):
		_dibujar_aro(centro_vista(objetivo), RADIO - 12, COLOR_OBJETIVO, 4.0)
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
		var tierra := COLOR_TIERRA if lado[0] != 0 else COLOR_TIERRA_OSCURA
		draw_colored_polygon(cara, tierra)
		draw_colored_polygon(PackedVector2Array([a, b, b + Vector2(0, 4), a + Vector2(0, 4)]), COLOR_FRANJA)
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
			if id == "llano":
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


## Los ríos son una cinta que une los centros de las casillas de río vecinas.
func _dibujar_rios() -> void:
	var tramos: Array = []
	var sueltos: Array[Vector2] = []
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			if _id_terreno(c) != "rio":
				continue
			var tiene := false
			for v in Hex.vecinos(c):
				var otro := _id_terreno(v)
				if otro != "rio" and otro != "lago":
					continue
				tiene = true
				if otro == "lago":
					tramos.append([centro_vista(c), centro_vista(c).lerp(centro_vista(v), 0.6)])
				elif v.y * ancho + v.x > y * ancho + x:
					# Cada tramo entre dos ríos, una sola vez.
					tramos.append([centro_vista(c), centro_vista(v)])
			if not tiene:
				sueltos.append(centro_vista(c))
	for paso: Array in [[30.0, COLOR_AGUA_BORDE], [24.0, COLOR_AGUA]]:
		var grosor: float = paso[0]
		var color: Color = paso[1]
		for t: Array in tramos:
			draw_line(t[0], t[1], color, grosor, true)
			draw_circle(t[0], grosor / 2.0, color, true, -1.0, true)
			draw_circle(t[1], grosor / 2.0, color, true, -1.0, true)
		for s in sueltos:
			draw_circle(s, grosor * 0.8, color, true, -1.0, true)
	# Reflejos.
	for t: Array in tramos:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var m := a.lerp(b, 0.5)
		var dir := (b - a).normalized() * 6.0
		draw_line(m - dir + Vector2(0, -3), m + dir + Vector2(0, -3), COLOR_AGUA_CLARA, 2.0, true)


func _dibujar_aro(c: Vector2, radio: float, color: Color, grosor: float) -> void:
	var aro := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		aro.append(c + Vector2(cos(a), sin(a) * APLASTADO) * radio)
	draw_polyline(aro, color, grosor, true)


# --- Objetos que sobresalen (árboles, casas, bandera) ---------------------------------

## Pone los objetos del mapa en «capa», que ordena de atrás hacia adelante (y_sort) junto
## con las unidades. Cada objeto queda un pelito más atrás que el centro de su casilla:
## así una unidad parada ahí se dibuja encima.
func poner_objetos(capa: Node2D) -> void:
	var con_nombre: Dictionary = {}
	for lugar: Dictionary in lugares:
		var c: Array = lugar.get("casilla", [0, 0])
		con_nombre[Vector2i(int(c[0]), int(c[1]))] = true
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			match _id_terreno(c):
				"bosque":
					_objeto(capa, c, OBJETO_BOSQUE, Vector2.ZERO, 1.0, _azar(c, 3) < 50)
				"ciudad":
					var espejo := _azar(c, 4) < 50
					var lado := -1.0 if espejo else 1.0
					# Las ciudades con nombre tienen iglesia.
					var atras: Texture2D = OBJETO_IGLESIA if con_nombre.has(c) else OBJETO_CASA_ROJA
					var adelante: Texture2D = OBJETO_CASA_GRIS if con_nombre.has(c) or _azar(c, 5) < 50 else OBJETO_CASA_ROJA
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

## El nombre de cada lugar, sobre el borde de abajo de su casilla, en una etiqueta oscura.
## Se ve siempre del mismo tamaño en la pantalla, aunque se aleje o acerque el mapa.
func _dibujar_lugares() -> void:
	# En la pantalla: TAMANO_ROTULO al acercar; algo menos con el mapa entero, para que no se pisen.
	var en_pantalla := minf(TAMANO_ROTULO, TAMANO_ROTULO * 1.4 * zoom_camara)
	var tamano_letra := int(round(en_pantalla / zoom_camara))
	var margen := Vector2(10, 3) / zoom_camara
	var puestas: Array[Rect2] = []
	for lugar: Dictionary in lugares:
		var c: Array = lugar.get("casilla", [0, 0])
		var centro := centro_vista(Vector2i(int(c[0]), int(c[1])))
		var nombre: String = lugar.get("nombre", "")
		var medida := _fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_letra)
		var caja := Rect2(centro + Vector2(-medida.x / 2.0, RADIO * 0.87 * APLASTADO - medida.y / 2.0) - margen, medida + margen * 2.0)
		# Que no se salga por los costados del mapa (por ejemplo, un lugar en la última columna).
		caja.position.x = clampf(caja.position.x, 0.0, maxf(0.0, tamano().x - caja.size.x))
		# Si choca con un nombre ya puesto, baja hasta quedar libre.
		var choca := true
		while choca:
			choca = false
			for otra in puestas:
				if otra.intersects(caja):
					caja.position.y = otra.end.y + 2.0 / zoom_camara
					choca = true
		puestas.append(caja)
		_rotulos.draw_rect(caja, Color(0.08, 0.09, 0.1, 0.78))
		var base := Vector2(caja.position.x + margen.x, caja.position.y + margen.y + _fuente.get_ascent(tamano_letra))
		_rotulos.draw_string(_fuente, base, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano_letra, Color.WHITE)
