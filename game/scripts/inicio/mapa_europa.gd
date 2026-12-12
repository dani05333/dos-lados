extends Control
## El mapa de Europa de la pantalla de inicio: costas, los países con su color y su nombre
## (una «foto» de Europa por fecha, de data/fronteras.json), una grilla suave de meridianos y
## paralelos, un marcador por batalla y los ejércitos de esa fecha (data/ejercitos.json).
## Al pasar de una foto a otra, la nueva aparece despacio (y sus ejércitos con ella).
## Proyección simple: longitud y latitud como x e y, con la longitud achicada por el coseno
## de la latitud media (así Europa no se ve estirada).

const Marcador = preload("res://scripts/inicio/marcador.gd")
const EjercitoEnMapa = preload("res://scripts/inicio/ejercito_en_mapa.gd")
const Ejercitos = preload("res://scripts/reglas/ejercitos.gd")

const MAR := Color("#2d4651")
const TIERRA := Color("#d8ceb2")
const COSTA := Color("#6f6450")
const GRILLA := Color(1, 1, 1, 0.07)
const FRONTERA := Color(0.22, 0.19, 0.15, 0.55)
const NOMBRE_PAIS := Color(0.16, 0.14, 0.11, 0.7)
const TAMANO_NOMBRE := 20
const FECHA := Color(1, 1, 1, 0.85)
const TAMANO_FECHA := 26
const DURACION_CAMBIO := 2.5  ## segundos que tarda en aparecer la foto nueva
const SEPARACION := 4.0        ## espacio mínimo entre dos fichitas de ejército
const MARGEN_EJERCITOS := 6.0  ## distancia mínima de una fichita al borde del mapa
const PASADAS_SEPARAR := 60
const DISTANCIA_GUIA := 8.0    ## si una fichita se movió más que esto, se dibuja la línea a su lugar

signal batalla_elegida(id: String)
## Se tocó un ejército: sus datos (de data/ejercitos.json) y su país {"nombre", "color"}.
signal ejercito_elegido(ejercito: Dictionary, pais: Dictionary)

## [oeste, sur, este, norte] en grados.
var limites: Array = [-12.0, 34.0, 42.0, 71.0]
var _tierras: Array = []
## Las tierras ya pasadas a píxeles (se recalculan si cambia el tamaño).
var _tierras_en_pantalla: Array[PackedVector2Array] = []
var _marcadores: Array[Marcador] = []
## Las fotos de data/fronteras.json, de la más vieja a la más nueva.
var _fotos: Array = []
## Una entrada por región de la foto que se ve: {nombre, color, rotulo (lon, lat), poligonos}.
var _regiones: Array[Dictionary] = []
## La foto anterior, mientras se desvanece.
var _viejas: Array[Dictionary] = []
## Lo mismo ya pasado a píxeles: {color, poligonos: Array[PackedVector2Array], nombre, rotulo, ancho}.
var _regiones_en_pantalla: Array[Dictionary] = []
var _viejas_en_pantalla: Array[Dictionary] = []
## 0 = solo se ve la foto vieja; 1 = solo la nueva.
var _mezcla: float = 1.0
var _nombre_foto: String = ""
var _indice_foto: int = -1
## data/ejercitos.json (vacío si todavía no existe).
var _datos_ejercitos: Dictionary = {}
## Cada país de fronteras.json → {"nombre", "color"}.
var _paises: Dictionary = {}
## Los ejércitos de la foto que se ve. Van en su propia capa, debajo de los marcadores de batalla.
var _ejercitos: Array[EjercitoEnMapa] = []
var _capa_ejercitos: Control
## Zonas del mapa (en sus coordenadas) que los ejércitos no deben tapar: por ejemplo, los
## botones redondos de la pantalla de inicio que quedan encima del mapa.
var obstaculos_extra: Array[Rect2] = []:
	set(valor):
		obstaculos_extra = valor
		_ubicar_ejercitos()


