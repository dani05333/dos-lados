extends Control
## El mapa de Europa de la pantalla de inicio. Abajo va el mapa pintado (papel, relieve y costas,
## sin fronteras: assets/mapa/fondo.jpg). Encima, desde datos, los países con su color, sus
## fronteras y su nombre (una «foto» de Europa por fecha, de data/fronteras.json), una grilla de
## meridianos y paralelos, un marcador por batalla y los ejércitos de esa fecha (data/ejercitos.json).
## Al pasar de una foto a otra, la nueva aparece despacio (y sus ejércitos con ella).
##
## Las fronteras son reales (longitud y latitud) y el mapa es un dibujo: data/mapa_fondo.json
## guarda una grilla que lleva cada (longitud, latitud) a su pixel del dibujo (proyectar()).
## Como las costas reales y las pintadas no calzan del todo, el color de los países se recorta con
## la tierra pintada (assets/mapa/tierra.png) y se estira un poco hacia la costa para no dejar
## huecos; las fronteras se recortan con la tierra un poco achicada (tierra_adentro.png).
##
## El dibujo se acerca pellizcando con dos dedos, con la rueda del mouse o con doble toque, y se
## mueve arrastrando un dedo. Al acercar todo se vuelve a proyectar (no se estira la imagen): las
## letras, marcadores y fichitas quedan del mismo tamaño y nítidos. Un toque que termina en
## arrastre no elige el marcador ni el ejército donde empezó («arrastrando»).

const Marcador = preload("res://scripts/inicio/marcador.gd")
const EjercitoEnMapa = preload("res://scripts/inicio/ejercito_en_mapa.gd")
const Ejercitos = preload("res://scripts/reglas/ejercitos.gd")

const Tema = preload("res://scripts/tema.gd")

const MAR := Color("#aab6b1")
const GRILLA := Color(0.24, 0.2, 0.13, 0.16)
const NUMERO_GRILLA := Color(0.24, 0.2, 0.13, 0.55)
const FRONTERA := Color(0.2, 0.15, 0.09, 0.75)
const NOMBRE_PAIS := Color(0.16, 0.12, 0.07, 0.82)
const ORILLA_NOMBRE := Color(0.93, 0.88, 0.76, 0.55)
const MARCO := Color(0.25, 0.19, 0.1, 0.7)
const TAMANO_NOMBRE := 21
const COLOR_PAISES := 0.62    ## cuánto se nota el color de cada país sobre el papel
## Los colores de data/fronteras.json son para un fondo liso. Sobre el papel se «tiñen»: cada
## color se divide por el de un país neutral típico y se multiplica por el del papel, así los
## neutrales quedan casi del color del papel y los demás se ven como tinta sobre él.
const NEUTRAL_DATOS := Color("#dccfab")
const PAPEL := Color("#d4bd8b")
const ESTIRON := 22.0          ## grosor (px) con que el color de un país se estira hacia la costa pintada
## La parte del dibujo (en sus píxeles) que tiene que verse: el mapa la «cubre» y la centra.
## Es la de Europa; otro mapa trae la suya en «vista» (ver cargar_fondo).
const VISTA := Rect2(40, 75, 1375, 1600)
## Lugar que deja libre la cinta con la fecha (abajo a la izquierda), para los ejércitos.
const ZONA_FECHA := Vector2(360, 72)
const DURACION_CAMBIO := 2.5  ## segundos que tarda en aparecer la foto nueva
const SEPARACION := 4.0        ## espacio mínimo entre dos fichitas de ejército
const MARGEN_EJERCITOS := 6.0  ## distancia mínima de una fichita al borde del mapa
const PASADAS_SEPARAR := 60
const DISTANCIA_GUIA := 8.0    ## si una fichita se movió más que esto, se dibuja la línea a su lugar
const ZOOM_MAXIMO := 4.0
const UMBRAL_ARRASTRE := 14.0  ## px que hay que mover el dedo para que el toque sea arrastre
const PASO_RUEDA := 1.15

signal batalla_elegida(id: String)
## Cambió la foto que se ve: su nombre («1 de septiembre de 1939»).
signal foto_mostrada(nombre: String)
## Se tocó un ejército: sus datos (de data/ejercitos.json) y su país {"nombre", "color"}.
signal ejercito_elegido(ejercito: Dictionary, pais: Dictionary)

