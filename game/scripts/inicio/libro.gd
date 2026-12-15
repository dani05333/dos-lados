extends Control
## El libro de la guerra: se abre con el ícono del libro en el mapa de inicio.
## Cuatro secciones: Batallas (las que ganaste), Ciudades y Personas (de esas batallas,
## data/libro.json) y Crónica (los hechos que ya te contaron las «Noticias del frente»).
## Nada de lo que todavía no pasó en la campaña aparece aquí.

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")
const Fechas = preload("res://scripts/reglas/fechas.gd")
const Libro = preload("res://scripts/reglas/libro.gd")
const Hechos = preload("res://scripts/reglas/hechos.gd")

const SECCIONES := ["batallas", "ciudades", "personas", "cronica"]
const FONDO_FICHA := Color(0.07, 0.08, 0.09, 0.55)
const BORDE_FICHA := Color(0.79, 0.62, 0.35, 0.45)
const ROJO_CAPITULACION := Color("#9c2a1e")
const VERDE_CIVIL := Color("#3d6b5a")

## id de país -> {nombre, color}.
var paises: Dictionary = {}
## La sección con la que se abre.
var seccion: String = "batallas"

var _textos: Dictionary = {}
var _meses: Array = []
var _orden: Array = []
var _ganadas: Dictionary = {}
var _datos: Dictionary = {}
var _pestanas: Dictionary = {}
var _lista: VBoxContainer
var _desplazable: ScrollContainer
var _cerrando: bool = false


func _ready() -> void:
	_textos = Contenido.textos_inicio().get("libro", {})
	_meses = Contenido.textos_batalla().get("meses", [])
	_orden = Contenido.campana().map(func(b: Dictionary) -> String: return str(b.get("id", "")))
	_ganadas = Juego.mejores
	_datos = Contenido.libro()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)

	var tarjeta := PanelContainer.new()
	tarjeta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tarjeta.offset_left = 16
	tarjeta.offset_right = -16
	tarjeta.offset_top = 24
	tarjeta.offset_bottom = -24
	tarjeta.add_theme_stylebox_override("panel", Marcos.caja("panel"))
	add_child(tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	tarjeta.add_child(columna)

	var cabeza := HBoxContainer.new()
	cabeza.alignment = BoxContainer.ALIGNMENT_CENTER
	cabeza.add_theme_constant_override("separation", 14)
	columna.add_child(cabeza)
	cabeza.add_child(Marcos.icono("libro", 52))
	var titulo := Label.new()
	titulo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	titulo.add_theme_font_size_override("font_size", 46)
	titulo.add_theme_color_override("font_color", Marcos.DORADO)
	titulo.text = str(_textos.get("titulo", "Libro de la guerra")).to_upper()
	cabeza.add_child(titulo)

	var fila_pestanas := HBoxContainer.new()
	fila_pestanas.add_theme_constant_override("separation", 6)
	columna.add_child(fila_pestanas)
	var nombres: Dictionary = _textos.get("secciones", {})
	for id: String in SECCIONES:
		var pestana := Button.new()
		pestana.text = str(nombres.get(id, id))
		pestana.focus_mode = Control.FOCUS_NONE
		pestana.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pestana.custom_minimum_size = Vector2(0, 68)
		pestana.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 700))
		pestana.add_theme_font_size_override("font_size", 24)
		pestana.pressed.connect(_elegir.bind(id))
		fila_pestanas.add_child(pestana)
		_pestanas[id] = pestana

	_desplazable = ScrollContainer.new()
	_desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(_desplazable)
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_right", 14)
	margen.mouse_filter = Control.MOUSE_FILTER_PASS
	_desplazable.add_child(margen)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 14)
	_lista.mouse_filter = Control.MOUSE_FILTER_PASS
	margen.add_child(_lista)

	var cerrar := Button.new()
	cerrar.text = str(_textos.get("cerrar", "Cerrar")).to_upper()
	Marcos.boton_dorado(cerrar, 40)
	cerrar.custom_minimum_size = Vector2(0, 84)
	cerrar.pressed.connect(_cerrar)
	columna.add_child(cerrar)

	_elegir(seccion)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


## Cambia de sección: la pestaña elegida va en dorado y la lista se arma de nuevo.
func _elegir(id: String) -> void:
	seccion = id
	for otra: String in _pestanas:
		var pestana: Button = _pestanas[otra]
		if otra == id:
			Marcos.boton_dorado(pestana, 24)
		else:
			Marcos.boton_metal(pestana)
			for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
				pestana.add_theme_color_override(estado, Marcos.TEXTO_CLARO)
	for hijo in _lista.get_children():
		hijo.queue_free()
	_desplazable.scroll_vertical = 0
	match id:
		"batallas":
			_armar_batallas()
		"ciudades":
			_armar_entradas(_datos.get("ciudades", []), _ficha_ciudad)
		"personas":
			_armar_entradas(_datos.get("personas", []), _ficha_persona)
		"cronica":
			_armar_cronica()


