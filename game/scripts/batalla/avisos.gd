extends Control
## Avisos flotantes: un texto corto aparece, sube un poco, espera y se desvanece.
## Si llegan varios juntos, se acomodan uno debajo del otro.
## No ataja toques: se puede seguir jugando mientras se ven.

const Tema = preload("res://scripts/tema.gd")

const ALTURA_INICIAL := 230.0
const SEPARACION := 72.0
const SEGUNDOS_VISIBLE := 2.2

## Avisos que todavía se ven (para saber dónde poner el siguiente).
var _activos: Array[Label] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## «grande» para los avisos importantes (comienzo de la batalla, último turno).
func mostrar(texto: String, color: Color = Color.WHITE, grande: bool = false) -> void:
	if texto.is_empty():
		return
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	etiqueta.add_theme_font_size_override("font_size", 52 if grande else 40)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	etiqueta.add_theme_constant_override("outline_size", 12)
	etiqueta.position = Vector2(40, ALTURA_INICIAL + SEPARACION * _activos.size() + 40)
	etiqueta.size = Vector2(size.x - 80, 0)
	etiqueta.modulate.a = 0.0
	add_child(etiqueta)
	_activos.append(etiqueta)

	var tween := etiqueta.create_tween()
	tween.tween_property(etiqueta, "position:y", etiqueta.position.y - 40, 0.35).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etiqueta, "modulate:a", 1.0, 0.25)
	tween.tween_interval(SEGUNDOS_VISIBLE)
	tween.tween_property(etiqueta, "position:y", etiqueta.position.y - 80, 0.5)
	tween.parallel().tween_property(etiqueta, "modulate:a", 0.0, 0.5)
	tween.tween_callback(_quitar.bind(etiqueta))


func _quitar(etiqueta: Label) -> void:
	_activos.erase(etiqueta)
	etiqueta.queue_free()
