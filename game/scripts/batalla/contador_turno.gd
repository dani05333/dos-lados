extends PanelContainer
## El contador de arriba a la derecha: la fecha del turno («1 de septiembre, por la mañana»)
## y «Turno 1 de 8». Cuando quedan pocos turnos, el número se pone rojo. Se usa en la 2D y la 3D.

const Tema = preload("res://scripts/tema.gd")

const COLOR_FONDO := Color("#15161a")
const COLOR_NORMAL := Color("#ffd34d")
const COLOR_URGENTE := Color("#ff6b5a")
const COLOR_SUAVE := Color("#c3c6cc")

var _fecha: Label
var _turno: Label


func armar() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_right = -20
	offset_top = 20
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(COLOR_FONDO, 0.9)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 20
	estilo.content_margin_right = 20
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 10
	estilo.shadow_color = Color(0, 0, 0, 0.35)
	estilo.shadow_size = 8
	add_theme_stylebox_override("panel", estilo)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", -4)
	add_child(columna)
	_fecha = Label.new()
	_fecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fecha.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 600))
	_fecha.add_theme_font_size_override("font_size", 26)
	_fecha.add_theme_color_override("font_color", COLOR_SUAVE)
	columna.add_child(_fecha)
	_turno = Label.new()
	_turno.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_turno.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	_turno.add_theme_font_size_override("font_size", 38)
	columna.add_child(_turno)


## «fecha» puede ir vacía (batallas sin fecha). «urgente»: quedan pocos turnos.
func poner(fecha: String, turno: String, urgente: bool) -> void:
	_fecha.text = fecha
	_fecha.visible = not fecha.is_empty()
	_turno.text = turno
	_turno.add_theme_color_override("font_color", COLOR_URGENTE if urgente else COLOR_NORMAL)
	# Va anclado arriba a la derecha y crece hacia la izquierda: al dejarlo sin ancho,
	# toma justo el ancho del texto nuevo (más largo o más corto).
	offset_left = offset_right
	offset_bottom = offset_top
