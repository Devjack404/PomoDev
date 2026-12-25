import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Widgets
import "./panel"
import "./maskot"
import "./bersama"
import "./atur"

PluginComponent {
    id: root

    layerNamespacePlugin: "fokus-belajar"

    readonly property var info: globalData.value
    readonly property bool aktif: !!info && info.fase !== "diam"
    readonly property bool jalan: !!info && info.jalan
    readonly property int sisa: !info ? 0 : jalan ? Math.max(0, Math.round(info.sisa - (kini - info.diterima) / 1000)) : info.sisa
    property real kini: Date.now()

    readonly property string teksPil: !info ? "" : aktif ? jam(sisa) : durasi(info.hari_ini)
    readonly property string ikonPil: !aktif ? "school" : !jalan ? "pause" : info.fase === "fokus" ? "timer" : "coffee"
    readonly property color warnaPil: jalan ? Theme.primary : Theme.widgetIconColor

    function jam(d) {
        return String(Math.floor(d / 60)).padStart(2, "0") + ":" + String(d % 60).padStart(2, "0");
    }

    function durasi(d) {
        const m = Math.floor(d / 60);
        return m >= 60 ? Math.floor(m / 60) + "j " + (m % 60) + "m" : m + "m";
    }

    // Sesi yang baru tuntas dirayakan Rano saat panel terbuka.
    property bool rayakan: false
    property var infoLama: null

    onInfoChanged: {
        kini = Date.now();
        if (info && infoLama && info.fase !== infoLama.fase)
            rayakan = infoLama.fase === "fokus" && info.fase === "istirahat";
        infoLama = info;
    }

    PluginGlobalVar {
        id: globalData
        varName: "data"
        defaultValue: null
    }

    Inti {
        id: inti
        pluginId: root.pluginId
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.jalan && (root.surfaceLive || root.interactionActive)
        onTriggered: {
            const t = Date.now();
            // Lompatan waktu berarti laptop baru bangun dari tidur.
            if (t - root.kini > 5000)
                inti.jalankan(["detak"]);
            root.kini = t;
        }
    }

    // Tanpa materi timer tidak bisa mulai, jadi buka panel untuk mengisinya.
    readonly property bool butuhMateri: !!info && !aktif && !info.topik
    pillRightClickAction: () => butuhMateri ? triggerPopout() : inti.jalankan(["toggle"])

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            DIcon {
                name: root.ikonPil
                size: root.iconSize
                color: root.warnaPil
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                text: root.teksPil
                font.pixelSize: root.textSize
                color: Theme.widgetTextColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXXS

            DIcon {
                name: root.ikonPil
                size: root.iconSize
                color: root.warnaPil
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                text: root.aktif ? Math.ceil(root.sisa / 60) + "m" : root.teksPil
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.widgetTextColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    popoutWidth: 432

    popoutContent: Component {
        PopoutComponent {
            id: panel

            property bool aturTerbuka: false

            headerText: "Fokus Belajar"
            headerActions: Component {
                DActionButton {
                    iconName: panel.aturTerbuka ? "close" : "tune"
                    iconColor: Theme.surfaceText
                    buttonSize: 36
                    onClicked: panel.aturTerbuka = !panel.aturTerbuka
                }
            }
            Component.onCompleted: inti.jalankan(["detak"])

            Column {
                width: parent.width
                spacing: Theme.spacingM

                // --- Rano di kiri, timer di kanannya ---
                Column {
                    width: parent.width
                    spacing: Theme.spacingS

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Theme.spacingL

                        Rano {
                            keadaan: !root.aktif ? "diam" : !root.jalan ? "jeda" : root.info.fase
                            rayakan: root.rayakan
                            gerak: root.interactionActive && !Theme.reduceMotion
                            onPerayaanSelesai: root.rayakan = false
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            // Lebar tetap supaya Rano tidak bergeser saat teks berubah.
                            width: 200
                            spacing: Theme.spacingXS

                            StyledText {
                                text: root.info ? root.jam(root.sisa) : "--:--"
                                font.pixelSize: 52
                                font.weight: Font.Medium
                                color: root.jalan ? Theme.primary : Theme.surfaceText
                            }

                            StyledText {
                                width: parent.width
                                elide: Text.ElideRight
                                text: root.butuhMateri ? "Isi materi dulu" : !root.aktif ? "Siap: " + (root.info?.topik ?? "") : (root.info.fase === "fokus" ? "Fokus: " + root.info.topik : "Istirahat") + (root.jalan ? "" : " (jeda)")
                                font.pixelSize: Theme.fontSizeMedium
                                color: Theme.surfaceVariantText
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 6
                        radius: 3
                        color: Theme.surfaceContainerHighest

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            color: Theme.primary
                            width: root.aktif && root.info.target > 0 ? parent.width * (1 - root.sisa / root.info.target) : 0
                        }
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.spacingS

                    DButton {
                        text: !root.aktif ? "Mulai" : root.jalan ? "Jeda" : "Lanjut"
                        iconName: root.jalan ? "pause" : "play_arrow"
                        enabled: !root.butuhMateri || topikBaru.text.trim() !== ""
                        onClicked: {
                            const baru = topikBaru.text.trim();
                            inti.jalankan(!root.aktif && baru ? ["mulai", "--", baru] : ["toggle"]);
                            if (!root.aktif)
                                topikBaru.text = "";
                        }
                    }

                    DButton {
                        visible: root.aktif
                        variant: "tonal"
                        text: root.aktif && root.info.fase === "istirahat" ? "Lewati" : "Selesai"
                        iconName: root.aktif && root.info.fase === "istirahat" ? "skip_next" : "stop"
                        onClicked: inti.jalankan(["selesai"])
                    }
                }

                // --- Pengaturan waktu, menggantikan heatmap selama terbuka ---
                Atur {
                    width: parent.width
                    visible: panel.aturTerbuka
                    cfg: root.info?.config ?? null
                    onUbah: (kunci, nilai) => inti.jalankan(["atur", kunci, nilai])
                }

                // --- Materi: isi dulu, atau pilih yang pernah dipakai ---
                DTextField {
                    id: topikBaru
                    width: parent.width
                    placeholderText: "Mau belajar apa? Ketik lalu Enter"
                    maximumLength: 40
                    onAccepted: {
                        if (text.trim())
                            inti.jalankan(["topik", "--", text.trim()]);
                        text = "";
                    }
                }

                Flow {
                    width: parent.width
                    visible: !!root.info && root.info.config.topik.length > 0
                    spacing: Theme.spacingXS

                    Repeater {
                        model: root.info ? root.info.config.topik : []

                        Rectangle {
                            id: chip
                            required property string modelData
                            readonly property bool dipilih: root.info.topik === modelData
                            readonly property bool bisaHapus: !(dipilih && root.info.fase === "fokus")
                            readonly property int ruangHapus: bisaHapus ? 20 : 0

                            width: Math.min(namaTopik.implicitWidth + Theme.spacingM * 2, 200) + ruangHapus
                            height: 28
                            radius: 14
                            color: dipilih ? Theme.primary : Theme.surfaceContainerHighest

                            StyledText {
                                id: namaTopik
                                x: Theme.spacingM
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, 200 - Theme.spacingM * 2)
                                elide: Text.ElideRight
                                text: chip.modelData
                                font.pixelSize: Theme.fontSizeSmall
                                color: chip.dipilih ? Theme.primaryText : Theme.surfaceText
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: inti.jalankan(["topik", "--", chip.modelData])
                            }

                            DIcon {
                                visible: chip.bisaHapus
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                name: "close"
                                size: 14
                                color: areaHapus.containsMouse ? Theme.error : namaTopik.color
                            }

                            MouseArea {
                                id: areaHapus
                                visible: chip.bisaHapus
                                anchors.right: parent.right
                                width: 28
                                height: parent.height
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: inti.jalankan(["hapus-topik", "--", chip.modelData])
                            }
                        }
                    }

                    // Klik dua kali supaya tidak terhapus tanpa sengaja.
                    StyledText {
                        id: hapusSemua
                        property bool yakin: false
                        visible: root.info && root.info.config.topik.length > 1
                        height: 28
                        leftPadding: Theme.spacingS
                        verticalAlignment: Text.AlignVCenter
                        text: yakin ? "Klik lagi untuk hapus" : "Hapus semua"
                        font.pixelSize: Theme.fontSizeSmall
                        color: yakin || areaSemua.containsMouse ? Theme.error : Theme.surfaceVariantText

                        MouseArea {
                            id: areaSemua
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (hapusSemua.yakin)
                                    inti.jalankan(["hapus-semua-topik"]);
                                hapusSemua.yakin = !hapusSemua.yakin;
                            }
                        }

                        Timer {
                            interval: 3000
                            running: hapusSemua.yakin
                            onTriggered: hapusSemua.yakin = false
                        }
                    }
                }

                // --- Angka ---
                Row {
                    width: parent.width
                    visible: !panel.aturTerbuka

                    Repeater {
                        model: !root.info ? [] : [
                            { nama: "Hari ini", nilai: root.durasi(root.info.hari_ini) + " / " + root.durasi(root.info.config.target_harian_menit * 60) },
                            { nama: "Minggu ini", nilai: root.durasi(root.info.minggu_ini) },
                            { nama: "Streak", nilai: root.info.streak + " hari" }
                        ]

                        Column {
                            required property var modelData
                            width: parent.width / 3

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.nilai
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.nama
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }
                }

                Heatmap {
                    visible: !panel.aturTerbuka
                    anchors.horizontalCenter: parent.horizontalCenter
                    minggu: root.info ? root.info.heatmap : []
                    bulan: root.info?.bulan ?? []
                    formatDurasi: root.durasi
                }

                StyledText {
                    width: parent.width
                    visible: text !== "" && !panel.aturTerbuka
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: root.info && root.info.topik_30hari.length ? "30 hari: " + root.info.topik_30hari.map(t => t.nama + " " + root.durasi(t.detik)).join(" · ") : ""
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }
            }
        }
    }
}
