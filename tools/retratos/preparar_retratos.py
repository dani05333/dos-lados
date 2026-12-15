"""Recorta y tiñe en sepia las fotos de las personas del libro de la guerra.

Uso:  python tools/retratos/preparar_retratos.py <carpeta con los originales>

Los originales se bajan a mano desde Wikimedia Commons (la página de cada uno está en
docs/creditos-retratos.md) y se guardan con el nombre de la tabla de abajo.
Sale un PNG cuadrado de 256 px por persona en game/assets/retratos/.
El marco dorado y el recorte redondo los dibuja el juego (scripts/inicio/libro.gd).
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

# id: (archivo original, centro x, centro y, lado), en píxeles del original.
RECORTES = {
    "guderian": ("guderian.jpg", 282, 210, 290),
}

LADO = 256
SALIDA = Path(__file__).resolve().parents[2] / "game" / "assets" / "retratos"


def sepia(imagen: Image.Image) -> Image.Image:
    gris = ImageOps.grayscale(imagen)
    gris = ImageOps.autocontrast(gris, cutoff=1)
    # Papel viejo: negros cafés y blancos crema, como las fotos del resto del juego.
    return ImageOps.colorize(gris, black="#2a1d12", mid="#8a6a46", white="#f1e2c0")


def viñeta(imagen: Image.Image) -> Image.Image:
    mascara = Image.new("L", imagen.size, 0)
    margen = int(imagen.width * 0.06)
    ImageDraw.Draw(mascara).ellipse((margen, margen, imagen.width - margen, imagen.height - margen), fill=255)
    mascara = mascara.filter(ImageFilter.GaussianBlur(imagen.width * 0.12))
    oscuro = ImageEnhance.Brightness(imagen).enhance(0.55)
    return Image.composite(imagen, oscuro, mascara)


def preparar(carpeta: Path) -> None:
    SALIDA.mkdir(parents=True, exist_ok=True)
    for id_persona, (archivo, cx, cy, lado) in RECORTES.items():
        original = Image.open(carpeta / archivo).convert("RGB")
        medio = lado / 2
        caja = (round(cx - medio), round(cy - medio), round(cx + medio), round(cy + medio))
        cara = original.crop(caja).resize((LADO, LADO), Image.LANCZOS)
        cara = viñeta(sepia(cara))
        cara.save(SALIDA / f"{id_persona}.png", optimize=True)
        print("listo", id_persona)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    preparar(Path(sys.argv[1]))
