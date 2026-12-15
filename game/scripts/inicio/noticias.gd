extends Control
## «Noticias del frente»: la tarjeta que cuenta lo que pasó en la guerra desde la última
## vez que el jugador miró el mapa. Solo trae hechos que ya ocurrieron en la fecha de la
## campaña (ver scripts/reglas/hechos.gd), para que nada se adelante.
## Las capitulaciones llevan una etiqueta roja. Al tocar «Seguir» se cierra y avisa con «terminada».

signal terminada

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")
const Fechas = preload("res://scripts/reglas/fechas.gd")

const ROJO_CAPITULACION := Color("#9c2a1e")
const LINEA := Color(0.79, 0.62, 0.35, 0.45)

## Los hechos a contar, ya ordenados por fecha.
var hechos: Array = []
## La fecha de la campaña (AAAA-MM-DD), para el subtítulo.
var fecha: String = ""
## id de país -> {nombre, color}.
var paises: Dictionary = {}
## Lo alto de la placa del título de la pantalla de inicio: la tarjeta queda debajo.
var arriba: float = 214.0

var _textos: Dictionary = {}
var _meses: Array = []
var _cerrando: bool = false


func _ready() -> void:
	var todos: Dictionary = Contenido.textos_inicio()
	_textos = todos.get("noticias", {})
	_meses = Contenido.textos_batalla().get("meses", [])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # que no se toque el mapa de atrás

	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.55)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)

	var tarjeta := PanelContainer.new()
	tarjeta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tarjeta.offset_left = 24
	tarjeta.offset_right = -24
	tarjeta.offset_top = arriba + 10
	tarjeta.offset_bottom = -40
	tarjeta.add_theme_stylebox_override("panel", Marcos.caja("panel"))
	add_child(tarjeta)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	tarjeta.add_child(columna)

	var titulo := Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	titulo.add_theme_font_size_override("font_size", 50)
	titulo.add_theme_color_override("font_color", Marcos.DORADO)
	titulo.text = str(_textos.get("titulo", "Noticias del frente")).to_upper()
	columna.add_child(titulo)

	var subtitulo := Label.new()
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitulo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 500))
	subtitulo.add_theme_font_size_override("font_size", 26)
	subtitulo.add_theme_color_override("font_color", Marcos.TEXTO_SUAVE)
	var en_palabras := Fechas.en_palabras(fecha, "{dia} de {mes} de {anio}", _meses)
	subtitulo.text = str(_textos.get("subtitulo", "")).format({"fecha": en_palabras})
	columna.add_child(subtitulo)
	columna.add_child(_linea())

	var desplazable := ScrollContainer.new()
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(desplazable)
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_right", 16)
	margen.mouse_filter = Control.MOUSE_FILTER_PASS
	desplazable.add_child(margen)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 16)
	lista.mouse_filter = Control.MOUSE_FILTER_PASS
	margen.add_child(lista)
	for i in hechos.size():
		if i > 0:
			lista.add_child(_linea())
		lista.add_child(_fila(hechos[i]))

	var seguir := Button.new()
	seguir.text = str(_textos.get("seguir", "Seguir")).to_upper()
	Marcos.boton_dorado(seguir, 42)
	seguir.custom_minimum_size = Vector2(0, 88)
	seguir.pressed.connect(_cerrar)
	columna.add_child(seguir)

	modulate.a = 0.0
	# Con pocas noticias la tarjeta se achica a lo que lleva y queda centrada debajo del título.
	await get_tree().process_frame
	var sobra := desplazable.size.y - margen.get_combined_minimum_size().y
	if sobra > 0:
		tarjeta.offset_top += sobra / 2.0
		tarjeta.offset_bottom -= sobra / 2.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


## Una noticia: la fecha en dorado, el país con su color, la etiqueta si capituló, y el texto.
func _fila(hecho: Dictionary) -> Control:
	var fila := VBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.mouse_filter = Control.MOUSE_FILTER_PASS

	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 12)
	cabeza.mouse_filter = Control.MOUSE_FILTER_PASS
	fila.add_child(cabeza)
	var cuando := Label.new()
	cuando.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 700))
	cuando.add_theme_font_size_override("font_size", 26)
	cuando.add_theme_color_override("font_color", Marcos.DORADO)
	cuando.text = Fechas.en_palabras(str(hecho.get("fecha", "")), "{dia} de {mes} de {anio}", _meses)
	cabeza.add_child(cuando)

	var pais: Dictionary = paises.get(str(hecho.get("pais", "")), {})
	var color: Color = pais.get("color", Color("#8c99a6"))
	var punto := Panel.new()
	var redondo := StyleBoxFlat.new()
	redondo.bg_color = color
	redondo.set_corner_radius_all(10)
	redondo.set_border_width_all(2)
	redondo.border_color = Color(0, 0, 0, 0.5)
	punto.add_theme_stylebox_override("panel", redondo)
	punto.custom_minimum_size = Vector2(20, 20)
	punto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabeza.add_child(punto)
	var nombre := Label.new()
	nombre.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 700))
	nombre.add_theme_font_size_override("font_size", 26)
	nombre.add_theme_color_override("font_color", color.lightened(0.45))
	nombre.text = str(pais.get("nombre", ""))
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.clip_text = true
	cabeza.add_child(nombre)

	if str(hecho.get("tipo", "")) == "capitulacion":
		var etiqueta := PanelContainer.new()
		var fondo := StyleBoxFlat.new()
		fondo.bg_color = ROJO_CAPITULACION
		fondo.set_corner_radius_all(4)
		fondo.set_border_width_all(2)
		fondo.border_color = Color("#e8c25a")
		fondo.content_margin_left = 10
		fondo.content_margin_right = 10
		fondo.content_margin_top = 2
		fondo.content_margin_bottom = 2
		etiqueta.add_theme_stylebox_override("panel", fondo)
		etiqueta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		etiqueta.mouse_filter = Control.MOUSE_FILTER_PASS
		var texto_etiqueta := Label.new()
		texto_etiqueta.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
		texto_etiqueta.add_theme_font_size_override("font_size", 20)
		texto_etiqueta.add_theme_color_override("font_color", Color("#fff1d6"))
		texto_etiqueta.text = str(_textos.get("capitulacion", "Capitulación")).to_upper()
		etiqueta.add_child(texto_etiqueta)
		cabeza.add_child(etiqueta)

	var texto := Label.new()
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(400, 0)
	texto.add_theme_font_size_override("font_size", 28)
	texto.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	texto.text = str(hecho.get("texto", ""))
	fila.add_child(texto)
	return fila


func _linea() -> ColorRect:
	var linea := ColorRect.new()
	linea.color = LINEA
	linea.custom_minimum_size = Vector2(0, 2)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return linea


func _cerrar() -> void:
	if _cerrando:
		return
	_cerrando = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var salida := create_tween()
	salida.tween_property(self, "modulate:a", 0.0, 0.2)
	await salida.finished
	terminada.emit()
	queue_free()