func _armar_batallas() -> void:
	var hay := false
	for id: String in _orden:
		if not _ganadas.has(id):
			continue
		hay = true
		var datos: Dictionary = Contenido.batalla(id)
		var ficha := _ficha()
		var columna: VBoxContainer = ficha.get_child(0)
		columna.add_child(_etiqueta(str(datos.get("nombre", id)), Tema.FUENTE_TITULO, 800, 36, Marcos.TEXTO_CLARO))
		var linea := HBoxContainer.new()
		linea.add_theme_constant_override("separation", 12)
		linea.mouse_filter = Control.MOUSE_FILTER_PASS
		columna.add_child(linea)
		linea.add_child(_etiqueta(str(datos.get("fecha", "")), Tema.FUENTE_TEXTO, 700, 24, Marcos.DORADO))
		var ganada := _etiqueta(str(_textos.get("jugada", "")), Tema.FUENTE_TEXTO, 600, 22, Marcos.TEXTO_SUAVE)
		ganada.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ganada.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linea.add_child(ganada)
		var resumen: String = str(datos.get("textos", {}).get("victoria", ""))
		columna.add_child(_parrafo(resumen))
		_lista.add_child(ficha)
	if not hay:
		_lista.add_child(_aviso(str(_textos.get("vacio", ""))))
	_poner_faltan(_orden.filter(func(id: String) -> bool: return not _ganadas.has(id)).size())


func _armar_entradas(entradas: Array, armar_ficha: Callable) -> void:
	var visibles := Libro.desbloqueadas(entradas, _orden, _ganadas)
	for e: Dictionary in visibles:
		_lista.add_child(armar_ficha.call(e))
	if visibles.is_empty():
		_lista.add_child(_aviso(str(_textos.get("vacio", ""))))
	_poner_faltan(Libro.faltan(entradas, _orden, _ganadas))


func _ficha_ciudad(ciudad: Dictionary) -> Control:
	var ficha := _ficha()
	var columna: VBoxContainer = ficha.get_child(0)
	columna.add_child(_etiqueta(str(ciudad.get("nombre", "")), Tema.FUENTE_TITULO, 800, 36, Marcos.TEXTO_CLARO))
	columna.add_child(_linea_pais_y_batalla(ciudad))
	columna.add_child(_parrafo(str(ciudad.get("historia", ""))))
	for campo: String in ["poblacion", "idioma", "oficios"]:
		columna.add_child(_dato(str(_textos.get(campo, campo)), str(ciudad.get(campo, ""))))
	return ficha


func _ficha_persona(persona: Dictionary) -> Control:
	var ficha := _ficha()
	var columna: VBoxContainer = ficha.get_child(0)
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 12)
	cabeza.mouse_filter = Control.MOUSE_FILTER_PASS
	columna.add_child(cabeza)
	var nombre := _etiqueta(str(persona.get("nombre", "")), Tema.FUENTE_TITULO, 800, 34, Marcos.TEXTO_CLARO)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cabeza.add_child(nombre)
	var civil := str(persona.get("rol", "")) == "civil"
	cabeza.add_child(_sello(str(_textos.get("civil" if civil else "militar", "")), VERDE_CIVIL if civil else Color("#4a4f57")))
	columna.add_child(_etiqueta(str(persona.get("cargo", "")), Tema.FUENTE_TEXTO, 600, 24, Marcos.TEXTO_SUAVE))
	columna.add_child(_linea_pais_y_batalla(persona))
	columna.add_child(_parrafo(str(persona.get("texto", ""))))
	return ficha


## La crónica: los hechos que ya contaron las «Noticias del frente», en orden.
func _armar_cronica() -> void:
	var hechos := Hechos.nuevos(Contenido.hechos(), "", Juego.fecha_noticias)
	for h: Dictionary in hechos:
		var ficha := _ficha()
		var columna: VBoxContainer = ficha.get_child(0)
		var cabeza := HBoxContainer.new()
		cabeza.add_theme_constant_override("separation", 12)
		cabeza.mouse_filter = Control.MOUSE_FILTER_PASS
		columna.add_child(cabeza)
		cabeza.add_child(_etiqueta(_en_palabras(str(h.get("fecha", ""))), Tema.FUENTE_TEXTO, 700, 24, Marcos.DORADO))
		var pais := _pais(str(h.get("pais", "")))
		pais.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cabeza.add_child(pais)
		if str(h.get("tipo", "")) == "capitulacion":
			cabeza.add_child(_sello(str(Contenido.textos_inicio().get("noticias", {}).get("capitulacion", "Capitulación")), ROJO_CAPITULACION))
		columna.add_child(_parrafo(str(h.get("texto", ""))))
		_lista.add_child(ficha)
	if hechos.is_empty():
		_lista.add_child(_aviso(str(_textos.get("vacio", ""))))


