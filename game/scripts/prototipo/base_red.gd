extends Control
## Prototipo «construir y mejorar»: tu red clandestina en la Varsovia ocupada, 1939.
## Pones piezas en los barrios, recoges lo que producen y las mejoras.
## Cada mes trae lo que pasó en el mundo, una decisión y quizá un registro.
## Datos: data/pl/prototipo_red.json.

signal decision_tomada

const Tema = preload("res://scripts/tema.gd")
const Recursos = preload("res://scripts/reglas/recursos.gd")
const Red = preload("res://scripts/reglas/red.gd")
const Ranura = preload("res://scripts/prototipo/ranura.gd")
const ESCENA_INICIO := "res://scenes/inicio.tscn"
const DATOS := "pl/prototipo_red.json"

const ANCHO_PLANO := 720.0
const ALTO_PLANO := 560.0
const PASO_LUGAR := 74.0
const PAPEL := Color("#e9e4d8")
const BARRIO := Color("#cfc6b4")
const BARRIO_RIESGO := Color("#d98b7a")
const LINEA := Color("#8a8172")
const TINTA := Color("#15161a")
const RIO := Color("#a9d0e2")

## Recursos de la barra de arriba: clave, nombre y color.
const RECURSOS: Array = [
	["dinero", "Dinero", "#f2c230"], ["comida", "Comida", "#d9a066"], ["salud", "Salud", "#7fc47f"],
	["red", "Red", "#9fc5e8"], ["ayudados", "Ayudados", "#d5a6e0"], ["peligro", "Peligro", "#e5533d"],
]

var _datos: Dictionary = {}
var _piezas: Dictionary = {}       ## id → ficha de la pieza
var _barrios: Dictionary = {}      ## id → {"datos", "panel", "caja", "ranuras"}
var _recursos: Dictionary = {}
var _colores: Dictionary = {}      ## recurso → Color
var _chips: Dictionary = {}        ## recurso → {"panel", "valor", "caja"}

var _mes: int = 0
var _tiempo_mes: float = 0.0
var _decidido: bool = false
var _pausa: bool = false
var _cerrando: bool = false

var _mapa: Control
var _titulo_mes: Label
var _barra_mes: ProgressBar
var _texto_mundo: Label
var _boton_decision: Button
var _pulso_decision: Tween
var _capa: Control
var _velo: ColorRect
var _hoja: PanelContainer


func _ready() -> void:
	theme = Tema.crear(Contenido.pais("pl").get("colores", {}))
	var leido: Variant = Contenido.leer(DATOS)
	_datos = leido if leido is Dictionary else {}
	for pieza: Dictionary in _datos.get("piezas", []):
		_piezas[pieza["id"]] = pieza
	for recurso: Array in RECURSOS:
		_colores[recurso[0]] = Color(recurso[2])
	_recursos = Recursos.aplicar({}, _datos.get("recursos_iniciales", {}))
	_armar()
	_empezar_mes(0)


# --- Armar la pantalla ---

func _armar() -> void:
	# Capa de arriba: hojas, avisos y números que vuelan. Se crea primero
	# porque los barrios ya pueden lanzar chispas al armarse.
	_capa = Control.new()
	_capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	add_child(columna)
	columna.add_child(_armar_barra())

	var plano := Control.new()
	plano.custom_minimum_size = Vector2(0, ALTO_PLANO)
	plano.clip_contents = true
	columna.add_child(plano)
	var papel := ColorRect.new()
	papel.color = PAPEL
	papel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plano.add_child(papel)
	_mapa = Control.new()
	_mapa.size = Vector2(ANCHO_PLANO, ALTO_PLANO)
	_mapa.draw.connect(_dibujar_calles)
	plano.add_child(_mapa)
	plano.resized.connect(func() -> void: _mapa.position.x = (plano.size.x - ANCHO_PLANO) / 2.0)

	var rio := Line2D.new()
	for punto: Array in _datos.get("rio", {}).get("puntos", []):
		rio.add_point(Vector2(punto[0], punto[1]))
	rio.width = 34.0
	rio.default_color = RIO
	rio.joint_mode = Line2D.LINE_JOINT_ROUND
	rio.antialiased = true
	_mapa.add_child(rio)
	for barrio: Dictionary in _datos.get("barrios", []):
		_armar_barrio(barrio)

	columna.add_child(_armar_panel_mes())

	# La capa va al final, para quedar encima de todo.
	add_child(_capa)


