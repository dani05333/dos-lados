extends Node2D
## Una unidad en el mapa: una base hexagonal (como las casillas) con su figura encima
## (tanque, soldados, cañón, jinetes), del arte de assets/batalla/, y una barra de vida abajo.
## Las bases alemanas son grises y las polacas, verde oliva. Los demás países usan las figuras
## de uno de los dos, con la base del color de su bando (ver _armar_dibujo).
## Al atacar, cada arma se anima distinto (ver embestir).

const Hex = preload("res://scripts/reglas/hex.gd")
const MapaHex = preload("res://scripts/batalla/mapa_hex.gd")
const Tema = preload("res://scripts/tema.gd")
const Efectos = preload("res://scripts/batalla/efectos_2d.gd")

const SEGUNDOS_POR_CASILLA := 0.16
const AMARILLO := Color("#ffd34d")
## Escala de las imágenes de figuras (miden 238 px de ancho; en el mapa, unos 104).
const ESCALA := 0.44
## Punto de la imagen que va en el centro de la casilla: donde estaba el centro de la ficha redonda.
const ANCLA := Vector2(118.8, 169.2)
## Radio de la base hexagonal (hasta el borde de afuera) y alto de su costado.
const RADIO_BASE := 50.0
const ALTO_BASE := 7.0
## Colores de la base de cada juego de fichas (los mismos de las fichas de Gemini).
const COLOR_BASE := {"de": Color("#626f79"), "pl": Color("#959454")}
const COLOR_ARO := Color("#b8433a")
const COLOR_ARO_CLARO := Color("#f3eee2")
const COLOR_CONTORNO := Color("#2b2620")

## Juego de fichas de cada bando: «de» (gris) o «pl» (oliva). Los que no están usan «pl».
const JUEGO_DE_FICHAS := {"de": "de", "a": "de", "fi": "de", "pl": "pl", "b": "pl", "su": "pl", "fr": "pl", "no": "pl", "gb": "pl", "be": "pl", "it": "de", "gr": "pl", "cn": "pl", "jp": "pl", "mn": "pl", "us": "pl"}
## Bandos cuya base se tiñe con el color del bando (los que no tienen fichas propias).
const TENIDOS := ["fi", "su", "fr", "no", "gb", "be", "it", "gr", "cn", "jp", "mn", "us"]
## Qué imagen usa cada tipo en cada juego de fichas.
const IMAGEN := {
	"de": {"tanque": "de_tanque", "infanteria": "de_infanteria", "artilleria": "de_artilleria", "caballeria": "de_blindado", "barco": "de_barco"},
	"pl": {"tanque": "pl_tanqueta", "infanteria": "pl_infanteria", "artilleria": "pl_artilleria", "caballeria": "pl_caballeria", "barco": "de_barco"},
}
## Figuras propias de algunos países (hojas de Gemini del 2026-12-16): traen sus colores y
## uniformes, así que no se tiñen. Los tipos que no están usan el juego de fichas de arriba.
const FIGURAS_PROPIAS := {
	"de": {"barco": "de_acorazado"},
	"it": {"infanteria": "it_infanteria", "tanque": "it_tanque", "artilleria": "it_artilleria", "barco": "it_crucero"},
	"gb": {"infanteria": "gb_infanteria", "tanque": "gb_tanque", "artilleria": "gb_artilleria", "barco": "gb_acorazado"},
	"gr": {"infanteria": "gr_infanteria", "artilleria": "gr_artilleria"},
	"fr": {"infanteria": "fr_infanteria", "tanque": "fr_tanque", "artilleria": "fr_artilleria", "barco": "fr_acorazado"},
	# Hojas de Gemini del 2026-12-16 (segunda tanda).
	"us": {"infanteria": "us_infanteria", "tanque": "us_tanque", "artilleria": "us_artilleria", "barco": "us_acorazado"},
	"jp": {"infanteria": "jp_infanteria", "tanque": "jp_tanque", "artilleria": "jp_artilleria", "barco": "jp_acorazado"},
	"su": {"infanteria": "su_infanteria", "tanque": "su_tanque", "artilleria": "su_artilleria", "caballeria": "su_caballeria"},
	"cn": {"infanteria": "cn_infanteria", "artilleria": "cn_artilleria", "tanque": "cn_tanque"},
	# Hojas de Gemini del 2026-12-19: soldados finlandeses de invierno, noruegos de gris con
	# la fortaleza de Oscarsborg (Drøbak), la cúpula del fuerte de Eben-Emael, el cañón finlandés,
	# los soldados belgas y el tanque ligero chino de Kunlun.
	"fi": {"infanteria": "fi_infanteria", "artilleria": "fi_artilleria"},
	"no": {"infanteria": "no_infanteria", "artilleria": "no_artilleria"},
	"be": {"infanteria": "be_infanteria", "artilleria": "be_artilleria"},
}
## Desde qué fecha existe lo que muestra una figura propia. En batallas anteriores la unidad usa
## el juego de fichas, como antes. El soldado soviético lleva el casco SSh-40 y el subfusil PPSh-41,
## el tanque es un T-34 y el cañón un ZiS-3: se ven desde la invasión alemana (Jaljin Gol y la
## guerra de Invierno siguen con las fichas de antes). El tanque japonés es un Tipo 97 Chi-Ha,
## que no estaba en Marco Polo (1937) ni en Taierzhuang (1938).
const FIGURAS_DESDE := {
	"su_infanteria": "1941-06-22",
	"su_tanque": "1941-06-22",
	"su_artilleria": "1941-06-22",
	"jp_tanque": "1939-01-01",
}
## Qué figura propia se usa antes de la fecha de FIGURAS_DESDE (hoja de Gemini del 2026-12-21):
## el soldado soviético de capote y fusil, con un casco redondo más viejo que el SSh-40, para
## Jaljin Gol y la guerra de Invierno.
const FIGURAS_ANTES := {"su_infanteria": "su_infanteria_1939"}
## La fecha de la batalla que se está jugando («1939-09-01»), para FIGURAS_DESDE. La pone batalla.gd.
static var fecha_batalla: String = ""
## Imágenes que en el arte miran a la izquierda (las demás miran a la derecha).
const MIRAN_A_LA_IZQUIERDA := ["de_blindado", "pl_tanqueta", "pl_infanteria", "pl_artilleria", "pl_caballeria"]

