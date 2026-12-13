extends RefCounted
## Arma con formas simples (cajas, cilindros, cápsulas) el modelo 3D de cada tipo de unidad:
## tanque, infantería, artillería y caballería. Miden menos de una casilla (radio 1).
## El color del país va en el cuerpo; el de tu lado o el enemigo, en una base redonda.
## El modelo mira hacia +x; quien lo usa lo gira según el bando.

const COLOR_OSCURO := Color("#2b2f33")
const COLOR_CABALLO := Color("#7a5234")
const COLOR_PIEL := Color("#e0b48f")
const COLOR_MADERA := Color("#6b4a2f")


## «color_bando»: el del país (cuerpo). «color_lado»: el de tu lado o el enemigo (base),
## muy fuerte y sin sombras, para saber de un vistazo quién es quién, aun en un celular.
static func crear(tipo: String, color_bando: Color, color_lado: Color) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = tipo
	# Si el país tiene un color parecido al de la base (Polonia, roja, sobre rojo), el cuerpo
	# va más oscuro: si no, la figura se pierde contra su base.
	var parecido := Vector3(color_bando.r - color_lado.r, color_bando.g - color_lado.g,
		color_bando.b - color_lado.b).length() < 0.45
	var color_cuerpo := color_bando.darkened(0.4) if parecido else color_bando.lightened(0.1)
	var cuerpo := _material(color_cuerpo)
	var oscuro := _material(color_bando.darkened(0.6) if parecido else color_bando.darkened(0.45))
	# Base: un borde oscuro y encima un disco del color del lado.
	_pieza(raiz, _cilindro(0.54, 0.05, 16), _sin_luz(Color(0.08, 0.08, 0.1)), Vector3(0, 0.025, 0))
	_pieza(raiz, _cilindro(0.49, 0.07, 16), _sin_luz(color_lado), Vector3(0, 0.04, 0))
	match tipo:
		"tanque":
			_tanque(raiz, cuerpo, oscuro)
		"artilleria":
			_artilleria(raiz, cuerpo, oscuro)
		"caballeria":
			_caballeria(raiz, cuerpo, oscuro)
		_:
			_infanteria(raiz, cuerpo, oscuro)
	return raiz


static func _sin_luz(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _tanque(raiz: Node3D, cuerpo: Material, oscuro: Material) -> void:
	var orugas := _material(COLOR_OSCURO)
	for lado in [-1.0, 1.0]:
		_pieza(raiz, _caja(Vector3(0.74, 0.16, 0.13)), orugas, Vector3(0, 0.14, 0.2 * lado))
	_pieza(raiz, _caja(Vector3(0.66, 0.18, 0.36)), cuerpo, Vector3(0, 0.27, 0))
	_pieza(raiz, _caja(Vector3(0.3, 0.14, 0.26)), cuerpo, Vector3(-0.04, 0.43, 0))
	var canon := _pieza(raiz, _cilindro(0.035, 0.42, 6), oscuro, Vector3(0.3, 0.44, 0))
	canon.rotation = Vector3(0, 0, PI / 2)


static func _infanteria(raiz: Node3D, cuerpo: Material, oscuro: Material) -> void:
	var piel := _material(COLOR_PIEL)
	for lugar: Vector3 in [Vector3(0.12, 0, 0), Vector3(-0.12, 0, -0.18), Vector3(-0.12, 0, 0.18)]:
		_pieza(raiz, _capsula(0.075, 0.34), cuerpo, lugar + Vector3(0, 0.23, 0))
		_pieza(raiz, _esfera(0.065), piel, lugar + Vector3(0, 0.44, 0))
		# Casco
		_pieza(raiz, _cilindro(0.08, 0.04, 8), oscuro, lugar + Vector3(0, 0.49, 0))
		# Fusil, cruzado delante del cuerpo
		var fusil := _pieza(raiz, _caja(Vector3(0.03, 0.3, 0.03)), _material(COLOR_MADERA), lugar + Vector3(0.08, 0.28, 0.04))
		fusil.rotation = Vector3(0.5, 0, 0)


static func _artilleria(raiz: Node3D, cuerpo: Material, oscuro: Material) -> void:
	var madera := _material(COLOR_MADERA)
	for lado in [-1.0, 1.0]:
		var rueda := _pieza(raiz, _cilindro(0.16, 0.05, 10), madera, Vector3(-0.05, 0.19, 0.17 * lado))
		rueda.rotation = Vector3(PI / 2, 0, 0)
	_pieza(raiz, _caja(Vector3(0.22, 0.12, 0.26)), cuerpo, Vector3(-0.05, 0.25, 0))
	# Escudo delantero
	_pieza(raiz, _caja(Vector3(0.04, 0.22, 0.32)), cuerpo, Vector3(0.06, 0.33, 0))
	var canon := _pieza(raiz, _cilindro(0.045, 0.62, 8), oscuro, Vector3(0.15, 0.36, 0))
	canon.rotation = Vector3(0, 0, PI / 2 - 0.25)
	# Cola de arrastre, apoyada en el piso
	var cola := _pieza(raiz, _caja(Vector3(0.42, 0.05, 0.06)), oscuro, Vector3(-0.3, 0.14, 0))
	cola.rotation = Vector3(0, 0, 0.3)


static func _caballeria(raiz: Node3D, cuerpo: Material, oscuro: Material) -> void:
	var caballo := _material(COLOR_CABALLO)
	_pieza(raiz, _caja(Vector3(0.48, 0.18, 0.17)), caballo, Vector3(0, 0.36, 0))
	for x in [-0.17, 0.17]:
		for z in [-0.06, 0.06]:
			_pieza(raiz, _caja(Vector3(0.05, 0.28, 0.05)), caballo, Vector3(x, 0.17, z))
	var cuello := _pieza(raiz, _caja(Vector3(0.1, 0.24, 0.1)), caballo, Vector3(0.24, 0.5, 0))
	cuello.rotation = Vector3(0, 0, -0.5)
	_pieza(raiz, _caja(Vector3(0.18, 0.08, 0.09)), caballo, Vector3(0.33, 0.6, 0))
	# Jinete
	_pieza(raiz, _capsula(0.075, 0.3), cuerpo, Vector3(-0.02, 0.58, 0))
	_pieza(raiz, _esfera(0.065), _material(COLOR_PIEL), Vector3(-0.02, 0.77, 0))
	_pieza(raiz, _cilindro(0.08, 0.04, 8), oscuro, Vector3(-0.02, 0.82, 0))


# --- Piezas -------------------------------------------------------------------

static func _pieza(padre: Node3D, malla: Mesh, material: Material, lugar: Vector3) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.material_override = material
	nodo.position = lugar
	padre.add_child(nodo)
	return nodo


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


static func _caja(tamano: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = tamano
	return m


static func _cilindro(radio: float, altura: float, lados: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radio
	m.bottom_radius = radio
	m.height = altura
	m.radial_segments = lados
	m.rings = 1
	return m


static func _capsula(radio: float, altura: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radio
	m.height = altura
	m.radial_segments = 8
	m.rings = 2
	return m


static func _esfera(radio: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radio
	m.height = radio * 2.0
	m.radial_segments = 8
	m.rings = 4
	return m
