"""Make the original wall texture atlas. Run with Python 3 and Pillow."""

from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


W, H = 160, 184
COLUMNS = 8


def shade(color, change):
    if isinstance(color, str):
        color = tuple(bytes.fromhex(color))
    return tuple(max(0, min(255, channel + int(change))) for channel in color)


def grid(colors, grout, columns, rows, *, gap=3, stagger=False, checker=False,
         radius=2, grain=False, relief=13, seed=1):
    """Draw bevelled rectangles with matching colour and joints across both edges."""
    image = Image.new("RGB", (W, H), grout)
    draw = ImageDraw.Draw(image)
    for row in range(-1, rows + 1):
        for column in range(-1, columns + 1):
            x = column + (0.5 if stagger and row % 2 else 0)
            left = round(x * W / columns) + gap // 2
            right = round((x + 1) * W / columns) - (gap + 1) // 2 - 1
            top = round(row * H / rows) + gap // 2
            bottom = round((row + 1) * H / rows) - (gap + 1) // 2 - 1
            rng = Random(seed + 61 * (row % rows) + 37 * (column % columns))
            index = (column + row) % 2 if checker else rng.randrange(len(colors))
            color = shade(colors[index], rng.randint(-4, 4))
            draw.rounded_rectangle((left, top, right, bottom), radius, color)
            draw.line((left + radius, top + 1, right - radius, top + 1), shade(color, relief))
            draw.line((left + radius, bottom, right - radius, bottom), shade(color, -relief))
            if grain:
                vertical = rows == 1
                length = H if vertical else W
                for _ in range(6):
                    across = rng.randint(2, (right - left if vertical else bottom - top) - 2)
                    phase = rng.random() * 2 * pi
                    run = range(top, bottom + 1) if vertical else range(left, right + 1)
                    points = []
                    for at in run:
                        ripples = round(1.4 * sin(2 * pi * at / length + phase))
                        offset = across + ripples
                        points.append((left + offset, at) if vertical else (at, top + offset))
                    draw.line(points, shade(color, rng.choice([-10, -6, 6])))
    return image


def soften(image, amount, noise=2):
    """Add broad, repeating colour variation and fine surface texture."""
    pixels = image.load()
    rng = Random(4)
    for y in range(H):
        for x in range(W):
            wave = (sin(2 * pi * (3 * x / W + y / H))
                    + cos(2 * pi * (x / W - 4 * y / H))
                    + sin(2 * pi * (6 * x / W + 7 * y / H)))
            pixels[x, y] = shade(pixels[x, y], amount * wave / 3 + rng.randint(-noise, noise))
    return image


def hex_tile():
    image = Image.new("RGB", (W, H), "#a9b6b7")
    draw = ImageDraw.Draw(image)
    for row in range(-1, 9):
        for column in range(-1, 6):
            x = 32 * (column + 0.5 * (row % 2))
            y = row * 23
            corners = [(x, y - 14), (x + 14, y - 7), (x + 14, y + 7),
                       (x, y + 14), (x - 14, y + 7), (x - 14, y - 7)]
            color = ("eeeae0", "faf6eb", "e5e8df")[(row % 8 + (column % 5) * 2) % 3]
            draw.polygon(corners, fill="#" + color)
            draw.line(corners[-1:] + corners[:2], "#fffdf4", width=2)
    return image


def herringbone():
    image = Image.new("RGB", (W, H), "#dce3cc")
    draw = ImageDraw.Draw(image)
    for row in range(-2, 8):
        for column in range(-2, 8):
            if (column - row) % 4:
                continue
            x, y = column * 20, row * 23
            tone = (row % 8 + column % 8) % 3
            draw.rounded_rectangle((x + 1, y + 1, x + 38, y + 21), 2,
                                   ("#91a487", "#9aad90", "#a5b596")[tone])
            draw.rounded_rectangle((x - 19, y + 1, x - 2, y + 44), 2,
                                   ("#a1b598", "#839c83", "#96ab91")[tone])
    return image


def floral():
    image = grid(["eae5d7"], "#999f9a", 4, 4)
    draw = ImageDraw.Draw(image)
    for row in range(4):
        for column in range(4):
            x, y = column * 40 + 20, row * 46 + 23
            for dx, dy in [(-6, 0), (0, -6), (6, 0), (0, 6)]:
                draw.ellipse((x + dx - 5, y + dy - 5, x + dx + 5, y + dy + 5), "#628cac")
            draw.ellipse((x - 3, y - 3, x + 3, y + 3), "#d6a85a")
    return image