func _armar_barra() -> Control:
	var barra := PanelContainer.new()
	var caja := StyleBoxFlat.new()
	caja.bg_color = Tema.BARRA
	caja.content_margin_left = 24
	caja.content_margin_right = 24
	caja.content_margin_top = 18
	caja.content_margin_bottom = 14
	barra.add_theme_stylebox_override("panel", caja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	barra.add_child(columna)

	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 10)
	rejilla.add_theme_constant_override("v_separation", 10)
	columna.add_child(rejilla)
	for recurso: Array in RECURSOS:
		rejilla.add_child(_armar_chip(recurso[0], recurso[1], Color(recurso[2])))

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	columna.add_child(fila)
	_titulo_mes = _etiqueta("", "Titulo")
	_titulo_mes.add_theme_font_size_override("font_size", 40)
	_titulo_mes.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_titulo_mes.autowrap_mode = TextServer.AUTOWRAP_OFF
	fila.add_child(_titulo_mes)
	_barra_mes = ProgressBar.new()
	_barra_mes.show_percentage = false
	_barra_mes.custom_minimum_size = Vector2(0, 14)
	_barra_mes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barra_mes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var vacio := StyleBoxFlat.new()
	vacio.bg_color = Color("#383b41")
	vacio.set_corner_radius_all(7)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Color("#f6cfd3")
	lleno.set_corner_radius_all(7)
	_barra_mes.add_theme_stylebox_override("background", vacio)
	_barra_mes.add_theme_stylebox_override("fill", lleno)
	fila.add_child(_barra_mes)
	return barra


