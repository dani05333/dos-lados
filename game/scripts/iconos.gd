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


## Puntos de un avión visto desde arriba, con la nariz hacia arriba (y < 0), centrado en 0.
## Medida «s» = 1: unos 48 px de punta a punta de las alas. Lo usan el botón y los aviones.
static func silueta_avion(s: float = 1.0) -> Array[PackedVector2Array]:
	var fuselaje := PackedVector2Array([
		Vector2(0, -24), Vector2(4, -19), Vector2(4.5, -4), Vector2(3, 14), Vector2(1.5, 20),
		Vector2(-1.5, 20), Vector2(-3, 14), Vector2(-4.5, -4), Vector2(-4, -19),
	])
	var alas := PackedVector2Array([
		Vector2(-4, -9), Vector2(-24, -3), Vector2(-24, 2), Vector2(-4, 1),
		Vector2(4, 1), Vector2(24, 2), Vector2(24, -3), Vector2(4, -9),
	])
	var cola := PackedVector2Array([
		Vector2(-2, 12), Vector2(-10, 16), Vector2(-10, 19), Vector2(-1.5, 18),
		Vector2(1.5, 18), Vector2(10, 19), Vector2(10, 16), Vector2(2, 12),
	])
	var partes: Array[PackedVector2Array] = []
	for p in [alas, cola, fuselaje]:
		var escalado := PackedVector2Array()
		for v: Vector2 in p:
			escalado.append(v * s)
		partes.append(escalado)
	return partes


## Un avión (apoyo aéreo): la silueta inclinada, con contorno oscuro.
static func avion(lienzo: CanvasItem, c: Vector2, tinta: Color, s: float = 1.0, angulo: float = PI / 4.0) -> void:
	for parte in silueta_avion(s):
		var girada := PackedVector2Array()
		for v: Vector2 in parte:
			girada.append(c + v.rotated(angulo))
		var cerrada := girada.duplicate()
		cerrada.append(girada[0])
		lienzo.draw_polyline(cerrada, Color("#16130e"), 5.0 * s, true)
		lienzo.draw_colored_polygon(girada, tinta)
