import QtQuick
import qs.Common
import qs.Services

// Jembatan ke bin/pomodev. Hasilnya dibagikan ke semua bar lewat variabel global "data".
QtObject {
    id: inti

    property string pluginId: ""

    function jalankan(args) {
        if (!pluginId)
            return;
        const bin = PluginService.getPluginPath(pluginId) + "/bin/pomodev";
        Proc.runCommand(null, ["python3", bin, "--json"].concat(args), (keluaran, kode) => {
            try {
                const d = JSON.parse(keluaran);
                if (d.galat) {
                    ToastService.showWarning("PomoDev: " + d.galat);
                    return;
                }
                d.diterima = Date.now();
                PluginService.setGlobalVar(inti.pluginId, "data", d);
            } catch (e) {
                ToastService.showError("PomoDev", "Perintah gagal: " + args.join(" "));
            }
        }, 0);
    }
}
