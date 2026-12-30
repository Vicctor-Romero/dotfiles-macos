#!/usr/bin/env python3
"""Renders the pictures of the cat used in the README.

    python3 make_preview.py [output folder]

Writes cat.gif (a short loop of what the cat does) and cat-poses.png (every
pose) into the output folder, by default docs/ at the top of the repo. Both are
drawn from the sprites in make_sprites.py; neither is a screen recording.
No third-party packages needed.
"""

import struct
import sys
from pathlib import Path

from make_sprites import PALETTE, SPRITES, png_bytes

BAR = (0x1A, 0x1B, 0x26)     # the bar's color
ISLAND = (0x00, 0x00, 0x00)  # the hardware island

# GIF color table: the bar, the island, then the sprite colors
COLORS = [BAR, ISLAND] + [PALETTE[ch][:3] for ch in "odwkpz"]
INDEX = {ch: 2 + i for i, ch in enumerate("odwkpz")}

CELL = 5            # image pixels per grid cell (a cell is 2 x 2 points on screen)
WIDTH, HEIGHT = 110, 19   # the stage in cells: a 220-point stretch of the 38-point bar
FLOOR = HEIGHT - 12       # top row of a sprite standing on the bar's bottom edge
ISLAND_LEFT, ISLAND_RIGHT = 40, 70  # the island: 30 cells wide, 16 tall, centered
ISLAND_TOP, ISLAND_BOTTOM = 1, 17


