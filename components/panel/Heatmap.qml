import QtQuick
import qs.Common
import qs.DCommon.Widgets

// Satu kolom per minggu, baris Senin sampai Minggu.
Item {
    id: root

    property var minggu: []
    property var bulan: []
    property var formatDurasi: d => d
    property int kotak: 14
    property int jarak: 3
    property var dipilih: null

    readonly property int langkah: kotak + jarak
    readonly property int kiri: 30
    readonly property int atas: 18
    readonly property var warna: [Theme.surfaceContainerHighest, "#0e4429", "#006d32", "#26a641", "#39d353"]
    readonly property var namaBulan: ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]

    implicitWidth: kiri + minggu.length * langkah
    implicitHeight: atas + 7 * langkah + 20

    function tanggal(t) {
        const p = t.split("-");
        return Number(p[2]) + " " + namaBulan[Number(p[1]) - 1] + " " + p[0];
    }

    Repeater {
        model: [{ b: 0, n: "Sen" }, { b: 2, n: "Rab" }, { b: 4, n: "Jum" }]

        StyledText {
            required property var modelData
            y: root.atas + modelData.b * root.langkah - 1
            text: modelData.n
            font.pixelSize: 11
            color: Theme.surfaceVariantText
        }
    }

    Repeater {
        model: root.minggu

        Item {
            id: kolom
            required property var modelData
            required property int index
            x: root.kiri + index * root.langkah

            StyledText {
                text: root.bulan[kolom.index] ?? ""
                font.pixelSize: 11
                color: Theme.surfaceVariantText
            }

            Repeater {
                model: kolom.modelData

                Rectangle {
                    required property var modelData
                    required property int index
                    visible: !!modelData
                    y: root.atas + index * root.langkah
                    width: root.kotak
                    height: root.kotak
                    radius: 3
                    color: root.warna[modelData ? modelData.l : 0]
                }
            }
        }
    }

    MouseArea {
        x: root.kiri
        y: root.atas
        width: root.minggu.length * root.langkah
        height: 7 * root.langkah
        hoverEnabled: true
        onPositionChanged: e => {
            const k = root.minggu[Math.floor(e.x / root.langkah)];
            root.dipilih = (k && k[Math.floor(e.y / root.langkah)]) || null;
        }
        onExited: root.dipilih = null
    }

    StyledText {
        anchors.bottom: parent.bottom
        x: root.kiri
        text: root.dipilih ? root.tanggal(root.dipilih.t) + ": " + (root.dipilih.m ? root.formatDurasi(root.dipilih.m * 60) : "tidak belajar") : "Arahkan kursor ke kotak"
        font.pixelSize: 11
        color: Theme.surfaceVariantText
    }
}
