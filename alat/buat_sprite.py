#!/usr/bin/env python3
"""Ubah gambar 2x2 di assets/rano menjadi sprite kecil 1x4 di assets/sprite.

Butuh ImageMagick dan numpy. Jalankan: python3 alat/buat_sprite.py
"""
import subprocess as sp
from pathlib import Path
import numpy as np

AKAR = Path(__file__).resolve().parent.parent / "assets"
TINGGI, LEBAR = 208, 208  # ukuran satu frame, 2x ukuran tampil
# Pengali menyamakan besar kepala Rano di semua pose.
SKALA = {"diam": 1.0, "fokus": 1.0, "jeda": 1.0, "istirahat": 0.88, "selesai": 1.0}
LOMPAT = [0, 30, 65, 0]  # ketinggian tiap frame "selesai", piksel gambar asli


def baca(p):
    w, h = map(int, sp.check_output(["magick", "identify", "-format", "%w %h", p]).split())
    a = np.frombuffer(sp.check_output(["magick", p, "-depth", "8", "rgba:-"]), np.uint8)
    a = a.reshape(h, w, 4).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]  # premultiplied, supaya tepi tidak kotor saat dikecilkan
    return a


def geser(acuan, f, batas=200):
    """Pergeseran terbaik f terhadap acuan, lewat korelasi silang."""
    s = 4
    k = sum(np.fft.ifft2(np.fft.fft2(acuan[::s, ::s, c]) * np.conj(np.fft.fft2(f[::s, ::s, c]))).real for c in range(4))
    n = batas // s
    kecil = np.roll(k, (n, n), (0, 1))[:2 * n + 1, :2 * n + 1]
    y, x = np.unravel_index(kecil.argmax(), kecil.shape)
    kasar, terbaik = ((y - n) * s, (x - n) * s), None
    for dy in range(kasar[0] - s, kasar[0] + s + 1):
        for dx in range(kasar[1] - s, kasar[1] + s + 1):
            e = np.abs(np.roll(f, (dy, dx), (0, 1))[::3, ::3] - acuan[::3, ::3]).sum()
            if terbaik is None or e < terbaik[0]:
                terbaik = (e, dy, dx)
    return terbaik[1:]


def badan(f):
    """Kotak tubuh tanpa kilau kecil: baris dan kolom yang cukup terisi."""
    a = f[..., 3] > 0.5
    y, x = np.where(a.sum(1) > 40)[0], np.where(a.sum(0) > 40)[0]
    return x[0], x[-1], y[0], y[-1]


def proses(nama):
    a = baca(AKAR / "rano" / f"{nama}.png")
    h, w = a.shape[0] // 2, a.shape[1] // 2
    assert a[h - 2:h + 2, :, 3].max() == 0 and a[:, w - 2:w + 2, 3].max() == 0, f"{nama}: frame melewati garis tengah"
    f = [np.pad(a[y:y + h, x:x + w], ((300, 300), (300, 300), (0, 0))) for y in (0, h) for x in (0, w)]
    log = []
    for i in range(1, 4):
        if nama == "selesai" and i in (1, 2):
            p, q = badan(f[0]), badan(f[i])
            dy, dx = p[3] - q[3] - LOMPAT[i], (p[0] + p[1] - q[0] - q[1]) // 2
        else:
            dy, dx = geser(f[0], f[i])
        f[i] = np.roll(f[i], (dy, dx), (0, 1))
        log.append((int(dx), int(dy)))
    x0, x1, _, y1 = badan(f[0])
    sisi = round(960 / SKALA[nama])  # luas kotak potong di gambar asli
    kiri, atas = (x0 + x1) // 2 - sisi // 2, y1 + 36 - sisi
    ada = np.max([g[..., 3] for g in f], 0) > 0.05
    ys, xs = np.where(ada)
    assert xs.min() >= kiri and xs.max() < kiri + sisi and ys.min() >= atas and ys.max() < atas + sisi, f"{nama}: terpotong {xs.min()-kiri, kiri+sisi-xs.max(), ys.min()-atas, atas+sisi-ys.max()}"
    potong = np.concatenate([g[atas:atas + sisi, kiri:kiri + sisi] for g in f], 1)
    rgb = potong[..., :3] / np.maximum(potong[..., 3:], 1e-6)
    out = (np.dstack([rgb, potong[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8)
    ke = AKAR / "sprite" / f"{nama}.png"
    sp.run(["magick", "-size", f"{sisi * 4}x{sisi}", "-depth", "8", "rgba:-", "-filter", "Box",
            "-resize", f"{LEBAR * 4}x{TINGGI}!", "-strip", "-define", "png:compression-level=9", ke],
           input=out.tobytes(), check=True)
    print(f"{nama}: geser {log}, {ke.stat().st_size // 1024} KB")


if __name__ == "__main__":
    (AKAR / "sprite").mkdir(exist_ok=True)
    import sys
    for n in sys.argv[1:] or SKALA:
        proses(n)
