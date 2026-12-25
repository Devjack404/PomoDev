import QtQuick
import qs.Common
import qs.DCommon.Widgets

// Pengaturan waktu. Nilai bisa diketik bebas atau diubah dengan tombol.
Column {
    id: root

    property var cfg: null
    signal ubah(string kunci, string nilai)

    spacing: Theme.spacingXS

    Repeater {
        model: [
            { kunci: "fokus_menit", nama: "Fokus", min: 1, maks: 180, langkah: 5 },
            { kunci: "istirahat_menit", nama: "Istirahat", min: 1, maks: 60, langkah: 1 },
            { kunci: "istirahat_panjang_menit", nama: "Istirahat panjang", min: 1, maks: 120, langkah: 5 },
            { kunci: "target_harian_menit", nama: "Target harian", min: 5, maks: 960, langkah: 15 }
        ]

        AngkaMenit {
            required property var modelData
            width: root.width
            nama: modelData.nama
            minimum: modelData.min
            maksimum: modelData.maks
            langkah: modelData.langkah
            tersimpan: root.cfg ? root.cfg[modelData.kunci] : 0
            onDiubah: v => root.ubah(modelData.kunci, String(v))
        }
    }

    Repeater {
        model: [
            { kunci: "istirahat_otomatis", nama: "Istirahat otomatis" },
            { kunci: "suara", nama: "Suara saat waktu habis" }
        ]

        Item {
            required property var modelData
            width: root.width
            height: 36

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.nama
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.surfaceText
            }

            DToggle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                hideText: true
                checked: root.cfg?.[modelData.kunci] ?? true
                onToggled: v => root.ubah(modelData.kunci, v ? "ya" : "tidak")
            }
        }
    }

    StyledText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: "Durasi baru berlaku mulai sesi berikutnya."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
    }
}
