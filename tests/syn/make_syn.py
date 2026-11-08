"""Builds synthetic TPL palettes with analytically known RGBA and the md5 of real decoded textures."""
import struct, os, sys, hashlib, json

OUT = "/home/user/workspace/re4godot/tests/syn"
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- channel widening (GX rules)

def w5(v): return (v << 3) | (v >> 2)
def w6(v): return (v << 2) | (v >> 4)
def w4(v): return (v << 4) | v
def w3(v): return (v << 5) | (v << 2) | (v >> 1)


def rgb565(v):
    return bytes([w5((v >> 11) & 31), w6((v >> 5) & 63), w5(v & 31), 255])


def rgb5a3(v):
    if v & 0x8000:
        return bytes([w5((v >> 10) & 31), w5((v >> 5) & 31), w5(v & 31), 255])
    a3 = (v >> 12) & 7
    return bytes([w4((v >> 8) & 15), w4((v >> 4) & 15), w4(v & 15), w3(a3)])


def ia8c(v):
    a = (v >> 8) & 0xFF
    i = v & 0xFF
    return bytes([i, i, i, a])


# ---------------------------------------------------------------- per-format builders
# each returns (texture bytes, expected RGBA bytes, w, h, fmt, clut info or None)

def build_i4(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 8):
        for tx in range(0, w, 8):
            buf = bytearray(32)
            for k in range(64):
                x, y = tx + k % 8, ty + k // 8
                v = (x * 5 + y * 3) & 0xF
                buf[k // 2] |= (v << 4) if k % 2 == 0 else v
                c = v * 0x11
                # the reference decoder puts the intensity into the alpha channel too
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes([c, c, c, c])
            data += buf
    return bytes(data), bytes(exp), w, h, 0, None


def build_i8(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 4):
        for tx in range(0, w, 8):
            buf = bytearray(32)
            for k in range(32):
                x, y = tx + k % 8, ty + k // 8
                v = (x * 7 + y * 11) & 0xFF
                buf[k] = v
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes([v, v, v, 255])
            data += buf
    return bytes(data), bytes(exp), w, h, 1, None


def build_ia4(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 4):
        for tx in range(0, w, 8):
            buf = bytearray(32)
            for k in range(32):
                x, y = tx + k % 8, ty + k // 8
                i = (x * 3 + y) & 0xF
                a = (x + y * 5) & 0xF
                buf[k] = (i << 4) | a
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes([i * 0x11, i * 0x11, i * 0x11, a * 0x11])
            data += buf
    return bytes(data), bytes(exp), w, h, 2, None


def build_ia8(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 4):
        for tx in range(0, w, 4):
            buf = bytearray(32)
            for k in range(16):
                x, y = tx + k % 4, ty + k // 4
                a, i = (x * 9) & 0xFF, (y * 13) & 0xFF
                buf[k * 2] = a
                buf[k * 2 + 1] = i
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes([i, i, i, a])
            data += buf
    return bytes(data), bytes(exp), w, h, 3, None


def build_rgb565(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 4):
        for tx in range(0, w, 4):
            buf = bytearray(32)
            for k in range(16):
                x, y = tx + k % 4, ty + k // 4
                r5, g6, b5 = x & 31, y & 63, (x + y) & 31
                v = (r5 << 11) | (g6 << 5) | b5
                buf[k * 2:k * 2 + 2] = struct.pack('>H', v)
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = rgb565(v)
            data += buf
    return bytes(data), bytes(exp), w, h, 4, None


def build_rgb5a3(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 4):
        for tx in range(0, w, 4):
            buf = bytearray(32)
            for k in range(16):
                x, y = tx + k % 4, ty + k // 4
                if (x + y) & 1 == 0:
                    v = 0x8000 | ((x & 31) << 10) | ((y & 31) << 5) | ((x ^ y) & 31)
                else:
                    v = ((x & 7) << 12) | ((y & 15) << 8) | ((x & 15) << 4) | ((y >> 1) & 15)
                buf[k * 2:k * 2 + 2] = struct.pack('>H', v)
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = rgb5a3(v)
            data += buf
    return bytes(data), bytes(exp), w, h, 5, None


def build_rgba8(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 4):
        for tx in range(0, w, 4):
            buf = bytearray(64)
            for k in range(16):
                x, y = tx + k % 4, ty + k // 4
                r = (x * 7) & 0xFF
                g = (y * 11) & 0xFF
                b = ((x + y) * 3) & 0xFF
                a = (x * y * 5) & 0xFF
                buf[k * 2] = a
                buf[k * 2 + 1] = r
                buf[32 + k * 2] = g
                buf[32 + k * 2 + 1] = b
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = bytes([r, g, b, a])
            data += buf
    return bytes(data), bytes(exp), w, h, 6, None


def build_cmpr(w=32, h=32):
    data, exp = bytearray(), bytearray(w * h * 4)
    for ty in range(0, h, 8):
        for tx in range(0, w, 8):
            for b in range(4):
                c0 = (0x1F & (b * 3)) << 11 | (0x3F & (b * 5 + tx)) << 5 | (0x1F & (ty + b))
                c1 = (0x1F & (b * 7)) << 11 | (0x3F & (b * 11 + ty)) << 5 | (0x1F & (b * 13))
                pal = [rgb565(c0), rgb565(c1)]
                four = c0 > c1
                if four:
                    p = [rgb565(c0), rgb565(c1)]
                    p.append(bytes([(p[1][0] * 3 + p[0][0] * 5) >> 3, (p[1][1] * 3 + p[0][1] * 5) >> 3,
                                    (p[1][2] * 3 + p[0][2] * 5) >> 3, 255]))
                    p.append(bytes([(p[0][0] * 3 + p[1][0] * 5) >> 3, (p[0][1] * 3 + p[1][1] * 5) >> 3,
                                    (p[0][2] * 3 + p[1][2] * 5) >> 3, 255]))
                else:
                    p = [rgb565(c0), rgb565(c1)]
                    p.append(bytes([(p[0][0] + p[1][0]) >> 1, (p[0][1] + p[1][1]) >> 1, (p[0][2] + p[1][2]) >> 1, 255]))
                    p.append(bytes([0, 0, 0, 0]))
                block = bytearray(struct.pack('>HH', c0, c1))
                rows = []
                for row in range(4):
                    byte = 0
                    for col in range(4):
                        idx = (b + row + col + tx + ty) & 3
                        byte |= idx << (6 - 2 * col)
                        x = tx + (b % 2) * 4 + col
                        y = ty + (b // 2) * 4 + row
                        exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = p[idx]
                    rows.append(byte)
                data += block + bytes(rows)
    return bytes(data), bytes(exp), w, h, 14, None


def pal_entries(fmt, count):
    if fmt == 1:      # RGB565
        return [((i & 31) << 11) | (((i * 2) & 63) << 5) | ((i * 3) & 31) for i in range(count)]
    if fmt == 2:      # RGB5A3
        out = []
        for i in range(count):
            if i & 1:
                out.append(0x8000 | ((i & 31) << 10) | (((i >> 1) & 31) << 5) | ((i >> 2) & 31))
            else:
                out.append(((i & 7) << 12) | (((i >> 3) & 15) << 8) | (((i >> 4) & 15) << 4) | ((i >> 5) & 15))
        return out
    return [((((i * 7) & 0xFF) << 8) | ((i * 13) & 0xFF)) for i in range(count)]  # IA8


def pal_entry_bytes(fmt, v):
    return {1: rgb565, 2: rgb5a3, 0: ia8c}[fmt](v)


def build_indexed(fmt, w, h, pal_fmt, pal_count):
    entries = pal_entries(pal_fmt, pal_count)
    if fmt == 8:      # C4: 4 bits, 8x8
        tw, th, bits = 8, 8, 4
        idx_of = lambda x, y: (x // 2 + y) & 0xF
    elif fmt == 9:    # C8: 8 bits, 8x4
        tw, th, bits = 8, 4, 8
        idx_of = lambda x, y: (x * 3 + y * 5) & 0xFF
    else:             # C14X2: 16 bits, 4x4, low 14 bits
        tw, th, bits = 4, 4, 16
        idx_of = lambda x, y: (x * 17 + y * 13) & 0x3FFF
    data, exp = bytearray(), bytearray(w * h * 4)
    tile_bytes = 32
    for ty in range(0, h, th):
        for tx in range(0, w, tw):
            buf = bytearray(tile_bytes)
            for k in range(tw * th):
                x, y = tx + k % tw, ty + k // tw
                idx = idx_of(x, y)
                if bits == 4:
                    buf[k // 2] |= (idx << 4) if k % 2 == 0 else idx
                elif bits == 8:
                    buf[k] = idx
                else:
                    buf[k * 2:k * 2 + 2] = struct.pack('>H', idx)
                exp[(y * w + x) * 4:(y * w + x) * 4 + 4] = pal_entry_bytes(pal_fmt, entries[idx])
            data += buf
    assert pal_count >= (16 if fmt == 8 else 256)
    return bytes(data), bytes(exp), w, h, fmt, (pal_fmt, pal_count, entries)


# ---------------------------------------------------------------- TPL writer

TPL_VERSION = 0x0020AF30


def write_tpl(path, w, h, fmt, data, clut=None):
    HEADER, DESC, TH, CH = 0, 12, 20, 20 + 36
    pos = CH + (12 if clut else 0)
    if clut:
        pal_fmt, pal_count, entries = clut
        pal_ofs = pos
        pal_bytes = b''.join(struct.pack('>H', v) for v in entries)
        pos += len(pal_bytes)
    pos = (pos + 31) & ~31
    data_ofs = pos
    total = data_ofs + len(data)
    out = bytearray(total)
    struct.pack_into('>III', out, HEADER, TPL_VERSION, 1, DESC)
    struct.pack_into('>II', out, DESC, TH, CH if clut else 0)
    struct.pack_into('>HHIIIIIIfBBBB', out, TH, h, w, fmt, data_ofs, 0, 0, 1, 1, 0.0, 0, 0, 0, 0)
    if clut:
        struct.pack_into('>HBBI I', out, CH, pal_count, 0, 0, pal_fmt, pal_ofs)
        out[pal_ofs:pal_ofs + len(pal_bytes)] = pal_bytes
    out[data_ofs:data_ofs + len(data)] = data
    open(path, 'wb').write(bytes(out))
    return total


BUILDERS = [
    ("I4", build_i4, None), ("I8", build_i8, None), ("IA4", build_ia4, None), ("IA8", build_ia8, None),
    ("RGB565", build_rgb565, None), ("RGB5A3", build_rgb5a3, None), ("RGBA8", build_rgba8, None),
    ("CMPR", build_cmpr, None),
    ("C4", lambda: build_indexed(8, 32, 32, 1, 16), None),
    ("C8", lambda: build_indexed(9, 32, 32, 2, 256), None),
    ("C14X2", lambda: build_indexed(10, 16, 16, 0, 16384), None),
]

manifest = []
for name, fn, _ in BUILDERS:
    data, exp, w, h, fmt, clut = fn()
    tpl = os.path.join(OUT, "syn_%s.tpl" % name)
    size = write_tpl(tpl, w, h, fmt, data, clut)
    open(os.path.join(OUT, "syn_%s.rgba" % name), 'wb').write(exp)
    manifest.append({"name": name, "tpl": os.path.basename(tpl), "rgba": "syn_%s.rgba" % name,
                     "w": w, "h": h, "fmt": fmt, "tex_bytes": len(data), "tpl_bytes": size,
                     "clut": None if clut is None else clut[0], "pal": None if clut is None else clut[1]})
print("синтетика:")
for m in manifest:
    print("  %-7s %2dx%-2d fmt=%2d tex=%6d tpl=%7d clut=%s" % (
        m["name"], m["w"], m["h"], m["fmt"], m["tex_bytes"], m["tpl_bytes"], m["clut"]))

# ---------------------------------------------------------------- md5 of real textures

sys.path.insert(0, "/home/user/workspace/re4repo/tools/motion")
import archive, gxtex

real = []
for path in ["/home/user/workspace/re4data/em/pl00.drs", "/home/user/workspace/re4data/em/em10.drs"]:
    a = archive.Archive(path)
    n = 0
    for e in a.entries(deep=True):
        if e.tag != 'TPL' or n >= 6:
            continue
        n += 1
        for i, t in enumerate(gxtex.parse_tpl(e.data)):
            img = t.decode()
            real.append({"file": os.path.basename(path), "entry": e.index, "tex": i,
                         "fmt": t.fmt, "w": t.width, "h": t.height,
                         "md5": hashlib.md5(img.tobytes()).hexdigest()})
print("реальных текстур в эталоне:", len(real))
json.dump({"synthetic": manifest, "real": real}, open(os.path.join(OUT, "manifest.json"), "w"), indent=1)
