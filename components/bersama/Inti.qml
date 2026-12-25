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
            try {
                const d = JSON.parse(keluaran);
                if (d.galat) {
                    ToastService.showWarning("Fokus Belajar: " + d.galat);
                    return;
                }
                d.diterima = Date.now();
                PluginService.setGlobalVar(inti.pluginId, "data", d);
            } catch (e) {
                ToastService.showError("Fokus Belajar", "Perintah gagal: " + args.join(" "));
            }
        }, 0);
    }
}
