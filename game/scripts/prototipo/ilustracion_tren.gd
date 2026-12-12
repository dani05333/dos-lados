extends Control
## Prototipo: la estación de Berlín dibujada con formas de Godot.
## Un tren llega frenando, echa humo, las luces parpadean y la gente del andén respira.
## Las formas vienen del dibujo «tren» de la versión web (coordenadas de 400 × 270).

signal tren_detenido

const ESCALA := 1.8
const ANCHO := 400.0
const ALTO := 270.0
const CIELO_ARRIBA := Color("#6d7a8c")
const CIELO_ABAJO := Color("#e2cdb9")
const HIERRO := Color("#2c3138")
const SILUETA := Color("#17191d")
const LUZ := Color("#f2c27a")
const RADIO_RUEDA := 19.0
const SEGUNDOS_LLEGADA := 3.2

var _lienzo: Node2D
var _tren: Node2D
var _humo: CPUParticles2D
var _luces: Array[Polygon2D] = []
var _ruedas: Array[Node2D] = []
var _soldado: Node2D


func _ready() -> void:
	custom_minimum_size = Vector2(0, ALTO * ESCALA)
	clip_contents = true
	_lienzo = Node2D.new()
	_lienzo.scale = Vector2.ONE * ESCALA
	add_child(_lienzo)

	_dibujar_estacion()
	_dibujar_tren()
	# El andén va delante del tren.
	_lienzo.add_child(_rect(0, 204, ANCHO, 66, Color("#8b7f78")))
	_lienzo.add_child(_rect(0, 204, ANCHO, 7, Color("#c9bbb0")))
	_dibujar_gente()


## El tren entra desde la derecha y frena. Al detenerse, la imagen tiembla.
func llegar() -> void:
	_tren.position.x = 460.0
	var llegada := create_tween()
	llegada.tween_property(_tren, "position:x", 0.0, SEGUNDOS_LLEGADA) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await llegada.finished
	_humo.speed_scale = 0.6
	await temblar(4.0)
	tren_detenido.emit()


func temblar(fuerza: float) -> void:
	var sacudida := create_tween()
	for i in 6:
		var desvio := Vector2(randf_range(-fuerza, fuerza), randf_range(-fuerza, fuerza) * 0.5)
		sacudida.tween_property(_lienzo, "position", desvio, 0.04)
		fuerza *= 0.7
	sacudida.tween_property(_lienzo, "position", Vector2.ZERO, 0.05)
	await sacudida.finished