## [oeste, sur, este, norte] en grados.
var limites: Array = [-12.0, 34.0, 42.0, 71.0]
## El mapa pintado y su grilla de data/mapa_fondo.json (vacía si no hay: se usa la proyección simple).
var _textura_fondo: Texture2D
var _vista := VISTA
## Punto del dibujo que queda al medio cuando el mapa se ve entero (el medio de la vista si no se dijo otro).
var _centro_inicial := Vector2.INF
## Un punto (en el dibujo) que tiene que verse al abrir el mapa: la batalla que toca jugar.
var _punto_a_mostrar := Vector2.INF
var _tamano_fondo := Vector2.ZERO
var _nudos := PackedFloat32Array()
var _grilla := {}
## Del pixel del dibujo a este Control: punto = _origen + pixel * _escala.
var _origen := Vector2.ZERO
var _escala := 1.0
## Las capas que se dibujan encima del fondo (ver _armar_capas).
var _mascara_viejas: TextureRect
var _mascara_paises: TextureRect
var _mascara_fronteras: TextureRect
## Las fronteras entre dos países (las que comparten un tramo): se recortan con la tierra entera,
## así llegan hasta la costa. Las demás líneas (costas de los datos) van con la tierra achicada.
var _mascara_limites: TextureRect
var _encima: Control
var _fuente_nombres: Font
var _tierras: Array = []
## Las tierras ya pasadas a píxeles (se recalculan si cambia el tamaño).
var _tierras_en_pantalla: Array[PackedVector2Array] = []
## Las tierras en coordenadas del dibujo (no cambian con el zoom).
var _tierras_dibujo: Array[PackedVector2Array] = []
var _marcadores: Array[Marcador] = []
## Las fotos de data/fronteras.json, de la más vieja a la más nueva.
var _fotos: Array = []
## Los polígonos que comparten varias fotos («formas» de fronteras_*.json): una región con «forma»
## en vez de «poligonos» usa los de esa clave.
var _formas: Dictionary = {}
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
## Cuánto está acercado el dibujo: 1 = se ve toda la VISTA.
var zoom: float = 1.0
## El toque que se está haciendo ya movió el mapa: al soltarlo no se elige nada.
var arrastrando: bool = false
## Punto del dibujo que queda al centro del mapa.
var _centro := Vector2.ZERO
var _centro_puesto := false
var _escala_base := 1.0
var _apretado := false
var _inicio_toque := Vector2.ZERO
## Dedos apoyados (índice → posición en el mapa), para el pellizco.
var _dedos: Dictionary = {}
var _pellizco_distancia := 0.0
var _pellizco_medio := Vector2.ZERO
var _recalculo_pendiente := false
var obstaculos_extra: Array[Rect2] = []:
	set(valor):
		obstaculos_extra = valor
		_ubicar_ejercitos()


func cargar(datos: Dictionary) -> void:
	limites = datos.get("limites", limites)
	_tierras = datos.get("tierras", [])
	clip_contents = true
	_armar_capas()
	_asegurar_capa_ejercitos()
	resized.connect(_recalcular)
	_recalcular()


## El mapa pintado de fondo (data/mapa_fondo.json). Sin esto, el mapa se dibuja con
## las costas de mapa_europa.json sobre un fondo liso.
func cargar_fondo(datos: Dictionary) -> void:
	var ruta: String = datos.get("imagen", "")
	if ruta.is_empty() or not ResourceLoader.exists(ruta):
		return
	_textura_fondo = load(ruta)
	var tamano: Array = datos.get("tamano", [0, 0])
	_tamano_fondo = Vector2(tamano[0], tamano[1])
	_grilla = datos.get("grilla", {})
	_nudos = PackedFloat32Array(datos.get("nudos", []))
	var vista: Array = datos.get("vista", [])
	_vista = Rect2(vista[0], vista[1], vista[2], vista[3]) if vista.size() == 4 else VISTA
	_centro_puesto = false
	_tierras_dibujo.clear()
	for r: Dictionary in _regiones + _viejas:
		r.erase("_en_dibujo_poligonos")
		r.erase("_en_dibujo_lineas")
		r.erase("_en_dibujo_limites")
	_armar_capas()
	_mascara_paises.texture = load(datos.get("tierra", ""))
	_mascara_viejas.texture = _mascara_paises.texture
	_mascara_fronteras.texture = load(datos.get("tierra_adentro", ""))
	_mascara_limites.texture = _mascara_paises.texture
	_recalcular()


## Encima del fondo, en este orden: el color de los países (recortado con la tierra pintada),
## las fronteras (recortadas con la tierra achicada) y lo de arriba (grilla, nombres, guías).
## Cada máscara es un TextureRect con clip_children: no se ve, solo recorta a sus hijos.
## Los colores se pintan opacos y la transparencia la pone la máscara (su self_modulate):
## así donde un país pisa a otro no se suman dos transparencias. Una máscara por foto
## (la vieja se desvanece mientras aparece la nueva).
func _armar_capas() -> void:
	if _encima != null:
		return
	_fuente_nombres = Tema.fuente(Tema.FUENTE_TEXTO, 600)
	_mascara_viejas = _mascara()
	var pintor_viejo := Node2D.new()
	pintor_viejo.draw.connect(func() -> void: _pintar_colores(pintor_viejo, _viejas_en_pantalla))
	_mascara_viejas.add_child(pintor_viejo)
	_mascara_paises = _mascara()
	var pintor_nuevo := Node2D.new()
	pintor_nuevo.draw.connect(func() -> void: _pintar_colores(pintor_nuevo, _regiones_en_pantalla))
	_mascara_paises.add_child(pintor_nuevo)
	_mascara_fronteras = _mascara()
	var pintor_fronteras := Node2D.new()
	pintor_fronteras.draw.connect(func() -> void: _pintar_fronteras(pintor_fronteras))
	_mascara_fronteras.add_child(pintor_fronteras)
	_mascara_limites = _mascara()
	var pintor_limites := Node2D.new()
	pintor_limites.draw.connect(func() -> void: _pintar_fronteras(pintor_limites, "limites"))
	_mascara_limites.add_child(pintor_limites)
	_encima = Control.new()
	_encima.name = "Encima"
	_encima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_encima.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_encima.draw.connect(_dibujar_encima)
	add_child(_encima)


func _mascara() -> TextureRect:
	var mascara := TextureRect.new()
	mascara.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mascara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascara.stretch_mode = TextureRect.STRETCH_SCALE
	mascara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mascara)
	return mascara


