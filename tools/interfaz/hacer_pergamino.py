"""Dibuja el pergamino de «Fuentes y créditos» (papel envejecido con cuatro remaches).

Uso:  python tools/interfaz/hacer_pergamino.py
Escribe game/assets/interfaz/pergamino.png (560 × 720). Es dibujo propio, hecho con ruido:
manchas suaves, orillas más oscuras y un poco gastadas, y un remache en cada esquina.
En el juego se estira en 9 partes (márgenes de 70 px, ver Marcos.MARGENES).
Necesita Pillow y numpy.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SALIDA = Path(__file__).resolve().parents[2] / "game" / "assets" / "interfaz" / "pergamino.png"
ANCHO, ALTO = 560, 720
PAPEL = np.array([236.0, 222.0, 186.0])
ORILLA = np.array([176.0, 140.0, 92.0])


def ruido(semilla: int, suave: float) -> np.ndarray:
    azar = np.random.default_rng(semilla).random((ALTO, ANCHO)) * 255
    img = Image.fromarray(azar.astype(np.uint8)).filter(ImageFilter.GaussianBlur(suave))
    a = np.array(img).astype(float)
    return (a - a.mean()) / (a.std() + 1e-6)


def main():
    yy, xx = np.mgrid[0:ALTO, 0:ANCHO]
    # Distancia a la orilla más cercana, con la orilla un poco irregular.
    borde = np.minimum.reduce([xx, yy, ANCHO - 1 - xx, ALTO - 1 - yy]).astype(float)
    borde += ruido(1, 9) * 2.2
    manchas = ruido(2, 40) * 0.5 + ruido(3, 12) * 0.3 + ruido(4, 2) * 0.2
    oscuro = np.clip(1.0 - borde / 60.0, 0, 1) ** 1.6 * 0.85 + np.clip(manchas, 0, None) * 0.12
    color = PAPEL[None, None, :] * (1 - oscuro[..., None]) + ORILLA[None, None, :] * oscuro[..., None]
    color += ruido(5, 0.6)[..., None] * 4.0
    alfa = np.clip((borde - 3.0) * 120, 0, 255)
    img = Image.fromarray(np.dstack([np.clip(color, 0, 255), alfa]).astype(np.uint8), "RGBA")

    # Una sombra fina alrededor para que se despegue del mapa.
    sombra = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sombra).rounded_rectangle((4, 6, ANCHO - 3, ALTO - 2), 10, fill=(30, 20, 10, 110))
    sombra = sombra.filter(ImageFilter.GaussianBlur(6))
    sombra.alpha_composite(img)
    img = sombra

    d = ImageDraw.Draw(img)
    for cx, cy in [(30, 30), (ANCHO - 30, 30), (30, ALTO - 30), (ANCHO - 30, ALTO - 30)]:
        d.ellipse((cx - 11, cy - 10, cx + 11, cy + 12), fill=(60, 44, 28, 150))
        d.ellipse((cx - 10, cy - 10, cx + 10, cy + 10), fill=(74, 70, 64, 255), outline=(36, 32, 28, 255), width=2)
        d.ellipse((cx - 6, cy - 7, cx + 3, cy + 1), fill=(150, 146, 136, 255))
        d.ellipse((cx - 4, cy - 5, cx, cy - 2), fill=(210, 206, 196, 255))
    img.save(SALIDA)
    print(SALIDA)


if __name__ == "__main__":
    main()
