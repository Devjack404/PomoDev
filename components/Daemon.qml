import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import qs.Widgets
import "./bersama"

// Satu-satunya yang menjaga timer. Tidak melakukan apa pun saat timer diam.
PluginComponent {
    id: root

    property var popoutService: null
    property string hariTerakhir: new Date().toDateString()
    readonly property var info: globalData.value

    PluginGlobalVar {
        id: globalData
        varName: "data"
        defaultValue: null
    }

    Inti {
        id: inti
        pluginId: root.pluginId
        onPluginIdChanged: jalankan(["detak"])
    }

    // Simpan kemajuan tiap menit, atau tepat saat waktu habis.
    onInfoChanged: {
        if (info && info.jalan) {
            detak.interval = Math.max(1, Math.min(60, info.sisa)) * 1000 + 200;
            detak.restart();
        } else {
            detak.stop();
        }
    }

    Timer {
        id: detak
        onTriggered: inti.jalankan(["detak"])
    }

    // Ganti hari: angka "hari ini" dan heatmap ikut berganti walau timer diam.
    SystemClock {
        id: jam
        precision: SystemClock.Hours
        onDateChanged: {
            const hari = date.toDateString();
            if (root.hariTerakhir && root.hariTerakhir !== hari)
                inti.jalankan(["detak"]);
            root.hariTerakhir = hari;
        }
    }

    IpcHandler {
        target: "fokusBelajar"

        function toggle(): string {
            inti.jalankan(["toggle"]);
            return "ok";
        }

        function mulai(topik: string): string {
            inti.jalankan(topik ? ["mulai", "--", topik] : ["mulai"]);
            return "ok";
        }

        function selesai(): string {
            inti.jalankan(["selesai"]);
            return "ok";
        }

        function segarkan(): string {
            inti.jalankan(["detak"]);
            return "ok";
        }

        function status(): string {
            const d = root.info;
            return d ? d.fase + (d.jalan ? " jalan" : "") + " hari_ini=" + d.hari_ini : "belum siap";
        }
    }
}
