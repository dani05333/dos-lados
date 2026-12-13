extends RefCounted
## Arma el tema visual (Theme) de un país con los colores de data/paises.json
## y las fuentes de assets/fuentes/. Ver docs/estilo-visual.md.
##
## Uso:  theme = Tema.crear(Contenido.pais("de").get("colores", {}))
## Tipos de texto extra (theme_type_variation):
##   Label:  "Titulo", "Lugar", "TextoSuave", "Maquina"
##   Button: "BotonSecundario"

const FUENTE_TITULO := "res://assets/fuentes/BigShouldersDisplay.ttf"
const FUENTE_TEXTO := "res://assets/fuentes/SourceSerif4.ttf"
const FUENTE_MAQUINA := "res://assets/fuentes/CourierPrime-Regular.ttf"

## Colores comunes a los dos países.
const BARRA := Color("#15161a")
const PELIGRO := Color("#e5533d")
const TEXTO := Color("#ffffff")

## Colores para pantallas sin país (la de inicio).
const NEUTRO: Dictionary = {
	"fondo": "#15161a", "fondo2": "#26282c", "acento": "#f2c230",
	"sobre_acento": "#1c1400", "suave": "#c3c6cc",
}

const TAMANO_TEXTO := 30
const TAMANO_TITULO := 64
const TAMANO_BOTON := 32
const TAMANO_LUGAR := 26


static func crear(colores: Dictionary) -> Theme:
	var fondo := _color(colores, "fondo")
	var fondo2 := _color(colores, "fondo2")
	var acento := _color(colores, "acento")
	var sobre_acento := _color(colores, "sobre_acento")
	var suave := _color(colores, "suave")

	var t := Theme.new()
	t.default_font = fuente(FUENTE_TEXTO, 400)
	t.default_font_size = TAMANO_TEXTO

	# Textos
	t.set_color("font_color", "Label", TEXTO)
	t.set_constant("line_spacing", "Label", 6)

	t.set_type_variation("Titulo", "Label")
	t.set_font("font", "Titulo", fuente(FUENTE_TITULO, 800))
	t.set_font_size("font_size", "Titulo", TAMANO_TITULO)
	t.set_color("font_color", "Titulo", TEXTO)
	t.set_constant("line_spacing", "Titulo", 0)

	t.set_type_variation("Lugar", "Label")
	t.set_font("font", "Lugar", fuente(FUENTE_TEXTO, 600))
	t.set_font_size("font_size", "Lugar", TAMANO_LUGAR)
	t.set_color("font_color", "Lugar", acento)

	t.set_type_variation("TextoSuave", "Label")
	t.set_color("font_color", "TextoSuave", suave)

	t.set_type_variation("Maquina", "Label")
	t.set_font("font", "Maquina", fuente(FUENTE_MAQUINA, 400))

	# Fondos: Panel es el fondo de pantalla, PanelContainer una tarjeta.
	t.set_stylebox("panel", "Panel", _caja(fondo, 0))
	t.set_stylebox("panel", "PanelContainer", _caja(fondo2, 6, 28))

	# Botón principal: lleno con el color de acento.
	_estilo_boton(t, "Button", acento, sobre_acento, fondo2, suave)
	# Botón secundario: color de fondo con borde de acento.
	t.set_type_variation("BotonSecundario", "Button")
	_estilo_boton(t, "BotonSecundario", fondo2, TEXTO, fondo2, suave, acento)

	return t


## Una fuente con el grosor pedido (400 normal, 600 seminegrita, 800 extranegrita).
## Igual que «fuente», pero para textos 3D (Label3D): se dibuja con «campo de distancia»
## (MSDF), así queda nítida a cualquier tamaño en vez de verse borrosa al achicarse.
## Es una copia aparte del archivo de fuente: no cambia cómo se ven los textos 2D.
static func fuente_nitida(ruta: String, grosor: int) -> FontVariation:
	if not _fuentes_nitidas.has(ruta):
		# Copia de la fuente ya importada (sirve también en el celular, donde no está el .ttf suelto).
		var archivo := (load(ruta) as FontFile).duplicate() as FontFile
		archivo.multichannel_signed_distance_field = true
		archivo.msdf_pixel_range = 16  # deja lugar para el borde oscuro de los nombres
		_fuentes_nitidas[ruta] = archivo
	var variacion := FontVariation.new()
	variacion.base_font = _fuentes_nitidas[ruta]
	var servidor := TextServerManager.get_primary_interface()
	variacion.variation_opentype = {servidor.name_to_tag("wght"): grosor}
	return variacion


static var _fuentes_nitidas: Dictionary = {}


static func fuente(ruta: String, grosor: int) -> FontVariation:
	var variacion := FontVariation.new()
	variacion.base_font = load(ruta) as Font
	var servidor := TextServerManager.get_primary_interface()
	variacion.variation_opentype = {servidor.name_to_tag("wght"): grosor}
	return variacion


static func _estilo_boton(t: Theme, tipo: String, relleno: Color, letra: Color,
		relleno_apagado: Color, letra_apagada: Color, borde: Color = Color.TRANSPARENT) -> void:
	t.set_font("font", tipo, fuente(FUENTE_TEXTO, 600))
	t.set_font_size("font_size", tipo, TAMANO_BOTON)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(estado, tipo, letra)
	t.set_color("font_disabled_color", tipo, letra_apagada)

	t.set_stylebox("normal", tipo, _caja_boton(relleno, borde))
	t.set_stylebox("hover", tipo, _caja_boton(relleno.lightened(0.12), borde))
	t.set_stylebox("pressed", tipo, _caja_boton(relleno.darkened(0.15), borde))
	t.set_stylebox("hover_pressed", tipo, _caja_boton(relleno.darkened(0.15), borde))
	t.set_stylebox("disabled", tipo, _caja_boton(relleno_apagado, Color.TRANSPARENT))
	# Marco visible al usar teclado o control, para saber qué botón está elegido.
	var foco := StyleBoxFlat.new()
	foco.draw_center = false
	foco.set_border_width_all(4)
	foco.border_color = letra if borde == Color.TRANSPARENT else borde
	foco.set_corner_radius_all(6)
	t.set_stylebox("focus", tipo, foco)


## Caja de botón: el margen de arriba y abajo hace que mida al menos 88 px de alto.
static func _caja_boton(relleno: Color, borde: Color) -> StyleBoxFlat:
	var caja := _caja(relleno, 6)
	caja.content_margin_left = 32
	caja.content_margin_right = 32
	caja.content_margin_top = 24
	caja.content_margin_bottom = 24
	if borde != Color.TRANSPARENT:
		caja.border_width_left = 10
		caja.border_color = borde
	return caja


static func _caja(relleno: Color, radio: int, margen: int = 0) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = relleno
	caja.set_corner_radius_all(radio)
	caja.set_content_margin_all(margen)
	return caja


static func _color(colores: Dictionary, nombre: String) -> Color:
	return Color(str(colores.get(nombre, NEUTRO[nombre])))
