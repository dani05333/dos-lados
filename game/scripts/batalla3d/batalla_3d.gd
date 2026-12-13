extends "res://scripts/batalla/batalla.gd"
## La batalla en 3D: una maqueta vista desde arriba. Hereda TODO de la batalla 2D
## (batalla/batalla.gd): turnos, enemigo, llegadas, tutorial, diario, final y recompensas.
## Aquí solo cambia el dibujo: el mapa, las unidades, la cámara, las marcas y las señales
## del tutorial (ver la sección «Vista» de batalla.gd).

const Mapa3D = preload("res://scripts/batalla3d/mapa_3d.gd")
const Unidad3D = preload("res://scripts/batalla3d/unidad_3d.gd")
const Camara3D = preload("res://scripts/batalla3d/camara_3d.gd")

const COLOR_FONDO_3D := Color("#2c3a44")
const COLOR_OBJETIVO := Color("#ffd34d")
const COLOR_ELEGIDA := Color("#ffd34d")
const COLOR_ALCANCE := Color(1, 1, 1, 0.6)
const COLOR_BLANCO := Color("#ff3b2f")
## Base y barrita de vida: azul las tuyas, rojo las enemigas (sin importar el país).
const COLOR_TUYO := Color("#2f8cff")
const COLOR_ENEMIGO := Color("#ff3b30")
## Tamaño de los nombres de lugares en la pantalla, en píxeles de la pantalla base (720 de ancho).
const TAMANO_ROTULO := 26.0
## Mientras la cámara está lejos, al elegir una unidad se acerca hasta esta distancia.
const DISTANCIA_JUEGO := 14.0

var _marcas: Node3D


## Abierta directo (sin elegir batalla en el mapa), muestra el corredor.
func _init() -> void:
	id_batalla = "corredor"


func _ready() -> void:
	super()
	_encuadre_inicial()


## Al comenzar, la cámara no muestra el mapa entero (en un celular todo se vería diminuto):
## se pone entre tus unidades y el objetivo, lo bastante cerca como para ver las dos cosas.
func _encuadre_inicial() -> void:
	var tuyas := _unidades_de(jugador)
	if tuyas.is_empty():
		return
	var suma := Vector3.ZERO
	for u in tuyas:
		suma += u.position
	var tropas := suma / tuyas.size()
	var meta: Vector3 = mapa.centro_de(mapa.objetivo) if mapa.dentro(mapa.objetivo) else tropas
	var ancho_necesario := absf(meta.x - tropas.x) * 0.5 + 3.0
	var distancia := ancho_necesario / tan(deg_to_rad(Camara3D.ANGULO_VISTA * 0.5))
	camara.mirar((tropas + meta) * 0.5, maxf(distancia, DISTANCIA_JUEGO))


# --- Vista (reemplaza la de batalla.gd) -----------------------------------------

func _armar_vista() -> void:
	_armar_ambiente()
	mapa = Mapa3D.new()
	add_child(mapa)
	mapa.cargar(_datos, Contenido.terrenos())
	_marcas = Node3D.new()
	add_child(_marcas)
	_poner_objetivo()
	_poner_lugares()
	_poner_nubes()
	camara = Camara3D.new()
	add_child(camara)
	camara.encuadrar(mapa.tamano())
	# Suaviza los bordes serruchados (cuesta poco con formas tan simples).
	get_viewport().msaa_3d = Viewport.MSAA_4X


func _crear_modelo(base: Dictionary, tipo: Dictionary, bando: String, casilla: Vector2i) -> Variant:
	var unidad: Node3D = Unidad3D.new()
	unidad.base = base
	unidad.mapa = mapa
	unidad.preparar(tipo, bando, _colores.get(bando, Color.GRAY),
		COLOR_TUYO if bando == jugador else COLOR_ENEMIGO, bando == jugador)
	unidad.casilla = casilla
	unidad.position = mapa.centro_de(casilla)
	add_child(unidad)
	return unidad


