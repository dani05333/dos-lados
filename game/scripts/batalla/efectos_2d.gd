extends RefCounted
## Efectos de los ataques en la batalla 2D: fogonazos, proyectiles, trazadoras, explosiones,
## humo y polvo. Cada efecto se pone en «padre» (la capa de las unidades), encima de todo,
## y se borra solo al terminar. Todos son cortos, para que los turnos no se alarguen.

## Encima de las unidades y los objetos del mapa.
const Z_EFECTOS := 20

const AMARILLO := Color("#ffe27a")
const NARANJO := Color("#ff8a2b")
const ROJO := Color("#d9442b")
const HUMO := Color("#5a5650")
const POLVO := Color("#b49a74")
const TINTA := Color("#2b2620")


## Un círculo que se puede agrandar, mover y desvanecer con un Tween.
class Bola extends Node2D:
	var radio: float = 8.0:
		set(valor):
			radio = valor
			queue_redraw()
	var color: Color = Color.WHITE
	var borde: Color = Color.TRANSPARENT

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radio, color, true, -1.0, true)
		if borde.a > 0.0:
			draw_arc(Vector2.ZERO, radio, 0.0, TAU, 24, borde, 2.0, true)


## Una línea (trazadora o destello) que se desvanece.
class Raya extends Node2D:
	var desde := Vector2.ZERO
	var hasta := Vector2.ZERO
	var color: Color = AMARILLO
	var grosor: float = 3.0

	func _draw() -> void:
		draw_line(desde, hasta, Color(TINTA, color.a * 0.5), grosor + 2.0, true)
		draw_line(desde, hasta, color, grosor, true)


static func _bola(padre: Node, lugar: Vector2, radio: float, color: Color, borde: Color = Color.TRANSPARENT) -> Bola:
	var b := Bola.new()
	b.position = lugar
	b.radio = radio
	b.color = color
	b.borde = borde
	b.z_index = Z_EFECTOS
	padre.add_child(b)
	return b


## Destello de un disparo: una estrella amarilla con centro blanco que dura un instante.
static func fogonazo(padre: Node, lugar: Vector2, tamano: float = 1.0) -> void:
	var afuera := _bola(padre, lugar, 3.0, Color(NARANJO, 0.9))
	var adentro := _bola(padre, lugar, 2.0, Color(1, 1, 0.85))
	var t := afuera.create_tween().set_parallel()
	t.tween_property(afuera, "radio", 14.0 * tamano, 0.06)
	t.tween_property(adentro, "radio", 7.0 * tamano, 0.06)
	t.chain().tween_property(afuera, "modulate:a", 0.0, 0.12)
	t.parallel().tween_property(adentro, "modulate:a", 0.0, 0.1)
	t.chain().tween_callback(afuera.queue_free)
	t.tween_callback(adentro.queue_free)


## Un proyectil que vuela de «desde» a «hasta». «arco» > 0 lo hace subir y caer (obús).
## Se puede esperar con await hasta que llega.
static func proyectil(padre: Node, desde: Vector2, hasta: Vector2, segundos: float, arco: float = 0.0) -> void:
	var bala := _bola(padre, desde, 3.5, TINTA)
	var mover := func(t: float) -> void:
		if is_instance_valid(bala):
			bala.position = desde.lerp(hasta, t) + Vector2(0, -4.0 * arco * t * (1.0 - t))
	var tween := bala.create_tween()
	tween.tween_method(mover, 0.0, 1.0, segundos).set_trans(Tween.TRANS_SINE if arco > 0.0 else Tween.TRANS_LINEAR)
	await tween.finished
	bala.queue_free()


## Un tiro de fusil: una raya amarilla que se apaga rápido.
static func trazadora(padre: Node, desde: Vector2, hasta: Vector2) -> void:
	var r := Raya.new()
	r.desde = desde
	r.hasta = desde.lerp(hasta, 0.35)
	r.z_index = Z_EFECTOS
	r.grosor = 2.5
	padre.add_child(r)
	var t := r.create_tween()
	var avanzar := func(p: float) -> void:
		if is_instance_valid(r):
			r.desde = desde.lerp(hasta, p * 0.65)
			r.hasta = desde.lerp(hasta, 0.35 + p * 0.65)
			r.queue_redraw()
	t.tween_method(avanzar, 0.0, 1.0, 0.09)
	t.tween_property(r, "modulate:a", 0.0, 0.06)
	t.tween_callback(r.queue_free)