func _poner_faltan(n: int) -> void:
	if n > 0:
		_lista.add_child(_aviso(str(_textos.get("faltan", "")).format({"n": n})))


func _ficha() -> PanelContainer:
	var ficha := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = FONDO_FICHA
	estilo.border_color = BORDE_FICHA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 18
	estilo.content_margin_right = 18
	estilo.content_margin_top = 14
	estilo.content_margin_bottom = 16
	ficha.add_theme_stylebox_override("panel", estilo)
	ficha.mouse_filter = Control.MOUSE_FILTER_PASS
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	columna.mouse_filter = Control.MOUSE_FILTER_PASS
	ficha.add_child(columna)
	return ficha


func _linea_pais_y_batalla(entrada: Dictionary) -> Control:
	var linea := HBoxContainer.new()
	linea.add_theme_constant_override("separation", 12)
	linea.mouse_filter = Control.MOUSE_FILTER_PASS
	linea.add_child(_pais(str(entrada.get("pais", ""))))
	var nombre_batalla := str(Contenido.batalla(str(entrada.get("batalla", ""))).get("nombre", ""))
	var batalla := _etiqueta(nombre_batalla, Tema.FUENTE_TEXTO, 600, 22, Marcos.DORADO)
	batalla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	batalla.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	batalla.clip_text = true
	linea.add_child(batalla)
	return linea


## El punto del color del país y su nombre.
func _pais(id: String) -> Control:
	var datos: Dictionary = paises.get(id, {})
	var color: Color = datos.get("color", Color("#8c99a6"))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	fila.mouse_filter = Control.MOUSE_FILTER_PASS
	var punto := Panel.new()
	var redondo := StyleBoxFlat.new()
	redondo.bg_color = color
	redondo.set_corner_radius_all(9)
	redondo.set_border_width_all(2)
	redondo.border_color = Color(0, 0, 0, 0.5)
	punto.add_theme_stylebox_override("panel", redondo)
	punto.custom_minimum_size = Vector2(18, 18)
	punto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	punto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(punto)
	fila.add_child(_etiqueta(str(datos.get("nombre", "")), Tema.FUENTE_TEXTO, 700, 24, color.lightened(0.45)))
	return fila


## Un dato corto: el nombre en dorado y, debajo, el valor.
func _dato(nombre: String, valor: String) -> Control:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 0)
	caja.mouse_filter = Control.MOUSE_FILTER_PASS
	caja.add_child(_etiqueta(nombre.to_upper(), Tema.FUENTE_TEXTO, 700, 20, Marcos.DORADO))
	caja.add_child(_parrafo(valor))
	return caja


func _sello(texto: String, fondo_color: Color) -> Control:
	var sello := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = fondo_color
	fondo.set_corner_radius_all(4)
	fondo.set_border_width_all(2)
	fondo.border_color = Color("#e8c25a")
	fondo.content_margin_left = 10
	fondo.content_margin_right = 10
	fondo.content_margin_top = 2
	fondo.content_margin_bottom = 2
	sello.add_theme_stylebox_override("panel", fondo)
	sello.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sello.mouse_filter = Control.MOUSE_FILTER_PASS
	sello.add_child(_etiqueta(texto.to_upper(), Tema.FUENTE_TITULO, 800, 20, Color("#fff1d6")))
	return sello


func _aviso(texto: String) -> Label:
	var etiqueta := _parrafo(texto)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_color_override("font_color", Marcos.TEXTO_SUAVE)
	return etiqueta


func _parrafo(texto: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size = Vector2(300, 0)
	etiqueta.add_theme_font_size_override("font_size", 26)
	etiqueta.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	etiqueta.text = texto
	return etiqueta


func _etiqueta(texto: String, fuente: String, grosor: int, tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_font_override("font", Tema.fuente(fuente, grosor))
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.text = texto
	return etiqueta


func _en_palabras(fecha: String) -> String:
	return Fechas.en_palabras(fecha, "{dia} de {mes} de {anio}", _meses)


func _cerrar() -> void:
	if _cerrando:
		return
	_cerrando = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var salida := create_tween()
	salida.tween_property(self, "modulate:a", 0.0, 0.18)
	await salida.finished
	queue_free()
