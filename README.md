# PomoDev

**Fokus Belajar**, plugin [Dux](https://github.com/duxlabs-dev) (Wayland, dites di niri): timer Pomodoro di bar yang mencatat menit belajar per topik dan menampilkannya seperti grafik kontribusi GitHub.

- Sesi yang berhenti di tengah tetap tercatat, waktu laptop tidur tidak.
- Heatmap 20 minggu, target harian, streak, dan total per topik.
- Riwayat berupa file teks di komputermu sendiri, tanpa internet.

## Pasang
Butuh Dux 2.0+, Python 3, dan `libnotify`.

```bash
./pasang.sh
```

Lalu buka Dux Settings > Plugins, aktifkan **Fokus Belajar**, dan tambahkan ke bar.

## Pakai
| Aksi | Hasil |
|---|---|
| Klik kiri di bar | Buka panel |
| Klik kanan di bar | Mulai, jeda, atau lanjut |

Lewat terminal:

```bash
fokus                          # status
fokus mulai "Basis Data"
fokus jeda | fokus selesai
fokus grafik                   # heatmap di terminal
fokus catat 45 --topik Inggris # belajar tanpa timer
fokus batal-terakhir           # salah catat
fokus hapus-topik Lainnya      # riwayatnya tetap ada
fokus ekspor belajar.csv
```

Shortcut niri:

```kdl
Mod+Alt+F { spawn "dms" "ipc" "call" "fokusBelajar" "toggle"; }
```

## Data
Riwayat ada di `~/.local/share/fokus-belajar/sesi/`, dengan cadangan harian 14 terakhir di sebelahnya. Data ini tidak pernah masuk repo. Cadangan itu masih di disk yang sama, jadi atur juga salinan ke folder yang disinkronkan:

```bash
fokus atur salinan_ke ~/Documents/obsidian_Vault/Life/Fokus
```

Memulihkan cadangan: salin file dari `cadangan/<tanggal>/` ke `sesi/`.

Penjelasan rancangan: [docs/RANCANGAN.md](docs/RANCANGAN.md).

## Tes
```bash
python3 -m unittest discover -s tests
```

## Lisensi
MIT