func cargar(datos: Dictionary) -> void:
	limites = datos.get("limites", limites)
	_tierras = datos.get("tierras", [])
	clip_contents = true
	_asegurar_capa_ejercitos()
	resized.connect(_recalcular)
	_recalcular()


## Las fotos de Europa (data/fronteras.json). No dibuja nada hasta que se llama a mostrar_foto().
func cargar_fronteras(datos: Dictionary) -> void:
	_fotos = datos.get("estados", [])
	_paises = Ejercitos.paises(datos)


## Los ejércitos de cada foto (data/ejercitos.json). Si ya se ve una foto, aparecen enseguida.
func cargar_ejercitos(datos: Dictionary) -> void:
	_datos_ejercitos = datos
	if _indice_foto >= 0:
		_poner_ejercitos(false)


## Las fechas de las fotos ("AAAA-MM-DD"), en orden.
func fechas_de_fotos() -> Array:
	return _fotos.map(func(foto: Dictionary) -> String: return foto.get("fecha", ""))


## Muestra la foto número «indice». Con «animar», la anterior se desvanece despacio.
func mostrar_foto(indice: int, animar: bool = false) -> void:
	if indice < 0 or indice >= _fotos.size():
		return
	_viejas = _regiones if animar else ([] as Array[Dictionary])
	_regiones = _armar_regiones(_fotos[indice])
	_nombre_foto = _fotos[indice].get("nombre", "")
	_indice_foto = indice
	_poner_ejercitos(animar and not _viejas.is_empty())
	_mezcla = 0.0 if animar and not _viejas.is_empty() else 1.0
	_recalcular()
	if _mezcla < 1.0:
		var tween := create_tween()
		tween.tween_interval(0.6)
		tween.tween_method(_poner_mezcla, 0.0, 1.0, DURACION_CAMBIO).set_trans(Tween.TRANS_SINE)


func _poner_mezcla(valor: float) -> void:
	_mezcla = valor
	queue_redraw()


## Cada región con su color. Los polígonos que no se pueden triangular se saltan con aviso.
func _armar_regiones(foto: Dictionary) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	for r: Dictionary in foto.get("regiones", []):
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
		resultado.append({
			"nombre": r.get("nombre", ""),
			"color": Color(r.get("color", "#d8ceb2")),
			"rotulo": Vector2(rotulo[1], rotulo[0]),
			"poligonos": poligonos,
		})
	return resultado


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


## Muestra u oculta los marcadores y los ejércitos (la introducción los oculta mientras se acerca el mapa).
func mostrar_marcadores(mostrar: bool) -> void:
	for m in _marcadores:
		m.visible = mostrar
	_asegurar_capa_ejercitos()
	_capa_ejercitos.visible = mostrar
	queue_redraw()


## Resalta el ejército con ese id ("" = ninguno), mientras su ficha está abierta.
func elegir_ejercito(id: String) -> void:
	for e in _ejercitos:
		e.elegido = e.id == id


## Los ejércitos que se ven ahora (para las pruebas y capturas).
func ejercitos_visibles() -> Array[EjercitoEnMapa]:
	return _ejercitos


## La capa de los ejércitos va primera entre los hijos: así los marcadores quedan encima
## (se dibujan después y reciben el toque antes).
func _asegurar_capa_ejercitos() -> void:
	if _capa_ejercitos != null:
		return
	_capa_ejercitos = Control.new()
	_capa_ejercitos.name = "Ejercitos"
	_capa_ejercitos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_ejercitos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_capa_ejercitos)
	move_child(_capa_ejercitos, 0)


