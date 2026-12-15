extends VBoxContainer
## El contador de arriba: un banderín con la fecha del turno («1 de septiembre, por la
## mañana») y debajo, centrado bajo el banderín, un cartel con «TURNO 1 DE 8» y un reloj de
## arena. Los dos van centrados en el espacio que queda a la derecha del botón de volver,
## sin tocar el borde de la pantalla. Cuando quedan pocos turnos, el número se pone rojo.
## Se usa en la 2D y la 3D.

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")

const COLOR_NORMAL := Color("#ffcf4a")
const COLOR_URGENTE := Color("#ff6b5a")
## Desde dónde empieza el espacio libre: a la derecha del botón de volver (20 + 88 + 20).
const IZQUIERDA := 128.0
## Lo que se deja libre a la derecha, para que las puntas del banderín no se corten.
const DERECHA := 20.0

var _banderin: PanelContainer
var _fecha: Label
var _turno: Label


func armar() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_left = IZQUIERDA
	offset_right = -DERECHA
	offset_top = 16
	add_theme_constant_override("separation", -40)
	alignment = BoxContainer.ALIGNMENT_BEGIN

	_banderin = PanelContainer.new()
	_banderin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banderin.add_theme_stylebox_override("panel", Marcos.caja("banderin"))
	_banderin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_banderin)
	_fecha = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 600), 25, Marcos.TEXTO_CLARO)
	_fecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banderin.add_child(_fecha)

	# El cartel del turno va un poco encima de la cola del banderín, centrado debajo de él.
	var cartel := PanelContainer.new()
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartel.add_theme_stylebox_override("panel", Marcos.caja("cartel_oscuro"))
	cartel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(cartel)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	cartel.add_child(fila)
	_turno = _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 800), 40, COLOR_NORMAL)
	fila.add_child(_turno)
	fila.add_child(Marcos.icono("reloj", 40))


## «fecha» puede ir vacía (batallas sin fecha). «urgente»: quedan pocos turnos.
func poner(fecha: String, turno: String, urgente: bool) -> void:
	_fecha.text = fecha
	_banderin.visible = not fecha.is_empty()
	add_theme_constant_override("separation", -40 if _banderin.visible else 0)
	_turno.text = turno.to_upper()
	_turno.add_theme_color_override("font_color", COLOR_URGENTE if urgente else COLOR_NORMAL)
	offset_bottom = offset_top


func _etiqueta(fuente: Font, tamano: int, color: Color) -> Label:
	var e := Label.new()
	e.add_theme_font_override("font", fuente)
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	e.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	e.add_theme_constant_override("shadow_offset_y", 2)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e
