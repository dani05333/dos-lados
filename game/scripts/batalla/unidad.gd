extends Node2D
## Una unidad en el mapa: una tarjeta con ataque (izquierda), defensa (derecha),
## el dibujo de su tipo (tanque, soldado, cañón, jinete; ver siluetas.gd) y una barra de vida.

const Tema = preload("res://scripts/tema.gd")
const Hex = preload("res://scripts/reglas/hex.gd")
const Siluetas = preload("res://scripts/batalla/siluetas.gd")

const TAMANO := Vector2(90, 84)
const SEGUNDOS_POR_CASILLA := 0.14
const AMARILLO := Color("#ffd34d")

static var _fuente: Font

## Datos del tipo (de data/unidades.json): nombre, ataque, defensa, vida, movimiento, alcance.
var tipo: Dictionary = {}
## Los valores sin mejoras (para dibujar en dorado los números que subieron).
var base: Dictionary = {}
var bando: String = ""
var color: Color = Color.GRAY
var casilla := Vector2i.ZERO
var vida: int = 10:
	set(valor):
		vida = valor
		queue_redraw()
## true cuando ya se movió en este turno.
var movida: bool = false:
	set(valor):
		movida = valor
		queue_redraw()
## true cuando ya atacó en este turno (atacar termina su turno).
var ataco: bool = false:
	set(valor):
		ataco = valor
		queue_redraw()
## true si en la batalla debe quedarse quieta defendiendo (solo ataca).
var defiende: bool = false
var elegida: bool = false:
	set(valor):
		elegida = valor
		queue_redraw()
## true si es tuya y en este turno todavía puede moverse o atacar: brilla con un borde dorado.
var lista: bool = false:
	set(valor):
		lista = valor
		set_process(lista)
		queue_redraw()
## true si es tuya y en este turno ya no puede hacer nada: se ve gris.
var agotada: bool = false:
	set(valor):
		agotada = valor
		queue_redraw()


func preparar(datos_tipo: Dictionary, id_bando: String, color_bando: Color, donde: Vector2i, radio: float) -> void:
	tipo = datos_tipo
	if base.is_empty():
		base = datos_tipo
	bando = id_bando
	color = color_bando
	casilla = donde
	vida = int(tipo.get("vida", 10))
	position = Hex.centro(donde, radio)
	if _fuente == null:
		_fuente = Tema.fuente(Tema.FUENTE_TITULO, 800)


func puntos_de_movimiento() -> int:
	return int(tipo.get("movimiento", 0))


## Camina casilla por casilla. Se puede esperar con «await unidad.mover_por(...)».
func mover_por(camino: Array[Vector2i], radio: float) -> void:
	if camino.is_empty():
		return
	var tween := create_tween()
	for c in camino:
		tween.tween_property(self, "position", Hex.centro(c, radio), SEGUNDOS_POR_CASILLA)
	casilla = camino[-1]
	await tween.finished


func vida_maxima() -> int:
	return int(tipo.get("vida", 10))


func valor(nombre: String) -> int:
	return int(tipo.get(nombre, 0))


## Se lanza un poco hacia «hacia» y vuelve. Se puede esperar con await.
func embestir(hacia: Vector2) -> void:
	var inicio := position
	var tween := create_tween()
	tween.tween_property(self, "position", inicio.lerp(hacia, 0.35), 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", inicio, 0.18).set_ease(Tween.EASE_IN)
	await tween.finished


## Recibe daño: tiembla y muestra el número flotando.
func recibir(dano: int) -> void:
	vida = maxi(0, vida - dano)
	var inicio := position
	var tween := create_tween()
	for i in 4:
		tween.tween_property(self, "position", inicio + Vector2(8 if i % 2 == 0 else -8, 0), 0.04)
	tween.tween_property(self, "position", inicio, 0.04)
	_numero_flotante("-%d" % dano, Color("#ff6b5a"))


func muerta() -> bool:
	return vida <= 0


## Se desvanece y se borra del mapa.
func morir() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.45)
	tween.parallel().tween_property(self, "scale", Vector2(0.6, 0.6), 0.45)
	await tween.finished
	queue_free()


## Un número que sube y se desvanece (lo pone en el padre para que no se mueva con la tarjeta).
func _numero_flotante(texto: String, tinta: Color) -> void:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_font_override("font", _fuente)
	etiqueta.add_theme_font_size_override("font_size", 40)
	etiqueta.add_theme_color_override("font_color", tinta)
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 8)
	etiqueta.position = position + Vector2(-20, -TAMANO.y)
	get_parent().add_child(etiqueta)
	var tween := etiqueta.create_tween()
	tween.tween_property(etiqueta, "position:y", etiqueta.position.y - 60, 0.9)
	tween.parallel().tween_property(etiqueta, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tween.tween_callback(etiqueta.queue_free)


func _ready() -> void:
	set_process(lista)


## Mientras está «lista», se redibuja para que el borde dorado brille despacio.
func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var caja := Rect2(-TAMANO / 2.0, TAMANO)
	# Gris si ya no puede hacer nada en este turno.
	var fondo := color.lerp(Color("#55585c"), 0.7).darkened(0.25) if agotada else color
	draw_rect(Rect2(caja.position + Vector2(3, 4), caja.size), Color(0, 0, 0, 0.3))  # sombra
	draw_rect(caja, fondo)
	if lista and not elegida:
		# Un halo dorado que late (más fuerte y más débil, una vez por segundo y medio).
		var latido := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / 1.5)
		draw_rect(caja.grow(5.0), Color(AMARILLO, 0.4 + 0.6 * latido), false, 7.0)
	draw_rect(caja, AMARILLO if elegida else fondo.darkened(0.4), false, 5.0 if elegida else 2.0)

	# Números arriba: ataque a la izquierda, defensa a la derecha.
	var blanco := Color(1, 1, 1, 0.5 if agotada else 1.0)
	var arriba := caja.position.y + 28
	draw_string(_fuente, Vector2(caja.position.x + 8, arriba), str(int(tipo.get("ataque", 0))),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 26, _tinta("ataque", blanco))
	draw_string(_fuente, Vector2(caja.position.x, arriba), str(int(tipo.get("defensa", 0))),
		HORIZONTAL_ALIGNMENT_RIGHT, TAMANO.x - 8, 26, _tinta("defensa", blanco))

	Siluetas.dibujar(self, str(tipo.get("id", "")), Vector2(0, 9), 1.05, blanco, fondo)

	# Barra de vida abajo.
	var maximo := float(tipo.get("vida", 10))
	var barra := Rect2(caja.position.x + 8, caja.end.y - 11, TAMANO.x - 16, 6)
	draw_rect(barra, Color(0, 0, 0, 0.45))
	var verde := Color("#7bd36b") if vida / maximo > 0.5 else Color("#e5b83d")
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * vida / maximo, barra.size.y)), verde)


## Dorado si ese valor subió con una mejora; si no, el color normal.
func _tinta(campo: String, normal: Color) -> Color:
	if int(tipo.get(campo, 0)) > int(base.get(campo, 0)):
		return Color(AMARILLO, normal.a)
	return normal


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