func _armar_chip(clave: String, nombre: String, color: Color) -> Control:
	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("#26282c")
	caja.set_corner_radius_all(22)
	caja.content_margin_left = 12
	caja.content_margin_right = 14
	caja.content_margin_top = 6
	caja.content_margin_bottom = 6
	chip.add_theme_stylebox_override("panel", caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	chip.add_child(fila)
	var punto := Panel.new()
	punto.custom_minimum_size = Vector2(22, 22)
	punto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var redondo := StyleBoxFlat.new()
	redondo.bg_color = color
	redondo.set_corner_radius_all(11)
	punto.add_theme_stylebox_override("panel", redondo)
	fila.add_child(punto)
	var etiqueta := _etiqueta(nombre, "TextoSuave")
	etiqueta.add_theme_font_size_override("font_size", 26)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_OFF
	fila.add_child(etiqueta)
	var valor := _etiqueta(str(_recursos.get(clave, 0)), "")
	valor.add_theme_font_size_override("font_size", 30)
	valor.autowrap_mode = TextServer.AUTOWRAP_OFF
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(valor)
	chip.resized.connect(func() -> void: chip.pivot_offset = chip.size / 2.0)
	_chips[clave] = {"panel": chip, "valor": valor, "caja": caja}
	return chip


func _armar_barrio(datos: Dictionary) -> void:
	var rect: Array = datos.get("rect", [0, 0, 100, 100])
	var panel := Panel.new()
	panel.position = Vector2(rect[0], rect[1])
	panel.size = Vector2(rect[2], rect[3])
	var caja := StyleBoxFlat.new()
	caja.bg_color = BARRIO
	caja.set_border_width_all(2)
	caja.border_color = LINEA
	caja.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", caja)
	_mapa.add_child(panel)

	var nombre := _etiqueta(str(datos.get("nombre", "")), "Titulo")
	nombre.add_theme_font_size_override("font_size", 30)
	nombre.add_theme_color_override("font_color", TINTA)
	nombre.autowrap_mode = TextServer.AUTOWRAP_OFF
	nombre.position = Vector2(10, 2)
	panel.add_child(nombre)

	# Los lugares se acomodan en filas, según el tamaño del barrio.
	var columnas := maxi(1, floori((rect[2] - 16 + 6) / PASO_LUGAR))
	var filas := maxi(1, floori((rect[3] - 44 + 6) / PASO_LUGAR))
	var cuantos := mini(int(datos.get("lugares", 1)), columnas * filas)
	var ancho_usado := mini(cuantos, columnas) * PASO_LUGAR - 6
	var ranuras: Array = []
	for i in cuantos:
		var ranura: Ranura = Ranura.new()
		ranura.barrio = datos["id"]
		ranura.colores_recurso = _colores
		ranura.position = Vector2((rect[2] - ancho_usado) / 2.0 + (i % columnas) * PASO_LUGAR, 44 + floori(float(i) / columnas) * PASO_LUGAR)
		panel.add_child(ranura)
		ranura.tocada.connect(_al_tocar_lugar)
		ranura.construida.connect(_al_construirse)
		ranuras.append(ranura)
	_barrios[datos["id"]] = {"datos": datos, "panel": panel, "caja": caja, "ranuras": ranuras}

	var inicial := str(datos.get("pieza_inicial", ""))
	if not inicial.is_empty() and _piezas.has(inicial) and not ranuras.is_empty():
		ranuras[0].preparar(_piezas[inicial], 1)


func _armar_panel_mes() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("#7d1526")
	caja.content_margin_left = 40
	caja.content_margin_right = 40
	caja.content_margin_top = 24
	caja.content_margin_bottom = 36
	panel.add_theme_stylebox_override("panel", caja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	panel.add_child(columna)
	columna.add_child(_etiqueta("En el mundo", "Lugar"))
	_texto_mundo = _etiqueta("", "")
	_texto_mundo.add_theme_font_size_override("font_size", 27)
	_texto_mundo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(_texto_mundo)
	_boton_decision = Button.new()
	_boton_decision.custom_minimum_size = Vector2(0, 96)
	_boton_decision.pressed.connect(_decidir)
	_boton_decision.resized.connect(func() -> void: _boton_decision.pivot_offset = _boton_decision.size / 2.0)
	columna.add_child(_boton_decision)
	return panel


## Calles finas sobre el papel, para que el plano no se vea vacío.
func _dibujar_calles() -> void:
	var calle := Color(LINEA, 0.25)
	for x in range(0, int(ANCHO_PLANO), 36):
		_mapa.draw_line(Vector2(x, 0), Vector2(x + 40, ALTO_PLANO), calle, 1.0)
	for y in range(0, int(ALTO_PLANO), 48):
		_mapa.draw_line(Vector2(0, y), Vector2(ANCHO_PLANO, y + 12), calle, 1.0)


# --- El mes ---

func _empezar_mes(indice: int) -> void:
	var meses: Array = _datos.get("meses", [])
	_mes = indice
	var mes: Dictionary = meses[indice]
	_titulo_mes.text = str(mes.get("titulo", ""))
	_texto_mundo.text = str(mes.get("mundo", ""))
	_tiempo_mes = 0.0
	_decidido = false
	_boton_decision.disabled = false
	_boton_decision.text = "Decisión del mes"
	if _pulso_decision:
		_pulso_decision.kill()
	_pulso_decision = create_tween().set_loops()
	_pulso_decision.tween_property(_boton_decision, "scale", Vector2(1.03, 1.03), 0.6).set_trans(Tween.TRANS_SINE)
	_pulso_decision.tween_property(_boton_decision, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	_anunciar(str(mes.get("titulo", "")))


func _process(delta: float) -> void:
	if _pausa or _cerrando:
		return
	_tiempo_mes += delta
	var total := float(_datos.get("segundos_por_mes", 45))
	_barra_mes.value = _tiempo_mes / total * 100.0
	if _tiempo_mes >= total:
		_cerrar_mes()


func _cerrar_mes() -> void:
	_cerrando = true
	_detener_plano(true)
	if not _decidido:
		_decidir()
		await decision_tomada
	var avisos: Dictionary = _datos.get("avisos", {})
	var lineas: Array[String] = []

	# Registros: cada barrio con riesgo puede recibir una visita.
	var riesgo_total := 0
	for id: String in _barrios:
		var riesgo := _riesgo_barrio(id)
		riesgo_total += riesgo
		if randf() < Red.probabilidad_registro(riesgo, int(_recursos.get("peligro", 0))):
			var con_pieza: Array = _barrios[id]["ranuras"].filter(
				func(r: Ranura) -> bool: return r.estado != Ranura.Estado.VACIA and r.pieza.get("construible", true))
			if not con_pieza.is_empty():
				var perdida: Ranura = con_pieza.pick_random()
				var nombre_pieza := str(perdida.pieza.get("nombre", "")).to_lower()
				await _registro(id, perdida)
				lineas.append(str(avisos.get("registro", "%s: %s")) % [_barrios[id]["datos"]["nombre"], nombre_pieza])

	var efectos := Red.cierre_de_mes(_recursos, riesgo_total, _datos.get("cierre_de_mes", {}))
	lineas.push_front(str(avisos.get("cierre", "%s")) % _formato(efectos))
	var mes: Dictionary = _datos["meses"][_mes]
	await _resumen("Así terminó %s" % str(mes.get("titulo", "")).to_lower(), lineas, efectos)

	_detener_plano(false)
	_cerrando = false
	if int(_recursos.get("peligro", 0)) >= 10:
		_final("peligro")
	elif int(_recursos.get("salud", 0)) <= 0:
		_final("salud")
	elif _mes + 1 >= _datos.get("meses", []).size():
		_final("prototipo")
	else:
		_empezar_mes(_mes + 1)


func _riesgo_barrio(id: String) -> int:
	var total := 0
	for ranura: Ranura in _barrios[id]["ranuras"]:
		total += ranura.riesgo()
	return total


## Pinta el barrio más rojizo cuanto más riesgo acumula.
func _actualizar_riesgo(id: String) -> void:
	var caja: StyleBoxFlat = _barrios[id]["caja"]
	var destino := BARRIO.lerp(BARRIO_RIESGO, clampf(_riesgo_barrio(id) / 8.0, 0.0, 1.0))
	create_tween().tween_property(caja, "bg_color", destino, 0.4)


func _detener_plano(detener: bool) -> void:
	_pausa = detener
	_mapa.process_mode = Node.PROCESS_MODE_DISABLED if detener else Node.PROCESS_MODE_INHERIT


# --- Tocar un lugar ---

func _al_tocar_lugar(ranura: Ranura) -> void:
	if _pausa:
		return
	match ranura.estado:
		Ranura.Estado.VACIA:
			_hoja_poner(ranura)
		Ranura.Estado.PREPARANDO:
			_avisar(str(_datos.get("avisos", {}).get("preparando", "")))
			ranura.saltar()
		Ranura.Estado.ACTIVA:
			if ranura.lista:
				var da: Dictionary = ranura.recoger()
				_aplicar(da, ranura.get_global_rect().get_center() + Vector2(0, -50))
				ranura.saltar()
			else:
				_hoja_pieza(ranura)


func _al_construirse(ranura: Ranura) -> void:
	_chispas(ranura.get_global_rect().get_center())
	_actualizar_riesgo(ranura.barrio)


func _hoja_poner(ranura: Ranura) -> void:
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 14)
	contenido.add_child(_etiqueta("Poner en %s" % _barrios[ranura.barrio]["datos"]["nombre"], "Titulo"))
	for pieza: Dictionary in _datos.get("piezas", []):
		if not pieza.get("construible", true):
			continue
		var costo := int(pieza.get("costo", 1))
		var detalle := "%s Cada %d s: %s. Riesgo %d." % [pieza.get("detalle", ""), int(pieza.get("cada", 10)),
			_formato(Red.produccion(pieza, 1)), int(pieza.get("riesgo", 0))]
		var boton := Button.new()
		boton.text = "Poner · %d" % costo
		boton.disabled = int(_recursos.get("dinero", 0)) < costo
		boton.pressed.connect(_poner.bind(ranura, pieza))
		contenido.add_child(_fila_pieza(pieza, detalle, boton))
	_abrir_hoja(contenido)


func _poner(ranura: Ranura, pieza: Dictionary) -> void:
	var costo := int(pieza.get("costo", 1))
	if int(_recursos.get("dinero", 0)) < costo:
		_avisar(str(_datos.get("avisos", {}).get("sin_dinero", "")))
		return
	_cerrar_hoja()
	_aplicar({"dinero": -costo}, ranura.get_global_rect().get_center())
	ranura.preparar(pieza, 1)
	ranura.saltar()
	_actualizar_riesgo(ranura.barrio)


func _hoja_pieza(ranura: Ranura) -> void:
	var pieza: Dictionary = ranura.pieza
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 14)
	contenido.add_child(_etiqueta("%s · nivel %d" % [pieza.get("nombre", ""), ranura.nivel], "Titulo"))
	contenido.add_child(_etiqueta(str(pieza.get("detalle", "")), ""))
	contenido.add_child(_etiqueta("Cada %d s: %s. Riesgo %d." % [int(pieza.get("cada", 10)),
		_formato(Red.produccion(pieza, ranura.nivel)), Red.riesgo(pieza, ranura.nivel)], "TextoSuave"))
	if pieza.get("construible", true):
		if ranura.nivel < Red.NIVEL_MAXIMO:
			var costo := Red.costo_mejora(pieza, ranura.nivel)
			var mejorar := Button.new()
			mejorar.text = "Mejorar a nivel %d · %d" % [ranura.nivel + 1, costo]
			mejorar.custom_minimum_size = Vector2(0, 96)
			mejorar.disabled = int(_recursos.get("dinero", 0)) < costo
			mejorar.pressed.connect(_mejorar.bind(ranura))
			contenido.add_child(mejorar)
			contenido.add_child(_etiqueta("Al mejorar produce %s, pero el riesgo sube a %d." % [
				_formato(Red.produccion(pieza, ranura.nivel + 1)), Red.riesgo(pieza, ranura.nivel + 1)], "TextoSuave"))
		var desarmar := Button.new()
		desarmar.theme_type_variation = "BotonSecundario"
		desarmar.text = "Desarmar (no recuperas el dinero)"
		desarmar.custom_minimum_size = Vector2(0, 96)
		desarmar.pressed.connect(_desarmar.bind(ranura))
		contenido.add_child(desarmar)
	_abrir_hoja(contenido)


func _mejorar(ranura: Ranura) -> void:
	var costo := Red.costo_mejora(ranura.pieza, ranura.nivel)
	if int(_recursos.get("dinero", 0)) < costo:
		return
	_cerrar_hoja()
	_aplicar({"dinero": -costo}, ranura.get_global_rect().get_center())
	ranura.preparar(ranura.pieza, ranura.nivel + 1)
	ranura.saltar()
	_actualizar_riesgo(ranura.barrio)


func _desarmar(ranura: Ranura) -> void:
	_cerrar_hoja()
	_humo(ranura.get_global_rect().get_center())
	ranura.vaciar()
	_actualizar_riesgo(ranura.barrio)


# --- Decisión del mes ---

func _decidir() -> void:
	if _decidido or _hoja:
		return
	_decidido = true
	if _pulso_decision:
		_pulso_decision.kill()
	_boton_decision.scale = Vector2.ONE
	var decision: Dictionary = _datos["meses"][_mes].get("decision", {})
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 16)
	contenido.add_child(_etiqueta("Decisión del mes", "Lugar"))
	contenido.add_child(_etiqueta(str(decision.get("texto", "")), ""))
	for opcion: Dictionary in decision.get("opciones", []):
		var boton := Button.new()
		boton.theme_type_variation = "BotonSecundario"
		boton.text = str(opcion.get("texto", ""))
		boton.custom_minimum_size = Vector2(0, 96)
		boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		boton.pressed.connect(_elegir.bind(opcion, contenido, boton))
		contenido.add_child(boton)
	_abrir_hoja(contenido, false)


