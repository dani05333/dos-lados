extends Node3D
## Dibuja en 3D el mapa de una batalla: un bloque de hexágono por casilla, como una maqueta.
## Encima pone árboles (bosque), casitas (ciudad) y charcos (pantano).
## Solo dibuja: no maneja toques. Las reglas siguen en scripts/reglas/.
## Para gastar poco, cada tipo de pieza se dibuja de una sola vez (MultiMesh).

const Hex = preload("res://scripts/reglas/hex.gd")

## Radio de una casilla (del centro a una esquina), en metros del mundo 3D.
const RADIO := 1.0
## Un poco de espacio entre casillas, para que se vean como fichas de tablero.
const HUECO := 0.04

## Aspecto de cada terreno: color del bloque y altura. Más bajo = agua.
const ASPECTO := {
	"llano":   {"color": Color("#8db35b"), "alto": 0.50},
	"bosque":  {"color": Color("#6f9a4a"), "alto": 0.50},
	"rio":     {"color": Color("#4f9bc9"), "alto": 0.22},
	"ciudad":  {"color": Color("#a9b27a"), "alto": 0.50},
	"pantano": {"color": Color("#7f9163"), "alto": 0.40},
	"lago":    {"color": Color("#3f86b8"), "alto": 0.18},
	"hielo":   {"color": Color("#d6e4ec"), "alto": 0.30},
}
const COLOR_COPA := Color("#3d6b38")
const COLOR_COPA_CLARA := Color("#4f8044")
const COLOR_TRONCO := Color("#6b4a2f")
const COLOR_PARED := Color("#efe3c6")
const COLOR_TECHO := Color("#3f7590")
const COLOR_CHARCO := Color("#5d8a8f")

var ancho: int = 0
var alto: int = 0
var filas: Array = []
## letra -> datos del terreno (data/terrenos.json).
var terrenos: Dictionary = {}
## La casilla que hay que tomar para ganar (la pone la batalla).
var objetivo := Vector2i(-1, -1)
var _desplazamiento := Vector2.ZERO


func cargar(batalla: Dictionary, tipos_de_terreno: Dictionary) -> void:
	ancho = int(batalla.get("ancho", 0))
	alto = int(batalla.get("alto", 0))
	filas = batalla.get("filas", [])
	terrenos = tipos_de_terreno
	# El mapa queda centrado en el origen.
	_desplazamiento = Hex.tamano_mapa(ancho, alto, RADIO) * 0.5
	for hijo in get_children():
		hijo.queue_free()
	_armar()


## Tamaño del mapa en el mundo (ancho en x, fondo en z).
func tamano() -> Vector2:
	return Hex.tamano_mapa(ancho, alto, RADIO)


func id_terreno(casilla: Vector2i) -> String:
	if casilla.y < 0 or casilla.y >= filas.size():
		return ""
	var fila: String = filas[casilla.y]
	if casilla.x < 0 or casilla.x >= fila.length():
		return ""
	return terrenos.get(fila[casilla.x], {}).get("id", "")


## Altura de la superficie de una casilla (donde se apoyan las unidades).
func altura(casilla: Vector2i) -> float:
	return float(ASPECTO.get(id_terreno(casilla), ASPECTO["llano"])["alto"])


func dentro(casilla: Vector2i) -> bool:
	return casilla.x >= 0 and casilla.y >= 0 and casilla.x < ancho and casilla.y < alto


## Datos del terreno de una casilla ({} si está fuera del mapa).
func terreno(casilla: Vector2i) -> Dictionary:
	if not dentro(casilla):
		return {}
	var fila: String = filas[casilla.y]
	return terrenos.get(fila[casilla.x], {})


## Cuánto cuesta entrar a cada casilla del mapa (0 = no se puede). Igual que en la 2D.
func costos() -> Dictionary:
	var resultado: Dictionary = {}
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			resultado[c] = int(terreno(c).get("movimiento", 0))
	return resultado


## Qué casilla hay bajo un punto del mundo (se mira solo x y z).
func casilla_en(punto: Vector3) -> Vector2i:
	return Hex.desde_punto(Vector2(punto.x, punto.z) + _desplazamiento, RADIO)


## Centro de una casilla sobre su superficie.
func centro_de(casilla: Vector2i) -> Vector3:
	var p := Hex.centro(casilla, RADIO) - _desplazamiento
	return Vector3(p.x, altura(casilla), p.y)


# --- Armado -------------------------------------------------------------------