const SHADER := """
shader_type canvas_item;
uniform sampler2D mascara : filter_linear;
uniform vec4 tinte : source_color = vec4(1.0);
uniform float cuanto_tinte = 0.0;
uniform float destello = 0.0;
uniform float gris = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float m = texture(mascara, UV).r * cuanto_tinte;
	float luz = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, tinte.rgb * (0.35 + 1.1 * luz), m);
	float luz2 = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(luz2) * 0.7, gris);
	c.rgb = mix(c.rgb, vec3(1.0), destello);
	COLOR = c;
}
"""

static var _fuente: Font
static var _shader: Shader

## Datos del tipo (de data/unidades.json): nombre, ataque, defensa, vida, movimiento, alcance.
var tipo: Dictionary = {}
## Los valores sin mejoras (para la ficha con los números que subieron).
var base: Dictionary = {}
var bando: String = ""
var color: Color = Color.GRAY
var casilla := Vector2i.ZERO
var vida: int = 10:
	set(valor):
		vida = valor
		if _barra != null:
			_barra.queue_redraw()
## true cuando ya se movió en este turno.
var movida: bool = false
## true cuando ya atacó en este turno (atacar termina su turno).
var ataco: bool = false
## true si en la batalla debe quedarse quieta defendiendo (solo ataca).
var defiende: bool = false
## Cañones de un fuerte: disparan pero no se mueven (vale también para las tuyas).
var fija: bool = false
var elegida: bool = false:
	set(valor):
		elegida = valor
		queue_redraw()
## true si es tuya y en este turno todavía puede moverse o atacar: brilla con un aro dorado.
var lista: bool = false:
	set(valor):
		lista = valor
		set_process(lista)
		queue_redraw()
## true si es tuya y en este turno ya no puede hacer nada: se ve gris.
var agotada: bool = false:
	set(valor):
		agotada = valor
		if _material != null:
			_material.set_shader_parameter("gris", 0.75 if agotada else 0.0)
			_matizar_peana()

## El dibujo de la ficha (se mueve solo él al saltar o retroceder; la unidad queda en su casilla).
var _dibujo: Sprite2D
## La base hexagonal y la figura juntas: esto es lo que salta, retrocede o carga.
var _ficha: Node2D
var _peana: Node2D
var _color_cara := Color.GRAY
## La figura de la ficha (sin la base): la usa también el retrato de la ficha de datos.
var figura: Texture2D
var _material: ShaderMaterial
var _barra: Node2D
var _imagen: String = ""
## Variante de la figura pedida en la batalla (campo «figura»: «crucero», «destructor»...).
var clase: String = ""


