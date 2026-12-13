extends Camera3D
## Cámara de la batalla 3D: arrastrar para mover, pellizcar (o rueda del ratón) para acercar.
## Mira siempre con la misma inclinación. Cuando el jugador toca sin arrastrar, avisa con
## la señal «tocado» y el punto de la pantalla (quien la usa averigua qué casilla es).
## Funciona igual que la cámara 2D (scripts/batalla/camara_mapa.gd).

signal tocado(punto_en_pantalla: Vector2)

## Inclinación: 90° sería mirar justo desde arriba.
const INCLINACION := 60.0
## Ancho de la vista, en grados (la pantalla es vertical: se fija el ancho).
const ANGULO_VISTA := 45.0
const DISTANCIA_MINIMA := 7.0
## Si el dedo se mueve menos que esto, cuenta como toque y no como arrastre.
const TOLERANCIA_TOQUE := 16.0

## Punto del suelo al que mira la cámara.
var centro := Vector3.ZERO
var distancia: float = 30.0
var distancia_maxima: float = 34.0
## Medio ancho y medio fondo del mapa: el centro no sale de ahí.
var limites := Vector2(10, 10)

var _dedos: Dictionary = {}
var _distancia_pellizco: float = 0.0
var _inicio_toque := Vector2.ZERO
var _se_movio: bool = false
var _raton_apretado: bool = false
var _tween: Tween


func _ready() -> void:
	keep_aspect = Camera3D.KEEP_WIDTH
	fov = ANGULO_VISTA


## Ajusta límites y distancia para que entre todo el ancho del mapa.
func encuadrar(tamano_mapa: Vector2) -> void:
	limites = tamano_mapa * 0.5
	distancia_maxima = (tamano_mapa.x * 0.5 + 1.0) / tan(deg_to_rad(ANGULO_VISTA * 0.5))
	mirar(Vector3.ZERO, distancia_maxima)


## El centro no se aleja tanto que se vea fondo vacío: de lejos (mapa entero) queda
## centrado; mientras más cerca, más se puede correr hacia los bordes.
func mirar(punto: Vector3, desde: float) -> void:
	distancia = clampf(desde, DISTANCIA_MINIMA, distancia_maxima)
	var medio_ancho_visible := distancia * tan(deg_to_rad(ANGULO_VISTA * 0.5))
	var margen_x := maxf(0.0, limites.x + 1.0 - medio_ancho_visible)
	var cercania := clampf((distancia_maxima - distancia) / (distancia_maxima - DISTANCIA_MINIMA) * 1.5, 0.0, 1.0)
	var margen_z := limites.y * cercania
	centro = Vector3(clampf(punto.x, -margen_x, margen_x), 0, clampf(punto.z, -margen_z, margen_z))
	_acomodar()


## Mueve la cámara suavemente para que se vea un punto del mapa.
func seguir(punto: Vector3) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(p: Vector3) -> void: mirar(p, distancia), centro,
		Vector3(punto.x, 0, punto.z), 0.35).set_ease(Tween.EASE_OUT)


## El punto del suelo (a la altura «y») que se ve bajo un punto de la pantalla.
func pantalla_a_suelo(punto: Vector2, y: float = 0.0) -> Vector3:
	var origen := project_ray_origin(punto)
	var direccion := project_ray_normal(punto)
	if absf(direccion.y) < 0.0001:
		return origen
	return origen + direccion * ((y - origen.y) / direccion.y)


func _acomodar() -> void:
	var angulo := deg_to_rad(INCLINACION)
	position = centro + Vector3(0, sin(angulo), cos(angulo)) * distancia
	look_at(centro, Vector3.UP)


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
			tocado.emit(toque.position)


func _arrastre_dedo(arrastre: InputEventScreenDrag) -> void:
	_dedos[arrastre.index] = arrastre.position
	if _dedos.size() >= 2:
		var nueva := _distancia_dedos()
		if _distancia_pellizco > 0.0 and nueva > 0.0:
			mirar(centro, distancia * _distancia_pellizco / nueva)
		_distancia_pellizco = nueva
		return
	if arrastre.position.distance_to(_inicio_toque) > TOLERANCIA_TOQUE:
		_se_movio = true
	if _se_movio:
		_mover(arrastre.relative)


## En el celular, Godot también inventa eventos de ratón a partir de los dedos.
## Esos los ignoramos (DEVICE_ID_EMULATION) para no mover el mapa dos veces.
func _boton_raton(boton: InputEventMouseButton) -> void:
	if boton.device == InputEvent.DEVICE_ID_EMULATION:
		return
	match boton.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if boton.pressed:
				mirar(centro, distancia / 1.1)
		MOUSE_BUTTON_WHEEL_DOWN:
			if boton.pressed:
				mirar(centro, distancia * 1.1)
		MOUSE_BUTTON_LEFT:
			_raton_apretado = boton.pressed
			if boton.pressed:
				_inicio_toque = boton.position
				_se_movio = false
			elif not _se_movio:
				tocado.emit(boton.position)


func _movimiento_raton(movimiento: InputEventMouseMotion) -> void:
	if movimiento.device == InputEvent.DEVICE_ID_EMULATION or not _raton_apretado:
		return
	if movimiento.position.distance_to(_inicio_toque) > TOLERANCIA_TOQUE:
		_se_movio = true
	if _se_movio:
		_mover(movimiento.relative)


## Arrastra el suelo con el dedo: el punto que estaba bajo el dedo sigue bajo el dedo.
func _mover(desplazamiento: Vector2) -> void:
	var medio := get_viewport().get_visible_rect().size * 0.5
	var antes := pantalla_a_suelo(medio - desplazamiento)
	var ahora := pantalla_a_suelo(medio)
	mirar(centro + antes - ahora, distancia)


func _distancia_dedos() -> float:
	var puntos: Array = _dedos.values()
	return (puntos[0] as Vector2).distance_to(puntos[1] as Vector2)
