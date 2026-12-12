# Fronteras de 1939

`fronteras_1939.js` arma `game/data/fronteras_1939.json`. Se corre una sola vez (o cuando cambien las reglas del recorte).

1. Instalar la librería (solo la primera vez): `npm install` en esta carpeta.
2. Descargar, en una carpeta aparte:
   - https://raw.githubusercontent.com/aourednik/historical-basemaps/master/geojson/world_1938.geojson
   - https://raw.githubusercontent.com/aourednik/historical-basemaps/master/geojson/world_1930.geojson
   - https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_admin_0_countries.geojson
   - https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_10m_admin_1_states_provinces.geojson (unos 40 MB)
3. Desde la raíz del proyecto:
   `node tools/fronteras/fronteras_1939.js <world_1938> <ne_50m_admin_0> <ne_10m_admin_1> <world_1930>`
4. Correr `validar_datos.gd`: revisa que cada polígono se pueda dibujar.

Los cambios de 1938-1939 y sus fuentes están en `docs/historia/fuentes.md` (F052 a F064).