## Las fotos de Europa (data/fronteras.json). No dibuja nada hasta que se llama a mostrar_foto().
func cargar_fronteras(datos: Dictionary) -> void:
	_fotos = datos.get("estados", [])
	_formas = datos.get("formas", {})
	_paises = Ejercitos.paises(datos)


## Los ejércitos de cada foto (data/ejercitos.json). Si ya se ve una foto, aparecen enseguida.
func cargar_ejercitos(datos: Dictionary) -> void:
	_datos_ejercitos = datos
	if _indice_foto >= 0:
		_poner_ejercitos(false)


## Las fechas de las fotos ("AAAA-MM-DD"), en orden.
## El nombre de la foto que se ve («1 de septiembre de 1939»).
func nombre_de_la_foto() -> String:
	return _nombre_foto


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
	foto_mostrada.emit(_nombre_foto)
	_poner_ejercitos(animar and not _viejas.is_empty())
	_mezcla = 0.0 if animar and not _viejas.is_empty() else 1.0
	_recalcular()
	if _mezcla < 1.0:
		var tween := create_tween()
		tween.tween_interval(0.6)
		tween.tween_method(_poner_mezcla, 0.0, 1.0, DURACION_CAMBIO).set_trans(Tween.TRANS_SINE)


## Cada región con su color. Los polígonos que no se pueden triangular se saltan con aviso.
func _armar_regiones(foto: Dictionary) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	# Qué tramos comparten dos regiones (los datos usan los mismos puntos a cada lado).
	var duenos: Dictionary = {}
	for n in foto.get("regiones", []).size():
		var r: Dictionary = foto["regiones"][n]
		if r.has("bordes"):
			continue
		for plano: Array in r.get("poligonos", _formas.get(r.get("forma", ""), [])):
			var cuantos := plano.size() / 2
			for i in cuantos:
				var j := (i + 1) % cuantos
				var clave := _clave_tramo(plano[2 * i], plano[2 * i + 1], plano[2 * j], plano[2 * j + 1])
				if not duenos.has(clave):
					duenos[clave] = n
				elif duenos[clave] != n:
					duenos[clave] = -1
	for n in foto.get("regiones", []).size():
		var r: Dictionary = foto["regiones"][n]
		var poligonos: Array[PackedVector2Array] = []
		for plano: Array in r.get("poligonos", _formas.get(r.get("forma", ""), [])):
			var puntos := PackedVector2Array()
			for i in range(0, plano.size() - 1, 2):
				puntos.append(Vector2(plano[i], plano[i + 1]))
			if Geometry2D.triangulate_polygon(puntos).is_empty():
				push_warning("fronteras: no se puede dibujar un polígono de %s" % r.get("id", ""))
				continue
			poligonos.append(puntos)
		# Las líneas de frontera: el borde de cada polígono, o las de «bordes» si la región las trae.
		var lineas: Array[PackedVector2Array] = []
		var limites: Array[PackedVector2Array] = []
		if r.has("bordes"):
			for plano: Array in r["bordes"]:
				var linea := PackedVector2Array()
				for i in range(0, plano.size() - 1, 2):
					linea.append(Vector2(plano[i], plano[i + 1]))
				lineas.append(linea)
		else:
			for puntos in poligonos:
				_partir_borde(puntos, duenos, lineas, limites)
		var rotulo: Array = r.get("rotulo", [0, 0])
		resultado.append({
			"nombre": r.get("nombre", ""),
			"color": _sobre_papel(Color(r.get("color", "#d8ceb2"))),
			"rotulo": Vector2(rotulo[1], rotulo[0]),
			"poligonos": poligonos,
			"lineas": lineas,
			"limites": limites,
		})
	return resultado


static func _clave_tramo(x1: float, y1: float, x2: float, y2: float) -> String:
	var a := "%.4f,%.4f" % [x1, y1]
	var b := "%.4f,%.4f" % [x2, y2]
	return a + "|" + b if a < b else b + "|" + a


## Parte el borde de un polígono en tramos seguidos: los que comparte con otra región van a
## «limites» (fronteras de tierra) y los demás a «lineas» (costas, que se esconden bajo la tierra).
func _partir_borde(puntos: PackedVector2Array, duenos: Dictionary, lineas: Array[PackedVector2Array],
		limites: Array[PackedVector2Array]) -> void:
	var n := puntos.size()
	if n < 2:
		return
	var compartido: Array[bool] = []
	for i in n:
		var a := puntos[i]
		var b := puntos[(i + 1) % n]
		compartido.append(duenos.get(_clave_tramo(a.x, a.y, b.x, b.y), 0) == -1)
	# Empieza donde cambia, para no partir un tramo en dos al dar la vuelta.
	var inicio := 0
	for i in n:
		if compartido[i] != compartido[(i - 1 + n) % n]:
			inicio = i
			break
	var linea := PackedVector2Array([puntos[inicio]])
	for k in n:
		var i := (inicio + k) % n
		linea.append(puntos[(i + 1) % n])
		var termina := k == n - 1 or compartido[(i + 1) % n] != compartido[i]
		if termina:
			(limites if compartido[i] else lineas).append(linea)
			linea = PackedVector2Array([puntos[(i + 1) % n]])


func _sobre_papel(color: Color) -> Color:
	if _textura_fondo == null:
		return color
	return Color(
		clampf(PAPEL.r * color.r / NEUTRAL_DATOS.r, 0.0, 1.0),
		clampf(PAPEL.g * color.g / NEUTRAL_DATOS.g, 0.0, 1.0),
		clampf(PAPEL.b * color.b / NEUTRAL_DATOS.b, 0.0, 1.0))


