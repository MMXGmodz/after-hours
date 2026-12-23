#!/usr/bin/env python3
"""Generates every surface texture of the game from maths (own work, no
downloads). Run: python3 tools/make_textures.py  ->  assets/surf/*.webp

Each surface has two tileable maps:
  NAME_a.webp  RGB = tint multiplier (linear mean MEAN), A = roughness
  NAME_n.webp  normal map (OpenGL, +Y up)
Colours come from the game: the shader multiplies tint * texture / MEAN."""
import os
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image

N = 1024
MEAN = 0.55
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "surf")
Y, X = np.mgrid[0:N, 0:N] / N          # 0..1, Y down


def rng(s):
    return np.random.default_rng(s)


def noise(seed, lo, hi, slope=1.0, stretch=(1.0, 1.0)):
    """Periodic noise with frequencies lo..hi cycles per tile, 0 mean, unit std."""
    f = np.fft.fftfreq(N) * N
    fx, fy = np.meshgrid(f * stretch[0], f * stretch[1])
    r = np.hypot(fx, fy)
    amp = np.where((r >= lo) & (r <= hi), 1.0 / np.maximum(r, 1) ** slope, 0)
    sp = np.fft.fft2(rng(seed).standard_normal((N, N))) * amp
    out = np.real(np.fft.ifft2(sp))
    return (out - out.mean()) / (out.std() + 1e-9)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(h, r):
    f = np.fft.fftfreq(N)
    fx, fy = np.meshgrid(f, f)
    return np.real(np.fft.ifft2(np.fft.fft2(h) * np.exp(-2 * (np.pi * r) ** 2 * (fx ** 2 + fy ** 2))))


def cells(seed, n):
    """Periodic Voronoi: distance to nearest, second nearest, cell id."""
    from scipy.spatial import cKDTree
    p = rng(seed).random((n, 2))
    q = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, i = cKDTree(q).query(np.stack([X.ravel(), Y.ravel()], 1), k=2)
    return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), (i[:, 0] % n).reshape(N, N)


