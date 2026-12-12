extends Control
## El mapa de Europa de la pantalla de inicio: costas, los países de 1939 con su color y su
## nombre, una grilla suave de meridianos y paralelos, y un marcador por batalla.
## Proyección simple: longitud y latitud como x e y, con la longitud achicada por el coseno
## de la latitud media (así Europa no se ve estirada).

const Marcador = preload("res://scripts/inicio/marcador.gd")

const MAR := Color("#2d4651")
const TIERRA := Color("#d8ceb2")
const COSTA := Color("#6f6450")
const GRILLA := Color(1, 1, 1, 0.07)
const FRONTERA := Color(0.22, 0.19, 0.15, 0.55)
const NOMBRE_PAIS := Color(0.16, 0.14, 0.11, 0.7)
const TAMANO_NOMBRE := 20

signal batalla_elegida(id: String)

## [oeste, sur, este, norte] en grados.
var limites: Array = [-12.0, 34.0, 42.0, 71.0]
var _tierras: Array = []
## Las tierras ya pasadas a píxeles (se recalculan si cambia el tamaño).
var _tierras_en_pantalla: Array[PackedVector2Array] = []
var _marcadores: Array[Marcador] = []
## Una entrada por región de fronteras_1939.json: {nombre, color, rotulo (lon, lat), poligonos}.
var _regiones: Array[Dictionary] = []
## Lo mismo ya pasado a píxeles: {color, poligonos: Array[PackedVector2Array], nombre, rotulo, ancho}.
var _regiones_en_pantalla: Array[Dictionary] = []


func cargar(datos: Dictionary) -> void:
	limites = datos.get("limites", limites)
	_tierras = datos.get("tierras", [])
	clip_contents = true
	resized.connect(_recalcular)
	_recalcular()


## Los países (data/fronteras_1939.json). Cada región se pinta con el color del país que la
## manda (Albania, como Italia). Los polígonos que no se pueden triangular se saltan con aviso.
func cargar_fronteras(datos: Dictionary) -> void:
	_regiones.clear()
	var paises: Dictionary = datos.get("paises", {})
	for r: Dictionary in datos.get("regiones", []):
		var pais: Dictionary = paises.get(r.get("manda", ""), {})
		var poligonos: Array[PackedVector2Array] = []
		for plano: Array in r.get("poligonos", []):
			var puntos := PackedVector2Array()
			for i in range(0, plano.size() - 1, 2):
				puntos.append(Vector2(plano[i], plano[i + 1]))
			if Geometry2D.triangulate_polygon(puntos).is_empty():
				push_warning("fronteras: no se puede dibujar un polígono de %s" % r.get("id", ""))
				continue
			poligonos.append(puntos)
		var rotulo: Array = r.get("rotulo", [0, 0])
		_regiones.append({
			"nombre": r.get("nombre", ""),
			"color": Color(pais.get("color", "#d8ceb2")),
			"rotulo": Vector2(rotulo[1], rotulo[0]),
			"poligonos": poligonos,
		})
	_recalcular()


## Agrega un marcador de batalla en [latitud, longitud].
func agregar_marcador(id: String, lugar: Array, rotulo: String, a_la_izquierda: bool = false) -> Marcador:
	var marcador := Marcador.new()
	marcador.id = id
	marcador.lugar = Vector2(lugar[1], lugar[0])
	marcador.rotulo = rotulo
	marcador.rotulo_a_la_izquierda = a_la_izquierda
	marcador.tocado.connect(_al_tocar_marcador)
	add_child(marcador)
	_marcadores.append(marcador)
	_ubicar_marcadores()
	return marcador


## Muestra u oculta los marcadores (la introducción los oculta mientras se acerca el mapa).
func mostrar_marcadores(mostrar: bool) -> void:
	for m in _marcadores:
		m.visible = mostrar


func elegir(id: String) -> void:
	for m in _marcadores:
		m.elegido = m.id == id


