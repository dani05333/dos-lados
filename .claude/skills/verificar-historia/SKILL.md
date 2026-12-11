---
name: verificar-historia
description: Revisa con fuentes el contenido histórico que todavía tiene "verificado": false en game/data/. Úsala cuando el usuario pida revisar fechas, cifras o hechos.
---

# Verificar historia

Argumento opcional: un archivo o un mes (por ejemplo «de/prologo.json» o «1940-05»). Sin argumento, empieza por el archivo con más elementos sin verificar.

1. Busca con Grep los elementos con `"verificado": false` en `game/data/` y cuéntalos por archivo.
2. Envía al agente `historiador` un lote de hasta 15 elementos por vez, indicando archivo e ids. Lotes chicos gastan menos y fallan menos.
3. Al terminar cada lote, muéstrale al usuario solo las correcciones (antes → después) y lo que no se pudo confirmar.
4. Pregunta si sigue con el próximo lote.
