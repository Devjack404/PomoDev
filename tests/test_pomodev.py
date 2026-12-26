"""Jalankan: python3 -m unittest discover -s tests"""
from unittest import mock
import importlib.machinery, importlib.util, json, os, signal, subprocess, sys, tempfile, time, unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

sys.dont_write_bytecode = True
BIN = Path(__file__).resolve().parent.parent / "bin" / "pomodev"
loader = importlib.machinery.SourceFileLoader("fokus", str(BIN))
fokus = importlib.util.module_from_spec(importlib.util.spec_from_loader("fokus", loader))
loader.exec_module(fokus)


class Palsu(fokus.Fokus):
    """Fokus dengan jam buatan."""
    def __init__(self):
        super().__init__(notif=False)
        self.m, self.b = 1000.0, "boot-1"
        self.t = datetime(2026, 12, 25, 9, 0, tzinfo=timezone(timedelta(hours=7)))

    def mono(self): return self.m
    def boot(self): return self.b
    def kini(self): return self.t

    def maju(self, detik):
        self.m += detik
        self.t += timedelta(seconds=detik)

    def tidur(self, detik):  # jam dinding maju, monotonic tidak
        self.t += timedelta(seconds=detik)

    def reboot(self):
        self.m, self.b = 5.0, self.b + "x"