## La cámara 3D manda el punto de la pantalla. Primero se mira a la altura del llano;
## si esa casilla es más baja (río, lago), se vuelve a mirar a su altura.
func _casilla_tocada(punto: Vector2) -> Vector2i:
	var casilla: Vector2i = mapa.casilla_en(camara.pantalla_a_suelo(punto, 0.5))
	if mapa.dentro(casilla) and mapa.altura(casilla) < 0.5:
		var otra: Vector2i = mapa.casilla_en(camara.pantalla_a_suelo(punto, mapa.altura(casilla)))
		if mapa.dentro(otra):
			casilla = otra
	return casilla


## Pinta la elegida (amarillo), adónde puede ir (blanco) y a quién puede atacar (rojo).
func _marcar(alcance: Dictionary, blancos: Dictionary, tocada: Vector2i = SIN_CASILLA) -> void:
	if _marcas == null:
		return
	for hijo in _marcas.get_children():
		hijo.queue_free()
	if _elegida != null and is_instance_valid(_elegida):
		_marca(_elegida.casilla, COLOR_ELEGIDA, 0.55)
	if tocada != SIN_CASILLA:
		_marca(tocada, COLOR_ELEGIDA, 0.62)
	for casilla: Vector2i in alcance:
		_marca(casilla, COLOR_ALCANCE, 1.0)
	for casilla: Vector2i in blancos:
		_marca(casilla, COLOR_BLANCO, 0.6)


## Las señales del tutorial van en la capa de pantalla y siguen al punto del mundo 3D
## (un poco más arriba, para que apunten a la unidad y no a sus pies).
## Con el mapa lejos, la señal se achica, para que el aro no tape a varias unidades.
func poner_senal_en_mapa(senal: Node2D) -> void:
	senal.set("proyectar", func(p: Vector3) -> Vector2:
		senal.scale = Vector2.ONE * clampf(DISTANCIA_JUEGO / camara.distancia * 0.75, 0.35, 1.0)
		return camara.unproject_position(p + Vector3(0, 0.4, 0)))
	_hud.add_child(senal)


## Además de elegir: si el mapa se ve entero (y chico), se acerca para jugar más cómodo.
func _elegir(unidad) -> void:
	super._elegir(unidad)
	if camara.distancia > DISTANCIA_JUEGO + 1.0:
		camara.mirar(camara.centro, DISTANCIA_JUEGO)
	camara.seguir(unidad.position)


## Para las capturas de prueba: mira a «centro» desde «distancia» metros.
func mirar(centro: Vector3, distancia: float) -> void:
	camara.mirar(centro, distancia)


# --- Marcas sobre el mapa -------------------------------------------------------

## Un hexágono plano y transparente apoyado sobre la casilla.
## «lleno» 1.0 es entero; menos, es solo un borde (un aro de ese grosor relativo).
func _marca(casilla: Vector2i, color: Color, lleno: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, color.a if lleno >= 1.0 else 0.9)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var nodo := MeshInstance3D.new()
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var radio: float = Mapa3D.RADIO - Mapa3D.HUECO - 0.04
	if lleno >= 1.0:
		var hex := CylinderMesh.new()
		hex.top_radius = radio
		hex.bottom_radius = radio
		hex.height = 0.02
		hex.radial_segments = 6
		hex.rings = 1
		nodo.mesh = hex
	else:
		var aro := TorusMesh.new()
		aro.outer_radius = radio
		aro.inner_radius = radio * lleno * 1.45
		aro.rings = 6  # 6 lados: un aro hexagonal
		aro.ring_segments = 4
		nodo.mesh = aro
		nodo.scale = Vector3(1, 0.3, 1)
	nodo.rotation.y = PI / 6.0
	nodo.position = mapa.centro_de(casilla) + Vector3(0, 0.02, 0)
	_marcas.add_child(nodo)


# --- Decorado -------------------------------------------------------------------

func _armar_ambiente() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = COLOR_FONDO_3D
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("#c9d6e3")
	ambiente.ambient_light_energy = 0.4
	ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("#fff1d6")
	sol.light_energy = 0.85
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 60.0
	add_child(sol)


