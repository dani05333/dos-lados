extends RefCounted
## Iconos simples dibujados con líneas (sin imágenes ni emojis).
## Se dibujan sobre cualquier nodo, desde su _draw o su señal «draw»:
##   Iconos.libro(boton, boton.size / 2.0, Color.WHITE)


## Un librito abierto con renglones.
static func libro(lienzo: CanvasItem, c: Vector2, tinta: Color) -> void:
	var izquierda := PackedVector2Array([c + Vector2(-2, -14), c + Vector2(-24, -18), c + Vector2(-24, 16), c + Vector2(-2, 20)])
	var derecha := PackedVector2Array([c + Vector2(2, -14), c + Vector2(24, -18), c + Vector2(24, 16), c + Vector2(2, 20)])
	lienzo.draw_colored_polygon(izquierda, Color(tinta, 0.15))
	lienzo.draw_colored_polygon(derecha, Color(tinta, 0.15))
	izquierda.append(izquierda[0])
	derecha.append(derecha[0])
	lienzo.draw_polyline(izquierda, tinta, 3.0, true)
	lienzo.draw_polyline(derecha, tinta, 3.0, true)
	for i in 3:
		var y := -6.0 + i * 8.0
		lienzo.draw_line(c + Vector2(-19, y - 2), c + Vector2(-7, y), tinta, 2.0)
		lienzo.draw_line(c + Vector2(7, y), c + Vector2(19, y - 2), tinta, 2.0)


## Un matraz de laboratorio (para las pruebas y versiones viejas).
static func matraz(lienzo: CanvasItem, c: Vector2, tinta: Color) -> void:
	var contorno := PackedVector2Array([
		c + Vector2(-6, -20), c + Vector2(-6, -6), c + Vector2(-20, 18),
		c + Vector2(20, 18), c + Vector2(6, -6), c + Vector2(6, -20),
	])
	var liquido := PackedVector2Array([c + Vector2(-13, 6), c + Vector2(13, 6), c + Vector2(20, 18), c + Vector2(-20, 18)])
	lienzo.draw_colored_polygon(liquido, Color(tinta, 0.35))
	lienzo.draw_polyline(contorno, tinta, 3.0, true)
	lienzo.draw_line(c + Vector2(-10, -20), c + Vector2(10, -20), tinta, 3.0)
	lienzo.draw_circle(c + Vector2(-4, 12), 2.5, tinta)
	lienzo.draw_circle(c + Vector2(6, 10), 2.0, tinta)


## Una «i» dentro de un círculo (información, fuentes).
static func info(lienzo: CanvasItem, c: Vector2, tinta: Color) -> void:
	lienzo.draw_arc(c, 20.0, 0.0, TAU, 40, tinta, 3.0, true)
	lienzo.draw_circle(c + Vector2(0, -9), 3.0, tinta)
	lienzo.draw_line(c + Vector2(0, -2), c + Vector2(0, 12), tinta, 4.0)


## Un engranaje (pruebas, herramientas).
static func engranaje(lienzo: CanvasItem, c: Vector2, tinta: Color) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var dir := Vector2(cos(a), sin(a))
		lienzo.draw_line(c + dir * 12.0, c + dir * 21.0, tinta, 7.0)
	lienzo.draw_circle(c, 15.0, tinta)
	lienzo.draw_circle(c, 6.0, Color(0.08, 0.09, 0.1))


## Flecha de volver: un ángulo grueso que apunta a la izquierda, con contorno oscuro.
static func volver(lienzo: CanvasItem, c: Vector2, tinta: Color, s: float = 1.0) -> void:
	var p := PackedVector2Array([c + Vector2(8, -18) * s, c + Vector2(-10, 0) * s, c + Vector2(8, 18) * s])
	lienzo.draw_polyline(p, Color("#16130e"), 13.0 * s, true)
	lienzo.draw_polyline(p, tinta, 8.0 * s, true)
