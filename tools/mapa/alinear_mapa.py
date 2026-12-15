"""Alinea las costas reales (data/mapa_europa.json, Natural Earth) con el mapa pintado de Gemini.

El mapa de fondo es un dibujo: sus costas se parecen a las reales, pero no están en una
proyección exacta. Este script busca una deformación suave (placa delgada) que lleva (longitud, latitud) a un
pixel del dibujo, tal que las costas reales caigan sobre las costas pintadas (ICP: cada punto de
costa real se empareja con el pixel de costa pintada más cercano y se reajusta), anclada en puntos de control leídos a ojo.

Uso:  python tools/mapa/alinear_mapa.py <mapa.jpeg> [vista_previa.png]
Escribe game/assets/mapa/fondo.jpg, game/assets/mapa/tierra.png (máscara de tierra) y
game/data/mapa_fondo.json (marco y deformación). Necesita Pillow y numpy.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
DATOS = RAIZ / "game" / "data"
ASSETS = RAIZ / "game" / "assets" / "mapa"

# Zona del dibujo que es mapa (sin el borde de papel), en pixeles del original de 1449 × 2576.
MARCO = (40, 50, 1415, 2540)
UMBRAL_TIERRA = 45
ACHIQUE_FRONTERAS = 12  # pixeles del original  # rojo menos azul: el mar es gris azulado, la tierra es ocre

# Puntos de control leídos a ojo en el dibujo: (longitud, latitud) → pixel del original.
# Anclan el ajuste; después las costas lo afinan solas.
PUNTOS = [
    ((25.78, 71.17), (1010, 122)),   # cabo Norte
    ((24.15, 65.85), (945, 500)),    # Tornio, fondo del golfo de Botnia
    ((32.4, 67.15), (1190, 420)),    # Kandalaksha
    ((30.3, 59.93), (1140, 825)),    # San Petersburgo
    ((31.5, 60.9), (1175, 775)),     # lago Ladoga
    ((20.0, 60.2), (860, 810)),      # Åland
    ((18.1, 59.3), (800, 860)),      # Estocolmo
    ((18.5, 57.5), (820, 955)),      # Gotland
    ((16.6, 56.7), (770, 990)),      # Öland
    ((24.1, 57.0), (965, 970)),      # Riga
    ((24.9, 60.17), (1020, 808)),    # Helsinki
    ((24.75, 59.44), (1020, 850)),   # Tallin
    ((10.6, 57.74), (605, 855)),     # Skagen
    ((14.9, 55.1), (725, 1070)),     # Bornholm
    ((18.65, 54.4), (840, 1110)),    # Gdańsk
    ((7.05, 57.98), (520, 925)),     # Lindesnes
    ((5.3, 60.4), (460, 760)),       # Bergen
    ((12.1, 67.8), (660, 385)),      # Lofoten
    ((-5.7, 50.07), (175, 1310)),    # Land's End
    ((-3.37, 58.67), (230, 885)),    # Dunnet Head
    ((-1.3, 60.3), (290, 800)),      # Shetland
    ((-9.8, 51.45), (55, 1245)),     # Mizen Head
    ((-7.4, 55.38), (130, 1060)),    # Malin Head
    ((1.76, 52.48), (378, 1185)),    # Lowestoft
    ((1.35, 51.13), (360, 1255)),    # Dover
    ((4.76, 52.96), (460, 1155)),    # Den Helder
    ((-4.5, 54.2), (205, 1110)),     # isla de Man
    ((-4.8, 48.4), (195, 1380)),     # punta de Bretaña
    ((-9.3, 43.0), (75, 1620)),      # Finisterre
    ((-7.7, 43.8), (100, 1585)),     # Estaca de Bares
    ((-1.5, 43.5), (285, 1590)),     # Bayona
    ((-9.5, 38.8), (70, 1820)),      # cabo da Roca
    ((-9.0, 37.0), (80, 1905)),      # cabo San Vicente
    ((-5.35, 36.14), (170, 1950)),   # Gibraltar
    ((-2.2, 36.7), (290, 1895)),     # cabo de Gata
    ((0.2, 38.7), (345, 1735)),      # cabo de la Nao
    ((3.3, 42.3), (410, 1630)),      # cabo de Creus
    ((5.3, 43.3), (480, 1630)),      # Marsella
    ((8.9, 44.4), (550, 1580)),      # Génova
    ((3.0, 39.6), (405, 1785)),      # Mallorca
    ((9.4, 43.0), (578, 1635)),      # norte de Córcega
    ((8.9, 38.9), (570, 1820)),      # sur de Cerdeña
    ((12.3, 45.4), (660, 1525)),     # Venecia
    ((18.4, 39.8), (825, 1785)),     # tacón de Italia
    ((15.65, 38.0), (755, 1860)),    # Reggio
    ((12.4, 37.8), (665, 1870)),     # Marsala
    ((15.1, 36.7), (735, 1915)),     # cabo Passero
    ((22.5, 36.4), (940, 1935)),     # cabo Matapán
    ((23.6, 35.5), (960, 1970)),     # oeste de Creta
    ((26.3, 35.2), (1040, 1965)),    # este de Creta
    ((22.9, 40.6), (950, 1755)),     # Tesalónica
    ((30.7, 46.5), (1175, 1470)),    # Odesa
    ((33.5, 44.6), (1245, 1570)),    # Sebastopol
    ((36.5, 45.3), (1295, 1525)),    # estrecho de Kerch
    ((29.6, 45.2), (1110, 1545)),    # delta del Danubio
    ((27.9, 43.2), (1085, 1630)),    # Varna
    ((29.0, 41.1), (1115, 1720)),    # Bósforo
    ((26.4, 40.1), (1050, 1750)),    # Dardanelos
    ((35.1, 42.0), (1260, 1680)),    # Sinop
    ((28.2, 36.2), (1080, 1940)),    # Rodas
]

# Grilla que se guarda: oeste, sur, este, norte, paso (grados).
GRILLA = (-14.0, 32.0, 44.0, 73.0, 0.5)

# Normalización de (lon, lat) para que el ajuste sea estable.
LON0, LON_ESC = 15.0, 30.0
LAT0, LAT_ESC = 52.0, 20.0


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
    datos = json.loads((DATOS / "mapa_europa.json").read_text())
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
    img = Image.open(sys.argv[1]).convert("RGB")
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

    # La deformación se guarda como grilla: el juego interpola entre sus nudos.
    lons = np.arange(GRILLA[0], GRILLA[2] + 1e-6, GRILLA[4])
    lats = np.arange(GRILLA[1], GRILLA[3] + 1e-6, GRILLA[4])
    lo, la = np.meshgrid(lons, lats)
    nudos = placa(np.stack([lo.ravel(), la.ravel()], 1))

    ASSETS.mkdir(parents=True, exist_ok=True)
    img.save(ASSETS / "fondo.jpg", quality=88)
    # Máscaras (blanco con transparencia): «tierra» recorta los colores de los países y
    # «tierra_adentro», unos pixeles más chica, recorta las fronteras para que no se vean
    # pegadas a la costa pintada (las costas reales y las pintadas no calzan del todo).
    for nombre, achique in (("tierra", 0), ("tierra_adentro", ACHIQUE_FRONTERAS)):
        m = tierra.copy()
        for _ in range(achique):
            m = m & np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)
        alfa = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
        blanco = Image.new("L", alfa.size, 255)
        Image.merge("LA", (blanco, alfa)).save(ASSETS / f"{nombre}.png", optimize=True)
    salida = {
        "nota": "Generado con tools/mapa/alinear_mapa.py: no editar a mano. «nudos» lleva (longitud, latitud) a un pixel de «imagen»: una grilla de «filas» × «columnas» nudos desde (oeste, sur), cada «paso» grados, fila por fila de sur a norte, dos números (x, y) por nudo. Entre nudos se interpola.",
        "imagen": "res://assets/mapa/fondo.jpg",
        "tierra": "res://assets/mapa/tierra.png",
        "tierra_adentro": "res://assets/mapa/tierra_adentro.png",
        "tamano": [img.width, img.height],
        "marco": list(MARCO),
        "grilla": {"oeste": GRILLA[0], "sur": GRILLA[1], "columnas": len(lons), "filas": len(lats), "paso": GRILLA[4]},
        "nudos": [round(float(v), 1) for v in nudos.ravel()],
    }
    (DATOS / "mapa_fondo.json").write_text(json.dumps(salida, ensure_ascii=False, indent=2) + "\n")

    if len(sys.argv) > 2:
        vista = img.copy()
        dib = ImageDraw.Draw(vista)
        datos = json.loads((DATOS / "mapa_europa.json").read_text())
        for plano in datos["tierras"]:
            p = placa(np.array(plano, float).reshape(-1, 2))
            dib.line([tuple(q) for q in p] + [tuple(p[0])], fill=(220, 0, 0), width=3)
        vista.save(sys.argv[2])


if __name__ == "__main__":
    main()
