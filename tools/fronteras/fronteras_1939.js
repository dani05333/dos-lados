// Arma game/data/fronteras_1939.json: los países de Europa el 1 de septiembre de 1939.
// Base: mapa mundial de 1938 de historical-basemaps (aourednik, GPL-3.0), que ya tiene
// Austria dentro de Alemania. Ese mapa dibuja mal Prusia Oriental (casi toda como Polonia) y no
// tiene Dánzig: esas dos piezas se toman del mapa de 1930 de la misma colección. Se le aplican los cambios de octubre de 1938 a abril de 1939
// usando recortes de Natural Earth (dominio público). Las costas se recortan con las de
// data/mapa_europa.json, para que coincidan con el mapa de siempre.
//
// Se corre una sola vez (ver tools/fronteras/LEEME.md):
//   node tools/fronteras/fronteras_1939.js <world_1938.geojson> <ne_50m_admin_0.geojson> <ne_10m_admin_1.geojson> <world_1930.geojson>

const fs = require("fs");
const path = require("path");
const pc = require("polygon-clipping");

const [ruta1938, rutaAdm0, rutaAdm1, ruta1930] = process.argv.slice(2);
if (!ruta1930) {
  console.error("Faltan rutas: <world_1938.geojson> <ne_50m_admin_0.geojson> <ne_10m_admin_1.geojson> <world_1930.geojson>");
  process.exit(1);
}
const raiz = path.join(__dirname, "..", "..");
const leer = (r) => JSON.parse(fs.readFileSync(r, "utf8"));

const OESTE = -12, SUR = 34, ESTE = 42, NORTE = 71;
const TOLERANCIA = 0.03; // grados: simplificación de bordes
const AREA_MINIMA = 0.01; // grados cuadrados: piezas más chicas no se dibujan

// Nombre en el mapa de 1938 → id del juego.
const IDS = {
  "Germany": "de", "Poland": "pl", "Finland": "fi", "USSR": "su", "France": "fr",
  "United Kingdom": "gb", "Italy": "it", "Spain": "es", "Portugal": "pt", "Ireland": "ie",
  "Belgium": "be", "Netherlands": "nl", "Luxembourg": "lu", "Switzerland": "ch", "Denmark": "dk",
  "Norway": "no", "Sweden": "se", "Estonia": "ee", "Latvia": "lv", "Lithuania": "lt",
  "Czechoslovakia": "cs", "Hungary": "hu", "Romania": "ro", "Bulgaria": "bg", "Yugoslavia": "yu",
  "Greece": "gr", "Albania": "al", "Turkey": "tr", "Andorra": "ad",
  "Algeria (France)": "fr_dz", "Tunisia": "fr_tn", "Morocco (France)": "fr_ma", "Spanish Morocco": "es_ma",
  "Syria (France)": "fr_sy", "Mesopotamia (GB)": "gb_iq", "Armenia": "su",
};

// Países: nombre en español y color de relleno. Los del juego llevan colores fuertes.
const PAISES = {
  de: ["Alemania", "#8c99a6"], pl: ["Polonia", "#c46a72"], fi: ["Finlandia", "#7f9cc0"],
  su: ["Unión Soviética", "#c08f6e"], fr: ["Francia", "#93ad84"], gb: ["Reino Unido", "#b8a3c4"],
  it: ["Italia", "#d0b070"], es: ["España", "#e2d3a6"], pt: ["Portugal", "#d6c9a4"],
  ie: ["Irlanda", "#d9d0b2"], be: ["Bélgica", "#e0d4b0"], nl: ["Países Bajos", "#d4c8a2"],
  lu: ["Luxemburgo", "#d9cda8"], ch: ["Suiza", "#e4dabb"], dk: ["Dinamarca", "#dcd0ac"],
  no: ["Noruega", "#e0d6b6"], se: ["Suecia", "#d3c7a0"], ee: ["Estonia", "#ddd2ae"],
  lv: ["Letonia", "#d2c69f"], lt: ["Lituania", "#e2d7b4"], sk: ["Eslovaquia", "#d8cca6"],
  hu: ["Hungría", "#e3d8b3"], ro: ["Rumania", "#d5c9a3"], bg: ["Bulgaria", "#e1d6b2"],
  yu: ["Yugoslavia", "#dbcfab"], gr: ["Grecia", "#d4c8a1"], al: ["Albania", "#d0b070"],
  tr: ["Turquía", "#dfd4b0"], ad: ["Andorra", "#e2d3a6"], dz: ["Dánzig", "#8c99a6"],
  bm: ["Bohemia y Moravia", "#8c99a6"],
  fr_dz: ["Argelia", "#c3d0b8"], fr_tn: ["Túnez", "#c3d0b8"], fr_ma: ["Marruecos", "#c3d0b8"],
  es_ma: ["Marruecos español", "#e8dcbc"], fr_sy: ["Siria", "#c3d0b8"], gb_iq: ["Irak", "#d6cbd9"],
};
// Quién manda en cada región (para colorear): las colonias y Albania, como su metrópoli.
// Bohemia y Moravia (protectorado ocupado) y Dánzig (anexada el 1/9/1939) van del color de Alemania,
// pero con su borde y su nombre.
const MANDA = { fr_dz: "fr", fr_tn: "fr", fr_ma: "fr", fr_sy: "fr", es_ma: "es", gb_iq: "gb", al: "it", bm: "de", dz: "de" };
// Dónde va el nombre cuando el centro de la pieza queda tapado o fuera de la vista ([lat, lon]).
const ROTULOS = { su: [54.5, 33.5], no: [61.3, 9.0], pl: [51.0, 22.3], fi: [62.4, 25.5], de: [51.3, 10.3], se: [60.0, 14.8], gb: [52.6, -1.6] };

