"""Dibuja los íconos de sonido (parlante con ondas, y parlante tachado) en el estilo de la hoja
de Gemini: bronce con borde oscuro. Guarda game/assets/interfaz/icono_sonido.png y
icono_sin_sonido.png. Correr desde la raíz del repo: python3 tools/sonido/icono_sonido.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

CARPETA = Path(__file__).resolve().parents[2] / "game" / "assets" / "interfaz"
LADO = 64
X = 4  # se dibuja 4 veces más grande y se achica, para que los bordes queden suaves
BORDE = (42, 29, 16, 255)
CLARO = (226, 190, 132)
OSCURO = (150, 110, 62)


def bronce(mascara):
    """Rellena la máscara con un degradado de bronce (claro arriba, oscuro abajo)."""
    alto = mascara.size[1]
    degradado = Image.new("RGBA", mascara.size)
    d = ImageDraw.Draw(degradado)
    for y in range(alto):
        t = y / alto
        color = tuple(int(CLARO[i] + (OSCURO[i] - CLARO[i]) * t) for i in range(3)) + (255,)
        d.line([(0, y), (mascara.size[0], y)], fill=color)
    salida = Image.new("RGBA", mascara.size, (0, 0, 0, 0))
    salida.paste(degradado, (0, 0), mascara)
    return salida


def dibujar(tachado):
    s = LADO * X
    forma = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(forma)
    # El parlante: una caja y una bocina.
    d.rectangle([7 * X, 23 * X, 19 * X, 41 * X], fill=255)
    d.polygon([(17 * X, 23 * X), (33 * X, 9 * X), (33 * X, 55 * X), (17 * X, 41 * X)], fill=255)
    if not tachado:
        for r, ancho in [(10, 5), (19, 5)]:
            caja = [(31 - r) * X, (32 - r) * X, (31 + r) * X, (32 + r) * X]
            d.arc(caja, -48, 48, fill=255, width=ancho * X)
    else:
        d.line([(40 * X, 22 * X), (58 * X, 42 * X)], fill=255, width=6 * X)
        d.line([(58 * X, 22 * X), (40 * X, 42 * X)], fill=255, width=6 * X)
    contorno = forma.filter(ImageFilter.MaxFilter(2 * 3 * X + 1))
    imagen = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    imagen.paste(Image.new("RGBA", (s, s), BORDE), (0, 0), contorno)
    imagen.alpha_composite(bronce(forma))
    return imagen.resize((LADO, LADO), Image.LANCZOS)


if __name__ == "__main__":
    dibujar(False).save(CARPETA / "icono_sonido.png")
    dibujar(True).save(CARPETA / "icono_sin_sonido.png")
    print("icono_sonido.png e icono_sin_sonido.png listos")
