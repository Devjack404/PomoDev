#!/usr/bin/env python3
"""Buang latar gambar di assets/api lalu buat sprite api streak di assets/sprite.

nyala.png: 24 frame (6x4). diam.png dan mati.png: satu api, bentuknya sama persis.
Butuh ImageMagick dan numpy. Jalankan: python3 alat/buat_api.py
"""
import subprocess as sp
from pathlib import Path
import numpy as np

AKAR = Path(__file__).resolve().parent.parent / "assets"
SISI = 96  # ukuran satu frame, 3x ukuran tampil
# Warna luar, tengah, inti untuk tiap tingkat. Batas harinya ada di ApiStreak.qml.
WARNA = {
    "ungu": ("8b2cf5", "b44cff", "e879ff"),
    "merah": ("c4001d", "f5233c", "ff7a6b"),
    "pink": ("e8187a", "ff4fa3", "ffa8d2"),
    "hijau": ("009e60", "1fd17c", "a6ffcb"),
    "diamond": ("1e90ff", "52c8ff", "d4f8ff"),
}


def baca(p):
    w, h = map(int, sp.check_output(["magick", "identify", "-format", "%w %h", p]).split())
    a = np.frombuffer(sp.check_output(["magick", p, "-depth", "8", "rgb:-"]), np.uint8)
    return a.reshape(h, w, 3).astype(np.float32) / 255


def topeng(a):
    """Latar abu-abu dan bayangannya pucat atau gelap; api pekat dan terang."""
    m = (a.max(2) - a.min(2) > 0.35) & (a.max(2) > 0.7)
    for _ in range(3):  # kikis tepi supaya tidak ada pinggiran kotor
        m = m & np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)
    return m


def pangkal(m):
    """Titik tengah-bawah badan api. Percikan ada di atas, jadi tidak ikut dihitung."""
    y = np.where(m.sum(1) > 5)[0]
    bawah, atas = y[-1], y[0]
    x = np.where(m[bawah - (bawah - atas) // 4:bawah].any(0))[0]
    return (x[0] + x[-1]) // 2, bawah, x[-1] - x[0]


def tulis(gambar, ke):
    """Gabung frame berjajar, kecilkan dengan alpha premultiplied."""
    a = np.concatenate(gambar, 1)
    sp.run(["magick", "-size", f"{a.shape[1]}x{a.shape[0]}", "-depth", "8", "rgba:-",
            "-filter", "Box", "-resize", f"{SISI * len(gambar)}x{SISI}!", "-strip", str(ke)],
           input=(a * 255).round().astype(np.uint8).tobytes(), check=True)


def warnai(a, warna):
    """Ganti tiga lapis oranye dengan warna lain. Kilau putihnya dipertahankan."""
    kilau = np.clip((a[..., 2] - 0.12) / 0.88, 0, 1)
    hijau = (a[..., 1] - kilau) / np.maximum(1 - kilau, 1e-6)
    lapis = np.array([list(bytes.fromhex(w)) for w in warna], np.float32) / 255
    b = np.dstack([np.interp(hijau, np.array([74, 148, 211]) / 255, lapis[:, c]) for c in range(3)])
    return b + (1 - b) * kilau[..., None]


def potong(a, m, x, y, sisi):
    """Kotak sisi x sisi dengan pangkal api di tengah-bawah."""
    rgba = np.dstack([a * m[..., None], m])
    p = np.pad(rgba, ((sisi, sisi), (sisi, sisi), (0, 0)))
    return p[y + 8:y + 8 + sisi, x + sisi // 2:x + sisi // 2 + sisi]


if __name__ == "__main__":
    a = baca(AKAR / "api" / "nyala.png")
    h, w = a.shape[0] // 4, a.shape[1] // 6
    sel = [a[j * h:(j + 1) * h, i * w:(i + 1) * w] for j in range(4) for i in range(6)]
    m = [topeng(s) for s in sel]
    p = [pangkal(k) for k in m]
    # Sisi kotak: cukup untuk frame tertinggi termasuk percikannya.
    sisi = max(y - np.where(k.any(1))[0][0] for k, (_, y, _) in zip(m, p)) + 16
    for nama, warna in [("", None), *WARNA.items()]:
        frame = [potong(warnai(s, warna) if warna else s, k, x, y, sisi) for s, k, (x, y, _) in zip(sel, m, p)]
        tulis(frame, AKAR / "sprite" / (f"api_{nama}.png" if nama else "api.png"))

    # Api mati memakai topeng api diam, karena abu-abunya mirip warna latar.
    k = topeng(baca(AKAR / "api" / "diam.png"))
    mati = baca(AKAR / "api" / "mati.png")
    x, y, lebar = pangkal(k)
    besar = round(sisi * lebar / p[0][2])  # samakan lebar badan dengan frame pertama
    tepi = round(8 * (lebar / p[0][2] - 1))
    tulis([potong(mati, k, x, y + tepi, besar)], AKAR / "sprite" / "api_mati.png")
