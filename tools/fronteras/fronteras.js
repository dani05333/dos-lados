// Arma game/data/fronteras.json: cómo estaba Europa en cada momento de la campaña.
// Fuente: «European border changes during World War II, 1938-1945» (M. De Groot y otros,
// capas de ArcGIS Online; reuso para trabajos educativos, uso comercial prohibido).
// Cada capa es una foto de un mes: anexiones como polígonos, y en «Foreign_Po» quién ocupa cada zona.
// Las costas se recortan con las de data/mapa_europa.json, para que coincidan con el mapa de siempre.
//
// Se corre una sola vez (ver tools/fronteras/LEEME.md):
//   node tools/fronteras/fronteras.js <carpeta con 1939-04, 1939-10, 1940-04 y 1941-04 .geojson>

const fs = require("fs");
const path = require("path");
const pc = require("polygon-clipping");

const carpeta = process.argv[2];
if (!carpeta) {
  console.error("Falta la carpeta con los .geojson descargados");
  process.exit(1);
}
const raiz = path.join(__dirname, "..", "..");
const leer = (r) => JSON.parse(fs.readFileSync(r, "utf8"));

const OESTE = -12, SUR = 34, ESTE = 42, NORTE = 71;
const TOLERANCIA = 0.05; // grados: simplificación de bordes
const AREA_MINIMA = 0.01; // grados cuadrados: piezas más chicas no se dibujan

// Nombre en la fuente → [id, nombre en español].
const NOMBRES = {
  "Germany": ["de", "Alemania"], "Danzig": ["dz", "Dánzig"],
  "Protectorate of Bohemia and Moravia": ["bm", "Bohemia y Moravia"], "Protectorate of Bohemia Moravia": ["bm", "Bohemia y Moravia"],
  "General Government": ["gg", "Gob. General"], "Poland": ["pl", "Polonia"], "Soviet Union": ["su", "Unión Soviética"],
  "Finland": ["fi", "Finlandia"], "France": ["fr", "Francia"], "Vichy France": ["vi", "Vichy"],
  "United Kingdom": ["gb", "Reino Unido"], "Italy": ["it", "Italia"], "Spain": ["es", "España"], "Portugal": ["pt", "Portugal"],
  "Ireland": ["ie", "Irlanda"], "Iceland": ["is", "Islandia"], "Belgium": ["be", "Bélgica"], "Netherlands": ["nl", "Países Bajos"],
  "Luxembourg": ["lu", "Luxemburgo"], "Switzerland": ["ch", "Suiza"], "Denmark": ["dk", "Dinamarca"], "Norway": ["no", "Noruega"],
  "Sweden": ["se", "Suecia"], "Estonia": ["ee", "Estonia"], "Latvia": ["lv", "Letonia"], "Lithuania": ["lt", "Lituania"],
  "Slovakia": ["sk", "Eslovaquia"], "Hungary": ["hu", "Hungría"], "Romania": ["ro", "Rumania"], "Bulgaria": ["bg", "Bulgaria"],
  "Yugoslavia": ["yu", "Yugoslavia"], "Greece": ["gr", "Grecia"], "Albania": ["al", "Albania"], "Turkey": ["tr", "Turquía"],
  "Andorra": ["ad", "Andorra"], "Gibraltar": ["gi", "Gibraltar"], "Malta": ["mt", "Malta"], "Cyprus": ["cy", "Chipre"],
  "Monaco": ["mc", "Mónaco"], "San Marino": ["sm", "San Marino"], "Vatican": ["va", "Vaticano"], "Liechtenstein": ["li", "Liechtenstein"],
};
// Colores fuertes para los países del juego; el resto, en tonos de papel.
const COLORES = {
  de: "#8c99a6", pl: "#c46a72", fi: "#7f9cc0", su: "#c08f6e", fr: "#93ad84", vi: "#c4c592", gb: "#b8a3c4", it: "#d0b070",
  es: "#e2d3a6", pt: "#d6c9a4", ie: "#d9d0b2", is: "#ddd3b6", be: "#e0d4b0", nl: "#d4c8a2", lu: "#d9cda8", ch: "#e4dabb",
  dk: "#dcd0ac", no: "#e0d6b6", se: "#d3c7a0", ee: "#ddd2ae", lv: "#d2c69f", lt: "#e2d7b4", sk: "#d8cca6", hu: "#e3d8b3",
  ro: "#d5c9a3", bg: "#e1d6b2", yu: "#dbcfab", gr: "#d4c8a1", al: "#d0b070", tr: "#dfd4b0",
};
const PAPEL = "#e9e0c8";
// Zonas que se pintan del color de otro país: anexiones de hecho (Dánzig) y protectorados.
const COMO = { dz: "de", gi: "gb", mt: "gb", cy: "gb" };
// Dónde va el nombre cuando el centro de la pieza queda tapado o fuera de la vista ([lat, lon]).
const ROTULOS = {
  su: [54.5, 33.5], no: [61.3, 9.0], pl: [51.0, 22.3], fi: [62.4, 25.5], de: [51.3, 10.3], se: [60.0, 14.8],
  gb: [52.6, -1.6], gg: [51.0, 21.6], vi: [45.4, 3.0], fr: [47.6, 1.0],
};

