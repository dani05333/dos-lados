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
