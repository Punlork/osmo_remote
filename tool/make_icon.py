"""Draws the app icon: a flat lens ring with a red record dot. Stdlib only, no gradients.
Run: python3 tool/make_icon.py, then flutter_launcher_icons + flutter_native_splash (see README)."""
import math, struct, zlib

N = 1024
GRAPHITE = (0x14, 0x14, 0x15)
OFF_WHITE = (0xED, 0xED, 0xED)
INK = (0x17, 0x17, 0x17)
RED = (0xE5, 0x48, 0x4D)
WHITE = (0xFF, 0xFF, 0xFF)


def write_png(path, px):
    raw = b''.join(b'\x00' + bytes(row) for row in px)
    chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', N, N, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))


def cov(d):  # anti-aliased coverage from a signed distance in px
    return max(0.0, min(1.0, 0.5 - d))


def draw(scale, ring, dot, bg=None):
    """scale: ring outer diameter as a fraction of the canvas."""
    c = N / 2
    r_out = scale * N / 2
    r_in = r_out * 0.76   # ring stroke = 24% of radius
    r_dot = r_out * 0.40
    rows = []
    for y in range(N):
        row = []
        for x in range(N):
            d = math.hypot(x + 0.5 - c, y + 0.5 - c)
            ring_a = min(cov(d - r_out), 1 - cov(d - r_in))
            dot_a = cov(d - r_dot)
            col, a = (bg, 1.0) if bg else ((0, 0, 0), 0.0)
            for paint, k in ((ring, ring_a), (dot, dot_a)):
                if k > 0:
                    out_a = k + a * (1 - k)
                    col = tuple((paint[i] * k + col[i] * a * (1 - k)) / out_a for i in range(3))
                    a = out_a
            row += [round(v) for v in col] + [round(a * 255)]
        rows.append(row)
    return rows


write_png('assets/icon/icon.png', draw(0.60, OFF_WHITE, RED, GRAPHITE))  # legacy + iOS
write_png('assets/icon/icon_fg.png', draw(0.44, OFF_WHITE, RED))         # adaptive foreground (66% safe zone)
write_png('assets/icon/icon_mono.png', draw(0.44, WHITE, WHITE))          # Android 13 themed icon
write_png('assets/icon/splash_dark.png', draw(0.44, OFF_WHITE, RED))
write_png('assets/icon/splash_light.png', draw(0.44, INK, RED))
print('ok')