func _armar() -> void:
	# Un bloque hexagonal por casilla. El cilindro de 6 lados de Godot tiene una punta
	# hacia +z; girado 30° queda con lados arriba y abajo, como los hexágonos del juego.
	var bloque := CylinderMesh.new()
	bloque.top_radius = RADIO - HUECO
	bloque.bottom_radius = RADIO - HUECO
	bloque.height = 1.0
	bloque.radial_segments = 6
	bloque.rings = 1
	var bloques: Array[Transform3D] = []
	var colores_bloques: Array[Color] = []
	var copas: Array[Transform3D] = []
	var colores_copas: Array[Color] = []
	var troncos: Array[Transform3D] = []
	var paredes: Array[Transform3D] = []
	var techos: Array[Transform3D] = []
	var charcos: Array[Transform3D] = []
	var azar := RandomNumberGenerator.new()
	azar.seed = 1939  # siempre el mismo dibujo para el mismo mapa
	for y in alto:
		for x in ancho:
			var casilla := Vector2i(x, y)
			var id := id_terreno(casilla)
			if id.is_empty():
				continue
			var aspecto: Dictionary = ASPECTO.get(id, ASPECTO["llano"])
			var h: float = aspecto["alto"]
			var c := centro_de(casilla)
			var base := Transform3D(Basis(Vector3.UP, PI / 6.0).scaled(Vector3(1, h, 1)),
				Vector3(c.x, h * 0.5, c.z))
			bloques.append(base)
			# Un damero muy suave, como en un tablero.
			var color: Color = aspecto["color"]
			color = color.lightened(0.05) if (x + y) % 2 == 0 else color.darkened(0.03)
			colores_bloques.append(color.lightened(azar.randf_range(-0.02, 0.03)))
			match id:
				"bosque":
					for i in 3:
						var p := c + _atras(azar, i, 3, 0.58)
						var escala := azar.randf_range(0.8, 1.15)
						troncos.append(Transform3D(Basis().scaled(Vector3.ONE * escala), p + Vector3(0, 0.1 * escala, 0)))
						copas.append(Transform3D(Basis().scaled(Vector3.ONE * escala), p + Vector3(0, 0.55 * escala, 0)))
						colores_copas.append(COLOR_COPA if azar.randf() < 0.6 else COLOR_COPA_CLARA)
				"ciudad":
					for i in 3:
						var p := c + _atras(azar, i, 3, 0.56)
						var giro := Basis(Vector3.UP, azar.randi_range(0, 5) * PI / 3.0)
						paredes.append(Transform3D(giro, p + Vector3(0, 0.13, 0)))
						techos.append(Transform3D(giro, p + Vector3(0, 0.36, 0)))
				"pantano":
					for i in 2:
						var p := c + _cerca(azar, i, 2, 0.4)
						var s := azar.randf_range(0.7, 1.1)
						charcos.append(Transform3D(Basis().scaled(Vector3(s, 1, s * 0.8)), p + Vector3(0, 0.01, 0)))
	_multimalla(bloque, bloques, colores_bloques)
	_multimalla(_cono(0.3, 0.8), copas, colores_copas)
	_multimalla(_cilindro(0.05, 0.22, 5), troncos, [], COLOR_TRONCO)
	var pared := BoxMesh.new()
	pared.size = Vector3(0.3, 0.24, 0.26)
	_multimalla(pared, paredes, [], COLOR_PARED)
	var techo := PrismMesh.new()
	techo.size = Vector3(0.38, 0.18, 0.3)
	_multimalla(techo, techos, [], COLOR_TECHO)
	_multimalla(_cilindro(0.22, 0.02, 8), charcos, [], COLOR_CHARCO)


## Un punto dentro de la casilla, repartido en círculo para que las piezas no se pisen.
func _cerca(azar: RandomNumberGenerator, i: int, total: int, distancia: float) -> Vector3:
	var angulo := TAU * float(i) / float(total) + azar.randf_range(-0.4, 0.4)
	var d := distancia * azar.randf_range(0.6, 1.0)
	return Vector3(cos(angulo) * d, 0, sin(angulo) * d)


func _cono(radio: float, altura_cono: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radio
	m.height = altura_cono
	m.radial_segments = 7  # pocos lados: estilo de formas simples
	m.rings = 1
	return m


func _cilindro(radio: float, altura_cil: float, lados: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radio
	m.bottom_radius = radio
	m.height = altura_cil
	m.radial_segments = lados
	m.rings = 1
	return m


## Dibuja muchas copias de una pieza de una vez. Si trae «colores», uno por copia;
## si no, todas del color «color».
func _multimalla(malla: PrimitiveMesh, lugares: Array[Transform3D], colores: Array[Color],
		color: Color = Color.WHITE) -> void:
	if lugares.is_empty():
		return
	var material := StandardMaterial3D.new()
	material.roughness = 1.0
	if colores.is_empty():
		material.albedo_color = color
	else:
		material.vertex_color_use_as_albedo = true
		# Los colores de cada copia vienen escritos como en la pantalla (sRGB).
		material.vertex_color_is_srgb = true
	malla.material = material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colores.is_empty()
	mm.mesh = malla
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
		if mm.use_colors:
			mm.set_instance_color(i, colores[i])
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	add_child(nodo)


## Un punto en la mitad de atrás de la casilla (la más lejos de la cámara), cerca del borde:
## así los árboles y las casas quedan detrás de la unidad que esté ahí y no la tapan.
func _atras(azar: RandomNumberGenerator, i: int, total: int, distancia: float) -> Vector3:
	# Ángulos entre 180° y 360°: hacia -z, que es el fondo visto desde la cámara.
	var angulo := PI + PI * (float(i) + 0.5) / float(total) + azar.randf_range(-0.25, 0.25)
	var d := distancia * azar.randf_range(0.9, 1.1)
	return Vector3(cos(angulo) * d, 0, sin(angulo) * d)
