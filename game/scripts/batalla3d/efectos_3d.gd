extends RefCounted
## Efectos de los combates en 3D: fogonazos, proyectiles, trazadoras, explosiones, humo y polvo.
## Todo con formas simples (esferas y cajas sin sombras) que aparecen y se desvanecen solas.
## «padre» es el nodo donde se ponen (el de la batalla), para que no se muevan con la unidad.

const COLOR_FOGONAZO := Color("#ffa51f")
const COLOR_FUEGO := Color("#ff8a2a")
const COLOR_HUMO := Color("#5d5a55")
const COLOR_POLVO := Color("#b9a27a")
const COLOR_TRAZADORA := Color("#ff9d1a")
const COLOR_PROYECTIL := Color("#2b2b2b")


## Un destello corto en la boca del arma (con una luz que ilumina un instante alrededor).
static func fogonazo(padre: Node, lugar: Vector3, tamano: float = 1.0) -> void:
	var bola := _bola(padre, lugar, 0.18 * tamano, COLOR_FOGONAZO, true)
	# Centro blanco: así el destello resalta aun sobre el pasto claro.
	var centro := _bola(bola, Vector3.ZERO, 0.09 * tamano, Color.WHITE, true)
	centro.material_override.render_priority = 1
	var t := bola.create_tween().set_parallel()
	t.tween_property(bola, "scale", Vector3.ONE * 2.2, 0.08).set_ease(Tween.EASE_OUT)
	t.tween_property(bola.material_override, "albedo_color:a", 0.0, 0.16).set_delay(0.04)
	t.chain().tween_callback(bola.queue_free)
	var luz := OmniLight3D.new()
	luz.light_color = COLOR_FOGONAZO
	luz.light_energy = 2.5 * tamano
	luz.omni_range = 2.5 * tamano
	luz.position = lugar
	padre.add_child(luz)
	var tl := luz.create_tween()
	tl.tween_property(luz, "light_energy", 0.0, 0.18)
	tl.tween_callback(luz.queue_free)


## Un proyectil que vuela de «desde» a «hasta». «arco» es cuánto sube a mitad de camino
## (0 = recto). Se puede esperar con await: termina cuando llega.
static func proyectil(padre: Node, desde: Vector3, hasta: Vector3, segundos: float, arco: float = 0.0,
		radio: float = 0.06) -> void:
	var bala := _bola(padre, desde, radio, COLOR_PROYECTIL, false)
	# Una estela clara detrás, para que se vea aunque sea chico.
	var estela := _bola(bala, Vector3.ZERO, radio * 0.8, COLOR_TRAZADORA, true)
	estela.scale = Vector3(1.0, 1.0, 1.0)
	var mover := func(t: float) -> void:
		var p := desde.lerp(hasta, t)
		p.y += arco * 4.0 * t * (1.0 - t)  # una parábola: 0 al salir y al llegar, «arco» a mitad
		bala.position = p
	var tween := bala.create_tween()
	tween.tween_method(mover, 0.0, 1.0, segundos)
	await tween.finished
	bala.queue_free()


## Una ráfaga: un trazo de luz entero desde el arma hasta el blanco, que se apaga enseguida
## (se lee de un vistazo aun en un celular). No hace falta esperarla.
static func trazadora(padre: Node, desde: Vector3, hasta: Vector3) -> void:
	var largo := desde.distance_to(hasta)
	if largo < 0.01:
		return
	var trazo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.09, 0.09, largo)
	trazo.mesh = caja
	trazo.material_override = _material(COLOR_TRAZADORA, true)
	trazo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(trazo)
	trazo.look_at_from_position((desde + hasta) * 0.5, hasta, Vector3.UP)
	var t := trazo.create_tween().set_parallel()
	t.tween_property(trazo, "scale", Vector3(0.3, 0.3, 1.0), 0.2)
	t.tween_property(trazo.material_override, "albedo_color:a", 0.0, 0.2)
	t.chain().tween_callback(trazo.queue_free)


