extends Control
## La bienvenida para quien entra por primera vez: unas pocas páginas que se pasan
## con «Siguiente» y «Atrás». La primera pide el nombre (es opcional).
## Los textos vienen de data/textos_bienvenida.json.
## Al terminar (o al saltarla) guarda el nombre, marca Juego.vio_bienvenida y avisa con «terminada».

signal terminada

const Tema = preload("res://scripts/tema.gd")
const FONDO := Color("#15161a")
const PUNTO := 9.0          ## radio de los puntitos que dicen en qué página vas
const ENTRE_PUNTOS := 32.0

var _textos: Dictionary = {}
var _paginas: Array = []
var _pagina: int = 0
var _contenido: VBoxContainer
var _puntos: Control
var _atras: Button
var _siguiente: Button
var _campo_nombre: LineEdit
var _terminando: bool = false


func _ready() -> void:
	_textos = Contenido.textos_bienvenida()
	_paginas = _textos.get("paginas", [])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # que no se toque el mapa de atrás

	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 48)
	margen.add_theme_constant_override("margin_top", 32)
	margen.add_theme_constant_override("margin_bottom", 48)
	add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 24)
	margen.add_child(columna)

	# Arriba a la derecha: «Saltar».
	var saltar := Button.new()
	saltar.theme_type_variation = "BotonSecundario"
	saltar.text = _textos.get("saltar", "Saltar")
	saltar.custom_minimum_size = Vector2(200, 88)
	saltar.size_flags_horizontal = Control.SIZE_SHRINK_END
	saltar.pressed.connect(_terminar)
	columna.add_child(saltar)

	# En el medio: la página (título y párrafos), centrada en el alto.
	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", 28)
	_contenido.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenido.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_child(_contenido)

	# Abajo: los puntitos y los botones.
	_puntos = Control.new()
	_puntos.custom_minimum_size = Vector2(0, PUNTO * 2 + 8)
	_puntos.draw.connect(_dibujar_puntos)
	columna.add_child(_puntos)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	columna.add_child(fila)
	_atras = Button.new()
	_atras.theme_type_variation = "BotonSecundario"
	_atras.text = _textos.get("atras", "Atrás")
	_atras.custom_minimum_size = Vector2(0, 96)
	_atras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_atras.pressed.connect(_ir_a.bind(-1))
	fila.add_child(_atras)
	_siguiente = Button.new()
	_siguiente.custom_minimum_size = Vector2(0, 96)
	_siguiente.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_siguiente.pressed.connect(_ir_a.bind(1))
	fila.add_child(_siguiente)

	_mostrar_pagina()
	# Entra con un fundido suave.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


## Avanza (+1) o retrocede (-1). Pasada la última página, termina.
func _ir_a(paso: int) -> void:
	_guardar_nombre_escrito()
	var nueva := _pagina + paso
	if nueva >= _paginas.size():
		_terminar()
		return
	if nueva < 0:
		return
	_pagina = nueva
	var salida := create_tween()
	salida.tween_property(_contenido, "modulate:a", 0.0, 0.12)
	await salida.finished
	_mostrar_pagina()
	create_tween().tween_property(_contenido, "modulate:a", 1.0, 0.18)


func _mostrar_pagina() -> void:
	for hijo in _contenido.get_children():
		hijo.queue_free()
	_campo_nombre = null
	if _paginas.is_empty():
		return
	var pagina: Dictionary = _paginas[_pagina]

	var titulo := Label.new()
	titulo.theme_type_variation = "Titulo"
	titulo.text = pagina.get("titulo", "")
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenido.add_child(titulo)
	for texto: String in pagina.get("parrafos", []):
		var parrafo := Label.new()
		parrafo.text = texto
		parrafo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_contenido.add_child(parrafo)

	if pagina.get("pide_nombre", false):
		var pregunta := Label.new()
		pregunta.theme_type_variation = "Lugar"
		pregunta.text = _textos.get("pregunta_nombre", "")
		_contenido.add_child(pregunta)
		_campo_nombre = LineEdit.new()
		_campo_nombre.placeholder_text = _textos.get("pista_nombre", "")
		_campo_nombre.max_length = Juego.LARGO_NOMBRE
		_campo_nombre.text = Juego.nombre
		_campo_nombre.custom_minimum_size = Vector2(0, 96)
		_campo_nombre.add_theme_font_size_override("font_size", 34)
		_campo_nombre.text_submitted.connect(func(_texto: String) -> void: _ir_a(1))
		_contenido.add_child(_campo_nombre)

	_atras.visible = _pagina > 0
	var ultima := _pagina == _paginas.size() - 1
	_siguiente.text = _textos.get("empezar" if ultima else "siguiente", "")
	_puntos.queue_redraw()


func _dibujar_puntos() -> void:
	var total := _paginas.size()
	var ancho := (total - 1) * ENTRE_PUNTOS
	var inicio := Vector2((_puntos.size.x - ancho) / 2.0, _puntos.size.y / 2.0)
	for i in total:
		var color := Color(Tema.NEUTRO["acento"]) if i == _pagina else Color(1, 1, 1, 0.25)
		_puntos.draw_circle(inicio + Vector2(i * ENTRE_PUNTOS, 0), PUNTO, color)


func _guardar_nombre_escrito() -> void:
	if _campo_nombre != null:
		Juego.poner_nombre(_campo_nombre.text)


func _terminar() -> void:
	if _terminando:
		return
	_terminando = true
	_guardar_nombre_escrito()
	Juego.vio_bienvenida = true
	Juego.guardar()
	terminada.emit()
	var salida := create_tween()
	salida.tween_property(self, "modulate:a", 0.0, 0.3)
	await salida.finished
	queue_free()
