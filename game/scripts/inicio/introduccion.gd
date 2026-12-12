extends Control
## La introducción histórica, estilo noticiero: unas tarjetas (de 1918 a la primera batalla)
## que se pasan con «Siguiente» y «Atrás». En cada una, el mapa de Europa se acerca al lugar
## y marca el punto con un pulso. Los textos vienen de data/introduccion.json.
## Al terminar o saltar, el mapa vuelve a su vista normal, se marca Juego.vio_introduccion
## y avisa con «terminada» (empezar = true si tocó «Empezar la batalla» en la última tarjeta).
##
## Uso:  var intro := Introduccion.new(); intro.mapa = _mapa; add_child(intro)

signal terminada(empezar: bool)

const Tema = preload("res://scripts/tema.gd")
const MapaEuropa = preload("res://scripts/inicio/mapa_europa.gd")

const ZOOM := 3.0             ## cuánto se acerca el mapa en cada tarjeta
const ALTO_VISTA := 0.32      ## a qué altura de la pantalla (0 arriba, 1 abajo) queda el lugar
const PUNTO := 9.0            ## radio de los puntitos que dicen en qué tarjeta vas
const ENTRE_PUNTOS := 32.0
const PULSO := 1.4            ## segundos que dura cada latido del punto en el mapa

## El mapa de la pantalla de inicio (hay que ponerlo antes de add_child).
var mapa: MapaEuropa

var _datos: Dictionary = {}
var _tarjetas: Array = []
var _numero: int = 0
var _panel: PanelContainer
var _contenido: VBoxContainer
var _fecha: Label
var _titulo: Label
var _texto: Label
var _puntos: Control
var _atras: Button
var _siguiente: Button
var _posicion_original := Vector2.ZERO
var _escala_original := Vector2.ONE
var _tween_mapa: Tween
var _tiempo: float = 0.0
var _terminando: bool = false


func _ready() -> void:
	_datos = Contenido.introduccion()
	_tarjetas = _datos.get("tarjetas", [])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # que no se toquen los marcadores de atrás
	if mapa != null:
		mapa.pivot_offset = Vector2.ZERO
		_posicion_original = mapa.position
		_escala_original = mapa.scale

	_armar_saltar()
	_armar_panel()
	_mostrar_tarjeta()

	# Entra con un fundido y el panel sube desde abajo.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	await get_tree().process_frame
	_enfocar(_tarjeta_actual().get("lugar", []))


func _armar_saltar() -> void:
	var saltar := Button.new()
	saltar.theme_type_variation = "BotonSecundario"
	saltar.text = _datos.get("saltar", "")
	saltar.custom_minimum_size = Vector2(0, 88)
	saltar.focus_mode = Control.FOCUS_NONE
	saltar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	saltar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	saltar.offset_left = -24
	saltar.offset_right = -24
	saltar.offset_top = 24
	saltar.offset_bottom = 24 + 88
	saltar.pressed.connect(_terminar.bind(false))
	add_child(saltar)


## El panel de abajo: fecha grande, titular, texto, puntitos y botones.
func _armar_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 24
	_panel.offset_right = -24
	_panel.offset_top = -24
	_panel.offset_bottom = -24
	add_child(_panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 18)
	_panel.add_child(columna)

	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", 8)
	columna.add_child(_contenido)
	# La fecha, como el titular de un noticiero: grande y en el color de acento.
	_fecha = Label.new()
	_fecha.theme_type_variation = "Titulo"
	_fecha.add_theme_font_size_override("font_size", 54)
	_fecha.add_theme_color_override("font_color", Color(Tema.NEUTRO["acento"]))
	_fecha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenido.add_child(_fecha)
	var raya := ColorRect.new()
	raya.color = Color(Tema.NEUTRO["acento"], 0.6)
	raya.custom_minimum_size = Vector2(0, 3)
	_contenido.add_child(raya)
	_titulo = Label.new()
	_titulo.theme_type_variation = "Titulo"
	_titulo.add_theme_font_size_override("font_size", 44)
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenido.add_child(_titulo)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 28)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(0, 300)   # el mismo alto en todas: el panel no salta
	_contenido.add_child(_texto)

	_puntos = Control.new()
	_puntos.custom_minimum_size = Vector2(0, PUNTO * 2 + 4)
	_puntos.draw.connect(_dibujar_puntos)
	columna.add_child(_puntos)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	columna.add_child(fila)
	_atras = Button.new()
	_atras.theme_type_variation = "BotonSecundario"
	_atras.text = _datos.get("atras", "")
	_atras.custom_minimum_size = Vector2(0, 96)
	_atras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_atras.pressed.connect(_ir_a.bind(-1))
	fila.add_child(_atras)
	_siguiente = Button.new()
	_siguiente.custom_minimum_size = Vector2(0, 96)
	_siguiente.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_siguiente.pressed.connect(_ir_a.bind(1))
	fila.add_child(_siguiente)


