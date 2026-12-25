import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Modules.Settings.Widgets
import qs.Services
import "./bersama"

// Nilai disimpan oleh bin/pomodev di ~/.config/pomodev, bukan di pengaturan Dux.
PluginSettings {
    id: root
    pluginId: "pomoDev"

    property var cfg: PluginService.getGlobalVar(pluginId, "data", null)?.config ?? null

    Connections {
        target: PluginService
        function onGlobalVarChanged(id, nama) {
            if (id === root.pluginId && nama === "data")
                root.cfg = PluginService.getGlobalVar(id, "data", null)?.config ?? null;
        }
    }

    Inti {
        id: inti
        pluginId: root.pluginId
    }

    SettingsGroup {
        width: parent.width

        SettingsSliderRow {
            text: "Durasi fokus"
            description: "Berlaku mulai sesi berikutnya"
            minimum: 1
            maximum: 180
            unit: " menit"
            value: root.cfg?.fokus_menit ?? 25
            onSliderDragFinished: v => inti.jalankan(["atur", "fokus_menit", String(v)])
        }

        SettingsSliderRow {
            text: "Istirahat"
            minimum: 1
            maximum: 60
            unit: " menit"
            value: root.cfg?.istirahat_menit ?? 5
            onSliderDragFinished: v => inti.jalankan(["atur", "istirahat_menit", String(v)])
        }

        SettingsSliderRow {
            text: "Istirahat panjang"
            description: "Setiap 4 sesi penuh"
            minimum: 1
            maximum: 120
            unit: " menit"
            value: root.cfg?.istirahat_panjang_menit ?? 15
            onSliderDragFinished: v => inti.jalankan(["atur", "istirahat_panjang_menit", String(v)])
        }

        SettingsSliderRow {
            text: "Target harian"
            minimum: 5
            maximum: 960
            step: 5
            unit: " menit"
            value: root.cfg?.target_harian_menit ?? 120
            onSliderDragFinished: v => inti.jalankan(["atur", "target_harian_menit", String(v)])
        }

        SettingsToggleRow {
            text: "Mulai istirahat otomatis"
            checked: root.cfg?.istirahat_otomatis ?? true
            onToggled: v => inti.jalankan(["atur", "istirahat_otomatis", v ? "ya" : "tidak"])
        }

        SettingsToggleRow {
            text: "Suara saat waktu habis"
            description: "Tetap berbunyi walau mode Jangan Ganggu aktif"
            checked: root.cfg?.suara ?? true
            onToggled: v => inti.jalankan(["atur", "suara", v ? "ya" : "tidak"])
        }

        SettingsTextFieldRow {
            text: "Salinan luar"
            description: "Folder untuk salinan riwayat, misalnya di vault Obsidian. Kosongkan untuk mematikan."
            placeholderText: "~/Documents/..."
            value: root.cfg?.salinan_ke ?? ""
            onAccepted: v => inti.jalankan(["atur", "salinan_ke", "--", v.trim()])
        }
    }
}