// --- Geometría ---
const comoMulti = (g) => (g.type === "Polygon" ? [g.coordinates] : g.coordinates);
const caja = [[[OESTE, SUR], [ESTE, SUR], [ESTE, NORTE], [OESTE, NORTE], [OESTE, SUR]]];
const poligono = (puntos) => [[...puntos, puntos[0]]];

// Islas sin nombre en el mapa de 1938: se asignan por su ubicación.
function islaSinNombre(multi) {
  const [lon, lat] = multi[0][0][0];
  if (lon < 0) return lat > 61 ? "dk" : "gb"; // Feroe y Británicas
  if (lon < 14) return "de"; // Rügen
  if (lat < 59.5) return "ee"; // Saaremaa e Hiiumaa
  return "fi"; // Åland
}

const base = leer(ruta1938);
const regiones = {};
const sumar = (id, multi) => { regiones[id] = regiones[id] ? pc.union(regiones[id], multi) : multi; };
for (const f of base.features) {
  if (!f.geometry) continue;
  const dentro = pc.intersection(comoMulti(f.geometry), caja);
  if (dentro.length === 0) continue;
  const nombre = f.properties.NAME;
  const id = nombre ? IDS[nombre] : islaSinNombre(dentro);
  if (!id) { console.warn("Sin id:", nombre); continue; }
  sumar(id, dentro);
}

// --- Cambios de octubre de 1938 a abril de 1939 ---
const adm0 = leer(rutaAdm0), adm1 = leer(rutaAdm1);
const chequia = comoMulti(adm0.features.find((f) => f.properties.ADM0_A3 === "CZE").geometry);
const rutenia = comoMulti(adm1.features.find((f) => f.properties.adm1_code === "UKR-293").geometry);
// Sur de Eslovaquia que pasa a Hungría (primer arbitraje de Viena, 2/11/1938): línea aproximada
// que deja Bratislava y Nitra en Eslovaquia y Komárno, Levice, Lučenec y Košice en Hungría.
const surEslovaquia = poligono([[16.8, 47.5], [16.8, 47.95], [17.25, 47.98], [17.9, 48.05], [18.2, 48.12], [18.6, 48.25], [19.3, 48.3], [19.8, 48.45], [20.3, 48.65], [21.0, 48.8], [21.6, 48.62], [22.6, 48.55], [22.6, 47.5]]);
// Territorio de Memel (22-23/3/1939): al norte del Niemen, hasta poco al norte de Klaipėda.
const memel = poligono([[20.8, 55.05], [20.8, 55.88], [21.35, 55.88], [21.75, 55.55], [22.2, 55.25], [22.2, 55.05]]);

const cs = regiones.cs;
delete regiones.cs;
const bohemia = pc.intersection(cs, chequia); // Sudetes (10/1938) y Protectorado (15/3/1939)
const ruteniaHu = pc.intersection(cs, rutenia); // Rutenia Carpática (3/1939)
const restoCs = pc.difference(cs, chequia, rutenia);
const surHu = pc.intersection(restoCs, surEslovaquia);
regiones.sk = pc.difference(restoCs, surEslovaquia); // Eslovaquia (14/3/1939)
regiones.bm = bohemia;
regiones.de = pc.union(regiones.de, pc.intersection(regiones.lt, memel));
// (Prusia Oriental y Dánzig se corrigen más abajo.)
regiones.lt = pc.difference(regiones.lt, memel);
regiones.hu = pc.union(regiones.hu, ruteniaHu, surHu);
// Zaolzie (a Polonia, 10/1938) mide menos de un píxel a esta escala: no se dibuja.

