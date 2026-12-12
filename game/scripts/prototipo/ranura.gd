extends Control
## Un lugar de un barrio en el plano. Puede estar vacío, preparando una pieza
## (con un anillo de progreso) o con una pieza activa que produce cada tantos segundos.
## Cuando hay algo para recoger, aparece una burbuja que salta.

signal tocada(ranura: Control)
signal construida(ranura: Control)

const Red = preload("res://scripts/reglas/red.gd")
const TAMANO := 68.0
const TINTA := Color("#15161a")
const LINEA := Color("#8a8172")
const PAPEL := Color("#f4f1ea")

enum Estado { VACIA, PREPARANDO, ACTIVA }

var estado: Estado = Estado.VACIA
var barrio: String = ""
var pieza: Dictionary = {}
var nivel: int = 0
var lista: bool = false
## Color de cada recurso, para pintar la burbuja (lo pone la pantalla).
var colores_recurso: Dictionary = {}

var _tiempo: float = 0.0
var _duracion: float = 1.0
var _burbuja: Button
var _salto: Tween


func _ready() -> void:
	custom_minimum_size = Vector2(TAMANO, TAMANO)
	size = custom_minimum_size
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_al_tocar)

	_burbuja = Button.new()
	_burbuja.z_index = 5
	_burbuja.size = Vector2(80, 54)
	_burbuja.position = Vector2((TAMANO - 80) / 2.0, -60)
	_burbuja.add_theme_font_size_override("font_size", 28)
	_burbuja.pressed.connect(func() -> void: tocada.emit(self))
	_burbuja.hide()
	add_child(_burbuja)


## Empieza a preparar una pieza (nueva o mejorada). Si no tarda nada, queda activa ya.
func preparar(nueva: Dictionary, nuevo_nivel: int) -> void:
	pieza = nueva
	nivel = nuevo_nivel
	lista = false
	_burbuja.hide()
	_tiempo = 0.0
	_duracion = float(pieza.get("construir", 5)) * nivel
	if _duracion <= 0.0:
		_activar()
	else:
		estado = Estado.PREPARANDO
	queue_redraw()


func vaciar() -> void:
	estado = Estado.VACIA
	pieza = {}
	nivel = 0
	lista = false
	_burbuja.hide()
	queue_redraw()


## Recoge lo producido y empieza otro ciclo. Devuelve los efectos ({"red": 2}).
func recoger() -> Dictionary:
	if not lista:
		return {}
	lista = false
	_tiempo = 0.0
	if _salto:
		_salto.kill()
	_burbuja.hide()
	queue_redraw()
	return Red.produccion(pieza, nivel)


func riesgo() -> int:
	return 0 if estado == Estado.VACIA else Red.riesgo(pieza, nivel)


func segundos_restantes() -> int:
	return ceili(_duracion - _tiempo)


## Un saltito, para celebrar o para avisar.
func saltar() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.3, 0.8), 0.08)
	tween.tween_property(self, "scale", Vector2(0.9, 1.15), 0.1)
	tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _activar() -> void:
	estado = Estado.ACTIVA
	_tiempo = 0.0
	_duracion = maxf(1.0, float(pieza.get("cada", 10)))
	saltar()
	construida.emit(self)


func _process(delta: float) -> void:
	if estado == Estado.PREPARANDO:
		_tiempo += delta
		if _tiempo >= _duracion:
			_activar()
		queue_redraw()
	elif estado == Estado.ACTIVA and not lista:
		_tiempo += delta
		if _tiempo >= _duracion:
			lista = true
			_mostrar_burbuja()
		queue_redraw()


func _mostrar_burbuja() -> void:
	var produce: Dictionary = Red.produccion(pieza, nivel)
	if produce.is_empty():
		return
	var recurso: String = produce.keys()[0]
	var cantidad: int = produce[recurso]
	var color: Color = colores_recurso.get(recurso, PAPEL)
	_burbuja.text = ("+%d" if cantidad > 0 else "−%d") % absi(cantidad)
	var caja := StyleBoxFlat.new()
	caja.bg_color = PAPEL
	caja.set_corner_radius_all(27)
	caja.set_border_width_all(4)
	caja.border_color = color
	caja.shadow_color = Color(0, 0, 0, 0.3)
	caja.shadow_size = 4
	caja.shadow_offset = Vector2(0, 3)
	for estilo in ["normal", "hover", "pressed", "focus"]:
		_burbuja.add_theme_stylebox_override(estilo, caja)
	for estilo in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_burbuja.add_theme_color_override(estilo, color.darkened(0.45))
	_burbuja.show()
	_burbuja.scale = Vector2.ZERO
	_burbuja.pivot_offset = _burbuja.size / 2.0
	var aparecer := create_tween()
	aparecer.tween_property(_burbuja, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Después flota arriba y abajo hasta que la recojas.
	_salto = create_tween().set_loops()
	_salto.tween_property(_burbuja, "position:y", -68.0, 0.5).set_trans(Tween.TRANS_SINE)
	_salto.tween_property(_burbuja, "position:y", -60.0, 0.5).set_trans(Tween.TRANS_SINE)


func _al_tocar(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT:
		tocada.emit(self)


func _draw() -> void:
	var centro := size / 2.0
	var radio := TAMANO / 2.0 - 3.0
	var fuente := get_theme_default_font()
	match estado:
		Estado.VACIA:
			# Círculo punteado con un «+».
			for i in 12:
				var inicio := i * TAU / 12.0
				draw_arc(centro, radio, inicio, inicio + TAU / 24.0, 4, LINEA, 3.0, true)
			draw_line(centro - Vector2(12, 0), centro + Vector2(12, 0), LINEA, 4.0)
			draw_line(centro - Vector2(0, 12), centro + Vector2(0, 12), LINEA, 4.0)
		Estado.PREPARANDO:
			var color := Color(str(pieza.get("color", "#cccccc")))
			draw_circle(centro, radio, color.lerp(Color("#cfc6b4"), 0.55))
			var avance := clampf(_tiempo / _duracion, 0.0, 1.0)
			draw_arc(centro, radio - 2.0, -PI / 2.0, -PI / 2.0 + TAU * avance, 48, TINTA, 6.0, true)
			draw_string(fuente, Vector2(0, centro.y + 10), "%d s" % segundos_restantes(), HORIZONTAL_ALIGNMENT_CENTER, TAMANO, 26, TINTA)
		Estado.ACTIVA:
			var color := Color(str(pieza.get("color", "#cccccc")))
			draw_circle(centro, radio, color)
			draw_arc(centro, radio, 0, TAU, 48, TINTA, 3.0, true)
			if not lista:
				# Anillo fino: cuánto falta para la próxima producción.
				var ciclo := clampf(_tiempo / _duracion, 0.0, 1.0)
				draw_arc(centro, radio - 6.0, -PI / 2.0, -PI / 2.0 + TAU * ciclo, 32, Color(TINTA, 0.35), 4.0, true)
			draw_string(fuente, Vector2(0, centro.y + 8), str(pieza.get("letra", "?")), HORIZONTAL_ALIGNMENT_CENTER, TAMANO, 30, TINTA)
			# Puntos de nivel.
			for i in nivel:
				draw_circle(centro + Vector2((i - (nivel - 1) / 2.0) * 11.0, radio - 12.0), 3.5, TINTA)
