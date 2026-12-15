extends RefCounted
## Marcos e íconos de la interfaz de las batallas: metal oscuro con borde de bronce y
## remaches, y el botón dorado. Las imágenes están en assets/interfaz/, recortadas de la hoja
## de Gemini con tools/interfaz/recortar_hoja.py.
##
## Uso:  panel.add_theme_stylebox_override("panel", Marcos.caja("panel"))
##       Marcos.boton_dorado(boton)   /   Marcos.boton_metal(boton)   /   Marcos.icono("corazon", 40)

const Tema = preload("res://scripts/tema.gd")

const CARPETA := "res://assets/interfaz/%s.png"
## Lo que no se estira de cada imagen: [izquierda, arriba, derecha, abajo].
const MARGENES := {
	"panel": [40, 40, 40, 40],
	"banderin": [84, 16, 84, 46],
	"boton_cuadrado": [28, 28, 28, 28],
	"boton_cuadrado_apretado": [28, 28, 28, 28],
	"boton_dorado": [34, 30, 34, 30],
	"boton_dorado_apretado": [34, 30, 34, 30],
	"cartel": [34, 16, 34, 16],
	"cartel_oscuro": [34, 16, 34, 16],
	"placa_titulo": [74, 46, 74, 46],
	"cinta_oscura": [100, 16, 100, 34],
	"cinta_clara": [100, 18, 100, 34],
}
## Espacio entre el marco y lo de adentro: [izquierda, arriba, derecha, abajo].
const RELLENOS := {
	"panel": [30, 26, 30, 28],
	"banderin": [96, 12, 96, 46],
	"boton_cuadrado": [12, 12, 12, 12],
	"boton_cuadrado_apretado": [12, 14, 12, 10],
	"boton_dorado": [30, 20, 34, 24],
	"boton_dorado_apretado": [30, 23, 34, 21],
	"cartel": [30, 6, 30, 8],
	"cartel_oscuro": [34, 8, 26, 10],
	"placa_titulo": [60, 18, 60, 30],
	"cinta_oscura": [92, 8, 92, 24],
	"cinta_clara": [92, 10, 92, 26],
}

const TINTA_DORADO := Color("#2a1a05")
const TEXTO_CLARO := Color("#f1e7cf")
const TEXTO_SUAVE := Color("#c9bfa6")
const DORADO := Color("#ffcf4a")
const EMBLEMA_CLARO := Color("#ffe39a")
const EMBLEMA_MEDIO := Color("#f2c14e")
const EMBLEMA_OSCURO := Color("#8a5a14")
const EMBLEMA_TINTA := Color("#2b1a06")
const FIGURAS := "res://assets/batalla/figura_%s_%s.png"
## Si un país no tiene figura de ese tipo, se usa la de otro (por ahora solo hay alemanas y polacas).
const FIGURA_DE_RESERVA := {"infanteria": "de", "tanque": "de", "artilleria": "de", "caballeria": "pl"}

static var _recortes: Dictionary = {}


## Una caja que estira la imagen «nombre» en 9 partes.
static func caja(nombre: String) -> StyleBoxTexture:
	var c := StyleBoxTexture.new()
	c.texture = textura(nombre)
	var m: Array = MARGENES[nombre]
	var r: Array = RELLENOS[nombre]
	c.texture_margin_left = m[0]
	c.texture_margin_top = m[1]
	c.texture_margin_right = m[2]
	c.texture_margin_bottom = m[3]
	c.content_margin_left = r[0]
	c.content_margin_top = r[1]
	c.content_margin_right = r[2]
	c.content_margin_bottom = r[3]
	return c


static func textura(nombre: String) -> Texture2D:
	return load(CARPETA % nombre)


