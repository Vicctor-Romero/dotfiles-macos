#!/usr/bin/env python3
"""Draws the pixel cat that lives in the bar.

Run it after changing a sprite or a color:

    python3 make_sprites.py

It writes one PNG per pose and direction next to this file (walk1_r.png,
walk1_l.png, ...). No third-party packages needed.

Every sprite is a 16 x 12 grid facing right; the left-facing files are mirrors.
One grid cell becomes 4 x 4 image pixels. The bar draws the images at half
scale, so a cell is 2 x 2 points and the whole cat is 32 x 24 points.
"""

import struct
import zlib
from pathlib import Path

CELL = 4  # image pixels per grid cell

PALETTE = {
    ".": (0, 0, 0, 0),           # transparent
    "o": (0xFF, 0x9E, 0x64, 255),  # fur: Tokyo Night orange
    "d": (0xD9, 0x77, 0x3F, 255),  # stripes and shading
    "w": (0xF2, 0xF4, 0xFF, 255),  # chest, paws, tail tip
    "k": (0x1A, 0x1B, 0x26, 255),  # eyes: the bar color
    "p": (0xF7, 0x76, 0x8E, 255),  # nose, inner ear
    "z": (0x7D, 0xCF, 0xFF, 255),  # the sleeping "z"
}

