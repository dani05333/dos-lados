extends Node3D
## Una unidad en la batalla 3D: su modelo, su barrita de vida y sus animaciones
## (caminar, embestir, recibir daño, morir, aparecer). Tiene las mismas propiedades y
## funciones que la unidad 2D (batalla/unidad.gd), porque la batalla común usa las dos.

const Modelos3D = preload("res://scripts/batalla3d/modelos_3d.gd")
const Tema = preload("res://scripts/tema.gd")

const Camara3D = preload("res://scripts/batalla3d/camara_3d.gd")
const Efectos3D = preload("res://scripts/batalla3d/efectos_3d.gd")

const COLOR_DANO := Color("#ff5a4a")
const ANCHO_BARRA := 0.95
## Las unidades se ven más grandes que «de verdad», para leerse bien en un celular.
const ESCALA := 1.25

const COLOR_LISTA := Color("#ffd34d")

## Datos del tipo (data/unidades.json), con mejoras si las hay.
var tipo: Dictionary = {}
## El tipo sin mejoras.
var base: Dictionary = {}
var bando: String = ""
var casilla := Vector2i.ZERO
var vida: int = 0
## true: no sale a buscar al jugador, se queda en su casilla.
var defiende: bool = false
var movida: bool = false
var ataco: bool = false
## El mapa 3D, para saber dónde queda cada casilla al caminar.
var mapa: Node3D
## La elige el jugador (las marcas del mapa ya lo muestran: aquí no se dibuja nada).
var elegida: bool = false
## Tuya y todavía puede hacer algo: un aro dorado que late a sus pies.
var lista: bool = false:
	set(valor):
		lista = valor
		if _aro != null:
			_aro.visible = valor
## Tuya y ya no puede hacer nada en este turno: gris.
var agotada: bool = false:
	set(valor):
		agotada = valor
		apagar(valor)

var _aro: MeshInstance3D
## Azul si es tuya, rojo si es enemiga: base y barrita de vida.
var _color_lado := Color.WHITE

var _modelo: Node3D
var _barra: MeshInstance3D
var _materiales: Array[StandardMaterial3D] = []
var _colores: Array[Color] = []


## «color»: el del país. «color_lado»: azul si es tuya, rojo si es enemiga.
## «mira_al_este»: los del jugador miran hacia +x; los enemigos, al revés.
func preparar(datos_tipo: Dictionary, bando_unidad: String, color: Color, color_lado: Color,
		mira_al_este: bool) -> void:
	tipo = datos_tipo
	if base.is_empty():
		base = datos_tipo
	bando = bando_unidad
	vida = vida_maxima()
	_color_lado = color_lado
	_modelo = Modelos3D.crear(tipo.get("id", ""), color, color_lado)
	_modelo.scale = Vector3.ONE * ESCALA
	_modelo.rotation.y = 0.0 if mira_al_este else PI
	add_child(_modelo)
	# Guarda los colores originales para poder oscurecer la unidad cuando ya actuó.
	for pieza in _modelo.get_children():
		var m := (pieza as MeshInstance3D).material_override as StandardMaterial3D
		if m != null and not m in _materiales:
			_materiales.append(m)
			_colores.append(m.albedo_color)
	_armar_barra()
	_armar_aro()


func vida_maxima() -> int:
	return int(tipo.get("vida", 10))


func valor(nombre: String) -> int:
	return int(tipo.get(nombre, 0))


func puntos_de_movimiento() -> int:
	return int(tipo.get("movimiento", 0))


func muerta() -> bool:
	return vida <= 0


## Gris cuando ya no puede hacer nada en este turno.
func apagar(apagada: bool) -> void:
	for i in _materiales.size():
		_materiales[i].albedo_color = _colores[i].darkened(0.5) if apagada else _colores[i]


## Barrita de vida flotando sobre la unidad, de frente a la cámara.
## Es plana y se inclina igual que la cámara: así se ve derecha.
func _armar_barra() -> void:
	var fondo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(ANCHO_BARRA + 0.08, 0.2, 0.01)
	fondo.mesh = caja
	fondo.material_override = _sin_luz(Color(0.05, 0.05, 0.06, 0.9))
	fondo.position = Vector3(0, 1.3, 0)
	fondo.rotation.x = -deg_to_rad(Camara3D.INCLINACION)  # de frente a la cámara
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fondo)
	_barra = MeshInstance3D.new()
	var relleno := BoxMesh.new()
	relleno.size = Vector3(ANCHO_BARRA, 0.13, 0.012)
	_barra.mesh = relleno
	_barra.material_override = _sin_luz(_color_lado)
	_barra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barra.position = Vector3(0, 0, 0.004)
	fondo.add_child(_barra)
	_actualizar_barra()