## Explosión: bola de fuego que crece, tierra que salta y humo que sube.
static func explosion(padre: Node, lugar: Vector2, grande: bool = false) -> void:
	var tamano := 1.5 if grande else 1.0
	var fuego := _bola(padre, lugar, 4.0, NARANJO, ROJO)
	var centro := _bola(padre, lugar, 3.0, AMARILLO)
	var t := fuego.create_tween().set_parallel()
	t.tween_property(fuego, "radio", 22.0 * tamano, 0.14).set_ease(Tween.EASE_OUT)
	t.tween_property(centro, "radio", 12.0 * tamano, 0.12).set_ease(Tween.EASE_OUT)
	t.chain().tween_property(fuego, "modulate:a", 0.0, 0.22)
	t.parallel().tween_property(centro, "modulate:a", 0.0, 0.16)
	t.chain().tween_callback(fuego.queue_free)
	t.tween_callback(centro.queue_free)
	tierra(padre, lugar, 6 if grande else 4)
	humo(padre, lugar + Vector2(0, -6), 3 if grande else 2, tamano)


## Nubecitas grises que suben, crecen y se desvanecen.
static func humo(padre: Node, lugar: Vector2, cuantas: int = 3, tamano: float = 1.0) -> void:
	for i in cuantas:
		var nube := _bola(padre, lugar + Vector2(randf_range(-10, 10), randf_range(-4, 4)), 6.0 * tamano, Color(HUMO, 0.75))
		var t := nube.create_tween().set_parallel()
		t.tween_property(nube, "position", nube.position + Vector2(randf_range(-12, 12), -32.0 * tamano), 0.75).set_delay(i * 0.05)
		t.tween_property(nube, "radio", 15.0 * tamano, 0.75).set_delay(i * 0.05)
		t.tween_property(nube, "modulate:a", 0.0, 0.75).set_delay(i * 0.05)
		t.chain().tween_callback(nube.queue_free)


## Polvo del suelo, color tierra, que se abre hacia los costados.
static func polvo(padre: Node, lugar: Vector2, cuantas: int = 3) -> void:
	for i in cuantas:
		var nube := _bola(padre, lugar + Vector2(randf_range(-8, 8), 6), 5.0, Color(POLVO, 0.8))
		var lado := -1.0 if i % 2 == 0 else 1.0
		var t := nube.create_tween().set_parallel()
		t.tween_property(nube, "position", nube.position + Vector2(lado * randf_range(14, 26), -10), 0.5)
		t.tween_property(nube, "radio", 12.0, 0.5)
		t.tween_property(nube, "modulate:a", 0.0, 0.5)
		t.chain().tween_callback(nube.queue_free)


## Terrones que saltan en arco y caen.
static func tierra(padre: Node, lugar: Vector2, cuantos: int = 4) -> void:
	for i in cuantos:
		var terron := _bola(padre, lugar, 2.5, Color("#5a4330"))
		var destino := lugar + Vector2(randf_range(-30, 30), randf_range(-6, 10))
		var alto := randf_range(18, 34)
		var volar := func(p: float) -> void:
			if is_instance_valid(terron):
				terron.position = lugar.lerp(destino, p) + Vector2(0, -4.0 * alto * p * (1.0 - p))
		var t := terron.create_tween()
		t.tween_method(volar, 0.0, 1.0, randf_range(0.32, 0.45))
		t.tween_property(terron, "modulate:a", 0.0, 0.1)
		t.tween_callback(terron.queue_free)


## El brillo de una lanza o un sable: una cruz blanca que gira y se apaga.
static func destello(padre: Node, lugar: Vector2) -> void:
	var raiz := Node2D.new()
	raiz.position = lugar
	raiz.z_index = Z_EFECTOS
	padre.add_child(raiz)
	for angulo in [0.0, PI / 2.0]:
		var r := Raya.new()
		r.desde = Vector2(-12, 0).rotated(angulo)
		r.hasta = Vector2(12, 0).rotated(angulo)
		r.color = Color(1, 1, 0.92)
		r.grosor = 3.0
		raiz.add_child(r)
	raiz.scale = Vector2(0.3, 0.3)
	var t := raiz.create_tween().set_parallel()
	t.tween_property(raiz, "scale", Vector2(1.2, 1.2), 0.1)
	t.tween_property(raiz, "rotation", PI / 4.0, 0.22)
	t.chain().tween_property(raiz, "modulate:a", 0.0, 0.12)
	t.chain().tween_callback(raiz.queue_free)
