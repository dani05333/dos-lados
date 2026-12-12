# Decisiones

Una línea por decisión: fecha, qué se decidió, por qué.

- 2026-12-11 · Motor: Godot 4 con GDScript. Unity no anda bien con 8 GB de RAM y gráficos Intel HD 520; Godot pesa unos 120 MB, exporta a Android y su lenguaje se parece a Python.
- 2026-12-11 · Plataforma principal: celular en vertical (720×1280). También se podrá jugar en PC.
- 2026-12-11 · Renderer Compatibility: funciona en la PC del usuario y en celulares modestos.
- 2026-12-11 · El contenido va en JSON separado del código, para que Claude edite historia sin leer código y gaste menos.
- 2026-12-11 · Se descartó el formato «atlas con preguntas»: el usuario lo sintió como app de colegio. Nada de preguntas de examen.
- 2026-12-11 · Fuente principal de fechas y lugares: Wikidata (CC0), con `tools/wikidata.ps1`. El texto se confirma en fuentes como el USHMM o el Avalon Project.
- 2026-12-11 · Partimos del prototipo web «Dos lados del frente» (Alemania y Polonia, 1918 a 1940).
- 2026-12-11 · El tema visual se arma desde código (`scripts/tema.gd`) con los colores de `paises.json`, en vez de archivos `.tres`: así cada color está en un solo lugar.
- 2026-12-11 · Se prueba un estilo de juego de celular «construir y mejorar» para la red del acto 2 (prototipo `scenes/prototipo/base_red.tscn`, Varsovia): el usuario quiere que se parezca más a un juego típico de celular. La historia sigue llegando por mes (el mundo, decisiones, registros).
- 2026-12-12 · Cambio de rumbo: el juego pasa a ser de batallas por turnos en un mapa de hexágonos. Ya no se elige país: cada batalla se juega con el bando que la ganó en la realidad, y si pierdes la reintentas hasta ganar para seguir. Textos que aparecen flotando y un diario en una esquina con lo importante. Primero que funcione, lo bonito después. Se empieza por Alemania (1939). Los prototipos del tren y de la red en Varsovia quedan guardados.
- 2026-12-12 · Primera batalla real: el Bzura (9 al 19 de septiembre de 1939), jugada del lado alemán. Objetivo: tomar Sochaczew en 8 turnos (un turno = un día desde el 9). Solo se usan hechos con fuente (F001 a F005); lo que tenía una sola fuente o solo Wikipedia quedó fuera. El diario de victoria incluye el fusilamiento de Boryszew: jugar del lado alemán no oculta los crímenes.
- 2026-12-12 · Nueva pantalla de inicio: mapa de Europa con un marcador por batalla, tarjeta abajo y «Jugar» que acerca el mapa al lugar. Ya no se elige país. Costas de Natural Earth (dominio público), sin fronteras: las actuales no son las de 1939. Prototipos y prólogo antiguo quedan en «Laboratorio».
- 2026-12-12 · Mejoras del ejército por país, con tres recompensas de usos distintos: puntos de mando (ganar bien; se gastan en mejoras), experiencia (por tipo de unidad; sube sola) y botín de guerra entendido como material militar capturado (se gasta en refuerzos). Solo las batallas reales dan recompensa. La sección donde se gastan se llamará «Laboratorio»; el de prototipos pasa a «Pruebas».
- 2026-12-12 · El usuario quiere todo lo más pegado a la historia posible: las mejoras genéricas del Laboratorio son provisorias; más adelante cada país tendrá mejoras propias de su época, verificadas por el historiador.
- 2026-12-12 · Las mejoras y la experiencia se aplican solo a las unidades del jugador en batallas reales (no al enemigo). Los refuerzos pedidos llegan al empezar, junto a tus unidades y nunca al lado de un enemigo, y se gastan recién al ganar: si pierdes y reintentas, vuelven a llegar.
- 2026-12-12 · Mejoras históricas reales por país (Alemania: MG 34, cañón antitanque de 37 mm, radio en los tanques, Panzer IV; Polonia: fusil «Ur», Bofors 37 mm, 7TP, brigada de caballería), verificadas por el historiador (F006–F015). Solo entran las verificadas; el StuG III (mayo de 1940) queda fuera hasta confirmarlo. Las mejoras con fecha «desde» se bloquean hasta que la campaña del país llega a esa fecha. Lo que suma cada mejora es una traducción de juego, no un dato histórico.
