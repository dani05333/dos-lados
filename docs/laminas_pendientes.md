# Láminas del laboratorio que faltan

Las armas de las hojas 3 y 4 todavía no tienen lámina propia: muestran la figura de su tipo de unidad. Cuando lleguen las hojas de Gemini, se recortan con `tools/interfaz/recortar_hoja_laboratorio.py` (hay que sumar las cajas de cada hoja nueva) y cada lámina se llama `mejora_<id>`.

Mismo pedido que las hojas anteriores, para que combinen:

> Hoja de ilustraciones para un juego de mesa de la Segunda Guerra Mundial, mismo estilo que las anteriores: dibujo pintado a mano, colores apagados, cada objeto solo sobre una base de madera pequeña, vista en tres cuartos, sin texto, sin letras, sin números, sin banderas ni símbolos políticos. Fondo magenta liso (#FF00FF) entre los objetos, con bastante espacio entre uno y otro. 3 columnas × 3 filas, 1728 × 2304 px.

## Hoja 3: Alemania y Polonia (llegó en parte)
Llegó el 2026-12-19 (tanda «3»): `de_panzer_38t`, `de_panzer_iii`, `de_lefh18`, `de_panzer_iv_largo`, `de_tiger` y `pl_tren_blindado`. Faltan `de_stuka`, `de_mg42` y `pl_ckm_wz30` (ver «Hoja 7» abajo).

1. `de_panzer_38t`: tanque ligero checo 38(t), gris, con remaches
2. `de_panzer_iii`: Panzer III de 1940, cañón corto de 37 mm
3. `de_lefh18`: obús de 105 mm leFH 18 con ruedas de radios
4. `de_stuka`: bombardero en picado Ju 87 Stuka, con el tren de aterrizaje fijo
5. `de_mg42`: ametralladora MG 42 sobre bípode
6. `de_panzer_iv_largo`: Panzer IV con cañón largo de 75 mm
7. `de_tiger`: tanque pesado Tiger I, cañón de 88 mm
8. `pl_ckm_wz30`: ametralladora pesada polaca wz. 30 sobre trípode
9. `pl_tren_blindado`: vagón de tren blindado polaco con torreta

## Hoja 4: Finlandia, Noruega y Reino Unido (llegó en parte)
Llegó el 2026-12-19 (tanda «4»): `fi_bofors_37`, `no_krupp_28`, `no_krag_m1925`, `gb_bren` y `gb_boys`. Faltan `fi_lahti`, `fi_vickers`, `no_torpedos` y `gb_2_libras` (ver «Hoja 7» abajo).

1. `fi_bofors_37`: cañón antitanque Bofors de 37 mm, pintado de blanco invierno
2. `fi_lahti`: fusil antitanque Lahti de 20 mm, muy largo, sobre un esquí
3. `fi_vickers`: tanque Vickers de 6 toneladas con camuflaje de invierno
4. `no_krupp_28`: cañón de costa Krupp de 28 cm en su emplazamiento de piedra
5. `no_torpedos`: tubo lanzatorpedos dentro de una cueva de roca
6. `no_krag_m1925`: fusil Krag con mira de tirador
7. `gb_bren`: ametralladora ligera Bren sobre bípode
8. `gb_boys`: fusil antitanque Boys
9. `gb_2_libras`: cañón antitanque británico de 2 libras

## Hoja 5: Reino Unido, Francia y Grecia (lista)
Llegó el 2026-12-16 y está recortada (tanda «5»): `gb_25_libras`, `gb_matilda_ii`, `fr_fm2429`, `fr_75`, `fr_somua`, `fr_char_b1`, `gr_mannlicher` y `gr_danglis`.

## Hoja 6: China, URSS y Estados Unidos (lista)
Llegó el 2026-12-17 y está recortada (tanda «6»): `cn_zb26`, `su_mosin`, `su_53k`, `su_bt7` y `us_garand`. El cañón de 37 mm de China (`cn_pak36`) usa la misma lámina que `de_antitanque_37`.

## Fichas de batalla que faltan (pedido del 2026-12-19)

Llegaron el 2026-12-19 en cinco hojas chicas (`recortar_hoja_fichas.py fichas_1` a `fichas_5`). Entraron `fi_infanteria`, `fi_artilleria`, `no_infanteria`, `no_artilleria` (una fortaleza de piedra con su cañón), `be_infanteria`, `be_artilleria` y `cn_tanque`. Faltan `su_infanteria_1939` y `su_caballeria`: Gemini los dibujó dos veces con casco francés o británico, no con el SSh-36. Pedido para esos dos:

> Hoja de figuras de juguete pintadas a mano para un juego de mesa de historia, mismo estilo que las anteriores: colores apagados, vista en tres cuartos desde arriba, todas miran a la derecha, sin base, con sombra suave, sin texto ni símbolos. Fondo magenta liso (#FF00FF), con espacio entre las figuras. 2 figuras en una fila, 2576 × 859 px. 1. Cuatro soldados con capote largo color verde grisáceo y fusil, con un casco de acero liso, sin insignia, de ala muy ancha que se abre hacia los costados y atrás como un sombrero, con una pequeña cresta arriba. 2. Dos jinetes con el mismo casco y capote, con sable, a caballo.

## Hoja 7: las 7 láminas que salieron mal en las hojas 3 y 4
Gemini dibujó otra cosa: un caza en vez del Stuka, una ametralladora con cargador arriba en vez de la MG 42 y de la wz. 30, un fusil común en vez del Lahti, otro tanque en vez del Vickers, un cañón en vez de los torpedos y un cañón de campaña en vez del de 2 libras. Se recortan con una tanda nueva en `recortar_hoja_laboratorio.py`.

> Hoja de piezas de colección en miniatura para un juego de mesa de historia, mismo estilo que las anteriores: dibujo pintado a mano, colores apagados, cada pieza sola sobre una base de madera pequeña con una plaquita de bronce lisa, vista en tres cuartos, sin texto, sin letras, sin números, sin banderas ni símbolos. Fondo magenta liso (#FF00FF), con bastante espacio entre las piezas. 3 columnas × 3 filas, 1728 × 2304 px. 1. Maqueta del avión Ju 87 Stuka: alas con forma de W, tren de aterrizaje fijo con carenados grandes sobre las ruedas, cabina larga para dos. 2. Ametralladora MG 42 sobre bípode, con una cinta de balas que entra por el costado, sin cargador arriba, con el cañón dentro de una camisa con agujeros. 3. Ametralladora pesada sobre trípode con el cañón dentro de una camisa gruesa para agua, como la Browning M1917. 4. Fusil antitanque Lahti de 20 mm: muy largo, con un freno de boca grande y un cargador recto arriba, apoyado en un soporte con dos esquís cortos. 5. Tanque ligero Vickers de 6 toneladas: casco chico, torreta cuadrada, ruedas chicas de a pares, camuflaje de invierno. 6. Tubo lanzatorpedos dentro de una cueva de roca junto al agua, con un torpedo sobre su riel. 7. Cañón antitanque de 2 libras sobre su cureña de tres patas apoyadas en el suelo, con las ruedas levantadas y un escudo bajo.

Fuentes: wz. 30, copia polaca de la Browning M1917 enfriada por agua (Wikipedia, «Ckm wz. 30»); cureña de tres patas del 2 libras (Wikipedia, «Ordnance QF 2-pounder»).
