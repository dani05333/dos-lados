extends Control
## Prototipo de escena viva: «El tren de vuelta» con ilustración animada,
## texto que se escribe solo, toques para avanzar y un gesto del jugador (el volante).
## Textos: data/de/prologo.json (la escena) y data/de/prototipo_tren.json (el volante).

const Tema = preload("res://scripts/tema.gd")
const Ilustracion = preload("res://scripts/prototipo/ilustracion_tren.gd")
const ESCENA_INICIO := "res://scenes/inicio.tscn"
const DATOS := "de/prototipo_tren.json"
const LETRAS_POR_SEGUNDO := 80.0
const PAPEL := Color("#f4f1ea")
const TINTA := Color("#1e1b16")

enum Estado { LLEGANDO, ESCRIBIENDO, ESPERANDO_TOQUE, ELIGIENDO, FIN }

var _estado: Estado = Estado.LLEGANDO
var _datos: Dictionary = {}
var _parrafos: Array = []
var _indice: int = 0

var _ilustracion: Ilustracion
var _scroll: ScrollContainer
var _texto: VBoxContainer
var _abajo: VBoxContainer
var _pista: Label
var _pulso: Tween
var _escritura: Tween
var _escribiendo: Label
var _al_terminar: Callable
var _volante: PanelContainer


func _ready() -> void:
	theme = Tema.crear(Contenido.pais("de").get("colores", {}))
	var leido: Variant = Contenido.leer(DATOS)
	_datos = leido if leido is Dictionary else {}
	var paso := _buscar_paso(str(_datos.get("paso", "")))
	_parrafos = paso.get("parrafos", [])
	_armar(paso)
	_empezar()


func _buscar_paso(id: String) -> Dictionary:
	for paso: Dictionary in Contenido.prologo("de"):
		if paso.get("id", "") == id:
			return paso
	return {}


func _armar(paso: Dictionary) -> void:
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	add_child(columna)

	_ilustracion = Ilustracion.new()
	columna.add_child(_ilustracion)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(_scroll)
	var margen := _margen(40, 28, 40, 16)
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margen)
	_texto = VBoxContainer.new()
	_texto.add_theme_constant_override("separation", 22)
	margen.add_child(_texto)

	var lugar := _etiqueta(str(paso.get("lugar", "")), "Lugar")
	var titulo := _etiqueta(str(paso.get("titulo", "")), "Titulo")
	lugar.modulate.a = 0.0
	titulo.modulate.a = 0.0
	_texto.add_child(lugar)
	_texto.add_child(titulo)

	var pie := _margen(40, 8, 40, 36)
	columna.add_child(pie)
	_abajo = VBoxContainer.new()
	_abajo.add_theme_constant_override("separation", 16)
	pie.add_child(_abajo)
	_pista = _etiqueta("Toca para seguir", "TextoSuave")
	_pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pista.modulate.a = 0.0
	_abajo.add_child(_pista)


func _empezar() -> void:
	_ilustracion.llegar()
	# Mientras el tren frena, aparecen el lugar y el título.
	var entrada := create_tween()
	entrada.tween_interval(0.6)
	entrada.tween_property(_texto.get_child(0), "modulate:a", 1.0, 0.4)
	entrada.tween_property(_texto.get_child(1), "modulate:a", 1.0, 0.5)
	await _ilustracion.tren_detenido
	_siguiente_parrafo()


# --- Texto que se escribe solo ---

func _siguiente_parrafo() -> void:
	var ultimo := _indice >= _parrafos.size() - 1
	_escribir(str(_parrafos[_indice]), "", _mostrar_volante if ultimo else _esperar_toque)


func _escribir(contenido: String, variacion: String, al_terminar: Callable) -> void:
	_estado = Estado.ESCRIBIENDO
	_al_terminar = al_terminar
	_escribiendo = _etiqueta(contenido, variacion)
	# Las letras aparecen sin que las palabras salten de línea.
	_escribiendo.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_escribiendo.visible_ratio = 0.0
	_texto.add_child(_escribiendo)
	_escritura = create_tween()
	_escritura.tween_property(_escribiendo, "visible_ratio", 1.0, contenido.length() / LETRAS_POR_SEGUNDO)
	_escritura.finished.connect(_terminar_escritura)


func _terminar_escritura() -> void:
	if _escritura:
		_escritura.kill()
	_escribiendo.visible_ratio = 1.0
	_al_terminar.call()


func _esperar_toque() -> void:
	_estado = Estado.ESPERANDO_TOQUE
	_pulso = create_tween().set_loops()
	_pulso.tween_property(_pista, "modulate:a", 1.0, 0.6)
	_pulso.tween_property(_pista, "modulate:a", 0.35, 0.6)


func _process(_delta: float) -> void:
	# El texto baja solo para que siempre se vea la última línea
	# (también cuando aparecen botones abajo y el espacio se achica).
	if _estado != Estado.ESPERANDO_TOQUE:
		var barra := _scroll.get_v_scroll_bar()
		_scroll.scroll_vertical = int(lerpf(_scroll.scroll_vertical, barra.max_value, 0.2))


func _input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton == null or not boton.pressed or boton.button_index != MOUSE_BUTTON_LEFT:
		return
	match _estado:
		Estado.ESCRIBIENDO:
			# Un toque mientras se escribe muestra el párrafo entero.
			_terminar_escritura()
		Estado.ESPERANDO_TOQUE:
			_pulso.kill()
			_pista.modulate.a = 0.0
			_indice += 1
			_siguiente_parrafo()


