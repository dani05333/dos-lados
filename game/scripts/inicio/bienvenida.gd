extends Control
## La bienvenida para quien entra por primera vez: unas pocas páginas que se pasan
## con «Siguiente» y «Atrás». La primera pide el nombre (es opcional).
## Los textos vienen de data/textos_bienvenida.json.
## Al terminar (o al saltarla) guarda el nombre, marca Juego.vio_bienvenida y avisa con «terminada».

signal terminada

const Tema = preload("res://scripts/tema.gd")
const Pantallas = preload("res://scripts/inicio/pantallas.gd")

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
	fondo.color = Pantallas.FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.offset_bottom = -Pantallas.ALTO_PIE
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 40)
	margen.add_theme_constant_override("margin_top", 28)
	margen.add_theme_constant_override("margin_bottom", 24)
	add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 20)
	margen.add_child(columna)

	# Arriba a la derecha: «Saltar», en metal.
	var saltar := Button.new()
	Pantallas.boton_metal(saltar, _textos.get("saltar", "Saltar"))
	saltar.size_flags_horizontal = Control.SIZE_SHRINK_END
	saltar.pressed.connect(_terminar)
	columna.add_child(saltar)

	# En el medio: la página (título con laureles, panel con el texto y el nombre).
	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", 22)
	_contenido.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contenido.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_child(_contenido)

	# Abajo: los puntitos en su placa, y la banda con los botones.
	_puntos = Pantallas.puntos(_paginas.size())
	columna.add_child(_puntos)
	var fila := Pantallas.pie(self)
	_atras = Button.new()
	Pantallas.boton_metal(_atras, _textos.get("atras", "Atrás"), 36, Pantallas.ALTO_BOTON)
	_atras.custom_minimum_size.x = 200
	_atras.pressed.connect(_ir_a.bind(-1))
	fila.add_child(_atras)
	_siguiente = Button.new()
	Pantallas.boton_avanzar(_siguiente, "")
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

	_contenido.add_child(Pantallas.laureles_arriba(300))
	var titulo := Pantallas.titulo_dorado(pagina.get("titulo", ""), 62)
	titulo.add_theme_constant_override("line_spacing", -6)
	_contenido.add_child(titulo)
	_contenido.add_child(Pantallas.laureles_abajo(560))
	var panel := Pantallas.panel(14)
	_contenido.add_child(panel)
	var texto := VBoxContainer.new()
	texto.add_theme_constant_override("separation", 16)
	panel.add_child(texto)
	for parrafo: String in pagina.get("parrafos", []):
		texto.add_child(Pantallas.parrafo(parrafo))

	if pagina.get("pide_nombre", false):
		var pregunta := HBoxContainer.new()
		pregunta.add_theme_constant_override("separation", 12)
		var estrella := TextureRect.new()
		estrella.texture = Pantallas.Marcos.textura("estrella_llena")
		estrella.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		estrella.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		estrella.custom_minimum_size = Vector2(40, 40)
		pregunta.add_child(estrella)
		var letrero := Pantallas.titulo_dorado(_textos.get("pregunta_nombre", ""), 40)
		letrero.autowrap_mode = TextServer.AUTOWRAP_OFF
		letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		pregunta.add_child(letrero)
		_contenido.add_child(pregunta)
		_campo_nombre = LineEdit.new()
		Pantallas.campo(_campo_nombre)
		_campo_nombre.placeholder_text = _textos.get("pista_nombre", "")
		_campo_nombre.max_length = Juego.LARGO_NOMBRE
		_campo_nombre.text = Juego.nombre
		_campo_nombre.custom_minimum_size = Vector2(0, 92)
		_campo_nombre.add_theme_font_size_override("font_size", 32)
		_campo_nombre.text_submitted.connect(func(_texto: String) -> void: _ir_a(1))
		if _en_la_web():
			_pedir_con_ventanita(_campo_nombre)
		_contenido.add_child(_campo_nombre)

	_atras.visible = _pagina > 0
	var ultima := _pagina == _paginas.size() - 1
	_siguiente.text = str(_textos.get("empezar" if ultima else "siguiente", "")).to_upper()
	Pantallas.marcar_punto(_puntos, _pagina)


## En la web, el campo no abre el teclado del celular (Godot no lo muestra en el iPhone ni en
## Android): al tocarlo, el nombre se pide con la ventanita del propio navegador, como en
## «Perfiles». El campo queda solo para mostrar lo que se escribió.
func _pedir_con_ventanita(campo: LineEdit) -> void:
	campo.editable = false
	campo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	campo.add_theme_stylebox_override("read_only", campo.get_theme_stylebox("normal"))
	campo.add_theme_color_override("font_uneditable_color", campo.get_theme_color("font_color"))
	campo.gui_input.connect(_al_tocar_campo.bind(campo))


func _al_tocar_campo(evento: InputEvent, campo: LineEdit) -> void:
	var boton := evento as InputEventMouseButton
	if boton == null or boton.button_index != MOUSE_BUTTON_LEFT or boton.pressed:
		return
	campo.accept_event()
	var pregunta: String = JSON.stringify(str(_textos.get("pregunta_nombre", "")))
	var actual: String = JSON.stringify(campo.text)
	var escrito: Variant = JavaScriptBridge.eval("window.prompt(%s, %s)" % [pregunta, actual], true)
	if escrito == null:
		return   # tocó Cancelar
	campo.text = str(escrito).strip_edges().left(Juego.LARGO_NOMBRE).strip_edges()
	Juego.poner_nombre(campo.text)


func _en_la_web() -> bool:
	return OS.has_feature("web") or Cuenta.como_en_la_web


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
