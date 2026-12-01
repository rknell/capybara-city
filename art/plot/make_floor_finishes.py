"""Generate the original flooring atlas with Python 3 and Pillow."""

from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

SIZE = 144
COLUMNS = 8


def shade(color, change):
    if isinstance(color, str):
        color = bytes.fromhex(color.removeprefix("#"))
    return tuple(max(0, min(255, channel + int(change))) for channel in color)


def surface(color):
    return Image.new("RGB", (SIZE, SIZE), "#" + color)


def texture(image, variation, grain=2):
    pixels = image.load()
    rng = Random(12)
    for y in range(SIZE):
        for x in range(SIZE):
            wave = sin(2 * pi * (2*x+y)/SIZE) + cos(2 * pi * (x-3*y)/SIZE)
            pixels[x, y] = shade(pixels[x, y], variation*wave/2 + rng.randint(-grain, grain))
    return image


def board(draw, x, y, width, height, color, rng):
    draw.rectangle((x+1, y+1, x+width-2, y+height-2), color)
    horizontal = width >= height
    length, breadth = (width, height) if horizontal else (height, width)
    for offset in range(3, breadth-1, 3):
        tone = shade(color, rng.randint(-12, 9))
        phase = rng.random()*2*pi
        points = []
        for step in range(2, length-1, 2):
            grain = offset + round(sin(2*pi*step/length + phase))
            points.append((x+step, y+grain) if horizontal else (x+grain, y+step))
        draw.line(points, tone)


def planks(colors, joint, rows, columns):
    image = surface(joint)
    draw = ImageDraw.Draw(image)
    width, height = SIZE//columns, SIZE//rows
    for row in range(rows):
        for column in range(-1, columns):
            rng = Random(row*31 + column % columns)
            x = column*width + round(width*(row % 3)/3)
            board(draw, x, row*height, width, height, "#"+rng.choice(colors), rng)
    return image


def parquet(basket=False):
    colors = ["9d6b50", "ad7858", "b98260"] if basket else ["c99a63", "d7ad77", "dfb886"]
    image = surface("714f43" if basket else "a17653")
    draw = ImageDraw.Draw(image)
    rng = Random(17)
    step = 12
    if basket:
        for row in range(4):
            for column in range(4):
                x, y = column*36, row*36
                for strip in range(3):
                    if (row+column) % 2:
                        board(draw, x+strip*step, y, step, 36, "#"+rng.choice(colors), rng)
                    else:
                        board(draw, x, y+strip*step, 36, step, "#"+rng.choice(colors), rng)
    else:
        for row in range(-1, 15):
            for column in range(-4, 12):
                if (column-row) % 6 == 0:
                    rng = Random((row % 12)*31 + column % 12)
                    x, y = column*step, row*step
                    board(draw, x, y, 36, step, "#"+rng.choice(colors), rng)
                    board(draw, x+36, y-24, step, 36, "#"+rng.choice(colors), rng)
    return image