def battens():
    image = Image.new("RGB", (W, H), "#9cab85")
    draw = ImageDraw.Draw(image)
    for x in range(0, W, 40):
        draw.rectangle((x + 14, 0, x + 24, H), "#7c8e6e")
        draw.rectangle((x + 15, 0, x + 21, H), "#b2c39a")
    return soften(image, 3)


def logs():
    image = Image.new("RGB", (W, H))
    draw = ImageDraw.Draw(image)
    for y in range(H):
        place = (y % 46) / 46
        draw.line((0, y, W, y), shade("ba8862", 42 * sin(pi * place) - 26))
    return soften(image, 5)


def stones(colors, mortar, columns, rows, seed, rounded=False):
    image = Image.new("RGB", (W, H), mortar)
    draw = ImageDraw.Draw(image)
    for row in range(-1, rows + 1):
        for column in range(-1, columns + 1):
            rng = Random(seed + 101 * (row % rows) + 479 * (column % columns))
            width = W / columns
            height = H / rows
            x = (column + .5 * (row % 2)) * width
            y = row * height
            points = [(x + width * px + rng.uniform(-2, 2), y + height * py + rng.uniform(-2, 2))
                      for px, py in [(0.08, 0.34), (0.25, 0.08), (0.70, 0.09), (0.94, 0.33),
                                     (0.91, 0.72), (0.73, 0.91), (0.26, 0.88), (0.07, 0.68)]]
            color = rng.choice(colors)
            if rounded:
                left, right = min(p[0] for p in points), max(p[0] for p in points)
                top, bottom = min(p[1] for p in points), max(p[1] for p in points)
                draw.rounded_rectangle((left, top, right, bottom), radius=height * .34,
                                       fill="#" + color, outline=shade(color, -12), width=2)
                draw.arc((left + 3, top + 3, right - 3, bottom - 3), 195, 336, shade(color, 18), 2)
            else:
                draw.polygon(points, fill="#" + color)
                draw.line(points[:4], shade(color, 18), width=2)
    return soften(image, 8)


def render_bands():
    image = soften(Image.new("RGB", (W, H), "#e6d4b3"), 5)
    draw = ImageDraw.Draw(image)
    for y in (41, 133):
        draw.rectangle((0, y, W, y + 8), "#c4b295")
        draw.rectangle((0, y, W, y + 5), "#f5e7c8")
    return image


def concrete():
    image = soften(grid(["aeb2af", "b6b9b5"], "#939d9c", 2, 2, gap=2, relief=3), 6)
    draw = ImageDraw.Draw(image)
    for y in (9, 83, 101, 175):
        for x in (10, 70, 90, 150):
            draw.ellipse((x - 1, y - 1, x + 1, y + 1), "#959b99")
    return image


def half_wall(panel, paint, trim):
    image = Image.new("RGB", (W, H), paint)
    image.paste(panel.crop((0, H - 96, W, H)), (0, H - 96))
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 83, W, 91), trim)
    draw.line((0, 83, W, 83), shade(trim[1:], 25), width=2)
    draw.line((0, 91, W, 91), shade(trim[1:], -25), width=2)
    return image


def mosaic_border(panel):
    image = panel.copy()
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 40, W, 60), "#e7d9b6")
    for x in range(0, W, 20):
        draw.line((x, 42, x, 58), "#b8a887", width=2)
    draw.line((0, 41, W, 41), "#fbefcf", width=2)
    draw.line((0, 59, W, 59), "#a79372", width=2)
    return image


def acoustic():
    image = grid(["7a546e", "89627d"], "#5a435b", 4, 4, gap=4, radius=4)
    draw = ImageDraw.Draw(image)
    for y in range(5, H, 5):
        for x in range(5, W, 5):
            if 5 <= x % 40 <= 35 and 5 <= y % 46 <= 41:
                draw.point((x, y), shade(image.getpixel((x, y)), -21))
    return image


