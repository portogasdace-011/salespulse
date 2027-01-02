"""Make a client's 200 x 60 placeholder logo. Run by hand; needs Pillow.

    python scenario/make_logos.py contoso "Contoso Cycles" "#1F5AA6"
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SIZE = (200, 60)


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        return 1
    client, text, colour = sys.argv[1:]
    folder = ROOT / "clients" / client / "branding"
    if not folder.is_dir():
        print(f"ERROR: {folder} does not exist")
        return 1

    image = Image.new("RGB", SIZE, colour)
    draw = ImageDraw.Draw(image)
    # Shrink the text until it fits with a small margin.
    for points in range(30, 9, -1):
        font = ImageFont.truetype("segoeuib.ttf", points)
        if draw.textlength(text, font=font) <= SIZE[0] - 16:
            break
    draw.text((SIZE[0] / 2, SIZE[1] / 2), text, font=font, fill="white", anchor="mm")
    image.save(folder / "logo.png")
    print(f"wrote clients/{client}/branding/logo.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
