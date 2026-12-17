extends Control
## La barra de avance de la guerra, en la cinta del título: de «inicio» (el primer día de la
## campaña) a «fin» (el fin de la guerra), llena hasta «fecha» (la batalla que toca), con una
## rayita al empezar cada año.

const Marcos = preload("res://scripts/marcos.gd")

const FONDO := Color("#14161a")
const BORDE := Color("#8a6a3a")
const RAYA := Color(0.95, 0.88, 0.7, 0.35)
const ALTO := 14.0

var inicio: String = ""
var fin: String = ""
var fecha: String = ""


func _init() -> void:
	custom_minimum_size = Vector2(0, ALTO + 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Cuánto de la guerra va, de 0 a 1, por días.
static func avance(desde: String, hasta: String, ahora: String) -> float:
	var a := Time.get_unix_time_from_datetime_string(desde)
	var b := Time.get_unix_time_from_datetime_string(hasta)
	var c := Time.get_unix_time_from_datetime_string(ahora)
	if desde.is_empty() or hasta.is_empty() or ahora.is_empty() or b <= a:
		return 0.0
	return clampf(float(c - a) / float(b - a), 0.0, 1.0)


func _draw() -> void:
	var caja := Rect2(Vector2(0, (size.y - ALTO) / 2.0), Vector2(size.x, ALTO))
	draw_rect(caja, FONDO)
	var parte := avance(inicio, fin, fecha)
	if parte > 0.0:
		var lleno := Rect2(caja.position, Vector2(caja.size.x * parte, caja.size.y))
		draw_rect(lleno, Marcos.EMBLEMA_MEDIO)
		draw_rect(Rect2(lleno.position, Vector2(lleno.size.x, 4)), Marcos.EMBLEMA_CLARO)
	# Una rayita el 1 de enero de cada año de la guerra.
	var primero := int(inicio.substr(0, 4)) + 1
	var ultimo := int(fin.substr(0, 4))
	for anio in range(primero, ultimo + 1):
		var x := caja.size.x * avance(inicio, fin, "%04d-01-01" % anio)
		draw_line(Vector2(x, caja.position.y + 2), Vector2(x, caja.end.y - 2), RAYA, 2.0)
	draw_rect(caja, BORDE, false, 2.0)
	# Dónde vas: un rombo dorado.
	var x_ahora := caja.size.x * parte
	var y := size.y / 2.0
	var r := ALTO / 2.0 + 4.0
	var rombo := PackedVector2Array([Vector2(x_ahora, y - r), Vector2(x_ahora + r, y), Vector2(x_ahora, y + r), Vector2(x_ahora - r, y)])
	draw_colored_polygon(rombo, Marcos.DORADO)
	draw_polyline(rombo + PackedVector2Array([rombo[0]]), Marcos.EMBLEMA_TINTA, 2.0)
