"""Dibuja game/assets/interfaz/icono_perfil.png: un busto con casco, del color de los otros íconos.
Uso: python3 tools/interfaz/icono_perfil.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

LADO = 100
X = 4  # se dibuja 4 veces más grande y se achica para que los bordes queden suaves
PAPEL = (226, 212, 176, 255)
SOMBRA = (176, 160, 112, 255)
TINTA = (52, 36, 20, 255)


def dibujar() -> Image.Image:
    im = Image.new("RGBA", (LADO * X, LADO * X), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = lambda v: int(v * X)
    borde = s(4)
    # Hombros
    d.chord([s(14), s(60), s(86), s(124)], 180, 360, fill=PAPEL, outline=TINTA, width=borde)
    d.line([s(50), s(66), s(50), s(92)], fill=SOMBRA, width=s(3))
    # Cara
    d.ellipse([s(34), s(30), s(66), s(66)], fill=PAPEL, outline=TINTA, width=borde)
    # Casco: media luna con ala
    d.chord([s(29), s(12), s(71), s(62)], 180, 360, fill=SOMBRA, outline=TINTA, width=borde)
    d.rounded_rectangle([s(27), s(34), s(73), s(41)], radius=s(3), fill=SOMBRA, outline=TINTA, width=borde)
    return im.resize((LADO, LADO), Image.LANCZOS)


if __name__ == "__main__":
    destino = Path(__file__).resolve().parents[2] / "game/assets/interfaz/icono_perfil.png"
    dibujar().save(destino)
    print("Listo:", destino)