## Un ícono de la hoja («corazon», «espadas», «reloj»...) que cabe en un cuadrado de «lado».
static func icono(nombre: String, lado: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = textura("icono_" + nombre)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(lado, lado)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Botón dorado con letra oscura y en mayúsculas (como «TERMINAR TURNO»).
static func boton_dorado(b: Button, tamano_letra: int = 40) -> void:
	_estilos(b, "boton_dorado", "boton_dorado_apretado")
	b.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	b.add_theme_font_size_override("font_size", tamano_letra)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(estado, TINTA_DORADO)
	b.add_theme_color_override("font_disabled_color", Color("#4a3f2c"))
	b.add_theme_color_override("icon_normal_color", TINTA_DORADO)
	b.add_theme_constant_override("h_separation", 14)


## Botón redondo de metal (laboratorio, información, pruebas): el ícono va adentro.
static func boton_redondo(b: Button, icono_nombre: String, lado: float = 96.0) -> void:
	var vacio := StyleBoxEmpty.new()
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(estado, vacio)
	b.custom_minimum_size = Vector2(lado, lado)
	b.size = Vector2(lado, lado)
	var fondo := textura("boton_redondo")
	var dibujo := textura("icono_" + icono_nombre)
	b.draw.connect(func() -> void:
		var hundido := 2.0 if b.is_pressed() else 0.0
		b.draw_texture_rect(fondo, Rect2(Vector2(0, hundido), Vector2(lado, lado)), false)
		var l := lado * 0.5
		b.draw_texture_rect(dibujo, Rect2(Vector2((lado - l) / 2.0, (lado - l) / 2.0 + hundido), Vector2(l, l)), false))


## Botón cuadrado de metal (volver, diario): el ícono va adentro.
static func boton_metal(b: Button) -> void:
	_estilos(b, "boton_cuadrado", "boton_cuadrado_apretado")


static func _estilos(b: Button, normal: String, apretado: String) -> void:
	var caja_normal := caja(normal)
	b.add_theme_stylebox_override("normal", caja_normal)
	b.add_theme_stylebox_override("hover", caja_normal)
	b.add_theme_stylebox_override("pressed", caja(apretado))
	b.add_theme_stylebox_override("hover_pressed", caja(apretado))
	var apagado := caja(normal)
	apagado.modulate_color = Color(0.62, 0.62, 0.62)
	b.add_theme_stylebox_override("disabled", apagado)
	var foco := StyleBoxFlat.new()
	foco.draw_center = false
	foco.set_border_width_all(4)
	foco.border_color = DORADO
	foco.set_corner_radius_all(10)
	foco.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus", foco)


## La figura de la ficha de batalla de ese país y tipo, recortada a lo que tiene dibujo
## (null si no hay ninguna).
static func figura(id_pais: String, id_tipo: String) -> Texture2D:
	var clave := id_pais + "/" + id_tipo
	if _recortes.has(clave):
		return _recortes[clave]
	var ruta := FIGURAS % [id_pais, id_tipo]
	if not ResourceLoader.exists(ruta):
		ruta = FIGURAS % [FIGURA_DE_RESERVA.get(id_tipo, "de"), id_tipo]
	if not ResourceLoader.exists(ruta):
		_recortes[clave] = null
		return null
	var textura: Texture2D = load(ruta)
	var recorte := AtlasTexture.new()
	recorte.atlas = textura
	recorte.region = Rect2(textura.get_image().get_used_rect())
	_recortes[clave] = recorte
	return recorte


## Un cofre de botín dibujado en código (no hay ícono en la hoja de Gemini). Mide 70×66
## y se achica con «escala».
static func cofre(escala: float = 1.0) -> Control:
	var dibujo := Control.new()
	dibujo.custom_minimum_size = Vector2(70, 66) * escala
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dibujo.draw.connect(func() -> void:
		dibujo.draw_set_transform(Vector2.ZERO, 0.0, Vector2(escala, escala))
		var madera := Color("#6b5a3a")
		var oscuro := Color("#2e271b")
		var metal := Color("#9a8a6a")
		var tapa := PackedVector2Array([Vector2(6, 26), Vector2(10, 12), Vector2(60, 12), Vector2(64, 26)])
		dibujo.draw_colored_polygon(tapa, madera.lightened(0.1))
		dibujo.draw_rect(Rect2(6, 26, 58, 34), madera)
		dibujo.draw_polyline(PackedVector2Array([Vector2(6, 26), Vector2(10, 12), Vector2(60, 12), Vector2(64, 26), Vector2(64, 60), Vector2(6, 60), Vector2(6, 26), Vector2(64, 26)]), oscuro, 3.0, true)
		for x in [16.0, 54.0]:
			dibujo.draw_line(Vector2(x, 12), Vector2(x, 60), metal, 5.0)
		dibujo.draw_rect(Rect2(29, 22, 12, 14), metal)
		dibujo.draw_rect(Rect2(29, 22, 12, 14), oscuro, false, 2.0))
	return dibujo


## El emblema de arriba de los paneles grandes: una estrella en un círculo, con alas a los
## lados. Dorado, o gris si «dorado» es falso (la tarjeta de derrota).
static func emblema(ancho: float, dorado: bool = true) -> Control:
	var dibujo := Control.new()
	dibujo.custom_minimum_size = Vector2(ancho, 120)
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estrella := textura("estrella_llena")
	dibujo.draw.connect(func() -> void:
		var c := Vector2(dibujo.size.x / 2.0, 62)
		var claro := EMBLEMA_CLARO if dorado else Color("#c9c9c9")
		var medio := EMBLEMA_MEDIO if dorado else Color("#8d9096")
		var oscuro := EMBLEMA_OSCURO if dorado else Color("#3e4146")
		# Alas: plumas largas que salen del círculo hacia los lados, de arriba a abajo.
		for lado: float in [-1.0, 1.0]:
			for i in 5:
				var largo := 150.0 - i * 22.0
				var alto := 30.0 - i * 2.0
				var y0 := c.y - 30.0 + i * 13.0
				var base: float = c.x + lado * 30.0
				var punta: Vector2 = Vector2(base + lado * largo, y0 - 14.0 + i * 4.0)
				var pluma := PackedVector2Array([
					Vector2(base, y0), punta, Vector2(base + lado * (largo - 26.0), y0 + alto * 0.55),
					Vector2(base, y0 + alto)])
				var tono := claro.lerp(oscuro, i / 5.0)
				dibujo.draw_colored_polygon(pluma, tono)
				pluma.append(pluma[0])
				dibujo.draw_polyline(pluma, EMBLEMA_TINTA, 2.0, true)
		# Círculo con borde y la estrella.
		dibujo.draw_circle(c, 52.0, EMBLEMA_TINTA)
		dibujo.draw_circle(c, 48.0, medio)
		dibujo.draw_circle(c, 40.0, oscuro.darkened(0.35))
		dibujo.draw_arc(c, 44.0, 0.0, TAU, 48, claro, 2.0, true)
		var lado_estrella := 62.0
		dibujo.draw_texture_rect(estrella, Rect2(c - Vector2(lado_estrella, lado_estrella) / 2.0 - Vector2(0, 2),
			Vector2(lado_estrella, lado_estrella)), false, Color.WHITE if dorado else Color(0.75, 0.75, 0.78)))
	return dibujo
