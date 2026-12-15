extends Camera2D
## Cámara del mapa: arrastrar para mover, pellizcar (o rueda del ratón) para acercar.
## Cuando el jugador toca sin arrastrar, avisa con la señal «tocado» y el punto del mapa.

signal tocado(punto_en_mapa: Vector2)
## Cada vez que cambia el acercamiento (para que los nombres del mapa mantengan su tamaño).
signal zoom_cambiado(valor: float)

const ZOOM_MINIMO := 0.5
const ZOOM_MAXIMO := 2.0
## Si el dedo se mueve menos que esto, cuenta como toque y no como arrastre.
const TOLERANCIA_TOQUE := 16.0

## Tamaño del mapa: el centro de la cámara no sale de ahí.
var limites := Vector2.ZERO
## Cuánto tapan los botones y la ficha de abajo (en puntos de pantalla). El mapa se puede
## subir eso de más, para que las últimas filas queden por encima y se puedan tocar.
var margen_abajo := 0.0

## Dedos apoyados en la pantalla: índice -> posición.
var _dedos: Dictionary = {}
var _distancia_pellizco: float = 0.0
var _inicio_toque := Vector2.ZERO
var _se_movio: bool = false
var _raton_apretado: bool = false


## Centra el mapa y lo ajusta para que entre a lo ancho.
func encuadrar(tamano_mapa: Vector2) -> void:
	limites = tamano_mapa
	position = tamano_mapa / 2.0
	poner_zoom(get_viewport_rect().size.x / tamano_mapa.x)


## Pasa de un punto de la pantalla a un punto del mapa.
func pantalla_a_mapa(punto: Vector2) -> Vector2:
	return position + (punto - get_viewport_rect().size / 2.0) / zoom.x


## Y al revés: de un punto del mapa a la pantalla.
func mapa_a_pantalla(punto: Vector2) -> Vector2:
	return (punto - position) * zoom.x + get_viewport_rect().size / 2.0


func poner_zoom(valor: float) -> void:
	var z := clampf(valor, ZOOM_MINIMO, ZOOM_MAXIMO)
	zoom = Vector2(z, z)
	zoom_cambiado.emit(z)


## Mueve la cámara suavemente para que se vea un punto del mapa.
func seguir(punto: Vector2) -> void:
	var destino := _dentro_del_mapa(punto)
	create_tween().tween_property(self, "position", destino, 0.35).set_ease(Tween.EASE_OUT)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		_toque(evento as InputEventScreenTouch)
	elif evento is InputEventScreenDrag:
		_arrastre_dedo(evento as InputEventScreenDrag)
	elif evento is InputEventMouseButton:
		_boton_raton(evento as InputEventMouseButton)
	elif evento is InputEventMouseMotion:
		_movimiento_raton(evento as InputEventMouseMotion)


func _toque(toque: InputEventScreenTouch) -> void:
	if toque.pressed:
		_dedos[toque.index] = toque.position
		if _dedos.size() == 1:
			_inicio_toque = toque.position
			_se_movio = false
		elif _dedos.size() == 2:
			_se_movio = true  # con dos dedos ya no es un toque
			_distancia_pellizco = _distancia_dedos()
	else:
		_dedos.erase(toque.index)
		if _dedos.is_empty() and not _se_movio:
			tocado.emit(pantalla_a_mapa(toque.position))


func _arrastre_dedo(arrastre: InputEventScreenDrag) -> void:
	_dedos[arrastre.index] = arrastre.position
	if _dedos.size() >= 2:
		var nueva := _distancia_dedos()
		if _distancia_pellizco > 0.0:
			_zoom_en(_centro_dedos(), zoom.x * nueva / _distancia_pellizco)
		_distancia_pellizco = nueva
		return
	if arrastre.position.distance_to(_inicio_toque) > TOLERANCIA_TOQUE:
		_se_movio = true
	if _se_movio:
		_mover(arrastre.relative)


## En el celular, Godot también inventa eventos de ratón a partir de los dedos.
## Esos los ignoramos (device = DEVICE_ID_EMULATION) para no mover el mapa dos veces.
func _boton_raton(boton: InputEventMouseButton) -> void:
	if boton.device == InputEvent.DEVICE_ID_EMULATION:
		return
	match boton.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if boton.pressed:
				_zoom_en(boton.position, zoom.x * 1.1)
		MOUSE_BUTTON_WHEEL_DOWN:
			if boton.pressed:
				_zoom_en(boton.position, zoom.x / 1.1)
		MOUSE_BUTTON_LEFT:
			_raton_apretado = boton.pressed
			if boton.pressed:
				_inicio_toque = boton.position
				_se_movio = false
			elif not _se_movio:
				tocado.emit(pantalla_a_mapa(boton.position))


func _movimiento_raton(movimiento: InputEventMouseMotion) -> void:
	if movimiento.device == InputEvent.DEVICE_ID_EMULATION or not _raton_apretado:
		return
	if movimiento.position.distance_to(_inicio_toque) > TOLERANCIA_TOQUE:
		_se_movio = true
	if _se_movio:
		_mover(movimiento.relative)


func _mover(desplazamiento: Vector2) -> void:
	position = _dentro_del_mapa(position - desplazamiento / zoom.x)


## Acerca o aleja dejando quieto el punto del mapa que está bajo «punto».
func _zoom_en(punto: Vector2, valor: float) -> void:
	var antes := pantalla_a_mapa(punto)
	poner_zoom(valor)
	position = _dentro_del_mapa(position + antes - pantalla_a_mapa(punto))


func _distancia_dedos() -> float:
	var puntos: Array = _dedos.values()
	return (puntos[0] as Vector2).distance_to(puntos[1] as Vector2)


func _centro_dedos() -> Vector2:
	var puntos: Array = _dedos.values()
	return ((puntos[0] as Vector2) + (puntos[1] as Vector2)) / 2.0


## Lleva la cámara lo justo para que un punto del mapa quede a la vista por encima de
## «tope» (una altura de la pantalla, por ejemplo el borde de arriba de la ficha).
func subir_por_encima(punto: Vector2, tope: float) -> void:
	var y := mapa_a_pantalla(punto).y
	if y <= tope:
		return
	seguir(position + Vector2(0, (y - tope) / zoom.x))


## Dónde puede estar el centro de la cámara para no mostrar fondo vacío:
## si el mapa es más grande que la pantalla (en ese eje), el borde de la pantalla no pasa del borde del mapa
## (abajo, con el margen de lo que tapan los botones); si es más chico, queda centrado.
func _dentro_del_mapa(punto: Vector2) -> Vector2:
	var media := get_viewport_rect().size / 2.0 / zoom.x
	var resultado := punto
	for eje in 2:
		var minimo: float = media[eje]
		var maximo: float = limites[eje] - media[eje]
		if eje == 1:
			maximo += margen_abajo / zoom.x
		if minimo <= maximo:
			resultado[eje] = clampf(punto[eje], minimo, maximo)
		else:
			resultado[eje] = limites[eje] / 2.0
	return resultado