# --- El volante ---

func _mostrar_volante() -> void:
	_estado = Estado.ELIGIENDO
	var volante: Dictionary = _datos.get("volante", {})
	_ilustracion.adelantar_soldado()
	_texto.add_child(_etiqueta(str(volante.get("pregunta", "")), "TextoSuave"))

	# El papel sale de la mano del soldado y vuela hacia ti, girando.
	_volante = PanelContainer.new()
	var papel := StyleBoxFlat.new()
	papel.bg_color = PAPEL
	papel.set_content_margin_all(32)
	papel.shadow_color = Color(0, 0, 0, 0.45)
	papel.shadow_size = 10
	papel.shadow_offset = Vector2(4, 8)
	_volante.add_theme_stylebox_override("panel", papel)
	var lema := _etiqueta(str(volante.get("texto", "")), "Titulo")
	lema.add_theme_color_override("font_color", TINTA)
	lema.add_theme_font_size_override("font_size", 54)
	lema.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lema.custom_minimum_size = Vector2(460, 0)
	_volante.add_child(lema)
	_volante.modulate.a = 0.0
	add_child(_volante)
	await get_tree().process_frame
	_volante.pivot_offset = _volante.size / 2.0

	var desde := _ilustracion.punto_soldado() - _volante.size / 2.0
	var hasta := Vector2((size.x - _volante.size.x) / 2.0, size.y * 0.30)
	_volante.position = desde
	_volante.scale = Vector2.ONE * 0.15
	_volante.rotation_degrees = -30.0
	var vuelo := create_tween().set_parallel()
	vuelo.tween_property(_volante, "modulate:a", 1.0, 0.2)
	vuelo.tween_property(_volante, "position", hasta, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	vuelo.tween_property(_volante, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	vuelo.tween_property(_volante, "rotation_degrees", -4.0, 0.7).set_trans(Tween.TRANS_SINE)
	await vuelo.finished

	# El papel tiembla un poco en la mano, como movido por el viento.
	var viento := create_tween().set_loops()
	viento.tween_property(_volante, "rotation_degrees", -2.5, 0.9).set_trans(Tween.TRANS_SINE)
	viento.tween_property(_volante, "rotation_degrees", -5.0, 0.9).set_trans(Tween.TRANS_SINE)
	_volante.set_meta("viento", viento)

	var opciones: Array = volante.get("opciones", [])
	for i in opciones.size():
		var boton := Button.new()
		boton.text = str(opciones[i].get("texto", ""))
		boton.custom_minimum_size = Vector2(0, 96)
		if i > 0:
			boton.theme_type_variation = "BotonSecundario"
		boton.modulate.a = 0.0
		boton.pressed.connect(_elegir.bind(opciones[i]))
		_abajo.add_child(boton)
		create_tween().tween_property(boton, "modulate:a", 1.0, 0.3).set_delay(0.15 * i)


func _elegir(opcion: Dictionary) -> void:
	if _estado != Estado.ELIGIENDO:
		return
	_estado = Estado.FIN
	for hijo in _abajo.get_children():
		if hijo is Button:
			hijo.queue_free()
	var marcas: Dictionary = opcion.get("marcas", {})
	for nombre: String in marcas:
		Juego.poner_marca(nombre, int(marcas[nombre]))

	(_volante.get_meta("viento") as Tween).kill()
	var salida := create_tween().set_parallel()
	if int(marcas.get("volante", 0)) == 1:
		# Se dobla y se va al bolsillo (abajo a la izquierda).
		salida.tween_property(_volante, "scale", Vector2(0.08, 0.12), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		salida.tween_property(_volante, "position", Vector2(-_volante.size.x * 0.3, size.y - _volante.size.y * 0.6), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		salida.tween_property(_volante, "rotation_degrees", -70.0, 0.55)
	else:
		# Cae al andén dando vueltas.
		salida.tween_property(_volante, "position:y", size.y + 200.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		salida.tween_property(_volante, "position:x", _volante.position.x + 120.0, 1.1).set_trans(Tween.TRANS_SINE)
		salida.tween_property(_volante, "rotation_degrees", 140.0, 1.1)
	await salida.finished
	_volante.queue_free()
	_escribir(str(opcion.get("resultado", "")), "", _mostrar_final)


func _mostrar_final() -> void:
	_estado = Estado.FIN
	var volver := Button.new()
	volver.text = "Volver al inicio"
	volver.custom_minimum_size = Vector2(0, 96)
	volver.modulate.a = 0.0
	volver.pressed.connect(func() -> void: get_tree().change_scene_to_file(ESCENA_INICIO))
	_abajo.add_child(volver)
	create_tween().tween_property(volver, "modulate:a", 1.0, 0.3)


func _etiqueta(contenido: String, variacion: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.theme_type_variation = variacion
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return etiqueta


func _margen(izquierda: int, arriba: int, derecha: int, abajo: int) -> MarginContainer:
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", izquierda)
	margen.add_theme_constant_override("margin_top", arriba)
	margen.add_theme_constant_override("margin_right", derecha)
	margen.add_theme_constant_override("margin_bottom", abajo)
	return margen
