#!/usr/bin/env python3
"""Draw the MoneyTrack launcher and Play Store icons without extra libraries."""

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BLUE = (47, 111, 237, 255)
WHITE = (255, 255, 255, 255)
GOLD = (246, 196, 69, 255)
NAVY = (27, 58, 122, 255)


def write_png(path: Path, pixels):
    height = len(pixels)
    width = len(pixels[0]) // 4
    raw = b"".join(b"\x00" + row for row in pixels)

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def blank(size, color):
    row = bytes(color) * size
    return [bytearray(row) for _ in range(size)]


def put(image, x, y, color):
    size = len(image)
    if 0 <= x < size and 0 <= y < size and color[3]:
        image[y][x * 4 : x * 4 + 4] = bytes(color)


def fill_round_rect(image, x0, y0, x1, y1, radius, color):
    for y in range(y0, y1):
        for x in range(x0, x1):
            dx = 0
            dy = 0
            if x < x0 + radius and y < y0 + radius:
                dx, dy = x0 + radius - x, y0 + radius - y
            elif x >= x1 - radius and y < y0 + radius:
                dx, dy = x - (x1 - radius - 1), y0 + radius - y
            elif x < x0 + radius and y >= y1 - radius:
                dx, dy = x0 + radius - x, y - (y1 - radius - 1)
            elif x >= x1 - radius and y >= y1 - radius:
                dx, dy = x - (x1 - radius - 1), y - (y1 - radius - 1)
            if dx * dx + dy * dy <= radius * radius:
                put(image, x, y, color)


def fill_circle(image, cx, cy, radius, color):
    r2 = radius * radius
    for y in range(int(cy - radius), int(cy + radius) + 1):
        for x in range(int(cx - radius), int(cx + radius) + 1):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r2:
                put(image, x, y, color)


def wallet_icon(size, full_bleed=True):
    image = blank(size, BLUE if full_bleed else (0, 0, 0, 0))
    scale = size / 108
    body = (int(30 * scale), int(40 * scale), int(78 * scale), int(74 * scale))
    fill_round_rect(image, *body, max(2, int(6 * scale)), WHITE)
    band_top = int(52 * scale)
    band_bottom = int(68 * scale)
    fill_round_rect(
        image,
        int(50 * scale),
        band_top,
        int(82 * scale),
        band_bottom,
        max(2, int(4 * scale)),
        BLUE if full_bleed else (47, 111, 237, 255),
    )
    fill_circle(image, int(70 * scale), int(38 * scale), max(3, int(7 * scale)), GOLD)
    return [bytes(row) for row in image]


def feature_graphic():
    width, height = 1024, 500
    row = bytes(BLUE) * width
    image = [bytearray(row) for _ in range(height)]
    icon = wallet_icon(280, full_bleed=False)

    def put_xy(x, y, color):
        if 0 <= x < width and 0 <= y < height and color[3]:
            image[y][x * 4 : x * 4 + 4] = bytes(color)

    ox, oy = 120, 110
    for y, src in enumerate(icon):
        for x in range(280):
            color = tuple(src[x * 4 : x * 4 + 4])
            if color[3]:
                put_xy(ox + x, oy + y, color)
    # Simple block letters for MONEYTRACK, drawn as a compact mark beside the icon.
    text = "MONEYTRACK"
    glyph = {
        "M": ["10001", "11011", "10101", "10001", "10001", "10001", "10001"],
        "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
        "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
        "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
        "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
        "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
        "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
        "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
        "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    }
    scale = 10
    start_x, start_y = 460, 190
    cursor = start_x
    for char in text:
        rows = glyph[char]
        for dy, bits in enumerate(rows):
            for dx, bit in enumerate(bits):
                if bit == "1":
                    for py in range(scale):
                        for px in range(scale):
                            put_xy(cursor + dx * scale + px, start_y + dy * scale + py, WHITE)
        cursor += 6 * scale
    return [bytes(row) for row in image]


def main():
    densities = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    res = ROOT / "android/app/src/main/res"
    for folder, size in densities.items():
        write_png(res / folder / "ic_launcher.png", wallet_icon(size))
    store = ROOT / "store"
    write_png(store / "ic_launcher_512.png", wallet_icon(512))
    write_png(store / "feature_graphic_1024x500.png", feature_graphic())


if __name__ == "__main__":
    main()