func _elegir(opcion: Dictionary, contenido: VBoxContainer, boton: Button) -> void:
	var desde := boton.get_global_rect().get_center()
	for hijo in contenido.get_children():
		if hijo is Button:
			hijo.queue_free()
	var marcas: Dictionary = opcion.get("marcas", {})
	for nombre: String in marcas:
		Juego.poner_marca(nombre, int(marcas[nombre]))
	var resultado := _etiqueta(str(opcion.get("resultado", "")), "")
	resultado.modulate.a = 0.0
	contenido.add_child(resultado)
	var efectos: Dictionary = opcion.get("efectos", {})
	if not efectos.is_empty():
		contenido.add_child(_etiqueta(_formato(efectos), "TextoSuave"))
	var seguir := Button.new()
	seguir.text = "Seguir"
	seguir.custom_minimum_size = Vector2(0, 96)
	seguir.pressed.connect(func() -> void:
		_cerrar_hoja()
		decision_tomada.emit())
	contenido.add_child(seguir)
	create_tween().tween_property(resultado, "modulate:a", 1.0, 0.4)
	_aplicar(efectos, desde)
	_boton_decision.disabled = true
	_boton_decision.text = "Decisión tomada"


# --- Registro, resumen y final ---

## Un auto negro llega por la calle, el barrio parpadea en rojo y se pierde una pieza.
func _registro(id: String, perdida: Ranura) -> void:
	var panel: Panel = _barrios[id]["panel"]
	var caja: StyleBoxFlat = _barrios[id]["caja"]
	var destino := panel.position + panel.size / 2.0
	var auto := _auto()
	auto.position = Vector2(-80, destino.y)
	_mapa.add_child(auto)
	var llegada := create_tween()
	llegada.tween_property(auto, "position", destino + Vector2(0, -10), 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await llegada.finished
	var color_antes := caja.bg_color
	var alarma := create_tween()
	for i in 3:
		alarma.tween_property(caja, "bg_color", Tema.PELIGRO, 0.15)
		alarma.tween_property(caja, "bg_color", color_antes, 0.15)
	await alarma.finished
	_humo(perdida.get_global_rect().get_center())
	perdida.vaciar()
	_actualizar_riesgo(id)
	var salida := create_tween()
	salida.tween_property(auto, "position:x", ANCHO_PLANO + 100.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await salida.finished
	auto.queue_free()


func _auto() -> Node2D:
	var auto := Node2D.new()
	var cuerpo := Polygon2D.new()
	cuerpo.polygon = PackedVector2Array([Vector2(-34, 4), Vector2(-30, -8), Vector2(-14, -10), Vector2(-8, -22),
		Vector2(16, -22), Vector2(24, -10), Vector2(34, -8), Vector2(36, 6), Vector2(-34, 6)])
	cuerpo.color = TINTA
	auto.add_child(cuerpo)
	for x in [-20.0, 22.0]:
		var rueda := Polygon2D.new()
		var puntos := PackedVector2Array()
		for i in 12:
			puntos.append(Vector2(x, 8) + Vector2.from_angle(TAU * i / 12.0) * 8.0)
		rueda.polygon = puntos
		rueda.color = Color("#3a3e45")
		auto.add_child(rueda)
	var faro := Polygon2D.new()
	faro.polygon = PackedVector2Array([Vector2(30, -6), Vector2(36, -6), Vector2(36, 0), Vector2(30, 0)])
	faro.color = Color("#f2c27a")
	auto.add_child(faro)
	auto.scale = Vector2.ONE * 1.3
	return auto


func _resumen(titulo: String, lineas: Array[String], efectos: Dictionary) -> void:
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 14)
	contenido.add_child(_etiqueta(titulo, "Titulo"))
	for linea in lineas:
		contenido.add_child(_etiqueta(linea, ""))
	var seguir := Button.new()
	seguir.text = "Seguir"
	seguir.custom_minimum_size = Vector2(0, 96)
	contenido.add_child(seguir)
	_abrir_hoja(contenido, false)
	await get_tree().create_timer(0.4).timeout
	_aplicar(efectos, Vector2(size.x / 2.0, size.y * 0.7))
	await seguir.pressed
	_cerrar_hoja()


func _final(clave: String) -> void:
	_detener_plano(true)
	_cerrando = true
	var final: Dictionary = _datos.get("finales", {}).get(clave, {})
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 14)
	contenido.add_child(_etiqueta(str(final.get("titulo", "")), "Titulo"))
	contenido.add_child(_etiqueta(str(final.get("texto", "")), ""))
	if not str(final.get("consejo", "")).is_empty():
		contenido.add_child(_etiqueta(str(final["consejo"]), "TextoSuave"))
	contenido.add_child(_etiqueta("Red: %d · Personas ayudadas: %d" % [int(_recursos.get("red", 0)), int(_recursos.get("ayudados", 0))], "Lugar"))
	var volver := Button.new()
	volver.text = "Volver al inicio"
	volver.custom_minimum_size = Vector2(0, 96)
	volver.pressed.connect(func() -> void: get_tree().change_scene_to_file(ESCENA_INICIO))
	contenido.add_child(volver)
	_abrir_hoja(contenido, false)