## Cambia los ejércitos por los de la foto que se ve. Con «animar», los viejos se desvanecen
## y los nuevos aparecen al mismo ritmo que la foto.
func _poner_ejercitos(animar: bool) -> void:
	_asegurar_capa_ejercitos()
	for viejo in _ejercitos:
		viejo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		viejo.elegido = false
		if animar:
			var salida := viejo.create_tween()
			salida.tween_interval(0.6)
			salida.tween_property(viejo, "modulate:a", 0.0, DURACION_CAMBIO).set_trans(Tween.TRANS_SINE)
			salida.tween_callback(viejo.queue_free)
		else:
			viejo.queue_free()
	_ejercitos.clear()
	if _indice_foto < 0:
		return
	var fecha: String = _fotos[_indice_foto].get("fecha", "")
	for datos: Variant in Ejercitos.de_la_fecha(_datos_ejercitos, fecha):
		if not datos is Dictionary:
			continue
		var lugar: Array = datos.get("lugar", [])
		if lugar.size() != 2:
			continue
		var pais: Dictionary = _paises.get(str(datos.get("pais", "")), {})
		var e := EjercitoEnMapa.new()
		e.id = str(datos.get("id", ""))
		e.tipo = str(datos.get("tipo", ""))
		e.lugar = Vector2(float(lugar[1]), float(lugar[0]))
		e.fondo = Ejercitos.color_de_ficha(pais.get("color", Color("#8c99a6")))
		e.tocado.connect(_al_tocar_ejercito)
		_capa_ejercitos.add_child(e)
		_ejercitos.append(e)
		if animar:
			e.modulate.a = 0.0
			var entrada := e.create_tween()
			entrada.tween_interval(0.6)
			entrada.tween_property(e, "modulate:a", 1.0, DURACION_CAMBIO).set_trans(Tween.TRANS_SINE)
	_ubicar_marcadores()


func _al_tocar_ejercito(id: String) -> void:
	if _indice_foto < 0:
		return
	var fecha: String = _fotos[_indice_foto].get("fecha", "")
	for datos: Variant in Ejercitos.de_la_fecha(_datos_ejercitos, fecha):
		if datos is Dictionary and str(datos.get("id", "")) == id:
			elegir_ejercito(id)
			ejercito_elegido.emit(datos, _paises.get(str(datos.get("pais", "")), {}))
			return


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
	_regiones_en_pantalla = _a_pantalla(_regiones)
	_viejas_en_pantalla = _a_pantalla(_viejas)
	_ubicar_marcadores()
	queue_redraw()


func _a_pantalla(regiones: Array[Dictionary]) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	for r: Dictionary in regiones:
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
		resultado.append({
			"color": r["color"],
			"poligonos": en_pantalla,
			"nombre": r["nombre"],
			"rotulo": proyectar(rotulo.x, rotulo.y),
			"ancho": ancho,
		})
	return resultado


func _ubicar_marcadores() -> void:
	for m in _marcadores:
		m.position = proyectar(m.lugar.x, m.lugar.y) - m.size / 2.0
	_ubicar_ejercitos()


## Pone cada ejército en su lugar y después separa los que se pisan entre sí, con los marcadores
## o con «obstaculos_extra». Se calcula en el tamaño normal del mapa (el zoom usa scale y no cambia esto).
func _ubicar_ejercitos() -> void:
	if _ejercitos.is_empty():
		return
	var puntos := PackedVector2Array()
	for e in _ejercitos:
		puntos.append(proyectar(e.lugar.x, e.lugar.y))
	var obstaculos: Array[Rect2] = obstaculos_extra.duplicate()
	for m in _marcadores:
		obstaculos.append_array(m.zonas_ocupadas())
	# La fecha de la foto, abajo a la izquierda.
	if not _nombre_foto.is_empty():
		var ancho := get_theme_default_font().get_string_size(_nombre_foto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_FECHA).x
		obstaculos.append(Rect2(Vector2(12, size.y - 44), Vector2(ancho + 8, 36)))
	var tamano := EjercitoEnMapa.CAJA + Vector2(SEPARACION, SEPARACION)
	var limites := Rect2(Vector2.ZERO, size).grow(-MARGEN_EJERCITOS)
	var separados := Ejercitos.separar(puntos, tamano, obstaculos, limites, PASADAS_SEPARAR)
	var mitad := Vector2(EjercitoEnMapa.TAMANO, EjercitoEnMapa.TAMANO) / 2.0
	for i in _ejercitos.size():
		_ejercitos[i].position = separados[i] - mitad
		_ejercitos[i].real = puntos[i]
	queue_redraw()