## El soldado da un paso adelante, para que se note que te habla a ti.
func adelantar_soldado() -> void:
	var paso := create_tween()
	paso.tween_property(_soldado, "scale", Vector2.ONE * 1.45, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Dónde está la mano del soldado, en coordenadas de pantalla (de ahí sale el volante).
func punto_soldado() -> Vector2:
	return _lienzo.to_global(_soldado.position + Vector2(14, -40) * _soldado.scale.x)


func _process(_delta: float) -> void:
	# Las ruedas giran según cuánto avanzó el tren: ángulo = distancia / radio.
	for rueda in _ruedas:
		rueda.rotation = _tren.position.x / RADIO_RUEDA
	# Las luces de gas parpadean un poco.
	for luz in _luces:
		if randf() < 0.08:
			luz.color = LUZ.darkened(randf_range(0.0, 0.25))


func _dibujar_estacion() -> void:
	var cielo := _poligono([Vector2(0, 0), Vector2(ANCHO, 0), Vector2(ANCHO, ALTO), Vector2(0, ALTO)], Color.WHITE)
	cielo.vertex_colors = PackedColorArray([CIELO_ARRIBA, CIELO_ARRIBA, CIELO_ABAJO, CIELO_ABAJO])
	_lienzo.add_child(cielo)
	# Techo de hierro de la estación y sus columnas.
	_lienzo.add_child(_poligono([Vector2(0, 60), Vector2(200, 10), Vector2(400, 60), Vector2(400, 74), Vector2(200, 28), Vector2(0, 74)], HIERRO))
	for columna: Vector2 in [Vector2(40, 50), Vector2(360, 50), Vector2(120, 32), Vector2(280, 32)]:
		_lienzo.add_child(_rect(columna.x - 2.5, columna.y, 5, 210 - columna.y, HIERRO))


func _dibujar_tren() -> void:
	_tren = Node2D.new()
	_lienzo.add_child(_tren)

	# Humo: detrás de la locomotora, para que salga de la chimenea.
	_humo = _crear_humo()
	_humo.position = Vector2(144, 78)
	_tren.add_child(_humo)

	_tren.add_child(_poligono([Vector2(118, 98), Vector2(132, 98), Vector2(132, 80), Vector2(156, 80), Vector2(156, 98),
		Vector2(256, 98), Vector2(256, 174), Vector2(104, 174)], Color("#1c1f24")))
	_tren.add_child(_rect(256, 84, 92, 90, Color("#2a2e35")))
	for x in [270.0, 306.0]:
		var ventana := _rect(x, 98, 26, 26, LUZ)
		_luces.append(ventana)
		_tren.add_child(ventana)
	_tren.add_child(_circulo(Vector2(104, 136), 32, Color("#30353d")))
	var faro := _circulo(Vector2(104, 136), 10, LUZ)
	_luces.append(faro)
	_tren.add_child(faro)

	for x in [134.0, 186.0, 238.0, 290.0, 334.0]:
		var rueda := Node2D.new()
		rueda.position = Vector2(x, 182)
		rueda.add_child(_circulo(Vector2.ZERO, RADIO_RUEDA, Color("#0f1114")))
		# Radios cruzados: sin ellos no se notaría que la rueda gira.
		for angulo in [0.0, PI / 2.0]:
			var rayo := _rect(-15, -1.2, 30, 2.4, Color("#555b66"))
			rayo.rotation = angulo
			rueda.add_child(rayo)
		rueda.add_child(_circulo(Vector2.ZERO, 7, Color("#555b66")))
		_ruedas.append(rueda)
		_tren.add_child(rueda)


func _dibujar_gente() -> void:
	var lugares: Array = [[30.0, 262.0, 1.1, false], [66.0, 262.0, 1.1, true], [350.0, 262.0, 1.1, false], [382.0, 262.0, 1.1, true]]
	for datos: Array in lugares:
		var persona := _persona(datos[3])
		persona.position = Vector2(datos[0], datos[1])
		persona.scale = Vector2.ONE * datos[2]
		_lienzo.add_child(persona)
		_respirar(persona)
	_soldado = _persona(false)
	_soldado.position = Vector2(200, 268)
	_soldado.scale = Vector2.ONE * 1.25
	_lienzo.add_child(_soldado)
	_respirar(_soldado)


## Silueta de una persona, con gorra o con sombrero y fusil.
func _persona(con_sombrero: bool) -> Node2D:
	var persona := Node2D.new()
	persona.add_child(_circulo(Vector2(0, -58), 8, SILUETA))
	if con_sombrero:
		persona.add_child(_circulo(Vector2(0, -60), 11, SILUETA, 16, true))
		var fusil := _rect(-1.5, -30, 3, 32, SILUETA)
		fusil.position = Vector2(12, -46)
		fusil.rotation = deg_to_rad(165)
		persona.add_child(fusil)
	else:
		persona.add_child(_poligono([Vector2(-12, -62), Vector2(12, -62), Vector2(7, -69), Vector2(-7, -69)], SILUETA))
	persona.add_child(_poligono([Vector2(-13, -46), Vector2(0, -50), Vector2(13, -46), Vector2(17, -18), Vector2(11, -18),
		Vector2(9, 0), Vector2(2, 0), Vector2(0, -18), Vector2(-2, 0), Vector2(-9, 0), Vector2(-11, -18), Vector2(-17, -18)], SILUETA))
	return persona


## Un vaivén muy leve, cada persona a su ritmo, para que la escena no esté congelada.
func _respirar(persona: Node2D) -> void:
	var base: Vector2 = persona.scale
	var vaiven := create_tween().set_loops()
	vaiven.tween_interval(randf_range(0.0, 1.2))
	vaiven.tween_property(persona, "scale", Vector2(base.x, base.y * 1.02), 1.4).set_trans(Tween.TRANS_SINE)
	vaiven.tween_property(persona, "scale", base, 1.4).set_trans(Tween.TRANS_SINE)


func _crear_humo() -> CPUParticles2D:
	var humo := CPUParticles2D.new()
	var bocanada := GradientTexture2D.new()
	bocanada.width = 64
	bocanada.height = 64
	bocanada.fill = GradientTexture2D.FILL_RADIAL
	bocanada.fill_from = Vector2(0.5, 0.5)
	bocanada.fill_to = Vector2(1.0, 0.5)
	var borde := Gradient.new()
	borde.set_color(0, Color(1, 1, 1, 1))
	borde.set_color(1, Color(1, 1, 1, 0))
	bocanada.gradient = borde
	humo.texture = bocanada
	humo.amount = 26
	humo.lifetime = 2.6
	humo.direction = Vector2(0, -1)
	humo.spread = 18.0
	humo.initial_velocity_min = 18.0
	humo.initial_velocity_max = 30.0
	humo.gravity = Vector2(14, -4)  # el humo se queda atrás mientras el tren avanza
	humo.scale_amount_min = 0.5
	humo.scale_amount_max = 0.9
	var crecer := Curve.new()
	crecer.add_point(Vector2(0, 0.4))
	crecer.add_point(Vector2(1, 1))
	humo.scale_amount_curve = crecer
	var desvanecer := Gradient.new()
	desvanecer.set_color(0, Color(0.93, 0.92, 0.9, 0.85))
	desvanecer.set_color(1, Color(0.93, 0.92, 0.9, 0.0))
	humo.color_ramp = desvanecer
	humo.local_coords = false
	return humo


func _poligono(puntos: Array, color: Color) -> Polygon2D:
	var forma := Polygon2D.new()
	forma.polygon = PackedVector2Array(puntos)
	forma.color = color
	return forma


func _rect(x: float, y: float, ancho: float, alto: float, color: Color) -> Polygon2D:
	return _poligono([Vector2(x, y), Vector2(x + ancho, y), Vector2(x + ancho, y + alto), Vector2(x, y + alto)], color)


## Círculo (o media luna de arriba, para un sombrero) hecho con un polígono.
func _circulo(centro: Vector2, radio: float, color: Color, lados: int = 24, solo_arriba: bool = false) -> Polygon2D:
	var puntos: Array = []
	var vueltas: float = PI if solo_arriba else TAU
	for i in lados + (1 if solo_arriba else 0):
		var angulo: float = PI + vueltas * i / lados
		puntos.append(centro + Vector2(cos(angulo), sin(angulo)) * radio)
	return _poligono(puntos, color)