// Las fotos: [fecha, nombre para mostrar, archivo, qué cambia].
const FOTOS = [
  ["1939-09-01", "1 de septiembre de 1939", "1939-04"],
  ["1939-10-31", "31 de octubre de 1939", "1939-10"],
  ["1940-04-30", "30 de abril de 1940", "1940-04"],
  // Julio de 1940 no está en la fuente: es la de abril de 1940 con el oeste de abril de 1941
  // (Francia ocupada y Vichy, Bélgica, Países Bajos, Luxemburgo; Alsacia y Lorena, anexadas de hecho).
  ["1940-07-01", "julio de 1940", "1940-04", "1941-04"],
];
const DEL_OESTE = ["France", "Vichy France", "Belgium", "Netherlands", "Luxembourg"];

// --- Geometría ---
const comoMulti = (g) => (g.type === "Polygon" ? [g.coordinates] : g.coordinates);
const caja = [[[OESTE, SUR], [ESTE, SUR], [ESTE, NORTE], [OESTE, NORTE], [OESTE, SUR]]];
const cajaOeste = [[[OESTE, SUR], [9, SUR], [9, NORTE], [OESTE, NORTE], [OESTE, SUR]]];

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
const mezclar = (a, b, t) => {
  const c = (h, i) => parseInt(h.slice(1 + 2 * i, 3 + 2 * i), 16);
  return "#" + [0, 1, 2].map((i) => Math.round(c(a, i) * (1 - t) + c(b, i) * t).toString(16).padStart(2, "0")).join("");
};

// Quién manda en una zona ocupada, según «Foreign_Po» («German-occupied», «Italian Protectorate»...).
function ocupante(texto) {
  if (/^German/i.test(texto || "")) return "de";
  if (/^Italian/i.test(texto || "")) return "it";
  if (/^Soviet/i.test(texto || "")) return "su";
  return null;
}

const mapa = leer(path.join(raiz, "game", "data", "mapa_europa.json"));
const tierra = mapa.tierras.map((plano) => {
  const anillo = [];
  for (let i = 0; i < plano.length; i += 2) anillo.push([plano[i], plano[i + 1]]);
  anillo.push(anillo[0]);
  return [anillo];
});

const cache = {};
function rasgos(archivo) {
  if (!cache[archivo]) cache[archivo] = leer(path.join(carpeta, archivo + ".geojson")).features.filter((f) => f.geometry);
  return cache[archivo];
}

function armarFoto([fecha, nombreFecha, archivo, archivoOeste]) {
  let lista = rasgos(archivo).map((f) => ({ nombre: f.properties.Name, ocupa: f.properties.Foreign_Po, geo: comoMulti(f.geometry) }));
  if (archivoOeste) {
    const nuevos = rasgos(archivoOeste).filter((f) => DEL_OESTE.includes(f.properties.Name))
      .map((f) => ({ nombre: f.properties.Name, ocupa: f.properties.Foreign_Po, geo: comoMulti(f.geometry) }));
    const alemaniaOeste = pc.intersection(comoMulti(rasgos(archivoOeste).find((f) => f.properties.Name === "Germany").geometry), cajaOeste);
    const tapa = pc.union(...nuevos.map((n) => n.geo), alemaniaOeste);
    lista = lista.filter((r) => !DEL_OESTE.includes(r.nombre)).map((r) => ({ ...r, geo: pc.difference(r.geo, tapa) }));
    lista.find((r) => r.nombre === "Germany").geo = pc.union(lista.find((r) => r.nombre === "Germany").geo, alemaniaOeste);
    lista.push(...nuevos);
  }
  const regiones = [];
  let puntos = 0;
  for (const r of lista) {
    const datos = NOMBRES[r.nombre];
    if (!datos) { console.warn(`${fecha}: sin nombre para «${r.nombre}»`); continue; }
    let [id, nombre] = datos;
    const dentro = pc.intersection(r.geo, caja);
    if (dentro.length === 0) continue;
    const recortada = pc.intersection(dentro, tierra);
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
    // Color: el propio; las zonas ocupadas, el del ocupante aclarado (se ve que no es su país).
    const manda = ocupante(r.ocupa) || COMO[id] || id;
    let color = COLORES[manda] || PAPEL;
    const ocupado = manda !== id && !COMO[id];
    if (ocupado) color = mezclar(color, PAPEL, 0.45);
    if (id === "fr" && ocupado) nombre = "Francia ocupada";
    const grande = piezas.reduce((a, b) => (b.length > a.length ? b : a));
    let sx = 0, sy = 0;
    for (let i = 0; i < grande.length; i += 2) { sx += grande[i]; sy += grande[i + 1]; }
    const n = grande.length / 2;
    regiones.push({ id, nombre, manda, ocupado, color, rotulo: ROTULOS[id] || [red(sy / n), red(sx / n)], poligonos: piezas });
  }
  console.log(`${fecha}: ${regiones.length} regiones, ${puntos} puntos`);
  return { fecha, nombre: nombreFecha, regiones };
}

const resultado = {
  fuente: "M. De Groot y otros, «European border changes during World War II, 1938-1945», capas de ArcGIS Online (WWII_Borders_April_1939, _1940, _1941 y October_31_1939). Reuso educativo; uso comercial prohibido. Costas de Natural Earth (dominio público).",
  nota: "Una foto por momento de la campaña. La fuente marca anexiones como polígonos y ocupaciones como dato: las zonas ocupadas van del color del ocupante, aclarado. «julio de 1940» combina abril de 1940 con el oeste de abril de 1941. «rotulo» es [latitud, longitud]. Generado con tools/fronteras/fronteras.js: no editar a mano.",
  estados: FOTOS.map(armarFoto),
};
const destino = path.join(raiz, "game", "data", "fronteras.json");
fs.writeFileSync(destino, JSON.stringify(resultado));
console.log(`Listo: ${fs.statSync(destino).size} bytes → ${destino}`);