// Prusia Oriental y la Ciudad Libre de Dánzig, del mapa de 1930.
const de1930 = leer(ruta1930);
const pieza1930 = (nombre) => pc.intersection(comoMulti(de1930.features.find((f) => f.properties.NAME === nombre).geometry), caja);
const prusia = pieza1930("East Prussia");
const danzig = pieza1930("Danzig");
for (const id of Object.keys(regiones)) {
  if (id !== "de") regiones[id] = pc.difference(regiones[id], prusia, danzig);
}
regiones.de = pc.difference(pc.union(regiones.de, prusia), danzig);
regiones.dz = danzig;

// --- Recorte con las costas del juego y simplificación ---
const mapa = leer(path.join(raiz, "game", "data", "mapa_europa.json"));
const tierra = mapa.tierras.map((plano) => {
  const anillo = [];
  for (let i = 0; i < plano.length; i += 2) anillo.push([plano[i], plano[i + 1]]);
  anillo.push(anillo[0]);
  return [anillo];
});

function simplificar(anillo, tol) {
  if (anillo.length < 4) return anillo;
  const dist = (p, a, b) => {
    const dx = b[0] - a[0], dy = b[1] - a[1];
    const largo = dx * dx + dy * dy;
    if (largo === 0) return Math.hypot(p[0] - a[0], p[1] - a[1]);
    const t = Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / largo));
    return Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy);
  };
  const guardar = new Uint8Array(anillo.length);
  guardar[0] = guardar[anillo.length - 1] = 1;
  const pila = [[0, anillo.length - 1]];
  while (pila.length) {
    const [i, j] = pila.pop();
    let mayor = 0, k = -1;
    for (let m = i + 1; m < j; m++) { const d = dist(anillo[m], anillo[i], anillo[j]); if (d > mayor) { mayor = d; k = m; } }
    if (mayor > tol) { guardar[k] = 1; pila.push([i, k], [k, j]); }
  }
  return anillo.filter((_, i) => guardar[i]);
}
const area = (anillo) => { let a = 0; for (let i = 0; i < anillo.length - 1; i++) a += anillo[i][0] * anillo[i + 1][1] - anillo[i + 1][0] * anillo[i][1]; return Math.abs(a / 2); };
const red = (v) => Math.round(v * 100) / 100;

const salida = [];
let puntos = 0;
for (const [id, multi] of Object.entries(regiones)) {
  const recortada = pc.intersection(multi, tierra);
  const piezas = [];
  for (const pol of recortada) {
    const simple = simplificar(pol[0], TOLERANCIA); // los huecos (enclaves) se dibujan encima
    if (simple.length < 4 || area(simple) < AREA_MINIMA) continue;
    // Al simplificar, un borde puede cruzarse consigo mismo: la unión lo deshace en piezas sanas.
    for (const sana of pc.union([simple.map(([x, y]) => [red(x), red(y)])])) {
      const exterior = sana[0];
      if (exterior.length < 4 || area(exterior) < AREA_MINIMA) continue;
      const plano = [];
      for (const [x, y] of exterior.slice(0, -1)) plano.push(x, y);
      piezas.push(plano);
      puntos += plano.length / 2;
    }
  }
  if (piezas.length === 0) continue;
  const pais = PAISES[id];
  if (!pais) { console.warn("Sin nombre para", id); continue; }
  // El rótulo va en el centro de la pieza más grande.
  const grande = piezas.reduce((a, b) => (b.length > a.length ? b : a));
  let sx = 0, sy = 0;
  for (let i = 0; i < grande.length; i += 2) { sx += grande[i]; sy += grande[i + 1]; }
  const n = grande.length / 2;
  const rotulo = ROTULOS[id] || [red(sy / n), red(sx / n)];
  salida.push({ id, nombre: pais[0], manda: MANDA[id] || id, rotulo, poligonos: piezas });
}

const colores = {};
for (const [id, [nombre, color]] of Object.entries(PAISES)) colores[id] = { nombre, color };
const resultado = {
  fecha: "1939-09-01",
  fuente: "Fronteras: historical-basemaps 1938, y 1930 para Prusia Oriental y Dánzig (A. Ourednik, GPL-3.0, github.com/aourednik/historical-basemaps), con los cambios de 10/1938 a 4/1939 hechos a mano sobre Natural Earth (dominio público). Costas de Natural Earth.",
  nota: "Aproximado. Bohemia y Moravia (con los Sudetes, que fueron anexados) y Dánzig se pintan del color de Alemania con su propio borde; Albania, como Italia; el sur de Eslovaquia y la Rutenia, como Hungría; Memel, como Alemania. Zaolzie no se ve a esta escala. «rotulo» es [latitud, longitud].",
  paises: colores,
  regiones: salida,
};
const destino = path.join(raiz, "game", "data", "fronteras_1939.json");
fs.writeFileSync(destino, JSON.stringify(resultado));
console.log(`Listo: ${salida.length} regiones, ${puntos} puntos, ${fs.statSync(destino).size} bytes → ${destino}`);
