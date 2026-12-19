"""Gera o icone do OPEN GORE (quadrado vermelho com caveira e gota de sangue).

Saida:
    desktop/icon.png  (512x512)
    desktop/icon.ico  (varios tamanhos, usado pelo PyInstaller)
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
S = 512

BONE = (238, 232, 218, 255)
DARK = (24, 10, 12, 255)
RED = (150, 12, 22, 255)
BRIGHT = (224, 24, 36, 255)


def main() -> None:
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # fundo vermelho arredondado com leve degrade
    d.rounded_rectangle([12, 12, S - 12, S - 12], radius=96, fill=RED)
    d.rounded_rectangle([12, 12, S - 12, S // 2], radius=96, fill=(168, 16, 28, 255))
    d.rounded_rectangle([12, S // 2 - 40, S - 12, S - 12], radius=96, fill=(138, 10, 20, 255))

    # caveira
    d.ellipse([148, 104, 364, 320], fill=BONE)          # cranio
    d.rounded_rectangle([196, 268, 316, 378], radius=30, fill=BONE)  # mandibula
    d.ellipse([184, 184, 244, 252], fill=DARK)          # olho esquerdo
    d.ellipse([268, 184, 328, 252], fill=DARK)          # olho direito
    d.polygon([(256, 246), (230, 292), (282, 292)], fill=DARK)  # nariz
    for x in range(208, 312, 21):                       # dentes
        d.line([(x, 324), (x, 366)], fill=DARK, width=7)

    # gota de sangue
    d.ellipse([356, 340, 446, 430], fill=BRIGHT)
    d.polygon([(401, 268), (446, 372), (356, 372)], fill=BRIGHT)

    # brilho sutil
    d.ellipse([70, 48, 170, 118], fill=(255, 255, 255, 18))

    img.save(HERE / "icon.png")
    img.save(
        HERE / "icon.ico",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    print("icone gerado:", HERE / "icon.ico")


if __name__ == "__main__":
    main()
