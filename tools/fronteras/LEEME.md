# Fronteras

`fronteras.js` arma `game/data/fronteras.json`: una foto de Europa por cada momento de la campaña.

1. Instalar la librería (solo la primera vez): `npm install` en esta carpeta.
2. Descargar las capas en una carpeta aparte, con estos nombres (consulta `query?where=1%3D1&outFields=Name,Foreign_Po&outSR=4326&f=geojson` sobre cada capa):
   - `1939-04.geojson`: https://services6.arcgis.com/HvbabY0grzgZwGW1/arcgis/rest/services/WWII_Borders_April_1939/FeatureServer/0
   - `1939-10.geojson`: https://services1.arcgis.com/PbxdWcUY1TFauNzT/arcgis/rest/services/October_31_1939/FeatureServer/0
   - `1940-04.geojson`: https://services6.arcgis.com/HvbabY0grzgZwGW1/arcgis/rest/services/WWII_Borders_April_1940/FeatureServer/0
   - `1941-04.geojson`: https://services6.arcgis.com/HvbabY0grzgZwGW1/arcgis/rest/services/WWII_Borders_April_1941/FeatureServer/0
   Hay capas de abril de cada año de 1938 a 1945 (`WWII_Borders_April_AAAA`), por si la campaña sigue.
3. Desde la raíz del proyecto: `node tools/fronteras/fronteras.js <carpeta>` (tarda un minuto).
4. Correr `validar_datos.gd` y, para mirarlas, `godot --path game --script res://tests/captura_fronteras.gd -- <carpeta>`.

Para agregar una foto: sumar una línea a `FOTOS` en `fronteras.js`. Fuente: F065 en `docs/historia/fuentes.md`.
