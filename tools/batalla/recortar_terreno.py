"""Recorta las hojas de terreno de Gemini del 2026-12-16 (fondo magenta) para las batallas.

Uso:  python tools/batalla/recortar_terreno.py desierto <hoja.png>   (2048 × 2048: 6 casillas y 4 objetos)
      python tools/batalla/recortar_terreno.py obras <hoja.png>      (2816 × 1408: búnkeres, lomas y ruinas)
      python tools/batalla/recortar_terreno.py aviones <hoja.png>    (2496 × 1662: 6 aviones vistos desde arriba)

Escribe en game/assets/batalla/:
- «suelo_<nombre>.png» (296 × 152): la cara de arriba de una casilla, como suelo_pasto.png. Las
  casillas de la hoja tienen una punta arriba y las del juego un lado plano, así que se usa un
  rectángulo de adentro de la cara (mapa_hex.gd lo pega sobre el hexágono del juego).
- «objeto_<nombre>.png» (210 × 230): un objeto que va encima de una casilla, con el centro de su
  suelo en el punto (105, 160), como objeto_bosque.png.
- «avion_<nombre>.png»: un avión con la nariz hacia arriba a la derecha (45°).
Necesita Pillow y numpy.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "interfaz"))
from recortar_hoja import recortar  # noqa: E402
from recortar_hoja_fichas import figuras, sola, sombra  # noqa: E402

BATALLA = Path(__file__).resolve().parents[2] / "game" / "assets" / "batalla"
SUELO = (296, 152)
LIENZO = (210, 230)
ANCLA = (105, 160)

# Casillas: la caja de cada casilla en la hoja (x0, y0). De la cara de arriba se usa un
# rectángulo que no toca los bordes: x0+89 a x0+479, y0+158 a y0+358. La sexta (pozo con
# palmeras) no se usa, porque las palmeras salen de la cara.
CASILLAS = {
    "arena": (96, 160),
    "huellas": (736, 160),
    "pedregoso": (1384, 160),
    "duna": (96, 784),
    "matorral": (736, 784),
}
# Objetos: caja en la hoja y (ancho, alto) máximos en el lienzo. El suelo de cada objeto
# queda con su centro en ANCLA; «pie» es cuánto baja el dibujo desde ANCLA.
OBJETOS = {
    "desierto": {
        "posicion": ((60, 1520, 630, 1890), (150, 120), 40),
        "rocas": ((630, 1520, 1140, 1860), (140, 120), 38),
        "palmeras": ((1100, 1400, 1490, 1860), (120, 170), 36),
        "carpa": ((1476, 1500, 1990, 1880), (140, 120), 38),
    },
    "obras": {
        "bunker": ((24, 160, 672, 592), (150, 120), 40),
        "casamata": ((720, 104, 1376, 600), (150, 130), 40),
        "trinchera": ((1464, 128, 2072, 608), (156, 126), 40),
        "loma": ((2136, 200, 2784, 552), (160, 100), 40),
        "loma_rocosa": ((24, 824, 688, 1288), (156, 130), 40),
        "crateres": ((728, 864, 1384, 1296), (158, 112), 42),
        "alambre": ((1440, 840, 2080, 1280), (150, 112), 40),
        "ruinas": ((2136, 800, 2792, 1304), (150, 140), 42),
    },
}
AVIONES = {
    "wildcat": (48, 64, 808, 800),
    "dauntless": (856, 48, 1640, 816),
    "hurricane": (1696, 64, 2464, 800),
    "stuka": (32, 864, 824, 1616),
    "zero": (864, 864, 1640, 1624),
    "il2": (1680, 872, 2464, 1624),
}
LARGO_AVION = 240  # px de la diagonal más larga


def casillas(hoja: np.ndarray) -> None:
    img = Image.fromarray(hoja)
    for nombre, (x0, y0) in CASILLAS.items():
        cara = img.crop((x0 + 89, y0 + 158, x0 + 479, y0 + 358)).resize(SUELO, Image.LANCZOS).convert("RGBA")
        cara.save(BATALLA / f"suelo_{nombre}.png")
        print("suelo", nombre)


def sin_rosado(img: Image.Image) -> Image.Image:
    """En la hoja del desierto, la arena del borde de cada objeto se mezcla con el magenta y
    queda rosada. Separa la mezcla: la parte magenta pasa a transparencia (la arena tiene
    menos azul que verde, y el magenta 255 más)."""
    a = np.array(img).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    f = np.clip((b - g + 30.0) / 285.0, 0.0, 1.0)
    f[b - g <= 0] = 0.0
    queda = np.maximum(1.0 - f, 1e-3)
    for i, m in enumerate((255.0, 0.0, 255.0)):
        a[..., i] = np.clip((a[..., i] - f * m) / queda, 0, 255)
    a[..., 3] *= 1.0 - f
    # Lo que sigue con más azul que verde (arena nunca) es el borde rosado: se apaga.
    claro = (r + g + b) > 240
    a[..., 3] *= np.where(claro, np.clip((g - b + 6.0) / 24.0, 0.0, 1.0), 1.0)
    a[a[..., 3] < 10, 3] = 0
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def objetos(hoja: np.ndarray, cual: str) -> None:
    etiquetas = figuras(hoja)
    for nombre, (caja, maximo, pie) in OBJETOS[cual].items():
        img = sombra(recortar(sola(hoja, etiquetas, caja), caja, 1.0))
        if cual == "desierto":
            img = sin_rosado(img)
        escala = min(maximo[0] / img.width, maximo[1] / img.height)
        img = img.resize((round(img.width * escala), round(img.height * escala)), Image.LANCZOS)
        lienzo = Image.new("RGBA", LIENZO, (0, 0, 0, 0))
        lienzo.paste(img, (ANCLA[0] - img.width // 2, ANCLA[1] + pie - img.height), img)
        lienzo.save(BATALLA / f"objeto_{nombre}.png")
        print("objeto", nombre, img.size)


def aviones(hoja: np.ndarray) -> None:
    etiquetas = figuras(hoja)
    for nombre, caja in AVIONES.items():
        img = sombra(recortar(sola(hoja, etiquetas, caja), caja, 1.0))
        escala = LARGO_AVION / max(img.width, img.height)
        img = img.resize((round(img.width * escala), round(img.height * escala)), Image.LANCZOS)
        # Sin la sombra de la hoja: el juego dibuja la suya en el suelo.
        a = np.array(img)
        a[(a[..., :3].max(2) < 8) & (a[..., 3] < 200), 3] = 0
        Image.fromarray(a, "RGBA").save(BATALLA / f"avion_{nombre}.png")
        print("avion", nombre, img.size)


def main():
    cual, ruta = sys.argv[1], sys.argv[2]
    hoja = np.array(Image.open(ruta).convert("RGB"))
    if cual == "desierto":
        casillas(hoja)
        objetos(hoja, cual)
    elif cual == "obras":
        objetos(hoja, cual)
    elif cual == "aviones":
        aviones(hoja)


if __name__ == "__main__":
    main()