func _tarjeta_actual() -> Dictionary:
	if _tarjetas.is_empty():
		return {}
	return _tarjetas[_numero]


## Avanza (+1) o retrocede (-1). Pasada la última tarjeta, termina y pide empezar la batalla.
func _ir_a(paso: int) -> void:
	if _terminando:
		return
	var nueva := _numero + paso
	if nueva >= _tarjetas.size():
		_terminar(true)
		return
	if nueva < 0:
		return
	_numero = nueva
	_enfocar(_tarjeta_actual().get("lugar", []))
	var salida := create_tween()
	salida.tween_property(_contenido, "modulate:a", 0.0, 0.12)
	await salida.finished
	_mostrar_tarjeta()
	create_tween().tween_property(_contenido, "modulate:a", 1.0, 0.18)


func _mostrar_tarjeta() -> void:
	var tarjeta := _tarjeta_actual()
	_fecha.text = tarjeta.get("fecha", "")
	_titulo.text = tarjeta.get("titulo", "")
	_texto.text = tarjeta.get("texto", "")
	_atras.visible = _numero > 0
	var ultima := _numero >= _tarjetas.size() - 1
	_siguiente.text = _datos.get("empezar" if ultima else "siguiente", "")
	_puntos.queue_redraw()
	_tiempo = 0.0


## Mueve y agranda el mapa (con un tween suave) para que el lugar quede arriba del panel.
## Sin lugar, el mapa vuelve a su vista normal.
func _enfocar(lugar: Array, al_terminar: bool = false) -> Tween:
	if mapa == null:
		return null
	var destino_pos := _posicion_original
	var destino_escala := _escala_original
	if lugar.size() == 2 and not al_terminar:
		destino_escala = _escala_original * ZOOM
		var punto := mapa.proyectar(float(lugar[1]), float(lugar[0])) * destino_escala
		var centro := Vector2(size.x / 2.0, size.y * ALTO_VISTA)
		destino_pos = centro - punto
		# Que el mapa agrandado siga tapando toda la pantalla (sin bordes vacíos).
		var tamano := mapa.size * destino_escala
		destino_pos.x = clampf(destino_pos.x, size.x - tamano.x, 0.0)
		destino_pos.y = clampf(destino_pos.y, size.y - tamano.y, 0.0)
	if _tween_mapa != null and _tween_mapa.is_valid():
		_tween_mapa.kill()
	_tween_mapa = mapa.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween_mapa.tween_property(mapa, "position", destino_pos, 0.9)
	_tween_mapa.tween_property(mapa, "scale", destino_escala, 0.9)
	return _tween_mapa


## Dónde está hoy el lugar de la tarjeta en la pantalla (sigue al mapa mientras se mueve).
func _punto_en_pantalla() -> Vector2:
	var lugar: Array = _tarjeta_actual().get("lugar", [])
	if mapa == null or lugar.size() != 2:
		return Vector2(-1000, -1000)
	var en_mapa := mapa.proyectar(float(lugar[1]), float(lugar[0]))
	return get_global_transform().affine_inverse() * (mapa.get_global_transform() * en_mapa)


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()


## El punto del lugar: un círculo fijo y un anillo que se agranda y se apaga.
func _draw() -> void:
	if _terminando:
		return
	var p := _punto_en_pantalla()
	var acento := Color(Tema.NEUTRO["acento"])
	var avance := fmod(_tiempo, PULSO) / PULSO
	draw_circle(p, 14.0 + 46.0 * avance, Color(acento, 0.35 * (1.0 - avance)))
	draw_arc(p, 14.0 + 46.0 * avance, 0.0, TAU, 48, Color(acento, 1.0 - avance), 3.0, true)
	draw_circle(p, 13.0, Color("#15161a"))
	draw_circle(p, 9.0, acento)


func _dibujar_puntos() -> void:
	var total := _tarjetas.size()
	var ancho := (total - 1) * ENTRE_PUNTOS
	var inicio := Vector2((_puntos.size.x - ancho) / 2.0, _puntos.size.y / 2.0)
	for i in total:
		var color := Color(Tema.NEUTRO["acento"]) if i == _numero else Color(1, 1, 1, 0.25)
		_puntos.draw_circle(inicio + Vector2(i * ENTRE_PUNTOS, 0), PUNTO, color)


## Vuelve el mapa a su vista normal, marca que ya se vio y avisa.
func _terminar(empezar: bool) -> void:
	if _terminando:
		return
	_terminando = true
	queue_redraw()
	Juego.vio_introduccion = true
	Juego.guardar()
	var salida := create_tween().set_parallel()
	salida.tween_property(_panel, "modulate:a", 0.0, 0.25)
	for hijo in get_children():
		if hijo is Button:
			salida.tween_property(hijo, "modulate:a", 0.0, 0.25)
	var vuelta := _enfocar([], true)
	if vuelta != null:
		await vuelta.finished
	else:
		await salida.finished
	terminada.emit(empezar)
	queue_free()
