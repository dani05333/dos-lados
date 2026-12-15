extends RefCounted
## El apoyo aéreo en la batalla 2D: una escuadrilla de tres aviones cruza el mapa en diagonal,
## con su sombra en el suelo, y deja caer bombas sobre las casillas elegidas.
## Solo es la animación: el daño lo pone batalla.gd (ver reglas/apoyo_aereo.gd).

const Efectos = preload("res://scripts/batalla/efectos_2d.gd")
const Iconos = preload("res://scripts/iconos.gd")

const Z_AVIONES := 30
## Cuánto tardan en cruzar la pantalla.
const CRUCE := 1.6
## Por dónde entran y salen, desde el centro del ataque (de arriba a la izquierda hacia abajo a la derecha).
const DESDE := Vector2(-900, -520)
const HASTA := Vector2(900, 520)
const GRIS := Color("#7d8580")
## Tamaño de los aviones: bien grandes, como si pasaran cerca de la cámara.
const ESCALA := 2.6


## Un avión: la silueta y, más abajo, su sombra en el suelo.
class Avion extends Node2D:
	var color: Color = GRIS
	## Qué tan alto vuela: la sombra queda así de lejos, hacia abajo.
	var altura: float = 160.0

	func _draw() -> void:
		var angulo := (HASTA - DESDE).angle() + PI / 2.0
		for parte in Iconos.silueta_avion(ESCALA):
			var sombra := PackedVector2Array()
			for v: Vector2 in parte:
				sombra.append(v.rotated(angulo) * 0.85 + Vector2(0, altura))
			draw_colored_polygon(sombra, Color(0, 0, 0, 0.22))
		Iconos.avion(self, Vector2.ZERO, color, ESCALA, angulo)


## Los tres aviones cruzan sobre «centro» y bombardean «blancos» (puntos del mapa) al pasar.
## Se puede esperar con await hasta que cae la última bomba.
static func atacar(padre: Node, centro: Vector2, blancos: Array[Vector2]) -> void:
	Sonido.efecto("aviones", -2.0, 0.0)
	var formacion := [Vector2.ZERO, Vector2(-110, 80), Vector2(95, -95)]
	for i in formacion.size():
		var avion := Avion.new()
		avion.z_index = Z_AVIONES
		avion.position = centro + DESDE + formacion[i]
		padre.add_child(avion)
		var t := avion.create_tween()
		t.tween_property(avion, "position", centro + HASTA + formacion[i], CRUCE).set_delay(i * 0.08)
		t.tween_callback(avion.queue_free)
	# Las bombas caen cuando los aviones van pasando por encima: primero las de arriba a la izquierda.
	var orden := blancos.duplicate()
	orden.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x + a.y < b.x + b.y)
	await padre.get_tree().create_timer(CRUCE * 0.42).timeout
	Sonido.efecto("silbido", -4.0)
	await padre.get_tree().create_timer(0.25).timeout
	for i in orden.size():
		var lugar: Vector2 = orden[i]
		Sonido.efecto("explosion_grande" if i == 0 else "explosion", -2.0)
		Efectos.explosion(padre, lugar + Vector2(randf_range(-8, 8), randf_range(-6, 6)), true)
		await padre.get_tree().create_timer(0.09).timeout
	await padre.get_tree().create_timer(0.35).timeout