def tiles(colors, grout, columns, rows, *, checker=False, stagger=False, bevel=12):
    image = surface(grout)
    draw = ImageDraw.Draw(image)
    width, height = SIZE//columns, SIZE//rows
    for row in range(rows):
        for column in range(-1, columns):
            rng = Random(row*31 + column % columns)
            index = (row+column) % 2 if checker else rng.randrange(len(colors))
            color = shade(colors[index], rng.randint(-3, 3))
            x = column*width + (width//2 if stagger and row % 2 else 0)
            y = row*height
            draw.rounded_rectangle((x+1, y+1, x+width-2, y+height-2), 2, color)
            draw.line((x+3, y+2, x+width-4, y+2), shade(color, bevel))
            draw.line((x+3, y+height-2, x+width-4, y+height-2), shade(color, -bevel))
    return image


def hexes(colors, grout):
    image = surface(grout)
    draw = ImageDraw.Draw(image)
    for row in range(-1, 7):
        for column in range(-1, 7):
            rng = Random((row % 6)*31 + column % 6)
            x, y = column*24 + (12 if row % 2 else 0), row*24
            color = rng.choice(colors)
            corners = [(x,y-14),(x+11,y-7),(x+11,y+7),(x,y+14),(x-11,y+7),(x-11,y-7)]
            draw.polygon(corners, "#"+color)
            draw.line(corners[-1:] + corners[:2], shade(color, 15), width=2)
    return image


def octagons():
    image = surface("b3aa9d")
    draw = ImageDraw.Draw(image)
    for row in range(4):
        for column in range(4):
            x, y = column*36, row*36
            corners = [(10,1),(25,1),(34,10),(34,25),(25,34),(10,34),(1,25),(1,10)]
            draw.polygon([(x+dx,y+dy) for dx,dy in corners], "#f1e4cc")
    for y in range(0, SIZE+1, 36):
        for x in range(0, SIZE+1, 36):
            draw.polygon([(x,y-8),(x+8,y),(x,y+8),(x-8,y)], "#48434b")
    return image


def flecks(image, colors, count, minimum, maximum):
    draw = ImageDraw.Draw(image)
    rng = Random(77)
    for _ in range(count):
        x, y = rng.randrange(SIZE), rng.randrange(SIZE)
        radius = rng.randint(minimum, maximum)
        color = "#"+rng.choice(colors)
        chip = [(round(radius*rng.uniform(.6,1)*cos(angle*pi/3)),
                 round(radius*rng.uniform(.6,1)*sin(angle*pi/3))) for angle in range(6)]
        for tiled_x in (x-SIZE, x, x+SIZE):
            for tiled_y in (y-SIZE, y, y+SIZE):
                if -radius <= tiled_x < SIZE+radius and -radius <= tiled_y < SIZE+radius:
                    draw.polygon([(tiled_x+dx,tiled_y+dy) for dx,dy in chip], color)
    return image


def veined_stone(marble):
    if marble:
        image = tiles(["d6a2a8", "dfb0b4", "e7bec1"], "c09299", 2, 2, bevel=5)
    else:
        image = tiles(["ddc8a8", "ebd8ba", "e1c7a2"], "beab93", 2, 3, stagger=True, bevel=5)
    pixels = image.load()
    for y in range(SIZE):
        for x in range(SIZE):
            phase = (x+2*y if marble else 5*y)*2*pi/SIZE
            phase += .9*sin(2*pi*(x-y)/SIZE) + .25*cos(2*pi*(4*x+3*y)/SIZE)
            band = max(0, cos(phase))
            change = 34*band**14 - 13*band**2 if marble else 12*band**3
            pixels[x,y] = shade(pixels[x,y], change)
    return texture(image, 4)


def pebbles():
    image = surface("a39d8b")
    draw = ImageDraw.Draw(image)
    colors = ["d9c5a9", "b8b6a6", "8e9d95", "c8b6a1", "e1d3b3"]
    for row in range(-1, 7):
        for column in range(-1, 7):
            rng = Random((row % 6)*31 + column % 6)
            x = column*24 + (12 if row % 2 else 0) + rng.randint(-2, 2)
            y = row*24 + 12 + rng.randint(-3, 3)
            width, height = rng.randint(8, 12), rng.randint(8, 11)
            color = rng.choice(colors)
            bounds = (x-width, y-height, x+width, y+height)
            draw.ellipse(bounds, "#"+color, shade(color, -15))
            draw.arc((x-width+2,y-height+2,x+width-2,y+height-2), 190, 300, shade(color, 20), 2)
    return texture(image, 4)


def oval(draw, x, y, rx, ry, color):
    draw.ellipse((x-rx, y-ry, x+rx, y+ry), color)


def print_motifs(image, motif, spacing=48):
    draw = ImageDraw.Draw(image)
    for row, y in enumerate(range(spacing//2, SIZE, spacing)):
        for column, x in enumerate(range(spacing//2, SIZE, spacing)):
            if motif == "floral":
                for dx,dy in [(0,-7),(7,0),(0,7),(-7,0)]:
                    oval(draw, x+dx, y+dy, 5, 5, "#4c7293")
                oval(draw, x, y, 4, 4, "#d5a455")
            elif motif == "diamond":
                draw.polygon([(x,y-11),(x+8,y),(x,y+11),(x-8,y)], "#bd8b60")
                draw.polygon([(x,y-7),(x+5,y),(x,y+7),(x-5,y)], "#71394e")
            elif motif == "star":
                draw.polygon([(x,y-7),(x+2,y-2),(x+7,y),(x+2,y+2),(x,y+7),
                              (x-2,y+2),(x-7,y),(x-2,y-2)], "#dec498")
                oval(draw, x-8, y+9, 1, 1, "#a6b6ce")
            elif motif == "orange":
                oval(draw, x, y+2, 9, 8, "#dc8a3f")
                oval(draw, x-3, y-1, 3, 2, "#f6b85c")
                oval(draw, x+4, y-8, 5, 2, "#658758")
            elif motif == "lily":
                oval(draw, x, y, 11, 10, "#68956e")
                draw.polygon([(x,y),(x+12,y-1),(x+9,y+8)], image.getpixel((x+13,y)))
                if (row+column) % 2 == 0:
                    for dx,dy in [(-4,1),(4,1),(0,-4)]:
                        oval(draw, x+dx, y+dy, 3, 4, "#ebc3ba")
                    oval(draw, x, y+1, 2, 2, "#f3d18a")
            elif motif == "paw":
                oval(draw, x, y+4, 7, 5, "#a8745e")
                for dx,dy in [(-7,-2),(-3,-6),(3,-6),(7,-2)]:
                    oval(draw, x+dx, y+dy, 2, 3, "#a8745e")
    return image


# Order matches the six material lists in plot_editor.gd.
swatches = [
    # Wood
    planks(["e1c39b","ecd3ae","d9b891"], "b69578", 4, 2),
    planks(["e6dacc","eaddcb","f0e5d7"], "bcae9e", 6, 2),
    planks(["d8a06b","e3b27c","ce9765"], "a87754", 6, 2),
    planks(["865941","94674f","9e7257"], "624637", 4, 2),
    planks(["966e54","a88870","ba9377","8d7766"], "674e42", 6, 3),
    parquet(),
    parquet(basket=True),
    planks(["e5c080","edce91","dbb372"], "b99861", 12, 3),
    # Tile
    tiles(["eeede6","f7f4ea"], "b4b8b0", 4, 4),
    hexes(["96bfae","abd1bc","b9d7c5"], "e7e5d3"),
    tiles(["49444b","f5e6cd"], "aaa298", 4, 4, checker=True),
    tiles(["e4bc64","f6e8bf"], "bdab7d", 4, 4, checker=True),
    texture(tiles(["bd7659","cb8668","d28e70"], "e0b99d", 4, 4), 5),
    texture(hexes(["a95e4a","bc7054","ca8262"], "e6ba9a"), 5),
    print_motifs(tiles(["e4e6df","f2ebd7"], "a6a899", 3, 3), "floral"),
    tiles(["40688d","537fa5","628eae","739cbe","3f577a"], "cad4d3", 12, 12),
    octagons(),
    tiles(["9aa88b","acba9c","83977c"], "d4d4bd", 3, 6, stagger=True),
    # Stone & Terrazzo
    texture(tiles(["ddceb2","e7d9bb","eee0c4"], "b9ad95", 2, 2, stagger=True), 8, 3),
    texture(tiles(["565c66","656775","5e6671"], "888896", 3, 4, stagger=True), 11, 4),
    veined_stone(marble=True),
    veined_stone(marble=False),
    pebbles(),
    flecks(surface("e7b9b3"), ["a77476","c98c85","f7e5d1","b6a39d"], 105, 2, 7),
    flecks(surface("bad1c1"), ["739b8f","e8ddc3","9dafa1","709087"], 105, 2, 7),
    # Carpet & Cork
    flecks(texture(surface("d0bba1"), 3, 8), ["dbc9ae","baa68f"], 950, 1, 2),
    texture(surface("b88692"), 4, 12),
    print_motifs(texture(surface("663748"), 3, 7), "diamond"),
    print_motifs(texture(surface("3d4968"), 3, 7), "star", 36),
    flecks(texture(tiles(["b5875e","c2966b","be9165"], "a37959", 3, 3), 4, 6),
           ["9e7253","d0a377","b48960"], 470, 1, 3),
    # Concrete & Resilient
    texture(tiles(["b6b9b4","b6b9b4"], "a5a9a3", 2, 2, bevel=3), 7, 2),
    texture(surface("c4ad95"), 13, 3),
    flecks(texture(surface("94a68e"), 4), ["a8b49b","819681"], 140, 1, 3),
    flecks(surface("51515c"), ["777684","b1a298","838389"], 250, 1, 2),
    texture(tiles(["608aa9","6e98b7","5c87a8"], "4d708a", 3, 3, bevel=6), 4, 5),
    # Capybara Prints
    print_motifs(tiles(["f5e4bf","f1deb2"], "cfbb95", 3, 3), "orange"),
    print_motifs(tiles(["9cc1b0","a8ccb8","acd0bd"], "d8e1c5", 12, 12, bevel=6), "lily"),
    print_motifs(flecks(surface("e4c8aa"), ["d6b290","eddbc1","bd9a80"], 105, 1, 4), "paw"),
]


if __name__ == "__main__":
    assert len(swatches) == 38 and all(tile.size == (SIZE, SIZE) for tile in swatches)
    assert len({tile.tobytes() for tile in swatches}) == len(swatches)
    rows = (len(swatches) + COLUMNS - 1)//COLUMNS
    atlas = Image.new("RGB", (SIZE*COLUMNS, SIZE*rows))
    for index, swatch in enumerate(swatches):
        atlas.paste(swatch, (SIZE*(index % COLUMNS), SIZE*(index//COLUMNS)))
    atlas.save(Path(__file__).resolve().parents[2]/"assets/plot/floor-finishes.png", optimize=True)