seafoam = grid(["9cccb9", "a9d7c5", "b5dccb"], "#e5e7d3", 5, 6)
lagoon = grid(["4b9fa4", "75b5af", "7dc6c1", "b0d7c6", "528997"], "#cfe2d8", 10, 12, gap=2, radius=1)
beadboard = grid(["e9dbba", "eee1c5"], "#c8b894", 10, 1, gap=2, radius=0, grain=True)
navy_panel = grid(["465d78", "536a85"], "#31465f", 4, 3, gap=5, radius=2, relief=25)

# Order matches the five material lists in plot_editor.gd.
swatches = [
    # Tile
    grid(["f3eadb", "fff6eb"], "#a9aaa4", 3, 8, stagger=True),
    seafoam,
    grid(["eea899", "fff0d4"], "#b38c79", 4, 4, checker=True),
    lagoon,
    grid(["edddc6", "e6d7bf", "efdfc7"], "#b6ab9a", 2, 2, gap=2, relief=6),
    grid(["e8c76c", "f4d47c", "f7d988"], "#f4e4ba", 5, 6, relief=24),
    soften(grid(["bd765a", "cf8565", "d89371"], "#e7c6a8", 4, 4), 7),
    hex_tile(),
    herringbone(),
    floral(),
    # Wood
    grid(["c99361", "dea870", "d39d66"], "#986746", 1, 6, gap=3, grain=True),
    grid(["c9a280", "d6b08b", "e1ba96"], "#997754", 7, 1, gap=4, grain=True),
    beadboard,
    grid(["8e6559", "a57563", "996d5c"], "#63473c", 4, 4, gap=5, grain=True),
    soften(grid(["b57556", "9a654c", "ab6b4b"], "#775041", 2, 5, grain=True), 6),
    grid(["dfcab6", "e9d9c3", "d5c0ae"], "#b5a28c", 5, 1, gap=2, grain=True),
    battens(),
    logs(),
    # Brick and stone
    soften(grid(["a75248", "b66455", "bd705a"], "#dfc3a8", 3, 8, gap=4, stagger=True), 6),
    soften(grid(["e5cebd", "f0ddd0", "d3ae9a", "e4c5ae"], "#f2e6d4", 3, 8, gap=4, stagger=True), 9),
    stones(["b9aba0", "a49d91", "c5b6a4", "a1a9a0"], "#847d71", 4, 6, 7, rounded=True),
    soften(grid(["d3bd9b", "e3cdaa", "e9d9b9"], "#baa485", 2, 4, gap=4, stagger=True), 6),
    soften(grid(["c98486", "e1a3a0", "d49290"], "#efd2c5", 3, 8, gap=4, stagger=True), 4),
    soften(grid(["595862", "66646a", "767178"], "#a49b9a", 3, 8, gap=4, stagger=True), 4),
    stones(["68788b", "82909b", "7d8597", "52667a"], "#4d5863", 3, 10, 6),
    stones(["aa967f", "bbaa8e", "978977", "c5af9b"], "#786f60", 3, 4, 5),
    # Plaster and siding
    soften(Image.new("RGB", (W, H), "#e5d0b5"), 15, 2),
    grid(["82a9b7", "8db4c4", "91b8c7"], "#657f90", 1, 7, gap=3, relief=24),
    soften(Image.new("RGB", (W, H), "#e5ac92"), 12, 9),
    render_bands(),
    concrete(),
    grid(["ac7756", "b5835b", "c08967"], "#72523d", 6, 8, gap=3, stagger=True, grain=True, relief=20),
    # Half walls and features
    half_wall(seafoam, "#f5e9d0", "#83aa97"),
    half_wall(grid(["efeee3", "e6e8de"], "#bcbfb0", 10, 1, gap=2, radius=0), "#a6b699", "#f0eddd"),
    half_wall(navy_panel, "#eee0c4", "#63798f"),
    mosaic_border(lagoon),
    soften(grid(["b89268", "c59d70", "cda77a"], "#a48160", 3, 3, gap=2, relief=7), 12, 14),
    acoustic(),
]


if __name__ == "__main__":
    rows = (len(swatches) + COLUMNS - 1) // COLUMNS
    atlas = Image.new("RGB", (W * COLUMNS, H * rows))
    for index, swatch in enumerate(swatches):
        atlas.paste(swatch, (W * (index % COLUMNS), H * (index // COLUMNS)))
    target = Path(__file__).resolve().parents[2] / "assets/plot/wall-finishes.png"
    atlas.save(target, optimize=True)