func _sin_luz(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _actualizar_barra() -> void:
	var parte := clampf(float(vida) / float(vida_maxima()), 0.0, 1.0)
	_barra.scale.x = maxf(parte, 0.001)
	# Achicada desde la izquierda: el borde izquierdo queda fijo.
	_barra.position.x = -ANCHO_BARRA * (1.0 - parte) * 0.5
	# Del color del lado; con poca vida, más oscura.
	var color := _color_lado if parte > 0.35 else _color_lado.darkened(0.45)
	(_barra.material_override as StandardMaterial3D).albedo_color = color


## Camina casilla por casilla, con un saltito en cada una. Igual que en la 2D:
## «camino» son las casillas (sin la de partida) y al final queda en la última.
## «_radio» no se usa aquí (en la 2D es el tamaño de las casillas). Se puede esperar con await.
func mover_por(camino: Array[Vector2i], _radio: float = 0.0) -> void:
	if camino.is_empty():
		return
	casilla = camino[-1]
	for c in camino:
		var p: Vector3 = mapa.centro_de(c)
		var giro := Vector2(p.x - position.x, p.z - position.z)
		if giro.length() > 0.01:
			_modelo.rotation.y = -giro.angle()
		var tween := create_tween()
		tween.tween_property(self, "position", p, 0.16)
		var salto := create_tween()
		salto.tween_property(_modelo, "position:y", 0.12, 0.08).set_ease(Tween.EASE_OUT)
		salto.tween_property(_modelo, "position:y", 0.0, 0.08).set_ease(Tween.EASE_IN)
		await tween.finished


## Cae desde arriba al llegar como refuerzo.
func aparecer() -> void:
	var destino := position
	position = destino + Vector3(0, 2.5, 0)
	scale = Vector3(0.4, 0.4, 0.4)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position", destino, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3.ONE, 0.3)


## Aro dorado a los pies: se ve cuando la unidad está lista para actuar.
func _armar_aro() -> void:
	_aro = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.7
	toro.outer_radius = 0.8
	toro.rings = 24
	toro.ring_segments = 4
	_aro.mesh = toro
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR_LISTA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aro.material_override = m
	_aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aro.scale = Vector3(1, 0.3, 1)
	_aro.position = Vector3(0, 0.05, 0)
	_aro.visible = lista
	add_child(_aro)


## El aro late suavemente, como el brillo de las unidades listas en la 2D.
func _process(_delta: float) -> void:
	if _aro != null and _aro.visible:
		var latido := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / 1.5)
		var s := 1.0 + 0.08 * latido
		_aro.scale = Vector3(s, 0.3, s)


## Ataca a quien está en «hacia», con la animación de su arma (la batalla común la llama
## «embestir», como en la 2D). Termina en el momento del impacto: ahí la batalla aplica el daño.
## Se puede esperar con await.
func embestir(hacia: Vector3) -> void:
	var giro := Vector2(hacia.x - position.x, hacia.z - position.z)
	if giro.length() > 0.01:
		_modelo.rotation.y = -giro.angle()
	var frente := Vector3(giro.normalized().x, 0, giro.normalized().y)
	var blanco := hacia + Vector3(0, 0.45, 0)
	match tipo.get("id", ""):
		"tanque":
			await _disparo_tanque(frente, blanco)
		"artilleria":
			await _disparo_artilleria(frente, blanco)
		"caballeria":
			await _carga(frente, hacia)
		_:
			await _fuego_infanteria(frente, blanco)


## Cañonazo: retroceso, fogonazo, proyectil recto y explosión.
func _disparo_tanque(frente: Vector3, blanco: Vector3) -> void:
	var boca := position + frente * 0.64 + Vector3(0, 0.55, 0)
	_retroceso(frente, 0.1)
	Efectos3D.fogonazo(get_parent(), boca, 1.0)
	Efectos3D.humo(get_parent(), boca, 1, 0.6)
	await Efectos3D.proyectil(get_parent(), boca, blanco, 0.18, 0.15)
	Efectos3D.explosion(get_parent(), blanco - Vector3(0, 0.3, 0), false)


