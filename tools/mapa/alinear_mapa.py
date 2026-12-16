"""Alinea las costas reales (Natural Earth) con un mapa pintado de Gemini: uno por frente.

El mapa de fondo es un dibujo: sus costas se parecen a las reales, pero no están en una
proyección exacta. Este script busca una deformación suave (placa delgada) que lleva (longitud, latitud) a un
pixel del dibujo, tal que las costas reales caigan sobre las costas pintadas (ICP: cada punto de
costa real se empareja con el pixel de costa pintada más cercano y se reajusta), anclada en puntos de control leídos a ojo.
Los puntos, el marco y los límites de cada frente están en tools/mapa/frentes_mapa.py.

Uso:  python tools/mapa/alinear_mapa.py <frente> <mapa.png> [vista_previa.png]
Escribe game/assets/mapa/[<carpeta>/]fondo.jpg, tierra.png y tierra_adentro.png (máscaras de tierra)
y game/data/<datos> (marco y deformación). Las costas (game/data/<costas>) salen antes de
tools/mapa/costas.py. Necesita Pillow y numpy.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
DATOS = RAIZ / "game" / "data"
ASSETS = RAIZ / "game" / "assets" / "mapa"

UMBRAL_TIERRA = 45  # rojo menos azul: el mar es gris azulado, la tierra es ocre
ACHIQUE_FRONTERAS = 12  # pixeles del original

sys.path.insert(0, str(Path(__file__).resolve().parent))
from frentes_mapa import FRENTES  # noqa: E402

FRENTE = FRENTES[sys.argv[1]] if len(sys.argv) > 2 and sys.argv[1] in FRENTES else None
if FRENTE is None:
    sys.exit(__doc__)
MARCO = FRENTE["marco"]
PUNTOS = FRENTE["puntos"]
GRILLA = FRENTE["grilla"]
LON0, LON_ESC, LAT0, LAT_ESC = FRENTE["centro"]
CARPETA = ASSETS / FRENTE["carpeta"] if FRENTE["carpeta"] else ASSETS
RUTA_RES = "res://assets/mapa/" + (FRENTE["carpeta"] + "/" if FRENTE["carpeta"] else "")


def normalizar(lonlat):
    lonlat = np.asarray(lonlat, float)
    return np.stack([(lonlat[..., 0] - LON0) / LON_ESC, (lonlat[..., 1] - LAT0) / LAT_ESC], -1)


def nucleo(a, b):
    d2 = ((a[:, None, :] - b[None, :, :]) ** 2).sum(-1)
    return np.where(d2 > 0, 0.5 * d2 * np.log(np.maximum(d2, 1e-12)), 0.0)


class Placa:
    """Placa delgada (thin-plate spline) suavizada de (lon, lat) a pixel."""

    def __init__(self, lonlat, px, suavidad):
        self.c = normalizar(lonlat)
        n = len(self.c)
        K = nucleo(self.c, self.c) + np.diag(suavidad)
        P = np.hstack([np.ones((n, 1)), self.c])
        A = np.zeros((n + 3, n + 3))
        A[:n, :n] = K
        A[:n, n:] = P
        A[n:, :n] = P.T
        b = np.zeros((n + 3, 2))
        b[:n] = px
        sol = np.linalg.solve(A, b)
        self.w, self.a = sol[:n], sol[n:]

    def __call__(self, lonlat):
        q = normalizar(lonlat).reshape(-1, 2)
        salida = []
        for i in range(0, len(q), 4000):
            t = q[i:i + 4000]
            salida.append(nucleo(t, self.c) @ self.w + np.hstack([np.ones((len(t), 1)), t]) @ self.a)
        return np.vstack(salida)


def mascara_tierra(img: Image.Image) -> np.ndarray:
    suave = np.array(img.filter(ImageFilter.BoxBlur(3))).astype(int)
    tierra = (suave[..., 0] - suave[..., 2]) >= UMBRAL_TIERRA
    x0, y0, x1, y1 = MARCO
    fuera = np.ones_like(tierra)
    fuera[y0:y1, x0:x1] = False
    tierra[fuera] = False
    return tierra


def costa_pintada(tierra: np.ndarray) -> np.ndarray:
    borde = tierra & ~(np.roll(tierra, 1, 0) & np.roll(tierra, -1, 0) & np.roll(tierra, 1, 1) & np.roll(tierra, -1, 1))
    x0, y0, x1, y1 = MARCO
    borde[:y0 + 3] = False
    borde[y1 - 3:] = False
    borde[:, :x0 + 3] = False
    borde[:, x1 - 3:] = False
    ys, xs = np.nonzero(borde)
    return np.stack([xs, ys], 1).astype(float)


def costa_real(paso_grados=0.15):
    datos = json.loads((DATOS / FRENTE["costas"]).read_text())
    puntos = []
    for plano in datos["tierras"]:
        p = np.array(plano, float).reshape(-1, 2)
        if len(p) < 12:  # islitas: no ayudan
            continue
        cerrado = np.vstack([p, p[:1]])
        for a, b in zip(cerrado[:-1], cerrado[1:]):
            n = max(1, int(np.hypot(*(b - a)) / paso_grados))
            for t in np.linspace(0, 1, n, endpoint=False):
                puntos.append(a + (b - a) * t)
    return np.array(puntos)


def mas_cercano(origen, destino, trozo=2000):
    """Para cada punto de origen, el índice del destino más cercano y su distancia."""
    idx = np.empty(len(origen), int)
    dist = np.empty(len(origen))
    d2_dest = (destino ** 2).sum(1)
    for i in range(0, len(origen), trozo):
        o = origen[i:i + trozo]
        d2 = (o ** 2).sum(1)[:, None] - 2 * o @ destino.T + d2_dest[None, :]
        j = d2.argmin(1)
        idx[i:i + trozo] = j
        dist[i:i + trozo] = np.sqrt(np.maximum(d2[np.arange(len(o)), j], 0))
    return idx, dist


def main():
    img = Image.open(sys.argv[2]).convert("RGB")
    tierra = mascara_tierra(img)
    pintada = costa_pintada(tierra)
    pintada = pintada[:: max(1, len(pintada) // 25000)]
    real = costa_real()
    x0, y0, x1, y1 = MARCO

    anclas = np.array([p[0] for p in PUNTOS], float)
    destinos = np.array([p[1] for p in PUNTOS], float)
    placa = Placa(anclas, destinos, np.full(len(anclas), 1e-3))
    for vuelta, (tope, suave) in enumerate([(40, 3.0), (30, 1.0), (22, 0.5), (16, 0.3), (12, 0.2), (10, 0.2)]):
        en_dibujo = placa(real)
        dentro = (en_dibujo[:, 0] > x0) & (en_dibujo[:, 0] < x1) & (en_dibujo[:, 1] > y0) & (en_dibujo[:, 1] < y1)
        j, d = mas_cercano(en_dibujo[dentro], pintada)
        buenos = d < tope
        cuales = np.nonzero(buenos)[0][::4]
        lonlat = np.vstack([anclas, real[dentro][cuales]])
        px = np.vstack([destinos, pintada[j[cuales]]])
        suavidad = np.concatenate([np.full(len(anclas), suave * 0.1), np.full(len(cuales), suave)])
        placa = Placa(lonlat, px, suavidad)
        print(f"vuelta {vuelta}: emparejados {buenos.sum()}/{dentro.sum()}, distancia mediana {np.median(d[buenos]):.1f} px")

    en_dibujo = placa(real)
    dentro = (en_dibujo[:, 0] > x0) & (en_dibujo[:, 0] < x1) & (en_dibujo[:, 1] > y0) & (en_dibujo[:, 1] < y1)
    _, d = mas_cercano(en_dibujo[dentro], pintada)
    print(f"final: distancia mediana {np.median(d):.1f} px, p90 {np.percentile(d, 90):.1f} px")
    error_anclas = np.hypot(*(placa(anclas) - destinos).T)
    print(f"puntos de control: error medio {error_anclas.mean():.1f} px, máximo {error_anclas.max():.1f} px")
    for k in np.argsort(-error_anclas)[:5]:
        print(f"  ({anclas[k][0]:.2f}, {anclas[k][1]:.2f}) quedó a {error_anclas[k]:.0f} px de ({destinos[k][0]:.0f}, {destinos[k][1]:.0f})")

    # La deformación se guarda como grilla: el juego interpola entre sus nudos.
    lons = np.arange(GRILLA[0], GRILLA[2] + 1e-6, GRILLA[4])
    lats = np.arange(GRILLA[1], GRILLA[3] + 1e-6, GRILLA[4])
    lo, la = np.meshgrid(lons, lats)
    nudos = placa(np.stack([lo.ravel(), la.ravel()], 1))

    CARPETA.mkdir(parents=True, exist_ok=True)
    img.save(CARPETA / "fondo.jpg", quality=88)
    # Máscaras (blanco con transparencia): «tierra» recorta los colores de los países y
    # «tierra_adentro», unos pixeles más chica, recorta las fronteras para que no se vean
    # pegadas a la costa pintada (las costas reales y las pintadas no calzan del todo).
    for nombre, achique in (("tierra", 0), ("tierra_adentro", ACHIQUE_FRONTERAS)):
        m = tierra.copy()
        for _ in range(achique):
            m = m & np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)
        alfa = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
        blanco = Image.new("L", alfa.size, 255)
        Image.merge("LA", (blanco, alfa)).save(CARPETA / f"{nombre}.png", optimize=True)
    salida = {
        "nota": "Generado con tools/mapa/alinear_mapa.py: no editar a mano. «nudos» lleva (longitud, latitud) a un pixel de «imagen»: una grilla de «filas» × «columnas» nudos desde (oeste, sur), cada «paso» grados, fila por fila de sur a norte, dos números (x, y) por nudo. Entre nudos se interpola.",
        "imagen": RUTA_RES + "fondo.jpg",
        "tierra": RUTA_RES + "tierra.png",
        "tierra_adentro": RUTA_RES + "tierra_adentro.png",
        "tamano": [img.width, img.height],
        "marco": list(MARCO),
        "limites": list(FRENTE["limites"]),
        **({"vista": list(FRENTE["vista"])} if "vista" in FRENTE else {}),
        "grilla": {"oeste": GRILLA[0], "sur": GRILLA[1], "columnas": len(lons), "filas": len(lats), "paso": GRILLA[4]},
        "nudos": [round(float(v), 1) for v in nudos.ravel()],
    }
    (DATOS / FRENTE["datos"]).write_text(json.dumps(salida, ensure_ascii=False, indent=2) + "\n")

    if len(sys.argv) > 3:
        vista = img.copy()
        dib = ImageDraw.Draw(vista)
        datos = json.loads((DATOS / FRENTE["costas"]).read_text())
        for plano in datos["tierras"]:
            p = placa(np.array(plano, float).reshape(-1, 2))
            dib.line([tuple(q) for q in p] + [tuple(p[0])], fill=(220, 0, 0), width=3)
        vista.save(sys.argv[3])


if __name__ == "__main__":
    main()