## De longitud y latitud a un punto de este Control.
func proyectar(lon: float, lat: float) -> Vector2:
	var oeste: float = limites[0]
	var sur: float = limites[1]
	var este: float = limites[2]
	var norte: float = limites[3]
	var achique := cos(deg_to_rad((sur + norte) / 2.0))
	var ancho := (este - oeste) * achique
	var alto := norte - sur
	# «Cubrir»: el mapa llena todo el espacio aunque se corte un poco en los bordes.
	var escala := maxf(size.x / ancho, size.y / alto)
	var margen := (size - Vector2(ancho, alto) * escala) / 2.0
	return margen + Vector2((lon - oeste) * achique, norte - lat) * escala


func _recalcular() -> void:
	_tierras_en_pantalla.clear()
	for plano: Array in _tierras:
		var puntos := PackedVector2Array()
		for i in range(0, plano.size(), 2):
			puntos.append(proyectar(plano[i], plano[i + 1]))
		_tierras_en_pantalla.append(puntos)
	_regiones_en_pantalla.clear()
	for r: Dictionary in _regiones:
		var en_pantalla: Array[PackedVector2Array] = []
		var ancho := 0.0
		for poligono: PackedVector2Array in r["poligonos"]:
			var puntos := PackedVector2Array()
			var izquierda := INF
			var derecha := -INF
			for p in poligono:
				var q := proyectar(p.x, p.y)
				puntos.append(q)
				izquierda = minf(izquierda, q.x)
				derecha = maxf(derecha, q.x)
			en_pantalla.append(puntos)
			ancho = maxf(ancho, derecha - izquierda)
		var rotulo: Vector2 = r["rotulo"]
		_regiones_en_pantalla.append({
			"color": r["color"],
			"poligonos": en_pantalla,
			"nombre": r["nombre"],
			"rotulo": proyectar(rotulo.x, rotulo.y),
			"ancho": ancho,
		})
	_ubicar_marcadores()
	queue_redraw()


func _ubicar_marcadores() -> void:
	for m in _marcadores:
		m.position = proyectar(m.lugar.x, m.lugar.y) - m.size / 2.0


func _al_tocar_marcador(id: String) -> void:
	elegir(id)
	batalla_elegida.emit(id)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), MAR)
	# Meridianos y paralelos cada 10 grados.
	for lon in range(-10, 50, 10):
		draw_line(proyectar(lon, limites[1]), proyectar(lon, limites[3]), GRILLA, 1.0)
	for lat in range(40, 80, 10):
		draw_line(proyectar(limites[0], lat), proyectar(limites[2], lat), GRILLA, 1.0)
	for puntos in _tierras_en_pantalla:
		draw_colored_polygon(puntos, TIERRA)
	for r: Dictionary in _regiones_en_pantalla:
		for puntos: PackedVector2Array in r["poligonos"]:
			draw_colored_polygon(puntos, r["color"])
	# Las fronteras: el borde de cada región (en la costa queda tapado por la línea de costa).
	for r: Dictionary in _regiones_en_pantalla:
		for puntos: PackedVector2Array in r["poligonos"]:
			var cerrado := puntos.duplicate()
			cerrado.append(puntos[0])
			draw_polyline(cerrado, FRONTERA, 1.0, true)
	for puntos in _tierras_en_pantalla:
		var cerrado := puntos.duplicate()
		cerrado.append(puntos[0])
		draw_polyline(cerrado, COSTA, 1.5, true)
	_dibujar_nombres()


## El nombre de cada país, solo si cabe dentro de su pieza más grande.
func _dibujar_nombres() -> void:
	var fuente := get_theme_default_font()
	for r: Dictionary in _regiones_en_pantalla:
		var nombre: String = r["nombre"]
		var medida := fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_NOMBRE)
		if medida.x > float(r["ancho"]) * 0.8:
			continue
		var centro: Vector2 = r["rotulo"]
		var base := centro + Vector2(-medida.x / 2.0, TAMANO_NOMBRE * 0.35)
		draw_string(fuente, base, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_NOMBRE, NOMBRE_PAIS)


## Pinta cada marcador según su estado en la campaña (id → «actual», «ganada» o «bloqueada»).
func poner_estados(estados: Dictionary) -> void:
	for m in _marcadores:
		m.estado = estados.get(m.id, "actual")
