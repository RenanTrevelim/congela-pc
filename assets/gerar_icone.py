"""Gera assets/congelapc.ico (floco de neve branco sobre fundo azul).

Só precisa rodar se quiser mudar o ícone:  python assets/gerar_icone.py
Requer Pillow (pip install pillow); não é dependência do aplicativo.
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

TAM = 1024
img = Image.new("RGBA", (TAM, TAM), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle((40, 40, TAM - 40, TAM - 40), radius=210, fill=(30, 64, 175, 255))
d.rounded_rectangle((40, 40, TAM - 40, TAM // 2), radius=210, fill=(37, 99, 235, 255))
d.rectangle((40, TAM // 2 - 220, TAM - 40, TAM // 2), fill=(37, 99, 235, 255))
d.rectangle((40, TAM // 2, TAM - 40, TAM // 2 + 1), fill=(30, 64, 175, 255))

cx = cy = TAM / 2
r = 330
w = 56
branco = (255, 255, 255, 255)
for i in range(6):
    a = math.radians(90 + i * 60)
    x, y = cx + r * math.cos(a), cy - r * math.sin(a)
    d.line((cx, cy, x, y), fill=branco, width=w)
    for frac in (0.55, 0.82):
        bx, by = cx + r * frac * math.cos(a), cy - r * frac * math.sin(a)
        ramo = 120 if frac < 0.7 else 80
        for s in (-1, 1):
            b = a + s * math.radians(45)
            d.line((bx, by, bx + ramo * math.cos(b), by - ramo * math.sin(b)), fill=branco, width=w - 10)
    d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=branco)
d.ellipse((cx - 70, cy - 70, cx + 70, cy + 70), fill=branco)

destino = Path(__file__).resolve().parent / "congelapc.ico"
img.save(destino, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
img.resize((256, 256), Image.LANCZOS).save(destino.with_suffix(".png"))
print(f"Ícone gerado: {destino}")