## Agrega un marcador de batalla en [latitud, longitud].
func agregar_marcador(id: String, lugar: Array, rotulo: String, a_la_izquierda: bool = false) -> Marcador:
	var marcador := Marcador.new()
	marcador.id = id
	marcador.lugar = Vector2(lugar[1], lugar[0])
	marcador.rotulo = rotulo
	marcador.rotulo_a_la_izquierda = a_la_izquierda
	marcador.lado_izquierdo = a_la_izquierda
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
	_redibujar()


## Resalta el ejército con ese id ("" = ninguno), mientras su ficha está abierta.
func elegir_ejercito(id: String) -> void:
	for e in _ejercitos:
		e.elegido = e.id == id


## Los ejércitos que se ven ahora (para las pruebas y capturas).
func ejercitos_visibles() -> Array[EjercitoEnMapa]:
	return _ejercitos


## La capa de los ejércitos va justo después de las capas del mapa: así los marcadores quedan
## encima (se dibujan después y reciben el toque antes).
func _asegurar_capa_ejercitos() -> void:
	if _capa_ejercitos != null:
		return
	_capa_ejercitos = Control.new()
	_capa_ejercitos.name = "Ejercitos"
	_capa_ejercitos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_ejercitos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_capa_ejercitos)
	move_child(_capa_ejercitos, _encima.get_index() + 1 if _encima != null else 0)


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
	_acomodar_rotulos()


## Que los nombres de los marcadores no se pisen: primero el elegido, después el que toca jugar y
## después los demás en orden. Cada nombre va a su lado preferido; si choca con un nombre ya
## puesto, con otro punto o con el borde de la pantalla, prueba el otro lado; si también choca, no
## se muestra (se ve al tocarlo).
## El elegido se muestra siempre.
func _acomodar_rotulos() -> void:
	var orden: Array[Marcador] = []
	for m in _marcadores:
		if m.elegido:
			orden.append(m)
	for m in _marcadores:
		if not m.elegido and m.estado == "actual":
			orden.append(m)
	for m in _marcadores:
		if not m in orden:
			orden.append(m)
	# La franja de los botones redondos, a la derecha: ningún nombre debe quedar debajo.
	var puestas: Array[Rect2] = [Rect2(size.x - ANCHO_BOTONES, 0.0, ANCHO_BOTONES, size.y)]
	for m in orden:
		var puesto := false
		for izquierda: bool in [m.rotulo_a_la_izquierda, not m.rotulo_a_la_izquierda]:
			var zona := m.zona_rotulo(izquierda)
			if zona.size == Vector2.ZERO:
				break
			# Un nombre que se sale de la pantalla tampoco sirve: no se lee.
			var choca := not Rect2(Vector2.ZERO, size).encloses(zona) or puestas.any(func(r: Rect2) -> bool: return r.intersects(zona))
			for otro in _marcadores:
				if otro != m and otro.zona_punto().intersects(zona):
					choca = true
			if not choca:
				m.lado_izquierdo = izquierda
				puestas.append(zona)
				puesto = true
				break
		# El elegido y la batalla que toca siempre muestran su nombre, aunque tapen un punto vecino.
		if not puesto and (m.elegido or m.estado == "actual") and m.zona_rotulo(m.rotulo_a_la_izquierda).size != Vector2.ZERO:
			m.lado_izquierdo = m.rotulo_a_la_izquierda
			puestas.append(m.zona_rotulo(m.lado_izquierdo))
			puesto = true
		m.mostrar_rotulo = puesto


## De longitud y latitud a un punto de este Control.
func proyectar(lon: float, lat: float) -> Vector2:
	if _nudos.is_empty():
		return _proyectar_simple(lon, lat)
	return _origen + en_el_dibujo(lon, lat) * _escala


## De longitud y latitud a un pixel del mapa pintado: interpola entre los cuatro nudos de la
## grilla de data/mapa_fondo.json que rodean el punto.
func en_el_dibujo(lon: float, lat: float) -> Vector2:
	var columnas: int = int(_grilla.get("columnas", 1))
	var filas: int = int(_grilla.get("filas", 1))
	var paso: float = float(_grilla.get("paso", 1.0))
	var oeste: float = float(_grilla.get("oeste", 0.0))
	# El Pacífico cruza la línea de cambio de fecha: su grilla va en longitudes de 0 a 360, y
	# un lugar dado de -180 a 180 (Pearl Harbor, -158) se corre una vuelta si así cae adentro.
	if lon < oeste and lon + 360.0 <= oeste + (columnas - 1) * paso:
		lon += 360.0
	var fx := clampf((lon - oeste) / paso, 0.0, columnas - 1.001)
	var fy := clampf((lat - float(_grilla.get("sur", 0.0))) / paso, 0.0, filas - 1.001)
	var i := int(fx)
	var j := int(fy)
	var tx := fx - i
	var ty := fy - j
	var a := _nudo(i, j).lerp(_nudo(i + 1, j), tx)
	var b := _nudo(i, j + 1).lerp(_nudo(i + 1, j + 1), tx)
	return a.lerp(b, ty)


func _nudo(i: int, j: int) -> Vector2:
	var k := (j * int(_grilla.get("columnas", 1)) + i) * 2
	return Vector2(_nudos[k], _nudos[k + 1])