class Dasar(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.env = {f"POMODEV_{n}_DIR": f"{self.tmp.name}/{n.lower()}" for n in ("DATA", "STATE", "CONFIG")}
        self.env["POMODEV_TANPA_NOTIF"] = "1"
        os.environ.update(self.env)
        self.f = Palsu()

    def sesi(self): return self.f.riwayat()[0]


class Timer(Dasar):
    def test_sesi_penuh_lalu_istirahat(self):
        self.f.mulai("TypeScript"); self.f.maju(25 * 60); self.f.segarkan()
        r = self.sesi()[0]
        self.assertEqual((r["detik"], r["topik"], r["tuntas"]), (1500, "TypeScript", True))
        self.assertEqual(self.f.aktif()["fase"], "istirahat")
        self.f.maju(5 * 60); self.f.segarkan()
        self.assertIsNone(self.f.aktif())
        self.assertEqual(len(self.sesi()), 1)

    def test_berhenti_di_tengah_tetap_tercatat(self):
        self.f.mulai("A"); self.f.maju(20 * 60); self.f.selesai()
        self.assertEqual((self.sesi()[0]["detik"], self.sesi()[0]["tuntas"]), (1200, False))

    def test_kurang_semenit_diabaikan(self):
        self.f.mulai("A"); self.f.maju(59); self.f.selesai()
        self.assertEqual(self.sesi(), [])

    def test_jeda_tidak_dihitung(self):
        self.f.mulai("A"); self.f.maju(300); self.f.toggle(); self.f.maju(3600); self.f.toggle(); self.f.maju(300); self.f.selesai()
        self.assertEqual(self.sesi()[0]["detik"], 600)

    def test_tidur_tidak_dihitung(self):
        self.f.mulai("A"); self.f.maju(300); self.f.tidur(7200); self.f.segarkan(); self.f.maju(300); self.f.selesai()
        self.assertEqual(self.sesi()[0]["detik"], 600)

    def test_timer_terlupa_tidak_membengkak(self):
        self.f.mulai("A"); self.f.maju(10 * 3600); self.f.segarkan()
        self.assertEqual(self.sesi()[0]["detik"], 1500)

    def test_reboot_pulih_dari_titik_simpan(self):
        self.f.mulai("A"); self.f.maju(600); self.f.segarkan(); self.f.maju(30); self.f.reboot()
        self.assertFalse(self.f.segarkan()["jalan"])
        self.f.toggle(); self.f.maju(60); self.f.selesai()
        self.assertEqual(self.sesi()[0]["detik"], 660)

    def test_istirahat_panjang_tiap_empat_sesi(self):
        target = []
        for _ in range(4):
            self.f.mulai("A"); self.f.maju(1500); target.append(self.f.segarkan()["target"])
        self.assertEqual(target, [300, 300, 300, 900])

    def test_mulai_dua_kali_tidak_mengulang(self):
        self.f.mulai("A"); self.f.maju(100); self.f.mulai()
        self.assertEqual(self.f.berlalu(self.f.aktif()), 100)


class Data(Dasar):
    def test_baris_terpotong_tidak_merusak_yang_lain(self):
        self.f.catat_manual(30, "A", None)
        p = self.f.data / "sesi" / "2026.jsonl"
        with open(p, "a") as h: h.write('{"v":1,"id":"x","tang')
        self.f.catat_manual(40, "B", None)
        sesi, rusak = self.f.riwayat()
        self.assertEqual(([r["topik"] for r in sesi], rusak), (["A", "B"], 1))

    def test_id_dobel_dihitung_sekali(self):
        self.f.catat_manual(30, "A", None)
        p = self.f.data / "sesi" / "2026.jsonl"
        p.write_text(p.read_text() * 2)
        self.assertEqual(len(self.sesi()), 1)

    def test_batal_terakhir_tidak_menghapus_baris_lama(self):
        self.f.catat_manual(30, "A", None); self.f.maju(5); self.f.catat_manual(40, "B", None); self.f.batal_terakhir()
        self.assertEqual([r["topik"] for r in self.sesi()], ["A"])
        self.assertIn('"B"', (self.f.data / "sesi" / "2026.jsonl").read_text())

    def test_cadangan_harian_dibatasi(self):
        for _ in range(20):
            self.f.catat_manual(30, "A", None); self.f.tidur(86400)
        self.assertEqual(len(list((self.f.data / "cadangan").iterdir())), 14)

    def test_salinan_luar(self):
        self.f.atur("salinan_ke", self.tmp.name + "/vault"); self.f.catat_manual(90, "TypeScript", None)
        v = Path(self.tmp.name) / "vault"
        self.assertTrue((v / "pomodev-2026.jsonl").exists())
        self.assertIn("| TypeScript | 1j 30m |", (v / "PomoDev.md").read_text())

    def test_salinan_luar_gagal_tidak_menghilangkan_sesi(self):
        c = self.f.cfg(); c["salinan_ke"] = "/tidak/ada/folder"; self.f.simpan_cfg(c)
        with open(os.devnull, "w") as h:
            lama, sys.stderr = sys.stderr, h
            try: self.f.catat_manual(30, "A", None)
            finally: sys.stderr = lama
        self.assertEqual(len(self.sesi()), 1)

    def test_state_dan_config_rusak(self):
        self.f.mulai("A"); self.f.f_aktif.write_text("{rusak"); self.f.f_config.parent.mkdir(exist_ok=True); self.f.f_config.write_text("[]")
        self.assertIsNone(self.f.segarkan())
        self.assertEqual(self.f.ringkasan()["config"]["fokus_menit"], 25)


class Ringkasan(Dasar):
    def test_heatmap_senin_sampai_minggu(self):
        for menit, tgl in [(10, "2026-12-21"), (45, "2026-12-23"), (130, "2026-12-25")]:
            self.f.catat_manual(menit, "A", tgl)
        k = self.f.ringkasan()["heatmap"]
        self.assertEqual((len(k), k[-1][0]["t"]), (20, "2026-12-21"))
        self.assertEqual([h and h["l"] for h in k[-1]], [1, 0, 2, 0, 4, None, None])

    def test_streak_belum_putus_kalau_hari_ini_kosong(self):
        for tgl in ("2026-12-22", "2026-12-23", "2026-12-24"): self.f.catat_manual(20, "A", tgl)
        self.assertEqual(self.f.ringkasan()["streak"], 3)
        self.f.maju(86400)
        self.assertEqual(self.f.ringkasan()["streak"], 0)

    def test_api_menyala_hanya_kalau_hari_ini_terhitung(self):
        menyala = lambda: self.f.ringkasan()["streak_menyala"]
        hari_ini = self.f.kini().date().isoformat()
        self.assertFalse(menyala())
        self.f.catat_manual(20, "A", hari_ini)
        self.assertTrue(menyala())
        self.f.maju(86400)
        self.assertFalse(menyala())


class Pergantian(Dasar):
    def test_januari_muncul_dan_file_tahun_baru(self):
        self.f.catat_manual(30, "A", None)
        self.f.t = self.f.t.replace(month=12, day=31)
        self.assertNotIn("Jan", self.f.ringkasan()["bulan"])
        self.f.t = self.f.t.replace(year=2027, month=1, day=1)
        self.f.catat_manual(45, "A", None)
        r = self.f.ringkasan()
        self.assertEqual((r["bulan"][-1], r["heatmap"][-1][4]["m"], r["hari_ini"]), ("Jan", 45, 2700))
        self.assertTrue((self.f.data / "sesi" / "2027.jsonl").exists())
        self.assertEqual(r["total"], 75 * 60)

    def test_label_bulan_setahun_penuh(self):
        for i in range(400):
            b = [x for x in self.f.ringkasan()["bulan"]]
            posisi = [j for j, x in enumerate(b) if x]
            self.assertTrue(all(q - p >= 3 for p, q in zip(posisi, posisi[1:])), (self.f.t, b))
            self.f.tidur(86400)

    def test_hapus_topik(self):
        self.f.pilih_topik("Lainnya"); self.f.catat_manual(30, "Lainnya", None)
        self.f.hapus_topik("Lainnya")
        self.assertNotIn("Lainnya", self.f.cfg()["topik"])
        self.assertEqual(self.sesi()[0]["topik"], "Lainnya")
        self.f.mulai("TypeScript")
        with self.assertRaises(fokus.Galat): self.f.hapus_topik("TypeScript")


class WajibMateri(Dasar):
    def test_tidak_bisa_mulai_tanpa_materi(self):
        for aksi in (self.f.mulai, self.f.toggle):
            with self.assertRaises(fokus.Galat): aksi()
        self.assertIsNone(self.f.aktif())

    def test_materi_kosong_lagi_setelah_sesi_tercatat(self):
        for akhiri, detik in ((self.f.selesai, 300), (self.f.segarkan, 1500)):
            self.f.mulai("A"); self.f.maju(detik); akhiri()
            self.assertEqual((self.f.cfg()["topik_aktif"], self.f.cfg()["topik"]), ("", ["A"]))
        self.f.maju(300); self.f.segarkan()
        with self.assertRaises(fokus.Galat): self.f.toggle()

    def test_sesi_terlalu_pendek_tidak_mengosongkan_materi(self):
        self.f.mulai("A"); self.f.maju(20); self.f.selesai()
        self.assertEqual(self.f.cfg()["topik_aktif"], "A")

    def test_materi_dipilih_saat_istirahat_tetap_ada(self):
        self.f.mulai("A"); self.f.maju(1500); self.f.segarkan(); self.f.pilih_topik("B"); self.f.maju(300); self.f.segarkan()
        self.f.toggle()
        self.assertEqual(self.f.aktif()["topik"], "B")

    def test_hapus_semua_tidak_menyentuh_riwayat_dan_timer(self):
        self.f.catat_manual(30, "A", None)
        for t in "ABC": self.f.pilih_topik(t)
        self.f.hapus_semua_topik()
        self.assertEqual((self.f.cfg()["topik"], len(self.sesi())), ([], 1))
        self.f.pilih_topik("D"); self.f.mulai("E"); self.f.hapus_semua_topik()
        self.assertEqual(self.f.cfg()["topik"], ["E"])

    def test_waktu_bebas_berlaku_sesi_berikutnya(self):
        self.f.mulai("A"); self.f.atur("fokus_menit", "37")
        self.assertEqual(self.f.aktif()["target"], 1500)
        self.f.maju(300); self.f.selesai(); self.f.mulai("A")
        self.assertEqual(self.f.aktif()["target"], 37 * 60)


class Kenyamanan(Dasar):
    def test_materi_terakhir_dipakai_paling_depan(self):
        for t in "ABC": self.f.pilih_topik(t)
        self.assertEqual(self.f.cfg()["topik"], ["A", "B", "C"])
        self.f.mulai("C")
        self.assertEqual(self.f.cfg()["topik"], ["C", "A", "B"])

    def test_bunyi_di_akhir_fokus_dan_istirahat(self):
        self.f.notif_aktif = True
        with mock.patch.object(fokus.subprocess, "run"), mock.patch.object(fokus.subprocess, "Popen") as p:
            nada = lambda: [Path(c.args[0][-1]).stem for c in p.call_args_list]
            self.f.mulai("A"); self.f.maju(1500); self.f.segarkan(); self.assertEqual(nada(), ["complete"])
            self.f.maju(300); self.f.segarkan(); self.assertEqual(nada(), ["complete", "bell"])
            self.f.atur("suara", "tidak"); self.f.mulai("A"); self.f.maju(1500); self.f.segarkan()
            self.assertEqual(len(nada()), 2)

    def test_pemutar_suara_tidak_ada(self):
        self.f.notif_aktif = True
        with mock.patch.object(fokus.subprocess, "run"), mock.patch.object(fokus.subprocess, "Popen", side_effect=FileNotFoundError):
            self.f.mulai("A"); self.f.maju(1500); self.f.segarkan()
        self.assertEqual(len(self.sesi()), 1)


class SalinanLuar(Dasar):
    def test_data_asli_hilang_tidak_menimpa_salinan(self):
        luar = Path(self.tmp.name) / "vault"
        self.f.atur("salinan_ke", str(luar))
        for _ in range(3): self.f.catat_manual(30, "A", None)
        asli, salinan = next((self.f.data / "sesi").glob("*.jsonl")), next(luar.glob("*.jsonl"))
        self.assertEqual(asli.read_bytes(), salinan.read_bytes())
        rekap = (luar / "PomoDev.md").read_text()
        asli.unlink(); self.f.catat_manual(10, "B", None); self.f.catat_manual(10, "B", None)
        self.assertEqual(len(salinan.read_text().splitlines()), 5)
        self.assertEqual((luar / "PomoDev.md").read_text(), rekap)
        asli.write_bytes(salinan.read_bytes())  # cara memulihkan
        self.assertEqual(sum(r["detik"] for r in self.sesi()), 110 * 60)
        self.assertEqual(self.f.cadangkan(), [])


class Kartu(Dasar):
    def setUp(self):
        super().setUp()
        sys.path.insert(0, str(BIN.parent))
        import kartu
        self.k = kartu
        os.environ["POMODEV_GAMBAR_DIR"] = self.tmp.name + "/gambar"
        self.addCleanup(os.environ.pop, "POMODEV_GAMBAR_DIR", None)

    def test_materi_banyak_digabung_tanpa_kehilangan_waktu(self):
        m = {f"M{i}": 600 * (i + 1) for i in range(9)}
        h = self.k.pilih_materi(m, False)
        self.assertEqual((len(h), h[0][0], h[-1][0]), (5, "M8", "Lainnya (5 materi)"))
        self.assertEqual(sum(d for _, d in h), sum(m.values()))
        self.assertEqual(len(self.k.pilih_materi(dict(list(m.items())[:5]), False)), 5)

    def test_nama_disembunyikan(self):
        self.assertEqual(self.k.pilih_materi({"Rahasia": 60, "Lain": 120}, True), [("Materi 1", 120), ("Materi 2", 60)])

    def test_nama_panjang_dan_emoji(self):
        self.assertEqual(self.k.rapikan("A" * 40, 10), "A" * 9 + "…")
        self.assertEqual(self.k.rapikan("Belajar 🐋 JOIN", 30), "Belajar JOIN")
        self.assertLessEqual(self.k.lebar(self.k.rapikan("日本語の勉強をする", 10)), 10)

    def test_huruf_mengecil_supaya_nama_panjang_utuh(self):
        self.assertEqual(self.k.ukuran_baris([("Basis Data", "2j 5m")])[0], 34)
        for waktu in ("5m", "17j 30m", "100j 30m"):  # 40 huruf adalah batas nama materi
            ukuran, muat = self.k.ukuran_baris([("A", "1m"), ("B" * 40, waktu)])
            self.assertLess(ukuran, 34)
            self.assertEqual(self.k.rapikan("B" * 40, muat - 2 - len(waktu)), "B" * 40)
            self.assertLessEqual(muat * ukuran * .6, 760)

    def test_rentang_lintas_bulan_dan_tahun(self):
        d = datetime(2026, 12, 28).date()
        self.assertEqual(self.k.rentang(d, fokus.BULAN), "28 Des-3 Jan 2027")
        self.assertEqual(self.k.rentang(d - timedelta(days=7), fokus.BULAN), "21-27 Des 2026")

    def test_minggu_kosong_ditolak(self):
        with self.assertRaises(fokus.Galat): self.f.data_minggu()

    def test_kartu_jadi_dengan_nama_aneh(self):
        for t in ("100% @x", "@/etc/hostname", "a\\nb '\"", "-draw"): self.f.catat_manual(30, t, None)
        path, tersalin = self.f.bagikan(self.f.data_minggu())
        ukuran = subprocess.run(["magick", "identify", "-format", "%m %w %h", path], capture_output=True, text=True).stdout
        self.assertEqual((ukuran, tersalin, len(os.listdir(Path(path).parent))), ("PNG 1080 1920", False, 1))


class Proses(Dasar):
    """Memakai program sungguhan."""
    def jalankan(self, *a):
        return subprocess.run([sys.executable, str(BIN), "--json", *a], capture_output=True, text=True, env={**os.environ, **self.env})

    def test_dua_monitor_bersamaan_mencatat_sekali(self):
        self.jalankan("mulai", "A")
        p = Path(self.env["POMODEV_STATE_DIR"]) / "aktif.json"
        s = json.loads(p.read_text()); s["mono"] -= 1500; p.write_text(json.dumps(s))
        ps = [subprocess.Popen([sys.executable, str(BIN), "detak"], stdout=subprocess.DEVNULL) for _ in range(8)]
        self.assertEqual([x.wait() for x in ps], [0] * 8)
        self.assertEqual(len(self.sesi()), 1)

    def test_dibunuh_saat_menulis(self):
        for i in range(25):
            p = subprocess.Popen([sys.executable, str(BIN), "catat", "10", "--topik", "A"], stdout=subprocess.DEVNULL)
            time.sleep(0.02 + i * 0.004); p.send_signal(signal.SIGKILL); p.wait()
        self.assertEqual(self.jalankan("catat", "10", "--topik", "A").returncode, 0)
        self.assertGreaterEqual(json.loads(self.jalankan("status").stdout)["hari_ini"], 600)
        self.assertLessEqual(self.f.riwayat()[1], 1)

    def test_masukan_salah_ditolak(self):
        for a in (["atur", "fokus_menit", "0"], ["atur", "ngawur", "1"], ["catat", "5000"], ["catat", "10", "--tanggal", "2999-01-01"], ["topik", " "], ["mulai"], ["toggle"], ["catat", "10"]):
            self.assertEqual(self.jalankan(*a).returncode, 1, a)


if __name__ == "__main__":
    unittest.main()
