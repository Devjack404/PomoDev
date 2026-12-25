"""Kartu mingguan 1080x1920 untuk status media sosial. Butuh ImageMagick 7."""
import os, subprocess, unicodedata
from datetime import timedelta
from pathlib import Path

ASET = Path(__file__).resolve().parent.parent / "assets"
KIRI, KANAN, ATAS_JENDELA = 160, 920, 486
MAKS_MATERI = 5
TERANG, REDUP, EMAS, HIJAU, ABU, GARIS = "#F2EAD1", "#C3BAA4", "#B59A60", "#3FE07A", "#7D9093", "#1D2B2F"
EMAS_REDUP = "#5F5A45"  # batang gabungan, supaya tidak dikira materi utama
TINGKAT = [GARIS, "#0E4429", "#006D32", "#26A641", "#39D353"]
HARI = ["Sen", "Sel", "Rab", "Kam", "Jum", "Sab", "Min"]


def lebar(teks):
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in teks)


def rapikan(teks, maks):
    """Buang emoji (tidak ada di font), lalu potong kalau terlalu panjang."""
    teks = " ".join("".join(c for c in teks if unicodedata.category(c) not in ("So", "Sk", "Cs", "Cn", "Cf", "Cc", "Mn")).split())
    if lebar(teks) <= maks:
        return teks or "Materi"
    while lebar(teks) > maks - 1:
        teks = teks[:-1]
    return teks.rstrip() + "…"


def aman(teks):
    """ImageMagick mengartikan %, \\ dan @ di awal teks secara khusus."""
    teks = teks.replace("\\", "\\\\").replace("%", "%%")
    return "\\" + teks if teks.startswith("@") else teks


def pilih_materi(materi, sembunyikan):
    """Urut dari yang terlama; selebihnya digabung supaya selalu muat."""
    m = sorted(materi.items(), key=lambda x: -x[1])
    if sembunyikan:
        m = [(f"Materi {i}", d) for i, (_, d) in enumerate(m, 1)]
    if len(m) > MAKS_MATERI:
        sisa = m[MAKS_MATERI - 1:]
        m = m[:MAKS_MATERI - 1] + [(f"Lainnya ({len(sisa)} materi)", sum(d for _, d in sisa))]
    return m


def ukuran_baris(baris):
    """Satu ukuran huruf untuk semua baris, mengecil sampai nama terpanjang muat.
    Hasil: (ukuran, jumlah huruf yang muat). Lebar huruf JetBrains Mono 0,6 dari ukurannya."""
    perlu = max(lebar(nama) + 2 + len(waktu) for nama, waktu in baris)
    ukuran = max(25, min(34, int((KANAN - KIRI) / (.6 * perlu))))
    return ukuran, int((KANAN - KIRI) / (.6 * ukuran))


def rentang(senin, bulan):
    akhir = senin + timedelta(days=6)
    awal = str(senin.day) if senin.month == akhir.month else f"{senin.day} {bulan[senin.month - 1][:3]}"
    return f"{awal}-{akhir.day} {bulan[akhir.month - 1][:3]} {akhir.year}"


def font(tebal):
    pola = "JetBrains Mono,JetBrainsMono Nerd Font,monospace" + (":bold" if tebal else "")
    return subprocess.run(["fc-match", "-f", "%{file}", pola], capture_output=True, text=True, check=True).stdout


def buat(d, tujuan, durasi, bulan):
    biasa, tebal = font(False), font(True)
    rayakan = d["total"] >= d["target"] * d["hari_berjalan"]
    pose, frame = ("selesai", 2) if rayakan else ("istirahat", 0)
    a = ["magick", str(ASET / "kartu/latar.jpg"),
         "(", str(ASET / f"sprite/{pose}.png"), "-crop", f"208x208+{frame * 208}+0", "+repage", "-trim", "+repage",
         "-filter", "point", "-resize", "200%", ")",
         "-gravity", "south", "-geometry", f"+0+{1920 - ATAS_JENDELA}", "-composite"]

    def tulis(x, y, ukuran, warna, teks, f=biasa, kanan=False):
        a.extend(["-gravity", "northeast" if kanan else "northwest", "-font", f, "-pointsize", str(ukuran),
                  "-fill", warna, "-annotate", f"+{x}+{y}", aman(teks)])

    def kotak(x1, y1, x2, y2, warna):
        a.extend(["-fill", warna, "-draw", f"rectangle {x1},{y1} {x2},{y2}"])

    materi = pilih_materi(d["materi"], d["sembunyikan"])
    sisa = (MAKS_MATERI - len(materi)) * 84  # ruang kosong dibagi rata saat materinya sedikit
    y = 575 + int(sisa * .12)
    tulis(KIRI, y, 34, HIJAU, "~ $")
    tulis(KIRI + 80, y, 34, REDUP, "pomodev minggu-ini")
    tulis(KIRI, y + 60, 120, TERANG, durasi(d["total"]), tebal)
    tulis(KIRI, y + 210, 34, EMAS, f"streak {d['streak']} hari  ·  target {d['hari_target']}/7")

    y = 860 + int(sisa * .4)
    for i, (nama, lv) in enumerate(zip(HARI, d["tingkat"])):
        x = KIRI + i * 111
        kotak(x, y, x + 93, y + 93, TINGKAT[lv or 0])
        tulis(x + 20, y + 105, 28, ABU, nama)

    y, langkah = 1035 + int(sisa * .65), 84 + (sisa // 21 if len(materi) > 1 else 0)
    huruf, muat = ukuran_baris([(rapikan(nama, 99), durasi(detik)) for nama, detik in materi])
    gabungan = len(d["materi"]) > MAKS_MATERI
    for i, (nama, detik) in enumerate(materi):
        lain = gabungan and i == len(materi) - 1
        b = y + i * langkah
        waktu = durasi(detik)
        tulis(KIRI, b + 34 - huruf, huruf, REDUP if lain else TERANG, rapikan(nama, muat - 2 - len(waktu)))
        tulis(KIRI, b + 34 - huruf, huruf, REDUP, waktu, kanan=True)
        kotak(KIRI, b + 50, KANAN, b + 59, GARIS)
        porsi = detik / max(t for _, t in materi)
        kotak(KIRI, b + 50, KIRI + max(8, int((KANAN - KIRI) * porsi)), b + 59, EMAS_REDUP if lain else EMAS)
    tulis(KIRI, 1465, 28, ABU, rentang(d["senin"], bulan))
    tulis(KIRI, 1465, 28, EMAS, "PomoDev", tebal, kanan=True)

    tujuan.parent.mkdir(parents=True, exist_ok=True)
    tmp = tujuan.with_name(f".{tujuan.stem}.{os.getpid()}.png")
    try:
        subprocess.run(a + ["-strip", str(tmp)], check=True, capture_output=True, text=True, timeout=30)
        os.replace(tmp, tujuan)
    finally:
        tmp.unlink(missing_ok=True)


def salin(path):
    try:
        with open(path, "rb") as f:
            return subprocess.run(["wl-copy", "--type", "image/png"], stdin=f, stdout=subprocess.DEVNULL,
                                  stderr=subprocess.DEVNULL, timeout=5).returncode == 0
    except (OSError, subprocess.SubprocessError):
        return False
