extends PanelContainer
## La plaquita de al lado del sonido que dice con quién juegas y contra quién:
## «TÚ  [bandera] CHINA» y debajo «CONTRA  [bandera] JAPÓN». Así, entrando a cualquier
## batalla, se sabe de qué lado estás sin abrir el objetivo.

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")

const BRONCE := Color("#b08a4f")
const ORO := Color("#e7c27d")
const COLOR_PLACA := Color("#2a2e32")
## A la derecha del botón de sonido (que va de x = 128 a 216, en y = 128).
const IZQUIERDA := 236.0
const ARRIBA := 132.0
const MARGEN_DERECHO := 20.0
const LADO_BANDERA := 30.0


## «bandos»: los de la batalla ([{id, nombre}]). «jugador»: el id del tuyo.
func armar(bandos: Array, jugador: String, textos: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := StyleBoxFlat.new()
	e.bg_color = COLOR_PLACA
	e.set_border_width_all(3)
	e.border_color = BRONCE
	e.set_corner_radius_all(6)
	e.content_margin_left = 14
	e.content_margin_right = 16
	e.content_margin_top = 6
	e.content_margin_bottom = 8
	e.shadow_color = Color(0, 0, 0, 0.5)
	e.shadow_size = 5
	add_theme_stylebox_override("panel", e)
	position = Vector2(IZQUIERDA, ARRIBA)
	var tuyo: Array = []
	var enemigos: Array = []
	for b: Dictionary in bandos:
		(tuyo if str(b.get("id", "")) == jugador else enemigos).append(b)
	var columnas := GridContainer.new()
	columnas.columns = 2
	columnas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columnas.add_theme_constant_override("h_separation", 12)
	columnas.add_theme_constant_override("v_separation", 2)
	add_child(columnas)
	_fila(columnas, str(textos.get("juegas_con", "Tú")), tuyo, textos)
	_fila(columnas, str(textos.get("contra", "Contra")), enemigos, textos)


## Lo que mide de ancho como máximo (hasta el borde derecho de la pantalla).
func ancho_libre(ancho_pantalla: float) -> float:
	return ancho_pantalla - IZQUIERDA - MARGEN_DERECHO


func _fila(columnas: GridContainer, titulo: String, lista: Array, textos: Dictionary) -> void:
	var rotulo := _etiqueta(titulo.to_upper(), Tema.fuente(Tema.FUENTE_TEXTO, 700), 20, ORO)
	rotulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	columnas.add_child(rotulo)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 8)
	columnas.add_child(fila)
	for i in lista.size():
		var b: Dictionary = lista[i]
		if i > 0:
			fila.add_child(_etiqueta(str(textos.get("y", "y")), Tema.fuente(Tema.FUENTE_TEXTO, 700), 20, ORO))
		var ruta := "res://assets/interfaz/bandera_%s.png" % str(b.get("id", ""))
		if ResourceLoader.exists(ruta):
			var bandera := TextureRect.new()
			bandera.texture = load(ruta)
			bandera.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bandera.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bandera.custom_minimum_size = Vector2(LADO_BANDERA, LADO_BANDERA)
			bandera.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fila.add_child(bandera)
		var nombre := _etiqueta(str(b.get("nombre", "")).to_upper(), Tema.fuente(Tema.FUENTE_TITULO, 700), 26, Marcos.TEXTO_CLARO)
		nombre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fila.add_child(nombre)


## Si no cabe en el ancho que queda, achica la letra de los nombres hasta que quepa.
func ajustar(ancho_pantalla: float) -> void:
	var libre := ancho_libre(ancho_pantalla)
	for tamano in [26, 24, 22, 20, 18, 16]:
		for n in _nombres():
			n.add_theme_font_size_override("font_size", tamano)
		reset_size()
		if get_combined_minimum_size().x <= libre:
			return


func _nombres() -> Array[Label]:
	var lista: Array[Label] = []
	for fila in get_child(0).get_children():
		if fila is HBoxContainer:
			for hijo in fila.get_children():
				if hijo is Label and hijo.get_theme_font("font") == Tema.fuente(Tema.FUENTE_TITULO, 700):
					lista.append(hijo)
	return lista


func _etiqueta(texto: String, fuente: Font, tamano: int, color: Color) -> Label:
	var e := Label.new()
	e.text = texto
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.add_theme_font_override("font", fuente)
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	return e
