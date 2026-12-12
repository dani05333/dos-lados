extends Node2D
## Dibuja el mapa de hexágonos de una batalla. Solo dibuja: no maneja toques.

const Hex = preload("res://scripts/reglas/hex.gd")
const Tema = preload("res://scripts/tema.gd")

const RADIO := 56.0
const COLOR_BORDE := Color(0, 0, 0, 0.25)
const COLOR_ELEGIDA := Color("#ffd34d")
const COLOR_ALCANCE := Color(1, 1, 1, 0.32)
const COLOR_BLANCO := Color("#ff3b2f")
const COLOR_OBJETIVO := Color("#ffd34d")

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
var objetivo := Vector2i(-1, -1)


func cargar(batalla: Dictionary, tipos_de_terreno: Dictionary) -> void:
	ancho = int(batalla.get("ancho", 0))
	alto = int(batalla.get("alto", 0))
	filas = batalla.get("filas", [])
	terrenos = tipos_de_terreno
	lugares = batalla.get("lugares", [])
	_fuente = Tema.fuente(Tema.FUENTE_TEXTO, 700)
	# Los nombres van en una capa propia, encima del terreno pero debajo de las unidades:
	# las unidades siempre se ven enteras (los nombres son grandes y podrían taparlas).
	if _rotulos == null:
		_rotulos = Node2D.new()
		_rotulos.draw.connect(_dibujar_lugares)
		add_child(_rotulos)
	_rotulos.queue_redraw()
	queue_redraw()


func tamano() -> Vector2:
	return Hex.tamano_mapa(ancho, alto, RADIO)


func dentro(casilla: Vector2i) -> bool:
	return casilla.x >= 0 and casilla.y >= 0 and casilla.x < ancho and casilla.y < alto


## Datos del terreno de una casilla ({} si está fuera del mapa).
func terreno(casilla: Vector2i) -> Dictionary:
	if not dentro(casilla):
		return {}
	var fila: String = filas[casilla.y]
	return terrenos.get(fila[casilla.x], {})


## Cuánto cuesta entrar a cada casilla del mapa (0 = no se puede).
func costos() -> Dictionary:
	var resultado: Dictionary = {}
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			resultado[c] = int(terreno(c).get("movimiento", 0))
	return resultado


func casilla_en(punto: Vector2) -> Vector2i:
	return Hex.desde_punto(punto, RADIO)


func _draw() -> void:
	for y in alto:
		for x in ancho:
			_dibujar_casilla(Vector2i(x, y))
	for c: Vector2i in alcance:
		draw_colored_polygon(Hex.esquinas(c, RADIO, RADIO - 4), COLOR_ALCANCE)
	if dentro(objetivo):
		_dibujar_objetivo(Hex.centro(objetivo, RADIO))
	for c: Vector2i in blancos:
		var aro := Hex.esquinas(c, RADIO, RADIO - 4)
		draw_colored_polygon(aro, Color(COLOR_BLANCO, 0.3))
		aro.append(aro[0])
		draw_polyline(aro, COLOR_BLANCO, 5.0, true)
	if dentro(elegida):
		var borde := Hex.esquinas(elegida, RADIO, RADIO - 3)
		borde.append(borde[0])
		draw_polyline(borde, COLOR_ELEGIDA, 6.0, true)


func _dibujar_casilla(casilla: Vector2i) -> void:
	var t := terreno(casilla)
	var color := Color(t.get("color", "#ff00ff"))
	var esquinas := Hex.esquinas(casilla, RADIO)
	draw_colored_polygon(esquinas, color)
	_dibujar_detalle(t.get("id", ""), Hex.centro(casilla, RADIO), color)
	esquinas.append(esquinas[0])
	draw_polyline(esquinas, COLOR_BORDE, 2.0, true)


## Dibujitos simples para reconocer cada terreno. Después se cambian por arte.
func _dibujar_detalle(id: String, c: Vector2, color: Color) -> void:
	match id:
		"bosque":
			var oscuro := color.darkened(0.35)
			for p in [Vector2(-18, -10), Vector2(14, -14), Vector2(-4, 14), Vector2(20, 12)]:
				draw_circle(c + p, 12.0, oscuro)
		"ciudad":
			var techo := Color("#6e655a")
			for r in [Rect2(-26, -18, 18, 22), Rect2(-4, -26, 16, 30), Rect2(16, -10, 14, 18), Rect2(-14, 10, 26, 14)]:
				draw_rect(Rect2(c + r.position, r.size), techo)
		"rio", "lago":
			var ola := color.lightened(0.25)
			for dy in [-12, 8]:
				draw_polyline(PackedVector2Array([
					c + Vector2(-22, dy), c + Vector2(-8, dy - 6),
					c + Vector2(6, dy), c + Vector2(20, dy - 6),
				]), ola, 3.0, true)
		"pantano":
			var hierba := color.darkened(0.3)
			for p in [Vector2(-18, -6), Vector2(4, -16), Vector2(12, 10), Vector2(-8, 16)]:
				draw_line(c + p, c + p + Vector2(0, -12), hierba, 3.0)
				draw_line(c + p, c + p + Vector2(-6, -9), hierba, 2.0)


func centro_de(casilla: Vector2i) -> Vector2:
	return Hex.centro(casilla, RADIO)


## Una banderita en la esquina de la casilla objetivo y un aro dorado.
func _dibujar_objetivo(c: Vector2) -> void:
	var aro := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		aro.append(c + Vector2(cos(a), sin(a)) * (RADIO - 10))
	draw_polyline(aro, COLOR_OBJETIVO, 4.0, true)
	var asta := c + Vector2(22, -40)
	draw_line(asta, asta + Vector2(0, 34), Color.BLACK, 3.0)
	draw_colored_polygon(PackedVector2Array([asta, asta + Vector2(22, 7), asta + Vector2(0, 14)]), COLOR_OBJETIVO)


## El nombre de cada lugar, sobre el borde de abajo de su casilla, en una etiqueta oscura.
## Se ve siempre del mismo tamaño en la pantalla, aunque se aleje o acerque el mapa.
func _dibujar_lugares() -> void:
	# En la pantalla: TAMANO_ROTULO al acercar; algo menos con el mapa entero, para que no se pisen.
	var en_pantalla := minf(TAMANO_ROTULO, TAMANO_ROTULO * 1.4 * zoom_camara)
	var tamano := int(round(en_pantalla / zoom_camara))
	var margen := Vector2(10, 3) / zoom_camara
	var puestas: Array[Rect2] = []
	for lugar: Dictionary in lugares:
		var c: Array = lugar.get("casilla", [0, 0])
		var centro := Hex.centro(Vector2i(int(c[0]), int(c[1])), RADIO)
		var nombre: String = lugar.get("nombre", "")
		var medida := _fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano)
		var caja := Rect2(centro + Vector2(-medida.x / 2.0, RADIO * 0.87 - medida.y / 2.0) - margen, medida + margen * 2.0)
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
		var base := Vector2(caja.position.x + margen.x, caja.position.y + margen.y + _fuente.get_ascent(tamano))
		_rotulos.draw_string(_fuente, base, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, Color.WHITE)