# --- Hojas que suben desde abajo ---

func _abrir_hoja(contenido: Control, cerrable: bool = true) -> void:
	if _hoja:
		_hoja.queue_free()
		_velo.queue_free()
	_detener_plano(true)
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0.0)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_STOP
	if cerrable:
		_velo.gui_input.connect(func(evento: InputEvent) -> void:
			if evento is InputEventMouseButton and evento.pressed:
				_cerrar_hoja())
	_capa.add_child(_velo)
	create_tween().tween_property(_velo, "color:a", 0.55, 0.25)

	_hoja = PanelContainer.new()
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("#9b2437")
	caja.corner_radius_top_left = 24
	caja.corner_radius_top_right = 24
	caja.content_margin_left = 40
	caja.content_margin_right = 40
	caja.content_margin_top = 32
	caja.content_margin_bottom = 48
	_hoja.add_theme_stylebox_override("panel", caja)
	_hoja.custom_minimum_size = Vector2(size.x, 0)
	_hoja.add_child(contenido)
	_hoja.position = Vector2(0, size.y)
	_capa.add_child(_hoja)
	var hoja := _hoja
	await get_tree().process_frame
	if not is_instance_valid(hoja):
		return
	hoja.size = Vector2(size.x, 0)
	await get_tree().process_frame
	if not is_instance_valid(hoja):
		return
	create_tween().tween_property(hoja, "position:y", size.y - hoja.size.y, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cerrar_hoja() -> void:
	if not _hoja:
		return
	var hoja := _hoja
	var velo := _velo
	_hoja = null
	_velo = null
	var salida := create_tween().set_parallel()
	salida.tween_property(hoja, "position:y", size.y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	salida.tween_property(velo, "color:a", 0.0, 0.22)
	salida.chain().tween_callback(hoja.queue_free)
	salida.tween_callback(velo.queue_free)
	if not _cerrando:
		_detener_plano(false)


func _fila_pieza(pieza: Dictionary, detalle: String, boton: Button) -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	var insignia := Panel.new()
	insignia.custom_minimum_size = Vector2(60, 60)
	insignia.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var redondo := StyleBoxFlat.new()
	redondo.bg_color = Color(str(pieza.get("color", "#cccccc")))
	redondo.set_corner_radius_all(30)
	redondo.set_border_width_all(3)
	redondo.border_color = TINTA
	insignia.add_theme_stylebox_override("panel", redondo)
	var letra := _etiqueta(str(pieza.get("letra", "")), "")
	letra.add_theme_color_override("font_color", TINTA)
	letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	insignia.add_child(letra)
	fila.add_child(insignia)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nombre := _etiqueta(str(pieza.get("nombre", "")), "")
	nombre.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 700))
	textos.add_child(nombre)
	var explicacion := _etiqueta(detalle, "TextoSuave")
	explicacion.add_theme_font_size_override("font_size", 26)
	textos.add_child(explicacion)
	fila.add_child(textos)
	boton.custom_minimum_size = Vector2(150, 88)
	boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(boton)
	return fila