## Sin mapa pintado: longitud y latitud como x e y, con la longitud achicada por el coseno de
## la latitud media, y el mapa «cubre» todo el espacio aunque se corte un poco en los bordes.
func _proyectar_simple(lon: float, lat: float) -> Vector2:
	var oeste: float = limites[0]
	var sur: float = limites[1]
	var este: float = limites[2]
	var norte: float = limites[3]
	var achique := cos(deg_to_rad((sur + norte) / 2.0))
	var ancho := (este - oeste) * achique
	var alto := norte - sur
	var escala := maxf(size.x / ancho, size.y / alto)
	var margen := (size - Vector2(ancho, alto) * escala) / 2.0
	return margen + Vector2((lon - oeste) * achique, norte - lat) * escala


func _recalcular() -> void:
	# El dibujo «cubre» el Control mostrando VISTA, centrada.
	if _textura_fondo != null and size.x > 0.0 and size.y > 0.0:
		_escala_base = maxf(size.x / _vista.size.x, size.y / _vista.size.y)
		_escala = _escala_base * zoom
		if not _centro_puesto:
			_centro = _correr_para_mostrar(_centro_de_inicio())
			_centro_puesto = true
		_centro = _limitar_centro(_centro)
		_origen = size / 2.0 - _centro * _escala
		for mascara in [_mascara_viejas, _mascara_paises, _mascara_fronteras, _mascara_limites]:
			mascara.position = _origen
			mascara.size = _tamano_fondo * _escala
			# Los pintores dibujan en coordenadas de este Control.
			for hijo in mascara.get_children():
				(hijo as Node2D).position = -_origen
	if _tierras_dibujo.size() != _tierras.size() or _nudos.is_empty():
		_tierras_dibujo.clear()
		for plano: Array in _tierras:
			var puntos := PackedVector2Array()
			for i in range(0, plano.size(), 2):
				puntos.append(_al_dibujo(plano[i], plano[i + 1]))
			_tierras_dibujo.append(puntos)
	_tierras_en_pantalla.clear()
	var al_mapa := _al_mapa()
	for puntos in _tierras_dibujo:
		_tierras_en_pantalla.append(al_mapa * puntos)
	_regiones_en_pantalla = _a_pantalla(_regiones)
	_viejas_en_pantalla = _a_pantalla(_viejas)
	_ubicar_marcadores()
	_redibujar()


# --- Zoom y arrastre --------------------------------------------------------------

## Acerca (factor > 1) o aleja el dibujo dejando quieto el punto «donde» (en el mapa).
func acercar_en(donde: Vector2, factor: float) -> void:
	if _textura_fondo == null or _escala <= 0.0:
		return
	var nuevo_zoom := clampf(zoom * factor, 1.0, ZOOM_MAXIMO)
	if is_equal_approx(nuevo_zoom, zoom):
		return
	var en_el_dibujo := (donde - _origen) / _escala
	zoom = nuevo_zoom
	var escala_nueva := _escala_base * zoom
	var origen_nuevo := donde - en_el_dibujo * escala_nueva
	_centro = (size / 2.0 - origen_nuevo) / escala_nueva
	_pedir_recalculo()


## Mueve el dibujo lo que se movió el dedo (en pixeles del mapa).
func mover(cuanto: Vector2) -> void:
	if _textura_fondo == null or _escala <= 0.0:
		return
	_centro -= cuanto / _escala
	_pedir_recalculo()


## Vuelve a mostrar todo el dibujo.
func alejar_todo() -> void:
	zoom = 1.0
	_centro = _centro_de_inicio()
	_pedir_recalculo()


## Con el zoom al mínimo, el mapa muestra este lugar al medio (si cabe: no se sale de la vista).
func centrar_al_inicio_en(lon: float, lat: float) -> void:
	if _nudos.is_empty():
		return
	_centro_inicial = en_el_dibujo(lon, lat)
	_centro_puesto = false
	_recalcular()


## Que al abrir el mapa se vea este lugar (la batalla que toca), sin perder el centro del frente
## si ya se ve: corre el centro lo justo para que el punto quede adentro, lejos de los botones.
func mostrar_al_inicio(lon: float, lat: float) -> void:
	if _nudos.is_empty():
		return
	_punto_a_mostrar = en_el_dibujo(lon, lat)
	_centro_puesto = false
	_recalcular()


## Ancho de la franja de los botones redondos, a la derecha del mapa.
const ANCHO_BOTONES := 120.0

## Márgenes en pantalla: a la izquierda el borde, a la derecha los botones redondos, arriba el
## selector del frente y abajo la fecha.
const MARGEN_IZQUIERDO := 60.0
const MARGEN_DERECHO := 150.0
const MARGEN_ARRIBA := 90.0
const MARGEN_ABAJO := 130.0


func _correr_para_mostrar(c: Vector2) -> Vector2:
	if _punto_a_mostrar == Vector2.INF:
		return c
	var mitad := size / (2.0 * _escala)
	var minimo := c - mitad + Vector2(MARGEN_IZQUIERDO, MARGEN_ARRIBA) / _escala
	var maximo := c + mitad - Vector2(MARGEN_DERECHO, MARGEN_ABAJO) / _escala
	var p := _punto_a_mostrar
	var resultado := c
	for eje in 2:
		if minimo[eje] > maximo[eje]:
			continue
		if p[eje] < minimo[eje]:
			resultado[eje] -= minimo[eje] - p[eje]
		elif p[eje] > maximo[eje]:
			resultado[eje] += p[eje] - maximo[eje]
	return resultado