SPRITES = {
    # Walking, legs apart
    "walk1": [
        "................",
        "..........o...o.",
        "d.........ooooo.",
        "o.........okoko.",
        "o.........oopoo.",
        ".o..oodoodooow..",
        ".oooodoodooww...",
        "..ooodoodooow...",
        "..ooooooooooo...",
        "..oo.o....o.oo..",
        ".oo..o....o..oo.",
        ".w...w....w...w.",
    ],
    # Walking, legs together
    "walk2": [
        "..........o...o.",
        "..........ooooo.",
        ".d........okoko.",
        ".o........oopoo.",
        ".o..oodoodooow..",
        ".oooodoodooww...",
        "..ooodoodooow...",
        "..ooooooooooo...",
        "..ooooooooooo...",
        "...oo.o..o.oo...",
        "...o..o..o..o...",
        "...w..w..w..w...",
    ],
    # Sitting
    "sit": [
        "................",
        ".........o...o..",
        ".........ooooo..",
        ".........okoko..",
        ".........oopoo..",
        "........oowwo...",
        ".......odowwo...",
        "......oodowwo...",
        ".d....oodooww...",
        ".o...ooodooow...",
        ".o...oooooo.o...",
        "..oooooooow.w...",
    ],
    # Sitting, eyes closed
    "blink": [
        "................",
        ".........o...o..",
        ".........ooooo..",
        ".........ooooo..",
        ".........dopod..",
        "........oowwo...",
        ".......odowwo...",
        "......oodowwo...",
        ".d....oodooww...",
        ".o...ooodooow...",
        ".o...oooooo.o...",
        "..oooooooow.w...",
    ],
    # Standing on its hind legs, both front paws up against something tall
    "stand1": [
        "........o...o...",
        "........ooooo...",
        "........okoko...",
        "........oopoooow",
        ".......oowwoo...",
        ".......oowwoooow",
        ".......oowwo....",
        "......ooowwo....",
        "......oodoo.....",
        ".d....oodoo.....",
        ".o...ooo.oo.....",
        "..oooow..ow.....",
    ],
    # Standing, the paws one step lower: scratching
    "stand2": [
        "........o...o...",
        "........ooooo...",
        "........okoko...",
        "........oopoo...",
        ".......oowwoooow",
        ".......oowwoo...",
        ".......oowwoooow",
        "......ooowwo....",
        "......oodoo.....",
        "d.....oodoo.....",
        ".o...ooo.oo.....",
        "..oooow..ow.....",
    ],
    # Standing, leaning on it with its whole side, eyes closed
    "lean": [
        "................",
        ".........o...o..",
        ".........ooooo..",
        ".........dopodow",
        "........oowwooo.",
        "........oowwoo..",
        "........oowwo...",
        ".......ooowwo...",
        ".......oodoo....",
        ".d.....oodoo....",
        ".o....ooo.oo....",
        "..ooooow..ow....",
    ],
    # Music: tail straight up
    "bop1": [
        "................",
        ".........o...o..",
        ".........ooooo..",
        ".........okoko..",
        ".........oopoo..",
        ".d......oowwo...",
        ".o.....odowwo...",
        ".o....oodowwo...",
        ".o....oodooww...",
        ".o...ooodooow...",
        ".o...oooooo.o...",
        "..oooooooow.w...",
    ],
    # Music: head down, eyes closed, tail swung out
    "bop2": [
        "................",
        "................",
        ".........o...o..",
        ".........ooooo..",
        ".........dopod..",
        "........oowwo...",
        ".......odowwo...",
        "......oodowwo...",
        "......oodooww...",
        "d....ooodooow...",
        ".o...oooooo.o...",
        "..oooooooow.w...",
    ],
    # Sitting, mouth open, meowing
    "meow": [
        "................",
        ".........o...o..",
        ".........ooooo.w",
        ".........okoko..",
        ".........oopoo.w",
        "........oowko...",
        ".......odowwo...",
        "......oodowwo...",
        ".d....oodooww...",
        ".o...ooodooow...",
        ".o...oooooo.o...",
        "..oooooooow.w...",
    ],
    # Sitting, one paw reaching forward
    "paw": [
        "................",
        ".........o...o..",
        ".........ooooo..",
        ".........okoko..",
        ".........oopoo..",
        "........oowwooow",
        ".......odowwo...",
        "......oodowwo...",
        ".d....oodooww...",
        ".o...ooodooo....",
        ".o...oooooo.....",
        "..oooooooow.....",
    ],
    # Hunting: front low, rear up, tail to one side
    "crouch1": [
        "................",
        "................",
        "................",
        "d...............",
        "o.........o...o.",
        "o.oooo....ooooo.",
        ".ooooooo..okoko.",
        ".oodoodooooopoo.",
        ".oodoodoooooow..",
        ".ooooooooooww...",
        ".oo.oo...ooooow.",
        ".ww.ww..........",
    ],
    # Hunting: the rear wiggles to the other side
    "crouch2": [
        "................",
        "................",
        "................",
        "..d.............",
        "..o.......o...o.",
        ".oooooo...ooooo.",
        "oooooooo..okoko.",
        ".oodoodooooopoo.",
        ".oodoodoooooow..",
        ".ooooooooooww...",
        "oo..oo...ooooow.",
        "ww..ww..........",
    ],
    # Hunting: in the air, front paws stretched out
    "leap": [
        "................",
        "...........o...o",
        "...........ooooo",
        "d..........okoko",
        ".o..oooooooooopo",
        "..ooodoodooooo..",
        "..ooodoodoooow..",
        ".oooooooo.oooow.",
        "oo..oo.....oooow",
        "w...w...........",
        "................",
        "................",
    ],
    # Grooming: rolled back on its rump, one hind leg straight up, belly showing.
    # Head up, eyes open: caught in the act.
    "groom_stare": [
        ".............ow.",
        "............oo..",
        "....o..o...oo...",
        "....oooo..oo....",
        "...okooko.oo....",
        "...ooopoooo.....",
        "...dooodwoo.....",
        "..oowwwwwoo.....",
        ".ooowwwwooo.....",
        ".oooowwooooo....",
        "d.ooooooooooo...",
        ".ddoooooooooow..",
    ],
    # Grooming: head down on the belly, eyes closed, tongue out
    "groom1": [
        ".............ow.",
        "............oo..",
        "...........oo...",
        "..........oo....",
        ".....o..o.oo....",
        ".....oooo.oo....",
        "....odoodooo....",
        "..ooooopoooo....",
        ".ooodwwpwooo....",
        ".oooowwwoooo....",
        "d.ooooooooooo...",
        ".ddoooooooooow..",
    ],
    # Grooming: head one step lower, the raised leg swings in
    "groom2": [
        "............ow..",
        "............oo..",
        "...........oo...",
        "...........oo...",
        "..........oo....",
        ".....o..o.oo....",
        ".....oooooo.....",
        "..ooodoodooo....",
        ".oooooopoooo....",
        ".ooodwwwoooo....",
        "d.ooooooooooo...",
        ".ddoooooooooow..",
    ],
    # Asleep: curled up facing us, head on its paws, tail wrapped around
    "sleep0": [
        "................",
        "................",
        "................",
        "................",
        "................",
        "...oooooo.......",
        "..oodoodo.o...o.",
        ".oodoodoodooooo.",
        ".oodoodoodododo.",
        ".ooooooooooopoo.",
        ".ooooooooooowoo.",
        "..dddddddddwow..",
    ],
    # Asleep: the first Z
    "sleep1": [
        "................",
        "............zzzz",
        "..............z.",
        ".............z..",
        "............zzzz",
        "...oooooo.......",
        "..oodoodo.o...o.",
        ".oodoodoodooooo.",
        ".oodoodoodododo.",
        ".ooooooooooopoo.",
        ".ooooooooooowoo.",
        "..dddddddddwow..",
    ],
    # Asleep: two
    "sleep2": [
        ".......zzzz.....",
        ".........z..zzzz",
        "........z.....z.",
        ".......zzzz..z..",
        "............zzzz",
        "...oooooo.......",
        "..oodoodo.o...o.",
        ".oodoodoodooooo.",
        ".oodoodoodododo.",
        ".ooooooooooopoo.",
        ".ooooooooooowoo.",
        "..dddddddddwow..",
    ],
    # Asleep: three, drifting away
    "sleep3": [
        "..zzzz.zzzz.....",
        "....z....z..zzzz",
        "...z....z.....z.",
        "..zzzz.zzzz..z..",
        "............zzzz",
        "...oooooo.......",
        "..oodoodo.o...o.",
        ".oodoodoodooooo.",
        ".oodoodoodododo.",
        ".ooooooooooopoo.",
        ".ooooooooooowoo.",
        "..dddddddddwow..",
    ],
}


def png_bytes(rows):
    """Encodes a list of rows of RGBA tuples as a PNG file."""
    height = len(rows)
    width = len(rows[0])
    raw = b"".join(b"\x00" + bytes(c for px in row for c in px) for row in rows)

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def render(grid, mirror=False, cell=CELL):
    rows = []
    for line in grid:
        if mirror:
            line = line[::-1]
        row = [PALETTE[ch] for ch in line for _ in range(cell)]
        rows.extend([row] * cell)
    return rows


def main():
    out = Path(__file__).resolve().parent
    for name, grid in SPRITES.items():
        assert len(grid) == 12 and all(len(line) == 16 for line in grid), name
        (out / f"{name}_r.png").write_bytes(png_bytes(render(grid)))
        (out / f"{name}_l.png").write_bytes(png_bytes(render(grid, mirror=True)))
    print(f"wrote {len(SPRITES) * 2} sprites to {out}")


if __name__ == "__main__":
    main()
