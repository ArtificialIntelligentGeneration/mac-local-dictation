#!/usr/bin/env python3

import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw


def create_base(size: int = 1024) -> Image.Image:
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    pixels = image.load()

    for y in range(size):
        for x in range(size):
            dx = x - size / 2
            dy = y - size / 2
            radius = math.sqrt(dx * dx + dy * dy)
            if radius > size * 0.46:
                continue

            t = max(0.0, min(1.0, (dy / size) + 0.5))
            pixels[x, y] = (
                int(57 + 45 * (1 - t)),
                int(74 + 80 * (1 - t)),
                int(255 - 45 * t),
                255,
            )

    draw = ImageDraw.Draw(image)
    center = size / 2
    line_color = (255, 255, 255, 245)
    widths = [0.11, 0.22, 0.34, 0.43, 0.34, 0.22, 0.11]
    gap = size * 0.07
    bar_width = size * 0.035

    for index, height_ratio in enumerate(widths):
        x = center + (index - 3) * gap
        height = size * height_ratio
        draw.rounded_rectangle(
            (
                x - bar_width / 2,
                center - height / 2,
                x + bar_width / 2,
                center + height / 2,
            ),
            radius=bar_width / 2,
            fill=line_color,
        )

    return image


def main() -> None:
    output = Path(sys.argv[1])
    iconset = output.with_suffix(".iconset")
    iconset.mkdir(parents=True, exist_ok=True)

    base = create_base()
    variants = [
        (16, "icon_16x16.png"),
        (32, "icon_16x16@2x.png"),
        (32, "icon_32x32.png"),
        (64, "icon_32x32@2x.png"),
        (128, "icon_128x128.png"),
        (256, "icon_128x128@2x.png"),
        (256, "icon_256x256.png"),
        (512, "icon_256x256@2x.png"),
        (512, "icon_512x512.png"),
        (1024, "icon_512x512@2x.png"),
    ]

    for size, filename in variants:
        resized = base.resize((size, size), Image.Resampling.LANCZOS)
        resized.save(iconset / filename)


if __name__ == "__main__":
    main()