func preparar(datos_tipo: Dictionary, id_bando: String, color_bando: Color, donde: Vector2i, _radio: float = 0.0) -> void:
	tipo = datos_tipo
	if base.is_empty():
		base = datos_tipo
	bando = id_bando
	color = color_bando
	casilla = donde
	vida = int(tipo.get("vida", 10))
	position = MapaHex.centro_vista(donde)
	z_index = MapaHex.Z_UNIDADES
	if _fuente == null:
		_fuente = Tema.fuente(Tema.FUENTE_TITULO, 800)
	_armar_dibujo()


## Qué imagen le toca: la variante pedida, la propia del país o la del juego de fichas.
static func imagen_de(id_bando: String, id_tipo: String, variante: String = "") -> String:
	if variante != "" and ResourceLoader.exists("res://assets/batalla/figura_%s_%s.png" % [id_bando, variante]):
		return "%s_%s" % [id_bando, variante]
	var propias: Dictionary = FIGURAS_PROPIAS.get(id_bando, {})
	if propias.has(id_tipo):
		var propia: String = propias[id_tipo]
		var desde: String = FIGURAS_DESDE.get(propia, "")
		if desde == "" or fecha_batalla == "" or fecha_batalla >= desde:
			return propia
		if FIGURAS_ANTES.has(propia):
			return FIGURAS_ANTES[propia]
	var juego: String = JUEGO_DE_FICHAS.get(id_bando, "pl")
	return IMAGEN[juego].get(id_tipo, IMAGEN[juego]["infanteria"])


func _armar_dibujo() -> void:
	var juego: String = JUEGO_DE_FICHAS.get(bando, "pl")
	_imagen = imagen_de(bando, str(tipo.get("id", "")), clase)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("mascara", load("res://assets/batalla/figura_%s_base.png" % _imagen))
	_material.set_shader_parameter("tinte", color)
	_material.set_shader_parameter("cuanto_tinte", 1.0 if bando in TENIDOS else 0.0)
	# La cara de la base: el color del juego de fichas o, si se tiñe, el del bando (con la
	# misma cuenta que hace el shader con lo que queda de base en la figura).
	_color_cara = COLOR_BASE[juego]
	if bando in TENIDOS:
		var luz := _color_cara.get_luminance()
		_color_cara = Color(color * (0.35 + 1.1 * luz), 1.0)
	_ficha = Node2D.new()
	add_child(_ficha)
	_peana = Node2D.new()
	_peana.draw.connect(_dibujar_peana)
	_ficha.add_child(_peana)
	figura = load("res://assets/batalla/figura_%s.png" % _imagen)
	_dibujo = Sprite2D.new()
	_dibujo.texture = figura
	_dibujo.centered = false
	_dibujo.scale = Vector2(ESCALA, ESCALA)
	_dibujo.material = _material
	_ficha.add_child(_dibujo)
	_mirar(true)
	_barra = Node2D.new()
	_barra.draw.connect(_dibujar_barra)
	add_child(_barra)


## Cambia la figura por una variante (campo «figura» de la unidad en la batalla).
func usar_figura(variante: String) -> void:
	clase = variante
	if _dibujo == null or variante == "":
		return
	_imagen = imagen_de(bando, str(tipo.get("id", "")), clase)
	figura = load("res://assets/batalla/figura_%s.png" % _imagen)
	_dibujo.texture = figura
	_material.set_shader_parameter("mascara", load("res://assets/batalla/figura_%s_base.png" % _imagen))
	_mirar(not _dibujo.flip_h or _imagen in MIRAN_A_LA_IZQUIERDA)


## Da vuelta el dibujo para que mire a la derecha (true) o a la izquierda (false).
func _mirar(a_la_derecha: bool) -> void:
	var izquierda_de_fabrica := _imagen in MIRAN_A_LA_IZQUIERDA
	_dibujo.flip_h = a_la_derecha == izquierda_de_fabrica
	var ancla := ANCLA
	if _dibujo.flip_h:
		ancla.x = _dibujo.texture.get_width() - ancla.x
	_dibujo.offset = -ancla


