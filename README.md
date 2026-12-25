# PomoDev

Plugin [Dux](https://github.com/duxlabs-dev) (Wayland, dites di niri): timer Pomodoro di bar yang mencatat menit belajar per topik dan menampilkannya seperti grafik kontribusi GitHub.

- Sesi yang berhenti di tengah tetap tercatat, waktu laptop tidur tidak.
- Heatmap 20 minggu, target harian, streak, dan total per topik.
- Riwayat berupa file teks di komputermu sendiri, tanpa internet.

![Panel pengaturan, panel fokus, dan kartu bagikan PomoDev](docs/gambar/sampul.webp)

<sub>Semua foto di dokumen ini memakai data contoh. Warna panel mengikuti tema Dux-mu.</sub>

## Fitur

### Timer di bar
Pil di bar menampilkan total belajar hari ini saat diam, atau sisa waktu saat timer jalan. Ikonnya ikut berganti: diam, fokus, jeda, istirahat.

<img src="docs/gambar/bar.webp" height="40" alt="Pil PomoDev di bar saat diam, fokus, jeda, dan istirahat">

### Panel timer
Ketik materi lalu Enter untuk mulai. Setelah sesi tuntas, istirahat berjalan otomatis; setiap 4 sesi penuh istirahatnya lebih panjang.

| Mulai | Fokus |
|:---:|:---:|
| <img src="docs/gambar/mulai.webp" width="380" alt="Panel sebelum mulai, materi sedang diketik"> | <img src="docs/gambar/fokus.webp" width="380" alt="Panel saat sesi fokus berjalan"> |
| **Jeda** | **Istirahat** |
| <img src="docs/gambar/jeda.webp" width="380" alt="Panel saat sesi dijeda"> | <img src="docs/gambar/istirahat.webp" width="380" alt="Panel saat istirahat"> |

### Heatmap, target, dan streak
Dua puluh minggu terakhir dalam lima tingkat warna. Arahkan kursor ke kotak untuk melihat tanggal dan durasinya.

<img src="docs/gambar/heatmap.webp" width="432" alt="Heatmap belajar 20 minggu dengan total hari ini, minggu ini, dan streak">

### Kartu bagikan dan pengaturan

| Buat kartu dari panel | Atur waktu per menit |
|:---:|:---:|
| <img src="docs/gambar/bagikan.webp" width="380" alt="Halaman bagikan dengan pratinjau kartu"> | <img src="docs/gambar/pengaturan.webp" width="380" alt="Halaman pengaturan durasi, target, dan suara"> |

### Terminal
Semua fungsi juga bisa dipakai tanpa panel.

<img src="docs/gambar/terminal.webp" width="560" alt="Keluaran perintah pomodev grafik">

## Pasang
Butuh Dux 2.0+, Python 3, dan `libnotify`. Untuk kartu bagikan: ImageMagick 7, font JetBrains Mono, dan `wl-clipboard`.

```bash
./pasang.sh
```

Lalu buka Dux Settings > Plugins, aktifkan **PomoDev**, dan tambahkan ke bar.

## Pakai
| Aksi | Hasil |
|---|---|
| Klik kiri di bar | Buka panel |
| Klik kanan di bar | Mulai, jeda, atau lanjut. Kalau materi belum diisi, panel terbuka |
| Ikon bagikan di panel | Buat kartu 1080x1920 minggu ini untuk status media sosial |
| Ikon pengaturan di panel | Atur durasi fokus, istirahat, dan target harian per menit |

Materi wajib diisi sebelum mulai, dan dikosongkan lagi setelah sesi tercatat. Materi yang pernah dipakai tersimpan sebagai pilihan cepat, yang terakhir paling depan. Saat panel terbuka tanpa timer, langsung ketik materi lalu Enter untuk mulai.

Saat waktu habis ada suara pendek, juga ketika mode Jangan Ganggu aktif. Bisa dimatikan di pengaturan panel.

Lewat terminal:

```bash
pomodev                          # status
pomodev mulai "Basis Data"
pomodev jeda | pomodev selesai
pomodev grafik                   # heatmap di terminal
pomodev catat 45 --topik Inggris # belajar tanpa timer
pomodev batal-terakhir           # salah catat
pomodev hapus-topik "Basis Data" # riwayatnya tetap ada
pomodev hapus-semua-topik
pomodev atur fokus_menit 37
pomodev ekspor belajar.csv
pomodev bagikan                  # kartu minggu ini
```

Shortcut niri:

```kdl
Mod+Alt+P { spawn "dms" "ipc" "call" "widget" "toggle" "pomoDev"; } // buka panel, ketik materi, Enter
```

## Kartu bagikan
Kartu berisi total minggu ini, streak, kotak harian, dan maksimal 5 materi; selebihnya digabung, misalnya "Lainnya (6 materi)". Huruf nama materi mengecil otomatis supaya nama panjang tetap utuh. Nama materi bisa disembunyikan. Hasilnya disimpan di `Pictures/PomoDev/` dan disalin ke clipboard. PomoDev tidak mengunggah apa pun.

<img src="docs/gambar/kartu.webp" width="270" alt="Contoh kartu mingguan 1080x1920">

## Data
Riwayat ada di `~/.local/share/pomodev/sesi/`, dengan cadangan harian 14 terakhir di sebelahnya. Data ini tidak pernah masuk repo. Cadangan itu masih di disk yang sama, jadi atur juga salinan ke folder yang disinkronkan:

```bash
pomodev atur salinan_ke ~/Documents/obsidian_Vault/Life/PomoDev
```

Salinan ini hanya bertambah, jadi tidak tertimpa kalau data asli hilang. Untuk memulihkan, salin `pomodev-<tahun>.jsonl` ke `~/.local/share/pomodev/sesi/<tahun>.jsonl`.

Memulihkan cadangan: salin file dari `cadangan/<tanggal>/` ke `sesi/`.

Penjelasan rancangan: [docs/RANCANGAN.md](docs/RANCANGAN.md).

## Maskot
<img src="docs/gambar/rano.webp" width="640" alt="Lima pose Rano: diam, fokus, jeda, istirahat, dan merayakan">

Rano, anak hiu paus dari Teluk Cenderawasih, berganti pose mengikuti timer: diam, fokus, jeda, istirahat, dan merayakan sesi yang tuntas. Animasinya hanya jalan saat panel terbuka, dan berhenti kalau Dux diatur untuk mengurangi gerakan.

Sprite di `assets/sprite` dibuat dari gambar 2x2 di `assets/rano` (tidak ikut di repo) dengan `python3 alat/buat_sprite.py`, butuh ImageMagick dan numpy.

## Tes
```bash
python3 -m unittest discover -s tests
```

## Lisensi
MIT
