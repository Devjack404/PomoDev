# Rancangan Fokus Belajar

## Tujuan
Timer Pomodoro di bar Dux yang mencatat **menit belajar** per topik, lalu menampilkannya seperti grafik kontribusi GitHub.

## Susunan
```
bin/fokus            mesin pencatat (Python, tanpa dependensi)
components/          tampilan Dux (QML): Daemon, Widget, Pengaturan
assets/sprite/       animasi maskot, 4 frame per pose
alat/                pembuat sprite
tests/               tes mesin pencatat
docs/                dokumen ini
```
Semua aturan waktu dan pencatatan ada di `bin/fokus`. QML hanya menampilkan dan memanggilnya, jadi data tetap bisa dipakai lewat terminal walaupun Dux diganti.

## Lokasi data

| Isi | Lokasi | Kalau hilang |
|---|---|---|
| Riwayat | `~/.local/share/fokus-belajar/sesi/<tahun>.jsonl` | Pulihkan dari cadangan |
| Cadangan harian (14 terakhir) | `~/.local/share/fokus-belajar/cadangan/<tanggal>/` | Dibuat lagi |
| Pengaturan | `~/.config/fokus-belajar/config.json` | Kembali ke bawaan |
| Timer yang sedang jalan | `~/.local/state/fokus-belajar/aktif.json` | Hanya sesi itu yang hilang |
| Salinan luar (opsional) | folder pilihan sendiri, lihat `salinan_ke` | Dibuat lagi |

Riwayat sengaja **di luar repo** supaya tidak ikut ter-push, dan di luar folder Dux supaya tidak terhapus saat plugin dicopot.

## Kenapa JSONL
Satu sesi satu baris, dan file hanya ditambah di belakang. Kalau laptop mati saat menulis, paling buruk baris terakhir yang rusak. Baris rusak dilewati saat membaca. Formatnya teks biasa, jadi mudah dibaca program lain.

```json
{"v":1,"id":"…","tanggal":"2026-12-25","mulai":"…","selesai":"…","detik":1500,"topik":"TypeScript","tuntas":true}
```

## Aturan
- Waktu dihitung dengan `CLOCK_MONOTONIC`, yang berhenti saat laptop tidur.
- Kemajuan disimpan tiap menit. Setelah reboot, sesi dilanjutkan sebagai jeda dari titik simpan terakhir.
- Durasi tidak pernah melebihi target, jadi timer yang terlupa tidak membengkak.
- Timer tidak bisa mulai tanpa materi. Pilihan materi dikosongkan setelah sesi tercatat, tapi tidak untuk sesi di bawah 1 menit.
- Sesi yang dihentikan lebih awal tetap dicatat kalau minimal 1 menit.
- Setiap sesi punya `id` dan semua perubahan memakai kunci file, jadi dua monitor tidak membuat catatan dobel.
- Sesi dihitung pada tanggal **mulai**-nya.
- Menghapus sesi berarti menambah baris `{"hapus": id}`, bukan mengubah baris lama.

## Tingkat warna
0 menit, 1–29, 30–59, 60–119, dan 120 menit ke atas.