## Mira hacia un punto del mapa (si no está justo arriba o abajo).
func mirar_hacia(punto: Vector2) -> void:
	if absf(punto.x - position.x) > 4.0:
		_mirar(punto.x > position.x)


func puntos_de_movimiento() -> int:
	if fija:
		return 0
	return int(tipo.get("movimiento", 0))


## Avanza casilla por casilla, con un saltito en cada una. Se puede esperar con await.
func mover_por(camino: Array[Vector2i], _radio: float = 0.0) -> void:
	if camino.is_empty():
		return
	var tween := create_tween()
	for c in camino:
		var destino := MapaHex.centro_vista(c)
		tween.tween_callback(mirar_hacia.bind(destino))
		tween.tween_callback(_sonar_paso)
		tween.tween_property(self, "position", destino, SEGUNDOS_POR_CASILLA)
		tween.parallel().tween_method(_saltito, 0.0, 1.0, SEGUNDOS_POR_CASILLA)
	casilla = camino[-1]
	await tween.finished


## Pasos de soldados, cascos de caballo u orugas, según la unidad.
func _sonar_paso() -> void:
	if tipo.get("navega", false):
		return
	if tipo.get("id", "") in ["tanque", "artilleria"] or _imagen == "de_blindado":
		Sonido.efecto("orugas", -4.0)
	elif tipo.get("id", "") == "caballeria":
		Sonido.efecto("galope", -8.0)
	else:
		Sonido.efecto("pasos", -4.0)


func _saltito(p: float) -> void:
	_ficha.position.y = -10.0 * sin(p * PI) * (0.6 if tipo.get("id", "") in ["tanque", "artilleria"] else 0.2 if tipo.get("navega", false) else 1.0)


func vida_maxima() -> int:
	return int(tipo.get("vida", 10))


func valor(nombre: String) -> int:
	return int(tipo.get(nombre, 0))


# --- Ataques --------------------------------------------------------------------------

## Ataca hacia «hacia» (el centro del enemigo): cada arma se anima distinto.
## Se puede esperar con await: termina cuando el golpe llega (ahí se muestra el daño).
func embestir(hacia: Vector2) -> void:
	mirar_hacia(hacia)
	var frente := (hacia - position).normalized()
	var blanco := hacia + Vector2(0, -12)
	match tipo.get("id", ""):
		"tanque":
			await _disparo_tanque(frente, blanco)
		"artilleria", "barco":
			await _disparo_artilleria(frente, blanco)
		"caballeria":
			if _imagen == "de_blindado":
				await _disparo_tanque(frente, blanco)
			else:
				await _carga(hacia)
		_:
			await _fuego_infanteria(frente, blanco)


## Cañonazo: retroceso, fogonazo, proyectil recto y explosión.
func _disparo_tanque(frente: Vector2, blanco: Vector2) -> void:
	var boca := position + frente * 40.0 + Vector2(0, -16)
	_retroceso(frente, 7.0)
	Sonido.efecto("canon")
	Efectos.fogonazo(get_parent(), boca, 1.1)
	Efectos.humo(get_parent(), boca, 1, 0.6)
	await Efectos.proyectil(get_parent(), boca, blanco, 0.16)
	Sonido.efecto("explosion", -2.0)
	Efectos.explosion(get_parent(), blanco, false)


## Obús: retroceso fuerte, fogonazo con humo, tiro en curva alta y explosión grande.
func _disparo_artilleria(frente: Vector2, blanco: Vector2) -> void:
	var boca := position + frente * 42.0 + Vector2(0, -22)
	_retroceso(frente, 11.0)
	Sonido.efecto("obus")
	Efectos.fogonazo(get_parent(), boca, 1.5)
	Efectos.humo(get_parent(), boca, 3, 0.8)
	var distancia := boca.distance_to(blanco)
	get_tree().create_timer(0.12).timeout.connect(Sonido.efecto.bind("silbido", -6.0))
	await Efectos.proyectil(get_parent(), boca, blanco, 0.45, clampf(distancia * 0.45, 50.0, 160.0))
	Sonido.efecto("explosion_grande")
	Efectos.explosion(get_parent(), blanco, true)


