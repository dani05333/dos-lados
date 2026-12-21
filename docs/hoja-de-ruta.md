# Hoja de ruta

Avanzar de a poco: cada paso termina con algo que se puede jugar.
Desde diciembre de 2026 el juego son **batallas por turnos en hexágonos**: siempre juegas el bando que ganó, y si pierdes reintentas (ver `decisiones.md`).
Primero que funcione; después, que se vea bonito.

## Hecho
- [x] Preparar: proyecto, documentos, agentes, Godot 4.8, Git, Wikidata, MCP de Godot.
- [x] Mapa de hexágonos, unidades, combate, enemigo, avisos flotantes y diario.
- [x] Primera batalla real: el Bzura (Alemania, septiembre de 1939).
- [x] Fechas en el diario.
- [x] Pantalla de inicio con el mapa de Europa (costas de Natural Earth).
- [x] Recompensas por país: puntos de mando, experiencia y botín de guerra.
- [x] Laboratorio: mejoras históricas por país (con fuentes y bloqueo por fecha) y refuerzos.
- [x] Campaña en orden: cada batalla se abre al ganar la anterior.
- [x] Segunda batalla: Suomussalmi (Finlandia, diciembre de 1939). Terreno «hielo».
- [x] Mejoras de Alemania, Polonia y Finlandia.
- [x] Primera batalla de la guerra: el corredor polaco (1 al 4 de septiembre de 1939), con el tutorial. El Bzura pasa a ser la segunda.
- [x] Tercera batalla: Sedán (Alemania, mayo de 1940), con mañana y tarde, refuerzos a mitad de batalla y mejoras alemanas de 1940.
- [x] Bienvenida para quien entra por primera vez: saludo, nombre (opcional, se guarda) y cómo se juega. Se vuelve a ver desde el botón de información.

## Ahora
- [x] Introducción histórica (plan acordado el 12-12-2026): estilo noticiero sobre el mapa de Europa, 7–8 tarjetas cortas (año grande, 2–3 frases, el mapa se acerca al lugar): 1918 fin de la Gran Guerra · 1919 Versalles · 1929–33 crisis y Hitler · 1936–38 rearme, Renania, Austria, Sudetes · agosto de 1939 pacto germano-soviético · 1/9/1939 invasión de Polonia · 3/9/1939 Francia y Reino Unido declaran la guerra · paso a la primera batalla. Aparece después de la bienvenida y antes del mapa; se puede saltar y volver a ver desde el botón de información. Orden: 1) historiador verifica hechos (reusar lo útil de `data/de/prologo.json`, sin verificar), 2) guionista escribe, 3) pantalla en Godot, textos en JSON.
- [x] Que se entienda la batalla: dibujos de unidades (tanque, soldado, cañón, jinete) en vez de símbolos militares, nombres de lugares legibles y una tarjeta al tocar una unidad.
- [x] Tutorial guiado en la primera batalla: qué tocar, cómo mover, atacar y terminar el turno, y cuál es la meta.
- [x] Probar la dificultad de las batallas y equilibrarlas (`tests/simular_dificultad.gd`). Hecho: Bzura (13-12-2026); Suomussalmi y las estrellas de las 61 según lo medido (17-12-2026). Queda mirar: Midway y Bir Hakeim, donde quien solo se junta alrededor del objetivo pierde casi siempre (4 y 8 %), y la casa de Pávlov (19 % atacando primero). Ojo: en el Bzura las fichas tapan los nombres de Sochaczew, Stryków y Ozorków.
- [ ] Revisar a mano el mapa de inicio: fichas de ejércitos (Polonia 1939 se ve cargada) y el cambio de fotos al ganar.
- [x] Batalla en 3D (prueba en `scenes/batalla3d/`, 13-12-2026). Se usó desde el 14-12 y el 15-12 se volvió a 2D isométrico con el arte de Gemini y ataques animados; la 3D queda en el código.

## Después (en orden aproximado)
- [ ] Entre batallas, un resumen didáctico: qué pasó en esa batalla y en el resto de Europa. Plan del 17-12-2026: 1) tarjeta «Lo que vino después» (hecha para las 40 primeras batallas, de Marco Polo a la loma de Edson; faltan 21), 2) noticias en los 22 saltos entre batallas que no tienen, 3) línea «Lo que viene» con la próxima batalla.
- [ ] Buscar fuente de museo o polaca para la carga de Krojanty y el corredor (hoy hay Kennedy, LeMO y una secundaria), y para el mito de la «puñalada» (tarjeta 1 de la intro).
- [ ] Más batallas terrestres de 1940–1941, cada una con el país que ganó (por cada fecha nueva: sumar su foto en `tools/fronteras/fronteras.js` y sus ejércitos en `data/ejercitos.json`) (las aéreas o navales, como la Batalla de Inglaterra, no encajan con el mapa de hexágonos).
- [x] Fronteras de 1939 en el mapa de Europa: cada país con su color y su nombre.
- [x] El territorio cambia al ganar: el mapa pasa a cómo quedó Europa después de cada batalla (Polonia repartida, Finlandia, Francia ocupada), con una animación.
- [x] Soldados en el mapa: dónde estaba cada ejército en esa fecha (verificado por el historiador), con una ficha al tocarlo.
- [ ] Que se vea bonito: unidades dibujadas, terreno con textura, sonidos (radio, artillería, viento).
- [ ] Exportar a Android (APK) y probar en un celular real.

## Guardado para más adelante
- El prólogo y las escenas del juego anterior siguen en «Pruebas» (pantalla de inicio, icono de engranaje).
