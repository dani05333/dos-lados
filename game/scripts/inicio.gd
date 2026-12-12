extends Control
## Pantalla de inicio: elegir país. Primera versión, hecha desde código.

const Tema = preload("res://scripts/tema.gd")
const ESCENA := "res://scenes/escena.tscn"
const PROTOTIPO := "res://scenes/prototipo/escena_animada.tscn"
const PROTOTIPO_BASE := "res://scenes/prototipo/base_red.tscn"
const BATALLA := "res://scenes/batalla/batalla.tscn"


func _ready() -> void:
	theme = Tema.crear(Tema.NEUTRO)

	var fondo := Panel.new()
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

	columna.add_child(_texto("¿Dónde te tocó nacer?", "Titulo"))
	columna.add_child(_texto("La misma guerra, vista desde lados opuestos. Elige un país.", "TextoSuave"))

	var bzura := Button.new()
	bzura.text = "Batalla del Bzura (1939)"
	bzura.custom_minimum_size = Vector2(0, 96)
	bzura.pressed.connect(_abrir_batalla.bind("bzura"))
	columna.add_child(bzura)

	var hexagonos := Button.new()
	hexagonos.text = "Probar: mapa de prueba"
	hexagonos.theme_type_variation = "BotonSecundario"
	hexagonos.custom_minimum_size = Vector2(0, 96)
	hexagonos.pressed.connect(_abrir_batalla.bind(""))
	columna.add_child(hexagonos)

	# Si hay una partida guardada, se puede seguir donde quedó.
	if Juego.cargar() and not Contenido.pais(Juego.pais).is_empty():
		var seguir := Button.new()
		seguir.theme = Tema.crear(Contenido.pais(Juego.pais).get("colores", {}))
		seguir.text = "Seguir con %s" % Contenido.pais(Juego.pais).get("nombre", "")
		seguir.custom_minimum_size = Vector2(0, 96)
		seguir.pressed.connect(_seguir)
		columna.add_child(seguir)

	for pais: Dictionary in Contenido.paises():
		columna.add_child(_boton_pais(pais))

	# Prototipo de escena animada (para decidir hacia dónde va el juego).
	var prototipo := Button.new()
	prototipo.theme_type_variation = "BotonSecundario"
	prototipo.text = "Probar el prototipo animado"
	prototipo.custom_minimum_size = Vector2(0, 96)
	prototipo.pressed.connect(func() -> void: get_tree().change_scene_to_file(PROTOTIPO))
	columna.add_child(prototipo)

	var base := Button.new()
	base.theme = Tema.crear(Contenido.pais("pl").get("colores", {}))
	base.text = "Probar: tu red en Varsovia"
	base.custom_minimum_size = Vector2(0, 96)
	base.pressed.connect(func() -> void: get_tree().change_scene_to_file(PROTOTIPO_BASE))
	columna.add_child(base)


func _texto(contenido: String, variacion: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.theme_type_variation = variacion
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiqueta


## Cada botón lleva el tema de su país: así ya se ven sus colores.
func _boton_pais(pais: Dictionary) -> Button:
	var boton := Button.new()
	boton.theme = Tema.crear(pais.get("colores", {}))
	boton.theme_type_variation = "BotonSecundario"
	boton.text = "%s\n%s" % [pais.get("nombre", "?"), pais.get("lema", "")]
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.custom_minimum_size = Vector2(0, 180)
	boton.pressed.connect(_elegir.bind(pais.get("id", "")))
	return boton


## Elegir un país empieza una partida nueva desde el prólogo.
func _elegir(id_pais: String) -> void:
	Juego.nueva_partida(id_pais)
	Juego.guardar()
	get_tree().change_scene_to_file(ESCENA)


func _seguir() -> void:
	get_tree().change_scene_to_file(ESCENA)


## Abre una batalla de data/batallas/ ("" = el mapa de prueba).
func _abrir_batalla(id: String) -> void:
	Juego.batalla = id
	get_tree().change_scene_to_file(BATALLA)