## Fusiles: varios tiros seguidos, con trazadoras, y polvo donde pegan.
func _fuego_infanteria(frente: Vector2, blanco: Vector2) -> void:
	var costado := Vector2(-frente.y, frente.x)
	var bocas: Array[Vector2] = [frente * 26.0 + costado * 10.0, frente * 22.0 - costado * 14.0, frente * 30.0]
	for tanda in 2:
		for b in bocas:
			var boca := position + b + Vector2(0, -22)
			var desvio := Vector2(randf_range(-12, 12), randf_range(-6, 6))
			Sonido.efecto("fusil", -8.0, 0.12)
			Efectos.fogonazo(get_parent(), boca, 0.6)
			Efectos.trazadora(get_parent(), boca, blanco + desvio)
			await get_tree().create_timer(0.07).timeout
		await get_tree().create_timer(0.06).timeout
	Efectos.fogonazo(get_parent(), blanco, 0.6)
	Efectos.polvo(get_parent(), blanco + Vector2(0, 8), 3)


## Carga a caballo: galopa casi hasta el enemigo, brillo de las lanzas, polvo, y vuelve.
func _carga(hacia: Vector2) -> void:
	var inicio := _ficha.position
	var golpe := (hacia - position) * 0.7
	Efectos.polvo(get_parent(), position, 2)
	Sonido.efecto("galope")
	var ida := create_tween()
	ida.tween_property(_ficha, "position", inicio + golpe, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await ida.finished
	Sonido.efecto("sable")
	Efectos.destello(get_parent(), position + golpe + Vector2(0, -40))
	Efectos.polvo(get_parent(), hacia, 3)
	# La vuelta no se espera: el daño se ve mientras regresa.
	var vuelta := create_tween()
	vuelta.tween_property(_ficha, "position", inicio, 0.3).set_ease(Tween.EASE_OUT)


## El arma retrocede con el disparo y vuelve a su lugar.
func _retroceso(frente: Vector2, cuanto: float) -> void:
	var tween := create_tween()
	tween.tween_property(_ficha, "position", -frente * cuanto, 0.05).set_ease(Tween.EASE_OUT)
	tween.tween_property(_ficha, "position", Vector2.ZERO, 0.25).set_ease(Tween.EASE_IN_OUT)


## Recibe daño: destello blanco, tiembla y muestra el número flotando.
func recibir(dano: int) -> void:
	vida = maxi(0, vida - dano)
	var tween := create_tween()
	tween.tween_method(_destello, 0.85, 0.0, 0.3)
	var temblor := create_tween()
	for i in 4:
		temblor.tween_property(_ficha, "position", Vector2(7 if i % 2 == 0 else -7, 0), 0.04)
	temblor.tween_property(_ficha, "position", Vector2.ZERO, 0.04)
	if dano > 0:
		Sonido.efecto("impacto", -10.0)
		_numero_flotante("-%d" % dano, Color("#ff6b5a"))


func _destello(valor_destello: float) -> void:
	_material.set_shader_parameter("destello", valor_destello)
	_matizar_peana(valor_destello)


## La base acompaña a la figura: más clara en el destello y gris si está agotada o muere.
func _matizar_peana(valor_destello: float = 0.0, gris: float = -1.0) -> void:
	if _peana == null:
		return
	if gris < 0.0:
		gris = 0.75 if agotada else 0.0
	var tono := Color.WHITE.lerp(Color(0.62, 0.62, 0.62), gris)
	_peana.modulate = tono.lerp(Color(2.2, 2.2, 2.2), valor_destello)


func muerta() -> bool:
	return vida <= 0


## Humo y fuego, se hunde y se desvanece. Después se borra del mapa.
func morir() -> void:
	Sonido.efecto("destruida")
	Efectos.explosion(get_parent(), position + Vector2(0, -10), false)
	Efectos.humo(get_parent(), position + Vector2(0, -10), 4, 1.2)
	_material.set_shader_parameter("gris", 0.9)
	_matizar_peana(0.0, 0.9)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_delay(0.15)
	tween.tween_property(_ficha, "position:y", 14.0, 0.5).set_delay(0.15)
	tween.tween_property(self, "scale", Vector2(0.8, 0.8), 0.5).set_delay(0.15)
	await tween.finished
	queue_free()


## Un número que sube y se desvanece (lo pone en el padre para que no se mueva con la ficha).
func _numero_flotante(texto: String, tinta: Color) -> void:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_font_override("font", _fuente)
	etiqueta.add_theme_font_size_override("font_size", 40)
	etiqueta.add_theme_color_override("font_color", tinta)
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 8)
	etiqueta.position = position + Vector2(-20, -100)
	etiqueta.z_index = Efectos.Z_EFECTOS + 1
	get_parent().add_child(etiqueta)
	var tween := etiqueta.create_tween()
	tween.tween_property(etiqueta, "position:y", etiqueta.position.y - 60, 0.9)
	tween.parallel().tween_property(etiqueta, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tween.tween_callback(etiqueta.queue_free)


func _ready() -> void:
	set_process(lista)


## Mientras está «lista», se redibuja para que el aro dorado brille despacio.
func _process(_delta: float) -> void:
	queue_redraw()


## El borde que brilla alrededor de la base: dorado fijo si está elegida, dorado que late si está lista.
func _draw() -> void:
	if elegida:
		_borde_hex(RADIO_BASE + 7.0, Color(AMARILLO, 0.95), 6.0)
	elif lista:
		var latido := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / 1.5)
		_borde_hex(RADIO_BASE + 5.0 + 3.0 * latido, Color(AMARILLO, 0.35 + 0.55 * latido), 5.0)