# --- Efectos visuales ---

## Cambia los recursos y hace volar cada número hasta su lugar en la barra.
func _aplicar(efectos: Dictionary, desde: Vector2) -> void:
	_recursos = Recursos.aplicar(_recursos, efectos)
	var demora := 0.0
	for recurso: String in efectos:
		if int(efectos[recurso]) != 0 and _chips.has(recurso):
			_volar(recurso, int(efectos[recurso]), desde, demora)
			demora += 0.12


func _volar(recurso: String, cantidad: int, desde: Vector2, demora: float) -> void:
	var numero := _etiqueta(("+%d" if cantidad > 0 else "−%d") % absi(cantidad), "Titulo")
	numero.add_theme_font_size_override("font_size", 44)
	numero.add_theme_color_override("font_color", _colores.get(recurso, Color.WHITE))
	numero.add_theme_color_override("font_outline_color", TINTA)
	numero.add_theme_constant_override("outline_size", 10)
	numero.autowrap_mode = TextServer.AUTOWRAP_OFF
	numero.z_index = 20
	numero.position = desde - Vector2(24, 30)
	numero.modulate.a = 0.0
	_capa.add_child(numero)
	var chip: Control = _chips[recurso]["panel"]
	var hasta := chip.get_global_rect().get_center() - Vector2(24, 30)
	var vuelo := create_tween()
	vuelo.tween_interval(demora)
	vuelo.tween_property(numero, "modulate:a", 1.0, 0.1)
	vuelo.tween_property(numero, "position:y", numero.position.y - 40.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	vuelo.tween_property(numero, "position", hasta, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	vuelo.tween_callback(func() -> void:
		numero.queue_free()
		_actualizar_chip(recurso))


func _actualizar_chip(recurso: String) -> void:
	var chip: Dictionary = _chips[recurso]
	var valor := int(_recursos.get(recurso, 0))
	(chip["valor"] as Label).text = str(valor)
	if recurso == "peligro":
		var caja: StyleBoxFlat = chip["caja"]
		caja.bg_color = Color("#26282c").lerp(Tema.PELIGRO, clampf(valor / 10.0, 0.0, 0.85))
	var panel: Control = chip["panel"]
	var golpe := create_tween()
	golpe.tween_property(panel, "scale", Vector2(1.15, 1.15), 0.08)
	golpe.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Chispas doradas cuando algo queda listo.
func _chispas(donde: Vector2) -> void:
	var chispas := _particulas(Color("#f2c230"), 18, 260.0)
	chispas.position = donde
	_capa.add_child(chispas)
	chispas.emitting = true
	chispas.finished.connect(chispas.queue_free)


## Polvo gris cuando algo se desarma o se pierde.
func _humo(donde: Vector2) -> void:
	var polvo := _particulas(Color("#8a8172"), 14, 120.0)
	polvo.position = donde
	_capa.add_child(polvo)
	polvo.emitting = true
	polvo.finished.connect(polvo.queue_free)


func _particulas(color: Color, cantidad: int, velocidad: float) -> CPUParticles2D:
	var particulas := CPUParticles2D.new()
	particulas.z_index = 15
	particulas.one_shot = true
	particulas.explosiveness = 1.0
	particulas.amount = cantidad
	particulas.lifetime = 0.7
	particulas.spread = 180.0
	particulas.initial_velocity_min = velocidad * 0.5
	particulas.initial_velocity_max = velocidad
	particulas.gravity = Vector2(0, 300)
	particulas.scale_amount_min = 5.0
	particulas.scale_amount_max = 9.0
	var desvanecer := Gradient.new()
	desvanecer.set_color(0, color)
	desvanecer.set_color(1, Color(color, 0.0))
	particulas.color_ramp = desvanecer
	return particulas


## Un letrero grande en el medio del plano (por ejemplo, el mes nuevo).
func _anunciar(texto: String) -> void:
	var letrero := _etiqueta(texto, "Titulo")
	letrero.add_theme_font_size_override("font_size", 72)
	letrero.add_theme_color_override("font_outline_color", TINTA)
	letrero.add_theme_constant_override("outline_size", 14)
	letrero.autowrap_mode = TextServer.AUTOWRAP_OFF
	letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letrero.size = Vector2(size.x, 90)
	letrero.position = Vector2(0, 420)
	letrero.pivot_offset = letrero.size / 2.0
	letrero.scale = Vector2(0.6, 0.6)
	letrero.modulate.a = 0.0
	_capa.add_child(letrero)
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(letrero, "modulate:a", 1.0, 0.3)
	tween.tween_property(letrero, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(1.2)
	tween.chain().tween_property(letrero, "modulate:a", 0.0, 0.4)
	tween.chain().tween_callback(letrero.queue_free)


## Aviso corto arriba del plano, que se va solo.
func _avisar(texto: String) -> void:
	if texto.is_empty():
		return
	var aviso := PanelContainer.new()
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(Tema.BARRA, 0.92)
	caja.set_corner_radius_all(24)
	caja.content_margin_left = 24
	caja.content_margin_right = 24
	caja.content_margin_top = 12
	caja.content_margin_bottom = 12
	aviso.add_theme_stylebox_override("panel", caja)
	var etiqueta := _etiqueta(texto, "")
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_OFF
	aviso.add_child(etiqueta)
	aviso.modulate.a = 0.0
	_capa.add_child(aviso)
	await get_tree().process_frame
	aviso.position = Vector2((size.x - aviso.size.x) / 2.0, 260)
	var tween := create_tween()
	tween.tween_property(aviso, "modulate:a", 1.0, 0.2)
	tween.tween_interval(1.4)
	tween.tween_property(aviso, "modulate:a", 0.0, 0.3)
	tween.tween_callback(aviso.queue_free)


func _formato(efectos: Dictionary) -> String:
	var partes: Array[String] = []
	for recurso: Array in RECURSOS:
		var cantidad := int(efectos.get(recurso[0], 0))
		if cantidad != 0:
			partes.append(("+%d %s" if cantidad > 0 else "−%d %s") % [absi(cantidad), str(recurso[1]).to_lower()])
	return ", ".join(partes) if not partes.is_empty() else "sin cambios"


func _etiqueta(contenido: String, variacion: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.theme_type_variation = variacion
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return etiqueta