func _centro_de_inicio() -> Vector2:
	return _vista.get_center() if _centro_inicial == Vector2.INF else _centro_inicial


## Que el borde del dibujo (la VISTA) no quede adentro del mapa: no se ve nada fuera de él.
func _limitar_centro(c: Vector2) -> Vector2:
	var mitad := size / (2.0 * _escala)
	var resultado := c
	for eje in 2:
		var bajo := _vista.position[eje] + mitad[eje]
		var alto := _vista.end[eje] - mitad[eje]
		resultado[eje] = _vista.get_center()[eje] if bajo > alto else clampf(c[eje], bajo, alto)
	return resultado


## Mientras se arrastra llegan muchos movimientos por cuadro: se proyecta una vez por cuadro.
func _pedir_recalculo() -> void:
	_recalculo_pendiente = true
	set_process(true)


func _process(_delta: float) -> void:
	set_process(false)
	if _recalculo_pendiente:
		_recalculo_pendiente = false
		_recalcular()


## Llega directo o subiendo desde un marcador o un ejército (ellos dejan pasar el toque).
func _gui_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton != null:
		if boton.pressed and boton.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			acercar_en(boton.position, PASO_RUEDA if boton.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / PASO_RUEDA)
			accept_event()
		elif boton.button_index == MOUSE_BUTTON_LEFT:
			if boton.pressed:
				_apretado = true
				_inicio_toque = boton.position
				arrastrando = _dedos.size() >= 2
				if boton.double_click:
					# Doble toque: acerca al doble; si ya está acercado, vuelve a verse todo.
					acercar_en(boton.position, 2.0 if zoom < 1.9 else 1.0 / zoom)
					arrastrando = true
			else:
				_apretado = false
		return
	var movimiento := evento as InputEventMouseMotion
	if movimiento != null:
		if not _apretado or _dedos.size() >= 2:
			return
		if not arrastrando and movimiento.position.distance_to(_inicio_toque) > UMBRAL_ARRASTRE:
			arrastrando = true
		if arrastrando:
			mover(movimiento.relative)
		return
	var toque := evento as InputEventScreenTouch
	if toque != null:
		if toque.pressed:
			_dedos[toque.index] = toque.position
		else:
			_dedos.erase(toque.index)
		if _dedos.size() == 2:
			_empezar_pellizco()
			arrastrando = true
		return
	var dedo := evento as InputEventScreenDrag
	if dedo != null and _dedos.has(dedo.index):
		_dedos[dedo.index] = dedo.position
		if _dedos.size() == 2:
			_seguir_pellizco()


func _empezar_pellizco() -> void:
	var puntos: Array = _dedos.values()
	_pellizco_distancia = maxf((puntos[0] as Vector2).distance_to(puntos[1]), 1.0)
	_pellizco_medio = ((puntos[0] as Vector2) + (puntos[1] as Vector2)) / 2.0


## Con dos dedos: se acerca lo que se abren y se mueve lo que se corre el punto medio.
func _seguir_pellizco() -> void:
	var puntos: Array = _dedos.values()
	var distancia := maxf((puntos[0] as Vector2).distance_to(puntos[1]), 1.0)
	var medio := ((puntos[0] as Vector2) + (puntos[1] as Vector2)) / 2.0
	mover(medio - _pellizco_medio)
	acercar_en(medio, distancia / _pellizco_distancia)
	_pellizco_distancia = distancia
	_pellizco_medio = medio


func _a_pantalla(regiones: Array[Dictionary]) -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	var al_mapa := _al_mapa()
	for r: Dictionary in regiones:
		var en_pantalla: Array[PackedVector2Array] = []
		var ancho := 0.0
		for poligono: PackedVector2Array in _en_el_dibujo(r):
			var puntos: PackedVector2Array = al_mapa * poligono
			en_pantalla.append(puntos)
			var izquierda := INF
			var derecha := -INF
			for q in puntos:
				izquierda = minf(izquierda, q.x)
				derecha = maxf(derecha, q.x)
			ancho = maxf(ancho, derecha - izquierda)
		var lineas: Array[PackedVector2Array] = []
		for linea: PackedVector2Array in _en_el_dibujo(r, "lineas"):
			lineas.append(al_mapa * linea)
		var limites: Array[PackedVector2Array] = []
		for linea: PackedVector2Array in _en_el_dibujo(r, "limites"):
			limites.append(al_mapa * linea)
		var rotulo: Vector2 = r["rotulo"]
		resultado.append({
			"color": r["color"],
			"poligonos": en_pantalla,
			"lineas": lineas,
			"limites": limites,
			"nombre": r["nombre"],
			"rotulo": proyectar(rotulo.x, rotulo.y),
			"ancho": ancho,
		})
	return resultado


## Lo caro de proyectar es pasar de longitud y latitud al dibujo (la grilla). Eso no cambia con
## el zoom, así que se calcula una vez por región y se guarda; después basta escalar y mover.
func _en_el_dibujo(r: Dictionary, clave: String = "poligonos") -> Array:
	var guardado := "_en_dibujo_" + clave
	if r.has(guardado):
		return r[guardado]
	var poligonos: Array = []
	for poligono: PackedVector2Array in r[clave]:
		var puntos := PackedVector2Array()
		puntos.resize(poligono.size())
		for i in poligono.size():
			puntos[i] = _al_dibujo(poligono[i].x, poligono[i].y)
		poligonos.append(puntos)
	if not _nudos.is_empty():   # sin mapa pintado depende del tamaño: no se guarda
		r[guardado] = poligonos
	return poligonos