## Los ejércitos que se movieron de su lugar: una línea fina desde la fichita hasta un puntito
## en el lugar real.
func _dibujar_guias() -> void:
	if _capa_ejercitos == null or not _capa_ejercitos.visible:
		return
	var mitad := Vector2(EjercitoEnMapa.TAMANO, EjercitoEnMapa.TAMANO) / 2.0
	for e in _ejercitos:
		var centro := e.position + mitad
		if centro.distance_to(e.real) <= DISTANCIA_GUIA:
			continue
		var color := Color(e.fondo, 0.75 * e.modulate.a)
		draw_line(centro, e.real, color, 2.0, true)
		draw_circle(e.real, 4.0, color)
		draw_circle(e.real, 4.0, Color(1, 1, 1, 0.6 * e.modulate.a), false, 1.0, true)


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
	_dibujar_paises(_regiones_en_pantalla, 1.0)
	if _mezcla < 1.0:
		_dibujar_paises(_viejas_en_pantalla, 1.0 - _mezcla)
	for puntos in _tierras_en_pantalla:
		var cerrado := puntos.duplicate()
		cerrado.append(puntos[0])
		draw_polyline(cerrado, COSTA, 1.5, true)
	if _mezcla < 1.0:
		_dibujar_nombres(_viejas_en_pantalla, 1.0 - _mezcla)
	_dibujar_nombres(_regiones_en_pantalla, _mezcla)
	_dibujar_guias()
	# La fecha de la foto, abajo a la izquierda.
	if not _nombre_foto.is_empty():
		var fuente := get_theme_default_font()
		var donde := Vector2(16, size.y - 16)
		draw_string_outline(fuente, donde, _nombre_foto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_FECHA, 6, MAR)
		draw_string(fuente, donde, _nombre_foto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_FECHA, FECHA)


## Los países con su color y su borde («opacidad» 1 = del todo).
func _dibujar_paises(regiones: Array[Dictionary], opacidad: float) -> void:
	for r: Dictionary in regiones:
		var color: Color = r["color"]
		color.a *= opacidad
		for puntos: PackedVector2Array in r["poligonos"]:
			draw_colored_polygon(puntos, color)
	# Las fronteras: el borde de cada región (en la costa queda tapado por la línea de costa).
	var borde := FRONTERA
	borde.a *= opacidad
	for r: Dictionary in regiones:
		for puntos: PackedVector2Array in r["poligonos"]:
			var cerrado := puntos.duplicate()
			cerrado.append(puntos[0])
			draw_polyline(cerrado, borde, 1.0, true)


## El nombre de cada país, solo si cabe dentro de su pieza más grande.
func _dibujar_nombres(regiones: Array[Dictionary], opacidad: float) -> void:
	var fuente := get_theme_default_font()
	var color := NOMBRE_PAIS
	color.a *= opacidad
	for r: Dictionary in regiones:
		var nombre: String = r["nombre"]
		var medida := fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_NOMBRE)
		if medida.x > float(r["ancho"]):
			continue
		var centro: Vector2 = r["rotulo"]
		var base := centro + Vector2(-medida.x / 2.0, TAMANO_NOMBRE * 0.35)
		draw_string(fuente, base, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_NOMBRE, color)


## Pinta cada marcador según su estado en la campaña (id → «actual», «ganada» o «bloqueada»).
func poner_estados(estados: Dictionary) -> void:
	for m in _marcadores:
		m.estado = estados.get(m.id, "actual")