## Una bandera amarilla y un aro en la casilla que hay que tomar.
func _poner_objetivo() -> void:
	var lugar: Array = _datos.get("objetivo", {}).get("casilla", [-1, -1])
	var casilla := Vector2i(int(lugar[0]), int(lugar[1]))
	if casilla.x < 0:
		return
	var centro: Vector3 = mapa.centro_de(casilla)
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_OBJETIVO
	material.emission_enabled = true
	material.emission = COLOR_OBJETIVO
	material.emission_energy_multiplier = 0.35
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.8
	toro.outer_radius = 0.92
	toro.rings = 24
	toro.ring_segments = 6
	aro.mesh = toro
	aro.material_override = material
	aro.position = centro + Vector3(0, 0.03, 0)
	add_child(aro)
	var asta := MeshInstance3D.new()
	var palo := CylinderMesh.new()
	palo.top_radius = 0.03
	palo.bottom_radius = 0.03
	palo.height = 1.6
	asta.mesh = palo
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color("#d8d8d8")
	asta.material_override = gris
	asta.position = centro + Vector3(0.62, 0.8, -0.35)
	add_child(asta)
	var bandera := MeshInstance3D.new()
	var tela := BoxMesh.new()
	tela.size = Vector3(0.5, 0.32, 0.02)
	bandera.mesh = tela
	bandera.material_override = material
	bandera.position = asta.position + Vector3(0.26, 0.62, 0)
	add_child(bandera)


## Nombres de lugares: siempre de frente a la cámara y del mismo tamaño en la pantalla.
func _poner_lugares() -> void:
	var fuente := Tema.fuente_nitida(Tema.FUENTE_TEXTO, 700)
	# Con «fixed_size», el texto se ve como si estuviera a 1 metro de la cámara.
	# A 1 metro caben 2·tan(ángulo/2) metros en los 720 píxeles de ancho.
	var metros_por_pixel := 2.0 * tan(deg_to_rad(Camara3D.ANGULO_VISTA * 0.5)) / 720.0
	for l: Dictionary in _datos.get("lugares", []):
		var lugar: Array = l.get("casilla", [0, 0])
		var rotulo := Label3D.new()
		rotulo.text = l.get("nombre", "")
		rotulo.font = fuente
		rotulo.font_size = 48
		rotulo.pixel_size = TAMANO_ROTULO * metros_por_pixel / 48.0
		rotulo.fixed_size = true
		rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.outline_size = 18
		rotulo.outline_modulate = Color(0.05, 0.05, 0.05, 0.95)
		rotulo.modulate = Color.WHITE
		rotulo.no_depth_test = true
		rotulo.render_priority = 1
		rotulo.position = mapa.centro_de(Vector2i(int(lugar[0]), int(lugar[1]))) + Vector3(0, 0.05, 0.75)
		add_child(rotulo)


## Nubes blandas alrededor del mapa: manchas blancas transparentes que miran a la cámara.
func _poner_nubes() -> void:
	var degradado := Gradient.new()
	degradado.set_color(0, Color(1, 1, 1, 0.7))
	degradado.set_color(1, Color(1, 1, 1, 0.0))
	var textura := GradientTexture2D.new()
	textura.gradient = degradado
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(0.5, 0.0)
	textura.width = 128
	textura.height = 128
	var material := StandardMaterial3D.new()
	material.albedo_texture = textura
	material.albedo_color = Color("#e8edf2")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true  # si no, todas quedan de 1 metro
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE
	cuadro.material = material
	var t: Vector2 = mapa.tamano()
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var cantidad := 70
	var lugares: Array[Transform3D] = []
	for i in cantidad:
		# Repartidas por el borde de un rectángulo un poco más grande que el mapa.
		var a := float(i) / cantidad * TAU
		var borde := Vector2(cos(a), sin(a))
		borde /= maxf(absf(borde.x), absf(borde.y))  # del círculo al rectángulo
		var p := Vector3(borde.x * (t.x * 0.5 + 3.2), azar.randf_range(0.6, 2.2), borde.y * (t.y * 0.5 + 3.2))
		p += Vector3(azar.randf_range(-1.2, 1.2), 0, azar.randf_range(-1.2, 1.2))
		var s := azar.randf_range(4.0, 8.0)
		lugares.append(Transform3D(Basis().scaled(Vector3(s, s * 0.7, s)), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cuadro
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
	var nubes := MultiMeshInstance3D.new()
	nubes.multimesh = mm
	nubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nubes)
