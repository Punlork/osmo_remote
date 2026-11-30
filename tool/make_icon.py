"""Draws the app icon (record key: machined ring + red lens) as PNGs. Stdlib only.
Run: python3 tool/make_icon.py  -> assets/icon/icon.png (full) and icon_fg.png (adaptive foreground)."""
import math, struct, zlib

N = 1024
BG = (0x14, 0x14, 0x15)

def png(path, rows):
    raw = b''.join(b'\x00' + bytes(r) for r in rows)
    chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', N, N, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))

def lerp(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))
def cov(d): return max(0.0, min(1.0, 0.5 - d))  # 1px anti-aliased edge from signed distance

def draw(scale, background):
    c = N / 2
    r_ring, r_well, r_lens = 0.5 * scale * N, 0.41 * scale * N, 0.36 * scale * N
    rows = []
    for y in range(N):
        row = []
        for x in range(N):
            px, py = x + 0.5 - c, y + 0.5 - c
            d = math.hypot(px, py)
            col, a = (BG, 1.0) if background else ((0, 0, 0), 0.0)
            # ring: grey lit from above
            t = (py / r_ring + 1) / 2
            ring = lerp((0x3A, 0x3A, 0x3E), (0x1A, 0x1A, 0x1C), max(0, min(1, t)))
            k = cov(d - r_ring)
            col, a = lerp(col, ring, k if a else 1) if a else ring, max(a, k)
            # dark well
            col = lerp(col, (0x0F, 0x0F, 0x10), cov(d - r_well))
            # red lens, radial highlight up-left
            hx, hy = px + 0.3 * r_lens, py + 0.4 * r_lens
            u = min(1.0, math.hypot(hx, hy) / (1.5 * r_lens))
            lens = lerp((0xFF, 0x7A, 0x7E), (0xE5, 0x48, 0x4D), min(1, u * 2)) if u < 0.5 else lerp((0xE5, 0x48, 0x4D), (0xB8, 0x32, 0x3A), (u - 0.5) * 2)
            col = lerp(col, lens, cov(d - r_lens))
            row += [round(v) for v in col] + [round(a * 255)]
        rows.append(row)
    return rows

png('assets/icon/icon.png', draw(0.78, True))      # legacy + iOS: full square
png('assets/icon/icon_fg.png', draw(0.56, False))  # adaptive: keep inside the 66% safe zone
print('ok')
