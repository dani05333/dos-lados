extends RefCounted
## Matemática de los hexágonos del mapa de batalla.
## Hexágonos «de punta plana» (lados arriba y abajo), en columnas.
## Las columnas impares van media casilla más abajo (sistema «odd-q»).
## Cada casilla se nombra con Vector2i(columna, fila).
## Idea tomada de https://www.redblobgames.com/grids/hexagons/

# Las divisiones enteras de abajo son a propósito (pasan de un sistema de coordenadas a otro).
@warning_ignore_start("integer_division")

const RAIZ3 := 1.7320508

## Para pasar de una casilla a sus vecinas usamos coordenadas «axiales» (q, r).
const DIRECCIONES: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]


## Centro de una casilla, en píxeles. «radio» va del centro a una esquina.
static func centro(casilla: Vector2i, radio: float) -> Vector2:
	var x := radio + 1.5 * radio * casilla.x
	var y := RAIZ3 * radio * (casilla.y + 0.5 * (casilla.x & 1)) + RAIZ3 * 0.5 * radio
	return Vector2(x, y)


## Las 6 esquinas de una casilla, listas para dibujar.
## «tamano» permite dibujarla más chica (por defecto, del tamaño de la casilla).
static func esquinas(casilla: Vector2i, radio: float, tamano: float = -1.0) -> PackedVector2Array:
	var c := centro(casilla, radio)
	var puntos := PackedVector2Array()
	for i in 6:
		var angulo := deg_to_rad(60.0 * i)
		puntos.append(c + Vector2(cos(angulo), sin(angulo)) * (radio if tamano < 0.0 else tamano))
	return puntos


## Qué casilla hay bajo un punto (en píxeles del mapa).
static func desde_punto(punto: Vector2, radio: float) -> Vector2i:
	var x := punto.x - radio
	var y := punto.y - RAIZ3 * 0.5 * radio
	var q := (2.0 / 3.0 * x) / radio
	var r := (-1.0 / 3.0 * x + RAIZ3 / 3.0 * y) / radio
	return _axial_a_casilla(_redondear(q, r))


## Tamaño total en píxeles de un mapa de «ancho» × «alto» casillas.
static func tamano_mapa(ancho: int, alto: int, radio: float) -> Vector2:
	return Vector2(1.5 * radio * ancho + 0.5 * radio, RAIZ3 * radio * (alto + 0.5))


static func vecinos(casilla: Vector2i) -> Array[Vector2i]:
	var a := _casilla_a_axial(casilla)
	var lista: Array[Vector2i] = []
	for d in DIRECCIONES:
		lista.append(_axial_a_casilla(a + d))
	return lista


## Cuántos pasos hay entre dos casillas.
static func distancia(desde: Vector2i, hasta: Vector2i) -> int:
	var a := _casilla_a_axial(desde)
	var b := _casilla_a_axial(hasta)
	var dq := a.x - b.x
	var dr := a.y - b.y
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


static func _casilla_a_axial(c: Vector2i) -> Vector2i:
	return Vector2i(c.x, c.y - (c.x - (c.x & 1)) / 2)


static func _axial_a_casilla(a: Vector2i) -> Vector2i:
	return Vector2i(a.x, a.y + (a.x - (a.x & 1)) / 2)


## Redondea coordenadas con decimales a la casilla más cercana.
static func _redondear(q: float, r: float) -> Vector2i:
	var s := -q - r
	var rq := roundf(q)
	var rr := roundf(r)
	var rs := roundf(s)
	var dq := absf(rq - q)
	var dr := absf(rr - r)
	var ds := absf(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))
