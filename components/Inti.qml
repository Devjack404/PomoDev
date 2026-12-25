import QtQuick
import qs.Common
import qs.Services

// Jembatan ke bin/fokus. Hasilnya dibagikan ke semua bar lewat variabel global "data".
QtObject {
    id: inti

    property string pluginId: ""

    function jalankan(args) {
        if (!pluginId)
            return;
        const bin = PluginService.getPluginPath(pluginId) + "/bin/fokus";
        Proc.runCommand(null, ["python3", bin, "--json"].concat(args), (keluaran, kode) => {
            if (kode !== 0) {
                ToastService.showError("Fokus Belajar", "Perintah gagal: " + args.join(" "));
                return;
            }
            try {
                const d = JSON.parse(keluaran);
                d.diterima = Date.now();
                PluginService.setGlobalVar(inti.pluginId, "data", d);
            } catch (e) {
                ToastService.showError("Fokus Belajar", "Data tidak terbaca");
            }
        }, 0);
    }
}