## Sin mapa pintado, «el dibujo» es directamente la pantalla (y el zoom no se usa).
func _al_dibujo(lon: float, lat: float) -> Vector2:
	return _proyectar_simple(lon, lat) if _nudos.is_empty() else en_el_dibujo(lon, lat)


func _al_mapa() -> Transform2D:
	if _nudos.is_empty():
		return Transform2D.IDENTITY
	return Transform2D(0.0, Vector2(_escala, _escala), 0.0, _origen)


func _ubicar_marcadores() -> void:
	for m in _marcadores:
		m.position = proyectar(m.lugar.x, m.lugar.y) - m.size / 2.0
	_acomodar_rotulos()
	_ubicar_ejercitos()


## Pone cada ejército en su lugar y después separa los que se pisan entre sí, con los marcadores
## o con «obstaculos_extra». Se calcula de nuevo con cada zoom (las fichitas no crecen al acercar).
func _ubicar_ejercitos() -> void:
	if _ejercitos.is_empty():
		return
	# Con el mapa acercado, los que quedan fuera se esconden (si no, se juntarían en el borde).
	var adentro: Array[EjercitoEnMapa] = []
	var puntos := PackedVector2Array()
	var vista := Rect2(Vector2.ZERO, size).grow(EjercitoEnMapa.TAMANO * 0.3)
	for e in _ejercitos:
		var punto := proyectar(e.lugar.x, e.lugar.y)
		e.visible = vista.has_point(punto)
		if e.visible:
			adentro.append(e)
			puntos.append(punto)
	var obstaculos: Array[Rect2] = obstaculos_extra.duplicate()
	for m in _marcadores:
		obstaculos.append_array(m.zonas_ocupadas())
	# La cinta con la fecha de la foto, abajo a la izquierda.
	if not _nombre_foto.is_empty():
		obstaculos.append(Rect2(Vector2(0, size.y - ZONA_FECHA.y), ZONA_FECHA))
	var tamano := EjercitoEnMapa.CAJA + Vector2(SEPARACION, SEPARACION)
	var limites := Rect2(Vector2.ZERO, size).grow(-MARGEN_EJERCITOS)
	var separados := Ejercitos.separar(puntos, tamano, obstaculos, limites, PASADAS_SEPARAR)
	var mitad := Vector2(EjercitoEnMapa.TAMANO, EjercitoEnMapa.TAMANO) / 2.0
	for i in adentro.size():
		adentro[i].position = separados[i] - mitad
		adentro[i].real = puntos[i]
	_redibujar()


## Los ejércitos que se movieron de su lugar: una línea fina desde la fichita hasta un puntito
## en el lugar real.
func _dibujar_guias(lienzo: CanvasItem) -> void:
	if _capa_ejercitos == null or not _capa_ejercitos.visible:
		return
	var mitad := Vector2(EjercitoEnMapa.TAMANO, EjercitoEnMapa.TAMANO) / 2.0
	for e in _ejercitos:
		var centro := e.position + mitad
		if not e.visible or centro.distance_to(e.real) <= DISTANCIA_GUIA:
			continue
		var color := Color(e.fondo, 0.75 * e.modulate.a)
		lienzo.draw_line(centro, e.real, color, 2.0, true)
		lienzo.draw_circle(e.real, 4.0, color)
		lienzo.draw_circle(e.real, 4.0, Color(1, 1, 1, 0.6 * e.modulate.a), false, 1.0, true)


func _al_tocar_marcador(id: String) -> void:
	elegir(id)
	batalla_elegida.emit(id)


func _redibujar() -> void:
	queue_redraw()
	if _encima == null:
		return
	_encima.queue_redraw()
	_mascara_fronteras.get_child(0).queue_redraw()
	_mascara_limites.get_child(0).queue_redraw()
	_mascara_paises.get_child(0).queue_redraw()
	_mascara_viejas.get_child(0).queue_redraw()
	_mascara_paises.self_modulate.a = COLOR_PAISES * _mezcla
	_mascara_viejas.self_modulate.a = COLOR_PAISES * (1.0 - _mezcla)
	_mascara_viejas.visible = _mezcla < 1.0


func _poner_mezcla(valor: float) -> void:
	_mezcla = valor
	_redibujar()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), MAR)
	if _textura_fondo != null:
		draw_texture_rect(_textura_fondo, Rect2(_origen, _tamano_fondo * _escala), false)
		return
	# Sin mapa pintado: las costas de mapa_europa.json sobre el mar liso.
	for puntos in _tierras_en_pantalla:
		draw_colored_polygon(puntos, Color("#d8ceb2"))
		var cerrado := puntos.duplicate()
		cerrado.append(puntos[0])
		draw_polyline(cerrado, Color("#6f6450"), 1.5, true)


## El color de cada país, opaco (la máscara le pone la transparencia a todo junto).
## Primero cada país se estira hacia afuera con un borde grueso de su color, así cubre la tierra
## pintada que la costa real deja afuera; después van los rellenos exactos, que tapan lo estirado
## donde un país toca a otro.
func _pintar_colores(lienzo: CanvasItem, regiones: Array[Dictionary]) -> void:
	for r: Dictionary in regiones:
		var color: Color = r["color"]
		color.a = 1.0
		for puntos: PackedVector2Array in r["poligonos"]:
			var cerrado := puntos.duplicate()
			cerrado.append(puntos[0])
			lienzo.draw_polyline(cerrado, color, ESTIRON, false)
	for r: Dictionary in regiones:
		var color: Color = r["color"]
		color.a = 1.0
		for puntos: PackedVector2Array in r["poligonos"]:
			lienzo.draw_colored_polygon(puntos, color)