def save(name, height, val, rough, strength, tint=None):
    """height in metres-ish units * strength -> normals; val = brightness."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(np.uint8(np.round((n * 0.5 + 0.5) * 255))).save(os.path.join(OUT, name + "_n.webp"), quality=94, method=6)
    rgb = np.repeat(np.clip(val, 0.02, None)[..., None], 3, -1)
    if tint is not None:
        rgb = rgb * tint
    for _ in range(6):                  # keep the linear mean fixed after clipping
        rgb = np.clip(rgb * (MEAN / rgb.mean()), 0, 1)
    s = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.maximum(rgb, 1e-6) ** (1 / 2.4) - 0.055)
    a = np.clip(rough, 0.03, 1)[..., None]
    Image.fromarray(np.uint8(np.round(np.concatenate([s, a], -1) * 255)), "RGBA").save(os.path.join(OUT, name + "_a.webp"), quality=90, method=6)


def warm(k, amount):
    """Small hue drift: k>0 warmer, k<0 cooler."""
    return np.stack([1 + k * amount, np.ones_like(k), 1 - k * amount], -1)


def plain():
    g = noise(1, 1, 8, 1.0)
    f = noise(2, 60, 300, 0.4)
    sc = smooth(2.6, 3.2, noise(3, 4, 200, 0.4, (1, 12)))
    save("plain", f * 0.05 - sc * 0.4, 1 + g * 0.035 + f * 0.012 - sc * 0.05, 0.62 + g * 0.05 + sc * 0.1, 0.5)


def brick():
    rows, cols = 10, 4
    w = noise(12, 6, 60, 0.8) * 0.0009
    yy, xx = Y + w, X + np.roll(w, 200, 0)
    r = np.floor(yy * rows)
    sh = (r % 2) * 0.5
    c = np.floor(xx * cols + sh)
    u = (xx * cols + sh) % 1
    v = (yy * rows) % 1
    dx = np.minimum(u, 1 - u) / cols
    dy = np.minimum(v, 1 - v) / rows
    e = np.minimum(dx, dy)
    # rounded, chipped corners
    corner = np.hypot(np.maximum(0.013 - dx, 0), np.maximum(0.013 - dy, 0))
    e = np.minimum(e, 0.013 - corner) + noise(13, 12, 90, 0.6) * 0.0006
    face = smooth(0.0032, 0.0062, e)
    ids = (r % rows).astype(int) * cols + (c % cols).astype(int)
    rv = rng(14).random((rows * cols, 3))[ids]
    grit = noise(15, 40, 400, 0.5)
    blot = noise(16, 3, 30, 1.0)
    pits = smooth(1.9, 2.7, noise(17, 30, 160, 0.2)) * face
    tone = 0.74 + rv[..., 0] * 0.5 + np.where(rv[..., 1] > 0.86, -0.22, 0)
    tone = tone * (1 + blot * 0.05 + grit * 0.035) * (1 - pits * 0.25) * (0.9 + 0.1 * smooth(0.005, 0.02, e))
    mort = 0.62 + grit * 0.05
    val = mort * (1 - face) + tone * face
    k = (rv[..., 2] - 0.5) * 2 * face - 0.7 * (1 - face)
    h = face * (1 + (rv[..., 1] - 0.5) * 0.35) * 5 + grit * 0.16 * face - pits * 1.2 + (1 - face) * grit * 0.25
    save("brick", blur(h, 0.7), val, 0.86 + (1 - face) * 0.1 - blot * 0.02, 0.45, warm(k, 0.07))


def plaster():
    b = noise(21, 8, 70, 0.7)
    f = noise(22, 70, 400, 0.3)
    st = noise(23, 1, 6, 1.0)
    drip = noise(24, 2, 40, 0.9, (1, 9))
    d0, d1, _ = cells(25, 14)
    crack = smooth(0.0022, 0.0, d1 - d0 + np.abs(noise(26, 8, 60)) * 0.004) * smooth(0.4, 1.4, noise(27, 1, 4))
    save("plaster", b * 0.7 + f * 0.25 - crack * 3, (1 + st * 0.045 - np.maximum(drip, 0) * 0.03 + b * 0.02 + f * 0.015) * (1 - crack * 0.35), 0.9 + st * 0.02, 0.33)


def concrete():
    st = noise(31, 1, 12, 1.0)
    f = noise(32, 40, 400, 0.4)
    pores = smooth(2.0, 2.8, noise(33, 40, 130, 0.1))
    d0, d1, _ = cells(34, 8)
    crack = smooth(0.0026, 0.0, d1 - d0 + np.abs(noise(35, 6, 80)) * 0.006) * smooth(0.2, 1.2, noise(36, 1, 4))
    save("concrete", f * 0.35 - pores * 2.4 - crack * 3.5 + st * 0.2, (1 + st * 0.075 + f * 0.04) * (1 - pores * 0.3) * (1 - crack * 0.45), 0.88 - st * 0.03, 0.4)


def grain(seed, stretch=14.0):
    bend = noise(seed, 1, 5, 1.2) * 0.012
    ring = np.sin((Y + bend) * 2 * np.pi * 9 + noise(seed + 1, 1, 6, 1.0, (4, 1)) * 2.2)
    fibre = noise(seed + 2, 12, 420, 0.55, (stretch, 1))
    pore = smooth(1.3, 2.4, noise(seed + 3, 50, 420, 0.1, (18, 1)))
    return ring, fibre, pore


def wood():
    ring, fibre, pore = grain(40)
    val = 1 + ring * 0.07 + fibre * 0.085 - pore * 0.16
    save("wood", fibre * 0.4 - pore * 1.1 + ring * 0.2, val, 0.66 + pore * 0.12 - fibre * 0.03, 0.42, warm(-ring, 0.02))


def planks():
    rows = 8
    r = np.floor(Y * rows).astype(int) % rows
    rv = rng(50).random((rows, 4))
    v = (Y * rows) % 1
    off = rv[r, 0]
    ux = (X + off) % 1
    joint = np.minimum(np.abs(ux - 0.5), np.minimum(ux, 1 - ux) + (rv[r, 1] > 0.5) * 1.0)
    half = (ux > 0.5).astype(int)
    tone = rng(51).random((rows, 2))[r, half]
    ring, fibre, pore = grain(52)
    # every board shows another piece of the wood
    sh = (rv[r, 2] * N).astype(int) + half * 311
    ii = (np.arange(N)[None, :] + sh) % N
    jj = np.arange(N)[:, None] * np.ones((1, N), int)
    ring, fibre, pore = ring[jj, ii], fibre[jj, ii], pore[jj, ii]
    e = np.minimum(np.minimum(v, 1 - v) / rows, joint)
    gap = 1 - smooth(0.0012, 0.0034, e)
    nail = smooth(0.0042, 0.003, np.hypot(np.abs(ux - 0.5) - 0.012, np.minimum(np.abs(v - 0.25), np.abs(v - 0.75)) / rows))
    val = (0.8 + tone * 0.4) * (1 + ring * 0.06 + fibre * 0.08 - pore * 0.15) * (1 - gap * 0.78) * (1 - nail * 0.55)
    edge = smooth(0.0, 0.007, e)
    save("planks", fibre * 0.3 - pore * 0.8 + edge * 5 - nail * 2, val, 0.6 + pore * 0.12 + gap * 0.3 + (tone - 0.5) * 0.1, 0.42, warm(tone - 0.5, 0.06))


def metal():
    br = noise(61, 20, 420, 0.3, (22, 1))
    g = noise(62, 1, 10, 1.0)
    sc = smooth(2.5, 3.0, noise(63, 10, 300, 0.2, (10, 1))) + smooth(2.7, 3.2, noise(64, 10, 300, 0.2, (1, 9)))
    dent = noise(65, 2, 8, 1.4)
    save("metal", br * 0.1 + dent * 1.2 - sc * 0.5, 1 + br * 0.035 + g * 0.05 + sc * 0.12, 0.42 + g * 0.07 + br * 0.03 + sc * 0.08, 0.4)


def fabric():
    n = 64
    u, v = X * n, Y * n
    over = ((np.floor(u) + np.floor(v)) % 2)
    warp = np.sin(np.pi * (u % 1)) * (0.55 + 0.45 * over)
    weft = np.sin(np.pi * (v % 1)) * (1.0 - 0.45 * over)
    h = np.maximum(warp, weft)
    fz = noise(71, 60, 400, 0.4)
    sl = noise(72, 2, 40, 0.8, (1, 6))
    save("fabric", h * 1.7 + fz * 0.2, 0.78 + h * 0.3 + fz * 0.03 + sl * 0.025, 0.93 + fz * 0.01, 0.6)


def denim():
    n = 72
    t = ((X * n + Y * n) % 1)
    h = np.sin(np.pi * t) ** 0.7
    slub = noise(81, 20, 300, 0.4, (1, 8))
    wear = noise(82, 1, 8, 1.0)
    save("denim", h * 1.3 + slub * 0.3, 0.72 + h * 0.36 + slub * 0.08 + wear * 0.06, 0.92 - h * 0.03, 0.55)


def shingles():
    rows, cols = 8, 6
    r = np.floor(Y * rows).astype(int) % rows
    v = (Y * rows) % 1            # 0 top .. 1 lower edge
    sh = rng(90).random(rows)[r]
    w = X * cols + sh
    c = np.floor(w).astype(int) % cols
    u = w % 1
    rv = rng(91).random((rows * cols, 2))[r * cols + c]
    side = smooth(0.0, 0.05, np.minimum(u, 1 - u))
    g = noise(92, 60, 420, 0.3)
    m = noise(93, 2, 20, 1.0)
    val = (0.72 + rv[..., 0] * 0.55) * (1 + g * 0.09 + m * 0.05) * (0.55 + 0.45 * side) * (0.5 + 0.5 * smooth(0.0, 0.16, v))
    save("shingles", (v * 6 + rv[..., 1]) * 1.0 + side * 2.5 + g * 0.5, val, 0.94 + g * 0.01, 0.4)


def siding():
    rows = 10
    r = np.floor(Y * rows).astype(int) % rows
    v = (Y * rows) % 1
    tone = rng(100).random(rows)[r]
    f = noise(101, 12, 400, 0.6, (12, 1))
    g = noise(102, 1, 10, 1.0)
    val = (0.95 + tone * 0.09) * (1 + f * 0.022 + g * 0.03) * (0.5 + 0.5 * smooth(0.0, 0.14, v))
    save("siding", v * 9 + f * 0.25, val, 0.72 + g * 0.03, 0.4)


def tiles():
    n = 8
    e = np.minimum(np.minimum((X * n) % 1, 1 - (X * n) % 1), np.minimum((Y * n) % 1, 1 - (Y * n) % 1)) / n
    face = smooth(0.0016, 0.0042, e)
    ids = (np.floor(X * n) * n + np.floor(Y * n)).astype(int)
    rv = rng(110).random(n * n)[ids]
    g = noise(111, 1, 14, 1.0)
    val = ((0.9 + rv * 0.16) * (1 + g * 0.03)) * face + 0.5 * (1 - face)
    save("tiles", smooth(0.0, 0.01, e) * 5, val, 0.22 + (1 - face) * 0.6 + np.clip(g, 0, 3) * 0.05, 0.4)


def corrugated():
    n = 20
    h = np.sin(X * n * 2 * np.pi)
    drip = np.maximum(noise(120, 3, 60, 0.8, (1, 10)), 0)
    g = noise(121, 1, 10, 1.0)
    rust = smooth(1.1, 2.2, noise(122, 2, 60, 0.9, (1, 3)))
    val = (1 + h * 0.13 + g * 0.05 - drip * 0.045) * (1 - rust * 0.3)
    save("corrugated", h * 11, val, 0.5 + rust * 0.35 + g * 0.04, 0.4, warm(rust, 0.4))


def bark():
    r = noise(131, 5, 50, 0.7, (1, 5))
    f = noise(132, 40, 400, 0.4, (1, 3))
    rd = 1 - np.abs(r) / 1.6
    val = 1.15 - np.clip(rd, 0, 1) * 0.5 + f * 0.07
    save("bark", -np.clip(rd, 0, 1) * 9 + f * 0.7, val, 0.95 * np.ones_like(r), 0.4)


def plaid():
    n = 64
    over = ((np.floor(X * n) + np.floor(Y * n)) % 2)
    h = np.maximum(np.sin(np.pi * ((X * n) % 1)) * (0.6 + 0.4 * over), np.sin(np.pi * ((Y * n) % 1)) * (1.0 - 0.4 * over))

    def bands(t):
        t = (t * 4) % 1
        b = smooth(0.0, 0.012, t - 0.08) * smooth(0.0, 0.012, 0.5 - t)
        thin = smooth(0.0, 0.01, t - 0.72) * smooth(0.0, 0.01, 0.78 - t)
        return b, thin
    a, at = bands(X)
    b, bt = bands(Y)
    val = (1.25 - 0.45 * a) * (1.25 - 0.45 * b) * (1 + 0.7 * at) * (1 + 0.7 * bt) * (0.8 + 0.25 * h)
    save("plaid", h * 1.7, val, 0.93 * np.ones_like(h), 0.6)


def asphalt():
    d0, d1, i = cells(140, 26000)
    rv = rng(141).random(26000)[i]
    st = np.clip((d1 - d0) * 220, 0, 1)
    g = noise(142, 1, 8, 1.0)
    e0, e1, _ = cells(143, 7)
    crack = smooth(0.003, 0.0, e1 - e0 + np.abs(noise(144, 6, 90)) * 0.006) * smooth(0.0, 1.0, noise(145, 1, 4))
    val = (0.62 + rv ** 3 * 1.1 * st) * (1 + g * 0.09) * (1 - crack * 0.6)
    save("asphalt", st * (0.6 + rv) * 2.0 - crack * 6, val, 0.9 - st * 0.08 * rv, 0.4)


def paving():
    n = 2
    w = noise(150, 6, 60, 0.8) * 0.0008
    a, b = (X + w) * n, (Y + w) * n
    e = np.minimum(np.minimum(a % 1, 1 - a % 1), np.minimum(b % 1, 1 - b % 1)) / n
    face = smooth(0.003, 0.007, e + noise(151, 10, 90, 0.5) * 0.0007)
    ids = (np.floor(a) % n * n + np.floor(b) % n).astype(int)
    tone = np.array([0.93, 1.05, 1.0, 0.97])[ids]
    st = noise(152, 1, 16, 1.0)
    f = noise(153, 50, 420, 0.3)
    gum = smooth(0.0068, 0.0055, cells(154, 26)[0])
    pores = smooth(2.1, 2.9, noise(155, 60, 200, 0.1))
    val = tone * (1 + st * 0.06 + f * 0.05) * (1 - gum * 0.3) * (1 - pores * 0.22)
    save("paving", smooth(0.0, 0.012, e) * 6 + f * 0.4 - pores * 1.6 + gum * 0.6, val * face + 0.42 * (1 - face), 0.88 - gum * 0.2 - st * 0.02, 0.4)


def grass():
    blades = np.zeros((N, N))
    tone = np.full((N, N), 0.35)
    r = rng(160)
    m = 15000
    px, py, an, ln, br = r.random(m) * N, r.random(m) * N, r.normal(-np.pi / 2, 0.75, m), r.uniform(16, 46, m), r.random(m)
    for k in range(m):                  # painter's order: later blades on top
        t = np.linspace(0, 1, int(ln[k]))
        cx = px[k] + np.cos(an[k]) * t * ln[k] + np.sin(an[k] * 3) * t * t * 7
        cy = py[k] + np.sin(an[k]) * t * ln[k]
        z = k / m
        for o in (-1, 0, 1):
            ii, jj = (cx + o).astype(int) % N, cy.astype(int) % N
            keep = (abs(o) <= (1 - t) * 1.6)
            ii, jj, tt = ii[keep], jj[keep], t[keep]
            tone[jj, ii] = (0.42 + 0.62 * tt) * (0.72 + 0.56 * br[k]) * (0.55 + 0.45 * z)
            blades[jj, ii] = tt * 3 + z * 4 + (1 - abs(o)) * 0.6
    g = noise(161, 1, 10, 1.0)
    save("grass", blur(blades, 0.8), blur(tone, 0.5) * (1 + g * 0.08), 0.95 * np.ones((N, N)), 0.35, warm(noise(162, 2, 30, 0.7), 0.05))


def dirt():
    b = noise(171, 2, 60, 1.0)
    f = noise(172, 60, 420, 0.3)
    d0, d1, i = cells(173, 900)
    rad = rng(174).random(900)[i] ** 3 * 0.013
    peb = smooth(0.0, 0.35, 1 - d0 / np.maximum(rad, 1e-4))
    val = (1 + b * 0.1 + f * 0.07) * (1 + peb * (rng(175).random(900)[i] - 0.3) * 0.5)
    save("dirt", b * 2.0 + f * 0.5 + peb * 5, val, 0.96 - peb * 0.12, 0.4)


def hair():
    a = noise(180, 20, 200, 0.6, (1, 26))
    b = noise(181, 6, 40, 0.8, (1, 14))
    save("hair", a * 0.9 + b * 1.3, 1 + a * 0.13 + b * 0.13, 0.62 - a * 0.05, 0.5)


def leaves():
    """Alpha card with a spray of leaves, and one with fir twigs."""
    from PIL import ImageDraw
    for name, seed in (("leaf_card", 5), ("fir_card", 6)):
        s = 1024
        im = Image.new("RGBA", (s, s), (90, 90, 90, 0))
        d = ImageDraw.Draw(im)
        r = rng(seed)
        if name == "leaf_card":
            for k in range(210):
                rad = 0.44 * np.sqrt(r.random()) * (1 - 0.15 * k / 210)
                a = r.random() * 2 * np.pi
                cx, cy = s * (0.5 + rad * np.cos(a)), s * (0.5 + rad * np.sin(a))
                L, W = r.uniform(48, 82), r.uniform(20, 32)
                th = a + r.normal(0, 0.7)
                t = np.linspace(0, 1, 9)
                wid = np.sin(np.pi * t ** 0.8) * W
                ax, nx = np.array([np.cos(th), np.sin(th)]), np.array([-np.sin(th), np.cos(th)])
                c = np.array([cx, cy]) - ax * L * 0.5
                left = [tuple(c + ax * L * q + nx * o) for q, o in zip(t, wid)]
                right = [tuple(c + ax * L * q - nx * o) for q, o in zip(t, wid)]
                v = int(np.clip(105 + 105 * k / 210 + r.normal(0, 16), 60, 245))
                d.polygon(left + right[::-1], fill=(v, v, int(v * 0.93), 255))
                d.polygon(left, fill=(int(v * 0.86), int(v * 0.88), int(v * 0.78), 255))
                d.line([left[0], tuple(c + ax * L * 0.95)], fill=(int(v * 0.72),) * 3 + (255,), width=3)
        else:
            for k in range(11):
                y0 = s * (0.06 + 0.085 * k)
                for side in (-1, 1):
                    L = s * (0.17 + 0.3 * (k / 10) ** 0.7)
                    p0 = np.array([s * 0.5, y0])
                    dr = np.array([side * 0.86, 0.5])
                    v = int(110 + 9 * k)
                    for q in np.linspace(0.02, 1, 60):
                        p = p0 + dr * L * q
                        for sd in (-1, 1):
                            nd = np.array([side * (0.75 if sd > 0 else 0.2), 0.75 if sd > 0 else -0.55])
                            tip = p + nd * r.uniform(44, 66) * (1.1 - 0.55 * q)
                            g = int(np.clip(v + r.normal(0, 20), 60, 235))
                            d.line([tuple(p), tuple(tip)], fill=(g, g, g, 255), width=9)
                    d.line([tuple(p0), tuple(p0 + dr * L)], fill=(80, 66, 54, 255), width=7)
            d.line([(s / 2, 20), (s / 2, s - 30)], fill=(80, 66, 54, 255), width=12)
        arr = np.asarray(im.resize((512, 512), Image.LANCZOS)).astype(float)
        # bleed colour under the transparent edge
        al = arr[..., 3:] / 255
        arr[..., :3] = arr[..., :3] * al + (1 - al) * 128
        Image.fromarray(np.uint8(arr), "RGBA").save(os.path.join(OUT, name + ".webp"), quality=92, method=6)


ALL = [plain, brick, plaster, concrete, wood, planks, metal, fabric, denim, shingles, siding, tiles, corrugated, bark, plaid, asphalt, paving, grass, dirt, hair, leaves]


def run(i):
    ALL[i]()


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    pick = [i for i, f in enumerate(ALL) if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]]
    with ProcessPoolExecutor(4) as ex:
        list(ex.map(run, pick))