## Las 6 esquinas de un hexágono aplastado como las casillas, centrado en la unidad.
static func _hexagono(radio: float, abajo: float = 0.0) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i)
		puntos.append(Vector2(cos(a) * radio, sin(a) * radio * MapaHex.APLASTADO + abajo))
	return puntos


func _borde_hex(radio: float, tinta: Color, grosor: float) -> void:
	var puntos := _hexagono(radio, ALTO_BASE * 0.5)
	puntos.append(puntos[0])
	draw_polyline(puntos, Color(0, 0, 0, tinta.a * 0.4), grosor + 3.0, true)
	draw_polyline(puntos, tinta, grosor, true)


## La base: un hexágono con costado, aro rojo y blanco, y la cara del color del bando
## (dibujada como las fichas de Gemini).
func _dibujar_peana() -> void:
	var afuera := _hexagono(RADIO_BASE)
	# Sombra en el suelo.
	_peana.draw_colored_polygon(_hexagono(RADIO_BASE + 2.0, ALTO_BASE + 3.0), Color(0, 0, 0, 0.28))
	# Costado: los tres lados de adelante, bajados.
	var costado := PackedVector2Array([afuera[0], afuera[1], afuera[2], afuera[3]])
	for i in [3, 2, 1, 0]:
		costado.append(afuera[i] + Vector2(0, ALTO_BASE))
	_peana.draw_colored_polygon(costado, _color_cara.darkened(0.45))
	_peana.draw_colored_polygon(PackedVector2Array([afuera[0], afuera[1], afuera[1] + Vector2(0, ALTO_BASE), afuera[0] + Vector2(0, ALTO_BASE)]), _color_cara.darkened(0.6))
	costado.append(costado[0])
	_peana.draw_polyline(costado, COLOR_CONTORNO, 2.0, true)
	# Cara de arriba: aro rojo, aro claro y la cara.
	_peana.draw_colored_polygon(afuera, COLOR_ARO)
	_peana.draw_colored_polygon(_hexagono(RADIO_BASE - 4.0), COLOR_ARO_CLARO)
	_peana.draw_colored_polygon(_hexagono(RADIO_BASE - 6.5), _color_cara)
	var borde := afuera.duplicate()
	borde.append(borde[0])
	_peana.draw_polyline(borde, COLOR_CONTORNO, 2.5, true)
	var cara := _hexagono(RADIO_BASE - 6.5)
	cara.append(cara[0])
	_peana.draw_polyline(cara, Color(COLOR_CONTORNO, 0.5), 1.2, true)


## Barra de vida abajo de la ficha.
func _dibujar_barra() -> void:
	var maximo := float(tipo.get("vida", 10))
	var barra := Rect2(-30, RADIO_BASE * 0.87 * MapaHex.APLASTADO + ALTO_BASE + 6.0, 60, 7)
	_barra.draw_rect(barra.grow(2.0), Color(0.08, 0.09, 0.1, 0.8))
	var verde := Color("#7bd36b") if vida / maximo > 0.5 else Color("#e5b83d")
	_barra.draw_rect(Rect2(barra.position, Vector2(barra.size.x * vida / maximo, barra.size.y)), verde)


## Aparece cayendo desde arriba con un rebote (para los refuerzos).
func aparecer() -> void:
	var destino := position
	position = destino - Vector2(0, 90)
	scale = Vector2(0.4, 0.4)
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position", destino, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	await tween.finished
