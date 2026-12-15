## Siluetas de las unidades, mirando a la derecha: tanque, soldado, cañón, jinete y barco.
## Dibujadas con formas simples, en un espacio de unos 64 × 36 (escala 1) alrededor de «centro».
## «hueco» es el color de fondo, para las ruedas y los detalles que se «recortan».
## Uso: Siluetas.dibujar(lienzo, "tanque", centro, escala, tinta, hueco)


static func dibujar(lienzo: CanvasItem, id_tipo: String, centro: Vector2, escala: float, tinta: Color, hueco: Color) -> void:
	match id_tipo:
		"tanque":
			tanque(lienzo, centro, escala, tinta, hueco)
		"infanteria":
			soldado(lienzo, centro, escala, tinta, hueco)
		"artilleria":
			canon(lienzo, centro, escala, tinta, hueco)
		"caballeria":
			jinete(lienzo, centro, escala, tinta, hueco)
		"barco":
			barco(lienzo, centro, escala, tinta, hueco)


## Pasa una lista de puntos del dibujo (en el espacio de 64 × 36) al lienzo.
static func _puntos(centro: Vector2, escala: float, lista: Array) -> PackedVector2Array:
	var resultado := PackedVector2Array()
	for p: Vector2 in lista:
		resultado.append(centro + p * escala)
	return resultado


static func _forma(lienzo: CanvasItem, centro: Vector2, escala: float, tinta: Color, lista: Array) -> void:
	lienzo.draw_colored_polygon(_puntos(centro, escala, lista), tinta)


static func _linea(lienzo: CanvasItem, centro: Vector2, escala: float, desde: Vector2, hasta: Vector2, tinta: Color, grosor: float) -> void:
	lienzo.draw_line(centro + desde * escala, centro + hasta * escala, tinta, grosor * escala, true)


static func _circulo(lienzo: CanvasItem, centro: Vector2, escala: float, donde: Vector2, radio: float, tinta: Color) -> void:
	lienzo.draw_circle(centro + donde * escala, radio * escala, tinta, true, -1.0, true)


## Un tanque de 1939–1940: oruga con ruedas, casco, torreta y cañón corto.
static func tanque(lienzo: CanvasItem, c: Vector2, e: float, tinta: Color, hueco: Color) -> void:
	# Oruga.
	_forma(lienzo, c, e, tinta, [Vector2(-29, 5), Vector2(27, 5), Vector2(31, 10), Vector2(27, 16), Vector2(-27, 16), Vector2(-31, 10)])
	for x in [-22.0, -13.0, -4.0, 5.0, 14.0, 23.0]:
		_circulo(lienzo, c, e, Vector2(x, 10.5), 3.4, hueco)
	# Casco.
	_forma(lienzo, c, e, tinta, [Vector2(-28, 4), Vector2(-28, -3), Vector2(-21, -5), Vector2(22, -5), Vector2(29, 0), Vector2(29, 4)])
	# Torreta y escotilla.
	_forma(lienzo, c, e, tinta, [Vector2(-13, -5), Vector2(-10, -14), Vector2(8, -14), Vector2(12, -5)])
	_forma(lienzo, c, e, tinta, [Vector2(-7, -14), Vector2(-6, -17), Vector2(-1, -17), Vector2(0, -14)])
	# Cañón.
	_linea(lienzo, c, e, Vector2(10, -10), Vector2(31, -10), tinta, 3.2)


## Un soldado de pie con casco y fusil al hombro.
static func soldado(lienzo: CanvasItem, c: Vector2, e: float, tinta: Color, _hueco: Color) -> void:
	# Fusil (detrás del cuerpo).
	_linea(lienzo, c, e, Vector2(-9, 12), Vector2(11, -19), tinta, 2.6)
	# Casco con ala.
	_forma(lienzo, c, e, tinta, [Vector2(-7, -12), Vector2(-6, -16), Vector2(-3, -19), Vector2(2, -19), Vector2(5, -16), Vector2(6, -12)])
	_linea(lienzo, c, e, Vector2(-8, -12), Vector2(8, -12), tinta, 2.0)
	# Cara.
	_forma(lienzo, c, e, tinta, [Vector2(-3, -12), Vector2(4, -12), Vector2(3, -8), Vector2(-2, -8)])
	# Cuerpo con la cartuchera.
	_forma(lienzo, c, e, tinta, [Vector2(-6, -7), Vector2(6, -7), Vector2(8, 4), Vector2(-8, 4)])
	# Piernas y botas.
	_forma(lienzo, c, e, tinta, [Vector2(-8, 4), Vector2(-1, 4), Vector2(-3, 18), Vector2(-9, 18)])
	_forma(lienzo, c, e, tinta, [Vector2(1, 4), Vector2(8, 4), Vector2(10, 18), Vector2(4, 18)])
	# Brazo que sostiene el fusil.
	_linea(lienzo, c, e, Vector2(5, -6), Vector2(4, 2), tinta, 3.0)


