import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Widgets
import "./panel"
import "./maskot"
import "./streak"
import "./bersama"
import "./setelan"

PluginComponent {
    id: root

    layerNamespacePlugin: "pomodev"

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
    // Api streak disulut saat hari ini baru saja terhitung.
    property bool sulut: false

    // Kartu mingguan terakhir yang dibuat, untuk pratinjau di panel.
    property string kartu: ""
    property bool tersalin: false
    property bool membuatKartu: false

    onInfoChanged: {
        kini = Date.now();
        if (info && infoLama && info.fase !== infoLama.fase)
            rayakan = infoLama.fase === "fokus" && info.fase === "istirahat";
        if (info && infoLama && info.streak_menyala !== infoLama.streak_menyala)
            sulut = info.streak_menyala;
        infoLama = info;
        if (info?.kartu) {
            kartu = ""; // nama filenya sama sepanjang minggu, jadi paksa muat ulang
            kartu = info.kartu;
            tersalin = info.tersalin;
            membuatKartu = false;
        }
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

            property string halaman: "" // "", "atur", atau "bagikan"
            readonly property bool aturTerbuka: halaman === "atur"
            readonly property bool bagikanTerbuka: halaman === "bagikan"

            headerText: "PomoDev"
            headerActions: Component {
                Row {
                    DActionButton {
                        iconName: panel.bagikanTerbuka ? "close" : "share"
                        iconColor: Theme.surfaceText
                        buttonSize: 36
                        onClicked: panel.halaman = panel.bagikanTerbuka ? "" : "bagikan"
                    }

                    DActionButton {
                        iconName: panel.aturTerbuka ? "close" : "tune"
                        iconColor: Theme.surfaceText
                        buttonSize: 36
                        onClicked: panel.halaman = panel.aturTerbuka ? "" : "atur"
                    }
                }
            }
            Component.onCompleted: inti.jalankan(["detak"])

            // Begitu panel terbuka tanpa timer, materi bisa langsung diketik.
            readonly property bool terlihat: parentPopout?.shouldBeVisible ?? false
            onTerlihatChanged: if (terlihat) siapKetik.restart()

            Timer {
                id: siapKetik
                interval: 100 // sesudah Dux mengambil fokus untuk panelnya
                onTriggered: if (!root.aktif && !panel.halaman) topikBaru.forceActiveFocus()
            }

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

                // --- Kartu mingguan untuk status ---
                Row {
                    width: parent.width
                    visible: panel.bagikanTerbuka
                    spacing: Theme.spacingM

                    Rectangle {
                        id: pratinjau
                        width: 162
                        height: 288
                        radius: 8
                        color: Theme.surfaceContainerHighest

                        Image {
                            anchors.fill: parent
                            source: root.kartu ? "file://" + root.kartu.split("/").map(encodeURIComponent).join("/") : ""
                            sourceSize.width: 324
                            cache: false
                            asynchronous: true
                            fillMode: Image.PreserveAspectFit
                        }

                        StyledText {
                            anchors.centerIn: parent
                            visible: !root.kartu
                            text: "Belum ada kartu"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                        }
                    }

                    Column {
                        width: parent.width - pratinjau.width - parent.spacing
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spacingM

                        StyledText {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: "Kartu minggu ini untuk status"
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Medium
                            color: Theme.surfaceText
                        }

                        Item {
                            width: parent.width
                            height: 36

                            StyledText {
                                anchors.left: parent.left
                                anchors.right: tombolSembunyi.left
                                anchors.rightMargin: Theme.spacingS
                                anchors.verticalCenter: parent.verticalCenter
                                wrapMode: Text.WordWrap
                                text: "Sembunyikan nama materi"
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceText
                            }

                            DToggle {
                                id: tombolSembunyi
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                hideText: true
                                checked: root.info?.config.sembunyikan_materi ?? false
                                onToggled: v => {
                                    root.kartu = ""; // pratinjau lama tidak berlaku lagi
                                    inti.jalankan(["atur", "sembunyikan_materi", v ? "ya" : "tidak"]);
                                }
                            }
                        }

                        DButton {
                            text: root.membuatKartu ? "Membuat..." : root.kartu ? "Buat ulang" : "Buat kartu"
                            iconName: "image"
                            enabled: !root.membuatKartu
                            onClicked: {
                                root.membuatKartu = true;
                                inti.jalankan(["bagikan"]);
                            }
                        }

                        DButton {
                            visible: !!root.kartu
                            variant: "tonal"
                            text: "Buka folder"
                            iconName: "folder_open"
                            onClicked: Qt.openUrlExternally("file://" + root.kartu.substring(0, root.kartu.lastIndexOf("/")))
                        }

                        StyledText {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            visible: !!root.kartu
                            text: root.tersalin ? "Tersimpan dan tersalin. Cek isinya sebelum diunggah." : "Tersimpan. Cek isinya sebelum diunggah."
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                        }

                        // Kalau gagal, pesannya muncul sebagai toast dan tombolnya aktif lagi.
                        Timer {
                            interval: 10000
                            running: root.membuatKartu
                            onTriggered: root.membuatKartu = false
                        }
                    }
                }

                // --- Materi: isi dulu, atau pilih yang pernah dipakai ---
                DTextField {
                    id: topikBaru
                    visible: !panel.bagikanTerbuka
                    width: parent.width
                    placeholderText: !root.aktif ? "Mau belajar apa? Enter untuk mulai" : root.info.fase === "fokus" ? "Ganti materi, lalu Enter" : "Materi berikutnya, lalu Enter"
                    maximumLength: 40
                    onTextChanged: gulirTopik.contentY = 0
                    onAccepted: {
                        if (text.trim())
                            inti.jalankan([root.aktif ? "topik" : "mulai", "--", text.trim()]);
                        text = "";
                    }
                }

                // Tingginya dibatasi sekitar tiga baris chip, sisanya digulir.
                Flickable {
                    id: gulirTopik
                    width: parent.width
                    height: Math.min(daftarTopik.height, 92)
                    contentHeight: daftarTopik.height
                    visible: !panel.bagikanTerbuka && daftarTopik.tampil.length > 0
                    interactive: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Flow {
                        id: daftarTopik
                        property bool semua: false
                        readonly property int batas: 5
                        readonly property var topik: root.info ? root.info.config.topik : []
                        readonly property string cari: topikBaru.text.trim().toLowerCase()
                        readonly property var tampil: {
                            if (cari)
                                return topik.filter(t => t.toLowerCase().includes(cari));
                            if (semua || topik.length <= batas)
                                return topik;
                            const awal = topik.slice(0, batas);
                            // Materi yang sedang dipilih harus selalu terlihat.
                            if (topik.indexOf(root.info.topik) >= batas)
                                awal[batas - 1] = root.info.topik;
                            return awal;
                        }

                        width: parent.width
                        spacing: Theme.spacingXS

                        Repeater {
                            model: daftarTopik.tampil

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

                        StyledText {
                            visible: !daftarTopik.cari && daftarTopik.topik.length > daftarTopik.batas
                            height: 28
                            leftPadding: Theme.spacingS
                            verticalAlignment: Text.AlignVCenter
                            text: daftarTopik.semua ? "Ringkas" : "+" + (daftarTopik.topik.length - daftarTopik.batas) + " lainnya"
                            font.pixelSize: Theme.fontSizeSmall
                            color: areaBuka.containsMouse ? Theme.surfaceText : Theme.primary

                            MouseArea {
                                id: areaBuka
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    daftarTopik.semua = !daftarTopik.semua;
                                    gulirTopik.contentY = 0;
                                }
                            }
                        }

                        // Klik dua kali supaya tidak terhapus tanpa sengaja.
                        StyledText {
                            id: hapusSemua
                            property bool yakin: false
                            visible: !daftarTopik.cari && daftarTopik.topik.length > 1 && (daftarTopik.semua || daftarTopik.topik.length <= daftarTopik.batas)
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
                }

                // --- Angka ---
                Row {
                    width: parent.width
                    visible: !panel.halaman

                    // Model tetap, supaya animasi api tidak mengulang tiap data berubah.
                    Repeater {
                        model: !root.info ? [] : ["Hari ini", "Minggu ini", "Streak"]

                        Column {
                            id: angka
                            required property string modelData
                            required property int index
                            readonly property bool streak: index === 2
                            width: parent.width / 3

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                height: 56
                                spacing: angka.streak ? 0 : Theme.spacingXS

                                Item {
                                    visible: angka.streak
                                    width: 56
                                    height: 56

                                    ApiStreak {
                                        id: api
                                        anchors.fill: parent
                                        menyala: !!root.info?.streak_menyala
                                        hari: root.info?.streak ?? 0
                                        sulut: root.sulut
                                        gerak: root.interactionActive && !Theme.reduceMotion
                                        onSulutSelesai: root.sulut = false
                                    }

                                    // Angka di dalam api: garis emas, lalu warna tingkat, lalu putih.
                                    Item {
                                        id: nomor
                                        readonly property color tepi: !api.menyala ? "#55555c" : ({
                                                "api": "#d9360b",
                                                "api_ungu": "#8a12d6",
                                                "api_merah": "#a80019",
                                                "api_pink": "#c4106a",
                                                "api_hijau": "#007a48",
                                                "api_diamond": "#0f6fd1"
                                            })[api.sprite]
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.bottom: parent.bottom

                                        Repeater {
                                            // [jari-jari, warna] dari lapis paling luar ke dalam
                                            model: [[3, api.menyala ? "#ffc56e" : "#8a8a93"], [2, nomor.tepi], [0, "white"]]

                                            Repeater {
                                                id: lapis
                                                required property var modelData
                                                model: modelData[0] ? 12 : 1

                                                StyledText {
                                                    required property int index
                                                    x: -width / 2 + lapis.modelData[0] * Math.cos(index * Math.PI / 6)
                                                    y: -height + lapis.modelData[0] * Math.sin(index * Math.PI / 6)
                                                    text: root.info?.streak ?? 0
                                                    font.pixelSize: text.length > 2 ? 17 : 22
                                                    font.weight: Font.Black
                                                    font.italic: true
                                                    color: lapis.modelData[1]
                                                }
                                            }
                                        }
                                    }
                                }

                                DIcon {
                                    visible: !angka.streak
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: angka.index === 1 ? "date_range" : "today"
                                    size: Theme.fontSizeLarge
                                    // Hijau untuk hari ini, biru untuk minggu ini; oranye tetap milik api.
                                    color: angka.index === 1 ? "#3b82f6" : "#22a06b"
                                }

                                StyledText {
                                    visible: !angka.streak
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: !root.info ? "" : angka.index === 1 ? root.durasi(root.info.minggu_ini) : root.durasi(root.info.hari_ini) + " / " + root.durasi(root.info.config.target_harian_menit * 60)
                                    font.pixelSize: Theme.fontSizeMedium
                                    font.weight: Font.Medium
                                    color: Theme.surfaceText
                                }
                            }

                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: angka.modelData
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                            }
                        }
                    }
                }

                Heatmap {
                    visible: !panel.halaman
                    anchors.horizontalCenter: parent.horizontalCenter
                    minggu: root.info ? root.info.heatmap : []
                    bulan: root.info?.bulan ?? []
                    formatDurasi: root.durasi
                }

                StyledText {
                    width: parent.width
                    visible: text !== "" && !panel.halaman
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