## Explosión: una bola de fuego que crece y se apaga, humo que sube y tierra que salta.
## «grande» para la artillería.
static func explosion(padre: Node, lugar: Vector3, grande: bool = false) -> void:
	var tamano := 1.6 if grande else 1.0
	fogonazo(padre, lugar + Vector3(0, 0.2, 0), 1.6 * tamano)
	var fuego := _bola(padre, lugar + Vector3(0, 0.2, 0), 0.2 * tamano, COLOR_FUEGO, true)
	var t := fuego.create_tween().set_parallel()
	t.tween_property(fuego, "scale", Vector3.ONE * 2.6, 0.25).set_ease(Tween.EASE_OUT)
	t.tween_property(fuego.material_override, "albedo_color:a", 0.0, 0.35).set_delay(0.1)
	t.chain().tween_callback(fuego.queue_free)
	humo(padre, lugar, 5 if grande else 3, tamano)
	tierra(padre, lugar, 7 if grande else 4)


## Bocanadas de humo gris que suben, crecen y se desvanecen.
static func humo(padre: Node, lugar: Vector3, cuantas: int = 3, tamano: float = 1.0) -> void:
	for i in cuantas:
		var desvio := Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)) * tamano
		var bocanada := _bola(padre, lugar + desvio + Vector3(0, 0.25, 0), 0.16 * tamano, COLOR_HUMO, false, 0.75)
		var t := bocanada.create_tween().set_parallel()
		var segundos := randf_range(0.7, 1.1)
		t.tween_property(bocanada, "position:y", bocanada.position.y + randf_range(0.6, 1.0) * tamano, segundos)
		t.tween_property(bocanada, "scale", Vector3.ONE * randf_range(2.0, 2.8), segundos)
		t.tween_property(bocanada.material_override, "albedo_color:a", 0.0, segundos * 0.8).set_delay(segundos * 0.2)
		t.chain().tween_callback(bocanada.queue_free)


## Polvo a ras del suelo (al caer un tiro o al galopar).
static func polvo(padre: Node, lugar: Vector3, cuantas: int = 3) -> void:
	for i in cuantas:
		var desvio := Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
		var nube := _bola(padre, lugar + desvio + Vector3(0, 0.1, 0), 0.12, COLOR_POLVO, false, 0.7)
		var t := nube.create_tween().set_parallel()
		t.tween_property(nube, "position:y", nube.position.y + 0.25, 0.5)
		t.tween_property(nube, "scale", Vector3.ONE * 2.2, 0.5)
		t.tween_property(nube.material_override, "albedo_color:a", 0.0, 0.5)
		t.chain().tween_callback(nube.queue_free)


## Terrones que saltan en arco y caen.
static func tierra(padre: Node, lugar: Vector3, cuantos: int = 4) -> void:
	for i in cuantos:
		var terron := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3.ONE * randf_range(0.05, 0.09)
		terron.mesh = caja
		terron.material_override = _material(Color("#5a4632"), false)
		terron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terron.position = lugar + Vector3(0, 0.1, 0)
		padre.add_child(terron)
		var hacia := lugar + Vector3(randf_range(-0.7, 0.7), 0.05, randf_range(-0.7, 0.7))
		var alto := randf_range(0.5, 1.0)
		var desde := terron.position
		var volar := func(x: float) -> void:
			var p := desde.lerp(hacia, x)
			p.y += alto * 4.0 * x * (1.0 - x)
			terron.position = p
			terron.rotation = Vector3(x * 6.0, x * 4.0, 0)
		var t := terron.create_tween()
		t.tween_method(volar, 0.0, 1.0, randf_range(0.45, 0.6))
		t.tween_callback(terron.queue_free)


## Un destello blanco corto (el sable de la caballería).
static func destello(padre: Node, lugar: Vector3) -> void:
	var bola := _bola(padre, lugar, 0.1, Color.WHITE, true)
	var t := bola.create_tween().set_parallel()
	t.tween_property(bola, "scale", Vector3(3.0, 0.4, 3.0), 0.12)
	t.tween_property(bola.material_override, "albedo_color:a", 0.0, 0.2)
	t.chain().tween_callback(bola.queue_free)


# --- Piezas ---------------------------------------------------------------------

static func _bola(padre: Node, lugar: Vector3, radio: float, color: Color, brilla: bool,
		opacidad: float = 1.0) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = radio
	esfera.height = radio * 2.0
	esfera.radial_segments = 10
	esfera.rings = 5
	nodo.mesh = esfera
	nodo.material_override = _material(Color(color, opacidad), brilla)
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.position = lugar
	padre.add_child(nodo)
	return nodo


## «brilla»: sin sombras (como si diera luz). Siempre transparente, para poder desvanecerse.
static func _material(color: Color, brilla: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if brilla:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.roughness = 1.0
	return m