def in_island(x, y):
    """True for the cells of a capsule: a rectangle with fully rounded ends."""
    if not (ISLAND_LEFT <= x < ISLAND_RIGHT and ISLAND_TOP <= y < ISLAND_BOTTOM):
        return False
    radius = (ISLAND_BOTTOM - ISLAND_TOP) / 2
    cy = ISLAND_TOP + radius
    cx = min(max(x + 0.5, ISLAND_LEFT + radius), ISLAND_RIGHT - radius)
    return (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= radius ** 2


def stage(pose, facing, x, lift=0):
    """One frame as rows of color indexes: the cat at cell x, then the island
    on top of it, the way the real island hides whatever passes behind."""
    grid = [[0] * WIDTH for _ in range(HEIGHT)]
    for r, line in enumerate(SPRITES[pose]):
        if facing == "l":
            line = line[::-1]
        for c, ch in enumerate(line):
            gx, gy = x + c, FLOOR - lift + r
            if ch != "." and 0 <= gx < WIDTH and 0 <= gy < HEIGHT:
                grid[gy][gx] = INDEX[ch]
    for y in range(HEIGHT):
        for x_ in range(WIDTH):
            if in_island(x_, y):
                grid[y][x_] = 1
    return grid


def story():
    """The loop: (pose, facing, x, lift, milliseconds) per frame."""
    frames = []

    def hold(pose, x, ms, facing="r", lift=0):
        frames.append((pose, facing, x, lift, ms))

    def walk(start, end, facing="r"):
        step = 3 if end > start else -3
        for i, x in enumerate(range(start, end, step)):
            hold(f"walk{i % 2 + 1}", x, 140, facing)

    # Walks in, sits, blinks
    walk(-16, 8)
    hold("sit", 8, 700)
    hold("blink", 8, 250)
    hold("sit", 8, 600)
    # Grooms, and gets caught at it
    hold("groom_stare", 8, 500)
    for _ in range(2):
        for _ in range(4):
            hold("groom1", 8, 280)
            hold("groom2", 8, 280)
        hold("groom_stare", 8, 1000)
    hold("sit", 8, 400)
    # Goes to the island, stands up, scratches it and leans on it
    walk(8, 26)
    for _ in range(5):
        hold("stand1", 26, 220)
        hold("stand2", 26, 220)
    hold("lean", 27, 2500)
    hold("stand1", 26, 300)
    hold("sit", 26, 500)
    # Walks behind the island to the other side
    walk(26, 79)
    hold("sit", 79, 600)
    # Hunts something: wiggle, leap, swat
    for _ in range(2):
        hold("crouch1", 79, 110)
        hold("crouch2", 79, 110)
    hold("leap", 82, 90, lift=2)
    hold("leap", 86, 90, lift=4)
    hold("leap", 90, 90, lift=2)
    for _ in range(2):
        hold("paw", 92, 160)
        hold("sit", 92, 120)
    # Curls up and sleeps
    hold("sleep0", 92, 900)
    for _ in range(2):
        hold("sleep1", 92, 700)
        hold("sleep2", 92, 700)
        hold("sleep3", 92, 900)
        hold("sleep0", 92, 1100)
    # Wakes up and leaves
    hold("sit", 92, 500)
    walk(92, 113)
    return frames


def lzw(pixels, min_code_size):
    """GIF-flavored LZW: returns the compressed bytes for a list of indexes."""
    clear = 1 << min_code_size
    end = clear + 1
    out = bytearray()
    buffer = 0
    bits = 0

    def emit(code, size):
        nonlocal buffer, bits
        buffer |= code << bits
        bits += size
        while bits >= 8:
            out.append(buffer & 0xFF)
            buffer >>= 8
            bits -= 8

    table = {(i,): i for i in range(clear)}
    next_code = end + 1
    size = min_code_size + 1
    emit(clear, size)
    word = ()
    for px in pixels:
        longer = word + (px,)
        if longer in table:
            word = longer
            continue
        emit(table[word], size)
        if next_code < 4096:
            table[longer] = next_code
            if next_code == (1 << size) and size < 12:
                size += 1
            next_code += 1
        else:
            emit(clear, size)
            table = {(i,): i for i in range(clear)}
            next_code = end + 1
            size = min_code_size + 1
        word = (px,)
    emit(table[word], size)
    emit(end, size)
    if bits:
        out.append(buffer & 0xFF)
    return bytes(out)


def gif_bytes(frames):
    width, height = WIDTH * CELL, HEIGHT * CELL
    out = bytearray(b"GIF89a")
    out += struct.pack("<HHBBB", width, height, 0xF2, 0, 0)  # 8-color global table
    for color in COLORS:
        out += bytes(color)
    out += b"\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00"  # loop forever
    for pose, facing, x, lift, ms in frames:
        grid = stage(pose, facing, x, lift)
        pixels = []
        for row in grid:
            line = [idx for idx in row for _ in range(CELL)]
            pixels.extend(line * CELL)
        out += b"\x21\xF9\x04\x00" + struct.pack("<H", max(2, ms // 10)) + b"\x00\x00"
        out += b"\x2C" + struct.pack("<HHHHB", 0, 0, width, height, 0)
        data = lzw(pixels, 3)
        out += b"\x03"
        for i in range(0, len(data), 255):
            block = data[i:i + 255]
            out += bytes([len(block)]) + block
        out += b"\x00"
    out += b"\x3B"
    return bytes(out)


def poses_png(per_row=7, cell=6, gap=2):
    """Every pose facing right, on the bar's color."""
    names = list(SPRITES)
    bg = BAR + (255,)
    cols = per_row * 16 + (per_row + 1) * gap
    lines = -(-len(names) // per_row)
    grid = [[bg] * cols for _ in range(lines * 12 + (lines + 1) * gap)]
    for i, name in enumerate(names):
        left = gap + (i % per_row) * (16 + gap)
        top = gap + (i // per_row) * (12 + gap)
        for r, line in enumerate(SPRITES[name]):
            for c, ch in enumerate(line):
                if ch != ".":
                    grid[top + r][left + c] = PALETTE[ch]
    rows = []
    for row in grid:
        wide = [px for px in row for _ in range(cell)]
        rows.extend([wide] * cell)
    return png_bytes(rows)


def main():
    here = Path(__file__).resolve().parent
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else here.parents[2] / "docs"
    out.mkdir(parents=True, exist_ok=True)
    frames = story()
    (out / "cat.gif").write_bytes(gif_bytes(frames))
    (out / "cat-poses.png").write_bytes(poses_png())
    seconds = sum(f[4] for f in frames) / 1000
    print(f"wrote {out / 'cat.gif'} ({len(frames)} frames, {seconds:.0f} s) and {out / 'cat-poses.png'}")


if __name__ == "__main__":
    main()
