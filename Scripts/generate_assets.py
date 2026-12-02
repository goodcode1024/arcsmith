#!/usr/bin/env python3
"""Generate the Arcsmith app icon without external image libraries.

Run from the repository root:
    python3 Scripts/generate_assets.py
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

W = 1024
H = 1024
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "Arcsmith.swiftpm" / "Sources" / "Arcsmith" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"

pixels = bytearray(W * H * 4)


def put(x: int, y: int, r: float, g: float, b: float, a: float = 1.0) -> None:
    if x < 0 or y < 0 or x >= W or y >= H:
        return
    i = (y * W + x) * 4
    sr, sg, sb, sa = pixels[i], pixels[i + 1], pixels[i + 2], pixels[i + 3]
    da = a
    oa = da + (sa / 255.0) * (1 - da)
    if oa <= 0:
        return
    pixels[i] = int((r * da + (sr / 255.0) * (sa / 255.0) * (1 - da)) / oa * 255)
    pixels[i + 1] = int((g * da + (sg / 255.0) * (sa / 255.0) * (1 - da)) / oa * 255)
    pixels[i + 2] = int((b * da + (sb / 255.0) * (sa / 255.0) * (1 - da)) / oa * 255)
    pixels[i + 3] = int(oa * 255)


def mix(a, b, t: float):
    return a + (b - a) * t


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3 - 2 * t)


def polygon(points, color_fn, edge=None) -> None:
    min_x = max(0, int(min(p[0] for p in points)))
    max_x = min(W - 1, int(max(p[0] for p in points)) + 1)
    min_y = max(0, int(min(p[1] for p in points)))
    max_y = min(H - 1, int(max(p[1] for p in points)) + 1)

    for y in range(min_y, max_y + 1):
        for x in range(min_x, max_x + 1):
            inside = False
            j = len(points) - 1
            for i in range(len(points)):
                xi, yi = points[i]
                xj, yj = points[j]
                if (yi > y) != (yj > y):
                    if x < (xj - xi) * (y - yi) / (yj - yi + 1e-12) + xi:
                        inside = not inside
                j = i
            if inside:
                put(x, y, *color_fn(x, y))

    if edge:
        for i in range(len(points)):
            x1, y1 = points[i]
            x2, y2 = points[(i + 1) % len(points)]
            line(x1, y1, x2, y2, edge[0], edge[1])


def line(x1, y1, x2, y2, color, width=2.0, alpha=0.7) -> None:
    steps = int(max(abs(x2 - x1), abs(y2 - y1)) * 1.5) + 1
    for i in range(steps + 1):
        t = i / steps
        x = x1 + (x2 - x1) * t
        y = y1 + (y2 - y1) * t
        r = int(width)
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                d = math.hypot(dx, dy)
                if d <= width:
                    a = alpha * (1 - smoothstep(width * 0.55, width, d))
                    put(int(x) + dx, int(y) + dy, color[0], color[1], color[2], a)


def hex_rgb(value: str):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) / 255 for i in (0, 2, 4))


def main() -> None:
    # Background: an almost-black graphite gradient with a warm rim.
    for y in range(H):
        for x in range(W):
            t = (x * 0.35 + y * 0.65) / H
            r = mix(0.075, 0.018, t)
            g = mix(0.100, 0.024, t)
            b = mix(0.132, 0.032, t)

            dx = (x - 748) / 520
            dy = (y - 220) / 520
            glow = max(0.0, 1.0 - math.hypot(dx, dy))
            glow = glow * glow * glow
            r = mix(r, 0.95, glow * 0.17)
            g = mix(g, 0.55, glow * 0.10)
            b = mix(b, 0.22, glow * 0.04)

            dx2 = (x - 210) / 520
            dy2 = (y - 860) / 520
            cyan = max(0.0, 1.0 - math.hypot(dx2, dy2))
            cyan = cyan * cyan * cyan
            g = mix(g, 0.55, cyan * 0.07)
            b = mix(b, 0.62, cyan * 0.08)

            # Fine engineering grid.
            if x % 64 < 1 or y % 64 < 1:
                r += 0.018
                g += 0.021
                b += 0.026

            put(x, y, r, g, b)

    # Orbital ring and ticks.
    for y in range(150, 920):
        for x in range(110, 930):
            dx = (x - 512) / 356
            dy = (y - 548) / 330
            d = math.hypot(dx, dy)
            if 0.965 < d < 1.005:
                a = 0.38 * (1 - smoothstep(0.965, 1.005, abs(d - 0.985)))
                put(x, y, 0.42, 0.92, 0.87, a)
            elif 0.86 < d < 0.872:
                put(x, y, 0.42, 0.92, 0.87, 0.12)

    # Radial tick marks, deliberately sparse.
    for index in range(36):
        angle = index / 36 * math.tau
        x1 = 512 + math.cos(angle) * 330
        y1 = 548 + math.sin(angle) * 305
        x2 = 512 + math.cos(angle) * (344 if index % 3 == 0 else 338)
        y2 = 548 + math.sin(angle) * (320 if index % 3 == 0 else 313)
        line(x1, y1, x2, y2, (0.55, 0.85, 0.82), 1.0, 0.28 if index % 3 else 0.45)

    # Soft shadow under the solid.
    for y in range(730, 900):
        for x in range(220, 810):
            dx = (x - 512) / 280
            dy = (y - 810) / 62
            d = math.hypot(dx, dy)
            if d < 1:
                put(x, y, 0.0, 0.0, 0.0, 0.20 * (1 - d) ** 2)

    top = [(512, 236), (772, 388), (512, 548), (252, 388)]
    left = [(252, 388), (512, 548), (512, 842), (252, 684)]
    right = [(772, 388), (512, 548), (512, 842), (772, 684)]

    def top_color(x, y):
        t = (y - 236) / 312
        return (mix(1.0, 0.98, t), mix(0.78, 0.58, t), mix(0.40, 0.23, t))

    def left_color(x, y):
        t = (y - 388) / 454
        return (mix(0.70, 0.40, t), mix(0.35, 0.17, t), mix(0.12, 0.055, t))

    def right_color(x, y):
        t = (y - 388) / 454
        return (mix(0.94, 0.64, t), mix(0.56, 0.30, t), mix(0.20, 0.095, t))

    polygon(top, top_color, edge=((1.0, 0.88, 0.64), 2.5))
    polygon(left, left_color, edge=((0.96, 0.64, 0.34), 2.2))
    polygon(right, right_color, edge=((1.0, 0.72, 0.42), 2.2))

    # Bevels between the faces.
    line(252, 388, 512, 548, (1.0, 0.85, 0.60), 3.0, 0.55)
    line(772, 388, 512, 548, (1.0, 0.85, 0.60), 3.0, 0.58)
    line(512, 548, 512, 842, (0.98, 0.62, 0.32), 3.0, 0.34)

    # A precise cyan arc "sweep" across the base.
    for y in range(700, 950):
        for x in range(120, 910):
            dx = (x - 512) / 360
            dy = (y - 650) / 260
            d = math.hypot(dx, dy)
            if 0.94 < d < 1.0 and y > 650:
                a = 0.85 * (1 - smoothstep(0.94, 1.0, abs(d - 0.97)))
                put(x, y, 0.43, 0.99, 0.91, a)

    # Corner registration marks.
    for px, py, sx, sy in [(72, 72, 1, 1), (952, 72, -1, 1), (72, 952, 1, -1), (952, 952, -1, -1)]:
        line(px, py, px + 34 * sx, py, (0.85, 0.89, 0.94), 1.2, 0.22)
        line(px, py, px, py + 34 * sy, (0.85, 0.89, 0.94), 1.2, 0.22)

    # PNG encoding.
    raw = bytearray()
    for y in range(H):
        raw.append(0)
        raw.extend(pixels[y * W * 4:(y + 1) * W * 4])

    def chunk(kind: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + kind
            + data
            + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
        )

    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(png)
    print(f"Wrote {OUT} ({len(png):,} bytes)")


if __name__ == "__main__":
    main()
