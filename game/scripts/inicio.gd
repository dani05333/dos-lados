extends Control
## Pantalla de inicio: elegir país. Primera versión, hecha desde código.

const FONDO := Color("#15161a")


func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 40)
	add_child(margen)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 28)
	margen.add_child(columna)

	columna.add_child(_texto("¿Dónde te tocó nacer?", 64, Color.WHITE))
	columna.add_child(_texto("La misma guerra, vista desde lados opuestos. Elige un país.", 30, Color("#c3c6cc")))

	for pais: Dictionary in Contenido.paises():
		columna.add_child(_boton_pais(pais))


func _texto(contenido: String, tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	return etiqueta


func _boton_pais(pais: Dictionary) -> Button:
	var colores: Dictionary = pais.get("colores", {})
	var boton := Button.new()
	boton.text = "%s\n%s" % [pais.get("nombre", "?"), pais.get("lema", "")]
	boton.custom_minimum_size = Vector2(0, 180)
	boton.add_theme_font_size_override("font_size", 34)
	boton.add_theme_color_override("font_color", Color.WHITE)
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(colores.get("fondo", "#383b41"))
	caja.border_width_left = 10
	caja.border_color = Color(colores.get("acento", "#f2c230"))
	caja.set_corner_radius_all(6)
	boton.add_theme_stylebox_override("normal", caja)
	boton.add_theme_stylebox_override("hover", caja)
	boton.add_theme_stylebox_override("pressed", caja)
	boton.pressed.connect(_elegir.bind(pais.get("id", "")))
	return boton


func _elegir(id_pais: String) -> void:
	# Etapa 1: aquí se abrirá el prólogo del país elegido.
	print("Elegiste: ", id_pais, " (", Contenido.prologo(id_pais).size(), " pasos de prólogo cargados)")
