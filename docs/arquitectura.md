# Arquitectura (Godot 4)

## Instalación
- Instalado: **Godot 4.8 estable** (versión estándar, no .NET), en `C:\Users\jdani\Godot\`.
- Comando: `godot` (es `C:\Users\jdani\Godot\godot.cmd`, que llama a la versión de consola). Si una terminal vieja no lo encuentra, usa la ruta completa.
- Git en `C:\Program Files\Git\cmd\git.exe`. Node.js LTS en `C:\Program Files\nodejs\`.
- Renderer: **Compatibility** (OpenGL). Con la Intel HD 520 del usuario, Godot avisa que el driver OpenGL es flojo y usa ANGLE solo: es normal y funciona.
- Herramientas de datos: `tools/wikidata.ps1` (ver skill `wikidata`).

## Carpetas
```
dos-lados/
  CLAUDE.md            reglas para Claude
  docs/                memoria del proyecto (diseño, historia, estilo)
  .claude/             agentes, skills y permisos de Claude Code
  game/                el proyecto de Godot (abrir esta carpeta en Godot)
    project.godot
    data/              TODO el contenido en JSON (ver docs/datos.md)
    scenes/            escenas .tscn (pantallas y piezas)
    scripts/           código .gd
      autoload/        singletons: Juego (estado y guardado), Contenido (carga JSON), Sonido, Cuenta (perfiles y nube), Actualizacion (versión nueva en la web)
    assets/            fuentes, imágenes, sonido
    tests/             pruebas que se corren sin ventana
```

## Piezas
- `Contenido` (autoload): lee `data/*.json` al iniciar y ofrece funciones como `pais("de")`, `paso("de", 3)`, `mes(5)`.
- `Juego` (autoload): estado de la partida (país, paso del prólogo, mes, recursos, marcas, red). Guarda en el archivo del perfil elegido (`user://perfiles/<id>.json`). Emite señales (`recursos_cambiaron`, `mes_cerrado`, `guardada`).
- `Cuenta` (autoload): perfiles, sesión de Google y guardado en Supabase. Ver `docs/nube.md`.
- `Actualizacion` (autoload): solo en la web. El juego se publica como app (PWA) y el navegador guarda una copia; cuando avisa que bajó una versión nueva (`JavaScriptBridge.pwa_update_available`), se cambia a ella con `pwa_update()`, y solo en la pantalla de inicio para no cortar una batalla.
- Pantallas (escenas): `Inicio` (elegir país), `Escena` (ilustración + texto), una escena por tipo de misión (`MisionRepartir`, `MisionTanque`, `MisionEnigma`, `MisionBatalla`), `Mes` (con pestañas Mes, Noticias, Red, Vida) y `Final`.
- `Mapa`: dibuja Europa con polígonos por país y colores según la fecha (datos en `data/mapa.json`).
- Batalla: `scripts/batalla/batalla.gd` tiene todo lo común (turnos, enemigo, llegadas, tutorial, diario, final, recompensas) y dibuja en 2D isométrico, que es lo que usa el juego: mapa (`mapa_hex.gd`, hexágonos aplastados con texturas y objetos de `assets/batalla/`), fichas (`unidad.gd`: base hexagonal dibujada en código y figura de `figura_*.png`, con un shader para teñir y destellar) y ataques (`efectos_2d.gd`). Unidades y objetos van en una capa ordenada por altura (`y_sort`). La interfaz (botones, contador, ficha de unidad, tutorial, nombres de lugares) usa los marcos e íconos de `assets/interfaz/` con `scripts/marcos.gd`. `scripts/batalla3d/batalla_3d.gd` hereda de ella y solo reemplaza la sección «Vista» (`_armar_vista`, `_crear_modelo`, `_casilla_tocada`, `_marcar`, `poner_senal_en_mapa`): mapa en 3D (`mapa_3d.gd`), unidades (`unidad_3d.gd`, `modelos_3d.gd`) y cámara (`camara_3d.gd`). Las unidades 2D y 3D no tienen tipo común: la batalla las usa sin tipo fijo y las dos tienen las mismas propiedades y funciones. Escenas: `scenes/batalla/batalla.tscn` y `scenes/batalla3d/batalla_3d.tscn`. Capturas: `tests/captura_bzura.gd -- <carpeta> [batalla]`, `tests/captura_ataques.gd -- <carpeta>`, `tests/captura_3d.gd -- <carpeta> [batalla]` y `tests/captura_tutorial.gd -- <carpeta> [3d]`.
- Pantalla de inicio (`scripts/inicio.gd`, `scripts/inicio/`): placa con el título, mapa de Europa (`mapa_europa.gd`), botones redondos, cinta con la fecha del mapa y panel de la batalla elegida, con las piezas de `assets/interfaz/` y `scripts/marcos.gd`. El mapa es el dibujo de Gemini sin fronteras (`assets/mapa/fondo.jpg`); `tools/mapa/alinear_mapa.py` lo calza con las costas reales y guarda en `data/mapa_fondo.json` una grilla que lleva cada longitud y latitud a su pixel del dibujo, más dos máscaras de tierra (`tierra.png` y `tierra_adentro.png`). Encima, recortados a la tierra pintada, van los colores de los países y las fronteras de cada fecha (`data/fronteras.json`), la cuadrícula, los nombres, los ejércitos y los marcadores (`marcador.gd`). Las fronteras nunca van en la imagen: cambian con la campaña. Capturas: `tests/captura_fronteras.gd -- <carpeta>`.
- Laboratorio (`scripts/laboratorio.gd`): mismo estilo de metal con `scripts/marcos.gd`; las reglas de compra están en `scripts/reglas/laboratorio.gd`. Capturas: `tests/captura_laboratorio.gd -- <carpeta>`.
- Tema visual: `scripts/tema.gd` arma el `Theme` desde código con los colores de `data/paises.json` y las fuentes de `assets/fuentes/` (`Tema.crear(colores)`). Variaciones: `Titulo`, `Lugar`, `TextoSuave`, `Maquina` (Label) y `BotonSecundario` (Button). Muestra visual: `godot --path game --script res://tests/muestra_tema.gd -- <carpeta>` guarda un PNG por país. `tests/captura_prologo.gd -- <carpeta> [país]` recorre el prólogo y guarda un PNG por paso.

## Reglas de código
- GDScript con tipado estático (`var dinero: int = 0`, `func cerrar_mes() -> void:`).
- Nombres en español para el dominio del juego (`cerrar_mes`, `recursos`), en inglés solo lo que es de Godot.
- La lógica de reglas (cerrar un mes, calcular registros) va en clases sin nodos (`RefCounted`) para poder probarla sin ventana.
- Nada de textos de la historia dentro del código.
- Pantalla 720×1280, `stretch_mode = canvas_items`, `aspect = expand`.

## Pruebas
- `tests/correr_pruebas.gd`: prueba las reglas (por ejemplo, que el peligro nunca pase de 10).
- `tests/validar_datos.gd`: revisa que cada JSON tenga los campos que pide `docs/datos.md`.