## Obús: retroceso fuerte, fogonazo con humo, tiro en curva alta y explosión grande.
func _disparo_artilleria(frente: Vector3, blanco: Vector3) -> void:
	var boca := position + frente * 0.56 + Vector3(0, 0.55, 0)
	_retroceso(frente, 0.18)
	Efectos3D.fogonazo(get_parent(), boca, 1.5)
	Efectos3D.humo(get_parent(), boca, 3, 0.9)
	await Efectos3D.proyectil(get_parent(), boca, blanco, 0.6, 2.5, 0.08)
	Efectos3D.explosion(get_parent(), blanco - Vector3(0, 0.3, 0), true)


## Fusiles: cada soldado dispara dos veces; trazadoras y chispas en el blanco.
func _fuego_infanteria(frente: Vector3, blanco: Vector3) -> void:
	var costado := Vector3(-frente.z, 0, frente.x)
	var soldados: Array[Vector3] = [frente * 0.15, -frente * 0.15 + costado * 0.22, -frente * 0.15 - costado * 0.22]
	for tanda in 2:
		for i in soldados.size():
			var boca := position + soldados[i] * ESCALA + frente * 0.2 + Vector3(0, 0.42, 0)
			var desvio := Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.1), randf_range(-0.2, 0.2))
			Efectos3D.fogonazo(get_parent(), boca, 0.7)
			Efectos3D.trazadora(get_parent(), boca, blanco + desvio)
			await get_tree().create_timer(0.09).timeout
		await get_tree().create_timer(0.08).timeout
	await get_tree().create_timer(0.08).timeout
	Efectos3D.fogonazo(get_parent(), blanco, 0.6)
	Efectos3D.polvo(get_parent(), blanco - Vector3(0, 0.4, 0), 3)


## Carga a caballo: galopa hasta el enemigo, destello del sable, polvo, y vuelve.
func _carga(frente: Vector3, hacia: Vector3) -> void:
	var inicio := _modelo.position
	var distancia := Vector2(hacia.x - position.x, hacia.z - position.z).length()
	var golpe := inicio + frente * maxf(0.0, distancia - 0.7)
	Efectos3D.polvo(get_parent(), position, 2)
	var ida := create_tween()
	ida.tween_property(_modelo, "position", golpe, 0.22).set_ease(Tween.EASE_IN)
	await ida.finished
	Efectos3D.destello(get_parent(), position + golpe + Vector3(0, 0.7, 0))
	Efectos3D.polvo(get_parent(), hacia, 3)
	# La vuelta no se espera: el daño se ve mientras regresa.
	var vuelta := create_tween()
	vuelta.tween_property(_modelo, "position", inicio, 0.3).set_ease(Tween.EASE_OUT)


## El arma retrocede con el disparo y vuelve a su lugar.
func _retroceso(frente: Vector3, cuanto: float) -> void:
	var inicio := _modelo.position
	var tween := create_tween()
	tween.tween_property(_modelo, "position", inicio - frente * cuanto, 0.05).set_ease(Tween.EASE_OUT)
	tween.tween_property(_modelo, "position", inicio, 0.25).set_ease(Tween.EASE_IN_OUT)


## Pierde vida y muestra el número de daño subiendo.
func recibir(dano: int) -> void:
	vida = maxi(0, vida - dano)
	_actualizar_barra()
	var numero := Label3D.new()
	numero.text = "-%d" % dano
	numero.font = Tema.fuente_nitida(Tema.FUENTE_TITULO, 800)
	numero.font_size = 64
	numero.pixel_size = 0.012
	numero.modulate = COLOR_DANO
	numero.outline_size = 16
	numero.outline_modulate = Color(0, 0, 0, 0.9)
	numero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	numero.no_depth_test = true
	numero.render_priority = 2
	numero.position = Vector3(0, 1.3, 0)
	add_child(numero)
	var tween := numero.create_tween()
	tween.set_parallel(true)
	tween.tween_property(numero, "position:y", 2.0, 0.9)
	tween.tween_property(numero, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tween.tween_property(numero, "outline_modulate:a", 0.0, 0.9).set_delay(0.4)
	tween.chain().tween_callback(numero.queue_free)
	# Un sacudón del modelo.
	var sacudon := create_tween()
	for i in 3:
		sacudon.tween_property(_modelo, "position:x", 0.06, 0.04)
		sacudon.tween_property(_modelo, "position:x", -0.06, 0.04)
	sacudon.tween_property(_modelo, "position:x", 0.0, 0.04)


## Se achica y se hunde, y después se borra. Se puede esperar con await.
func morir() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.4).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position:y", position.y - 0.3, 0.4)
	await tween.finished
	queue_free()