## Las fronteras: el borde de cada región. Donde da contra el mar lo tapa la máscara.
func _pintar_fronteras(lienzo: CanvasItem, clave: String = "lineas") -> void:
	for par in [[_regiones_en_pantalla, _mezcla], [_viejas_en_pantalla, 1.0 - _mezcla]]:
		var opacidad: float = par[1]
		if opacidad <= 0.0:
			continue
		var borde := FRONTERA
		borde.a *= opacidad
		for r: Dictionary in par[0]:
			for linea: PackedVector2Array in r[clave]:
				lienzo.draw_polyline(linea, borde, 1.6, true)


## Lo de arriba de todo: grilla, nombres de países y guías de los ejércitos corridos.
func _dibujar_encima() -> void:
	_dibujar_grilla(_encima)
	if _mezcla < 1.0:
		_dibujar_nombres(_encima, _viejas_en_pantalla, 1.0 - _mezcla)
	_dibujar_nombres(_encima, _regiones_en_pantalla, _mezcla)
	_dibujar_guias(_encima)
	# Un filete oscuro alrededor, como el borde de una lámina.
	_encima.draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), MARCO, false, 2.0)


## Meridianos y paralelos cada 5 grados, con sus números en el borde de arriba y de la izquierda.
func _dibujar_grilla(lienzo: CanvasItem) -> void:
	var fuente := _fuente_nombres
	var oeste := int(ceil(float(limites[0]) / 5.0)) * 5
	var sur := int(ceil(float(limites[1]) / 5.0)) * 5
	var este := float(limites[2])
	var norte := float(limites[3])
	var ultimo_numero := -INF
	for lon in range(oeste, int(este) + 1, 5):
		var linea := PackedVector2Array()
		for k in range(0, int((norte - float(limites[1])) * 2.0) + 9):
			linea.append(proyectar(lon, float(limites[1]) - 2.0 + k * 0.5))
		lienzo.draw_polyline(linea, GRILLA, 1.0, true)
		var arriba := _corte_horizontal(linea, 4.0)
		# Como en los mapas de papel: sin signo, y pasado el meridiano 180 se cuenta de vuelta.
		var texto := "%d°" % absi(lon - 360 if lon > 180 else lon)
		var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		if arriba.x > 20.0 and arriba.x < size.x - 20.0 and arriba.x - ultimo_numero > ancho + 8.0:
			lienzo.draw_string(fuente, arriba + Vector2(-ancho / 2.0, 16), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, NUMERO_GRILLA)
			ultimo_numero = arriba.x
	for lat in range(sur, int(norte) + 1, 5):
		var linea := PackedVector2Array()
		for k in range(0, int((este - float(limites[0])) * 2.0) + 9):
			linea.append(proyectar(float(limites[0]) - 2.0 + k * 0.5, lat))
		lienzo.draw_polyline(linea, GRILLA, 1.0, true)
		var izquierda := _corte_vertical(linea, 4.0)
		if izquierda.y > 30.0 and izquierda.y < size.y - 20.0:
			lienzo.draw_string(fuente, izquierda + Vector2(4, -3), "%d°" % lat, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, NUMERO_GRILLA)


## Dónde cruza una línea la altura «y» (o Vector2(-1, -1) si no la cruza).
func _corte_horizontal(linea: PackedVector2Array, y: float) -> Vector2:
	for k in range(linea.size() - 1):
		var a := linea[k]
		var b := linea[k + 1]
		if (a.y - y) * (b.y - y) <= 0.0 and a.y != b.y:
			return a.lerp(b, (y - a.y) / (b.y - a.y))
	return Vector2(-1, -1)


## Dónde cruza una línea el ancho «x» (o Vector2(-1, -1) si no lo cruza).
func _corte_vertical(linea: PackedVector2Array, x: float) -> Vector2:
	for k in range(linea.size() - 1):
		var a := linea[k]
		var b := linea[k + 1]
		if (a.x - x) * (b.x - x) <= 0.0 and a.x != b.x:
			return a.lerp(b, (x - a.x) / (b.x - a.x))
	return Vector2(-1, -1)


## El nombre de cada país, solo si cabe dentro de su pieza más grande.
func _dibujar_nombres(lienzo: CanvasItem, regiones: Array[Dictionary], opacidad: float) -> void:
	var fuente := _fuente_nombres
	var color := NOMBRE_PAIS
	color.a *= opacidad
	var orilla := ORILLA_NOMBRE
	orilla.a *= opacidad
	for r: Dictionary in regiones:
		var nombre: String = r["nombre"]
		var medida := fuente.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_NOMBRE)
		if medida.x > float(r["ancho"]):
			continue
		var centro: Vector2 = r["rotulo"]
		var base := centro + Vector2(-medida.x / 2.0, TAMANO_NOMBRE * 0.35)
		lienzo.draw_string_outline(fuente, base, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_NOMBRE, 4, orilla)
		lienzo.draw_string(fuente, base, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_NOMBRE, color)


## Pinta cada marcador según su estado en la campaña (id → «actual», «ganada» o «bloqueada»).
func poner_estados(estados: Dictionary) -> void:
	for m in _marcadores:
		m.estado = estados.get(m.id, "actual")
	_acomodar_rotulos()
