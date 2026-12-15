extends Control
## Pantalla de escena del prólogo: ilustración, lugar, título, párrafos, noticia y «Continuar».
## Muestra el paso Juego.paso del país Juego.pais. El texto viene de data/<país>/prologo.json.

const Tema = preload("res://scripts/tema.gd")
const ESCENA_INICIO := "res://scenes/inicio.tscn"
const CARPETA_ILUSTRACIONES := "res://assets/ilustraciones/"
const ALTO_ILUSTRACION := 420

## Colores de papel para las tarjetas (docs/estilo-visual.md).
const PAPEL_DIARIO := Color("#f4f1ea")
const PAPEL_REAL := Color("#e6d3a3")
const TINTA := Color("#1e1b16")

var _colores: Dictionary = {}
var _ilustracion: TextureRect
var _scroll: ScrollContainer
var _contenido: VBoxContainer
var _boton: Button


func _ready() -> void:
	if not Juego.hay_partida():
		Juego.cargar()
	_colores = Contenido.pais(Juego.pais).get("colores", {})
	theme = Tema.crear(_colores)
	_armar()
	_mostrar()


## Arma las piezas fijas de la pantalla, una sola vez.
func _armar() -> void:
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	columna.add_theme_constant_override("separation", 0)
	add_child(columna)

	_ilustracion = TextureRect.new()
	_ilustracion.custom_minimum_size = Vector2(0, ALTO_ILUSTRACION)
	_ilustracion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ilustracion.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	columna.add_child(_ilustracion)

	# El texto va en un scroll: si es largo, se desliza con el dedo.
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(_scroll)

	var margen := _margen(40, 32, 40, 24)
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margen)

	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", 24)
	margen.add_child(_contenido)

	# El botón queda siempre abajo, fuera del scroll.
	var abajo := _margen(40, 16, 40, 40)
	columna.add_child(abajo)
	_boton = Button.new()
	_boton.custom_minimum_size = Vector2(0, 96)
	_boton.pressed.connect(_continuar)
	abajo.add_child(_boton)


## Llena la pantalla con el paso actual.
func _mostrar() -> void:
	for hijo in _contenido.get_children():
		hijo.queue_free()
	_scroll.scroll_vertical = 0

	var paso: Dictionary = Contenido.paso(Juego.pais, Juego.paso)
	if paso.is_empty():
		_mostrar_final()
		return

	_ilustracion.texture = _textura_ilustracion(str(paso.get("ilustracion", "")))
	_contenido.add_child(_texto(str(paso.get("lugar", "")), "Lugar"))
	_contenido.add_child(_texto(str(paso.get("titulo", "")), "Titulo"))

	var tipo: String = paso.get("tipo", "escena")
	for parrafo in paso.get("parrafos", []):
		_contenido.add_child(_texto(str(parrafo), ""))
	if tipo != "escena" and tipo != "fin":
		_contenido.add_child(_texto("Esta misión todavía no está hecha en esta versión del juego. Puedes seguir con la historia.", "TextoSuave"))

	var noticia: Variant = paso.get("noticia")
	if noticia is Dictionary:
		_contenido.add_child(_tarjeta(str(noticia.get("titulo", "")), str(noticia.get("texto", "")), PAPEL_DIARIO, -0.7))
	if paso.has("real"):
		_contenido.add_child(_tarjeta("En la historia real", str(paso["real"]), PAPEL_REAL, 0.5))

	_boton.text = "Volver al inicio" if tipo == "fin" else "Continuar"
	_aparecer()


func _mostrar_final() -> void:
	_ilustracion.texture = _textura_ilustracion("")
	_contenido.add_child(_texto("Fin del prólogo, por ahora", "Titulo"))
	_contenido.add_child(_texto("La historia sigue en una próxima versión del juego.", "TextoSuave"))
	_boton.text = "Volver al inicio"
	_aparecer()


func _continuar() -> void:
	var paso: Dictionary = Contenido.paso(Juego.pais, Juego.paso)
	if paso.is_empty() or paso.get("tipo", "") == "fin":
		get_tree().change_scene_to_file(ESCENA_INICIO)
		return
	Juego.avanzar_paso()
	Juego.guardar()
	_mostrar()


## Aparición suave del texto (0,3 s).
func _aparecer() -> void:
	_contenido.modulate.a = 0.0
	create_tween().tween_property(_contenido, "modulate:a", 1.0, 0.3)


## Usa la imagen de assets/ilustraciones/ si existe; si no, un cielo con degradado.
func _textura_ilustracion(nombre: String) -> Texture2D:
	var ruta := CARPETA_ILUSTRACIONES + nombre + ".png"
	if not nombre.is_empty() and ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	var fondo := Color(str(_colores.get("fondo", Tema.NEUTRO["fondo"])))
	var fondo2 := Color(str(_colores.get("fondo2", Tema.NEUTRO["fondo2"])))
	var degradado := Gradient.new()
	degradado.set_color(0, fondo2.lightened(0.25))
	degradado.set_color(1, fondo)
	var textura := GradientTexture2D.new()
	textura.gradient = degradado
	textura.fill_from = Vector2(0.5, 0.0)
	textura.fill_to = Vector2(0.5, 1.0)
	textura.width = 64
	textura.height = 64
	return textura


func _texto(contenido: String, variacion: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.theme_type_variation = variacion
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return etiqueta


## Tarjeta de papel (noticia o «En la historia real»), levemente girada.
func _tarjeta(titulo: String, texto: String, papel: Color, giro: float) -> PanelContainer:
	var tarjeta := PanelContainer.new()
	tarjeta.mouse_filter = Control.MOUSE_FILTER_PASS   # que el dedo pueda deslizar el texto partiendo encima
	var caja := StyleBoxFlat.new()
	caja.bg_color = papel
	caja.set_corner_radius_all(2)
	caja.set_content_margin_all(28)
	caja.shadow_color = Color(0, 0, 0, 0.35)
	caja.shadow_size = 6
	caja.shadow_offset = Vector2(2, 4)
	tarjeta.add_theme_stylebox_override("panel", caja)

	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 12)
	tarjeta.add_child(dentro)
	var cabeza := _texto(titulo, "Lugar")
	cabeza.add_theme_color_override("font_color", TINTA)
	dentro.add_child(cabeza)
	var cuerpo := _texto(texto, "")
	cuerpo.add_theme_color_override("font_color", TINTA)
	dentro.add_child(cuerpo)

	tarjeta.rotation_degrees = giro
	tarjeta.resized.connect(func() -> void: tarjeta.pivot_offset = tarjeta.size / 2.0)
	return tarjeta


func _margen(izquierda: int, arriba: int, derecha: int, abajo: int) -> MarginContainer:
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", izquierda)
	margen.add_theme_constant_override("margin_top", arriba)
	margen.add_theme_constant_override("margin_right", derecha)
	margen.add_theme_constant_override("margin_bottom", abajo)
	return margen