## Un cañón de campaña: rueda con rayos, escudo, tubo largo y la cola apoyada en el suelo.
static func canon(lienzo: CanvasItem, c: Vector2, e: float, tinta: Color, hueco: Color) -> void:
	# Cola.
	_linea(lienzo, c, e, Vector2(-4, 8), Vector2(-30, 16), tinta, 4.0)
	# Tubo.
	_linea(lienzo, c, e, Vector2(-2, 0), Vector2(30, -12), tinta, 4.4)
	# Escudo.
	_forma(lienzo, c, e, tinta, [Vector2(-1, -8), Vector2(5, -10), Vector2(5, 5), Vector2(-1, 5)])
	# Rueda.
	_circulo(lienzo, c, e, Vector2(-4, 8), 10.0, tinta)
	_circulo(lienzo, c, e, Vector2(-4, 8), 7.2, hueco)
	for i in 6:
		var a := TAU * i / 6.0
		_linea(lienzo, c, e, Vector2(-4, 8), Vector2(-4, 8) + Vector2(cos(a), sin(a)) * 7.5, tinta, 1.6)
	_circulo(lienzo, c, e, Vector2(-4, 8), 2.4, tinta)


## Un jinete a caballo.
static func jinete(lienzo: CanvasItem, c: Vector2, e: float, tinta: Color, _hueco: Color) -> void:
	# Patas.
	for pata: Array in [[Vector2(-11, 7), Vector2(-14, 18)], [Vector2(-7, 7), Vector2(-6, 18)],
			[Vector2(8, 7), Vector2(11, 18)], [Vector2(12, 6), Vector2(17, 16)]]:
		_linea(lienzo, c, e, pata[0], pata[1], tinta, 2.8)
	# Cola.
	_linea(lienzo, c, e, Vector2(-15, 0), Vector2(-21, 11), tinta, 2.8)
	# Cuerpo del caballo.
	var cuerpo := []
	for i in 24:
		var a := TAU * i / 24.0
		cuerpo.append(Vector2(cos(a) * 16.0, sin(a) * 6.5 + 2.0))
	_forma(lienzo, c, e, tinta, cuerpo)
	# Cuello y cabeza.
	_forma(lienzo, c, e, tinta, [Vector2(9, -2), Vector2(15, 1), Vector2(22, -9), Vector2(18, -13)])
	_forma(lienzo, c, e, tinta, [Vector2(17, -13), Vector2(21, -15), Vector2(29, -8), Vector2(27, -5), Vector2(21, -7)])
	_forma(lienzo, c, e, tinta, [Vector2(18, -14), Vector2(19, -18), Vector2(21, -14)])  # oreja
	# Jinete: pierna, cuerpo, cabeza con casco.
	_linea(lienzo, c, e, Vector2(-1, -2), Vector2(2, 8), tinta, 3.0)
	_forma(lienzo, c, e, tinta, [Vector2(-5, -1), Vector2(2, -1), Vector2(2, -13), Vector2(-3, -13)])
	_circulo(lienzo, c, e, Vector2(-0.5, -16.5), 3.6, tinta)


## Un barco de guerra: casco, superestructura con chimenea y mástil, y dos torretas.
static func barco(lienzo: CanvasItem, c: Vector2, e: float, tinta: Color, hueco: Color) -> void:
	_linea(lienzo, c, e, Vector2(2, -6), Vector2(2, -18), tinta, 1.6)
	_forma(lienzo, c, e, tinta, [Vector2(-30, 2), Vector2(30, 0), Vector2(24, 12), Vector2(-26, 12)])
	_forma(lienzo, c, e, tinta, [Vector2(-10, 2), Vector2(12, 2), Vector2(12, -6), Vector2(-10, -6)])
	_forma(lienzo, c, e, tinta, [Vector2(-8, -6), Vector2(-3, -6), Vector2(-3, -12), Vector2(-8, -12)])
	_linea(lienzo, c, e, Vector2(16, -2), Vector2(28, -3), tinta, 2.2)
	_linea(lienzo, c, e, Vector2(-16, -2), Vector2(-28, -3), tinta, 2.2)
	_forma(lienzo, c, e, tinta, [Vector2(14, 1), Vector2(22, 1), Vector2(21, -4), Vector2(15, -4)])
	_forma(lienzo, c, e, tinta, [Vector2(-22, 1), Vector2(-14, 1), Vector2(-15, -4), Vector2(-21, -4)])
	for x: float in [-18.0, -9.0, 0.0, 9.0, 18.0]:
		_circulo(lienzo, c, e, Vector2(x, 6), 1.3, hueco)
