import QtQuick

// Api streak. Sprite dibuat oleh alat/buat_api.py: 24 frame berjajar.
Item {
    id: root

    property bool menyala: false
    property bool sulut: false // baru saja menyala, putar efek sekali
    property bool gerak: true
    property int frame: 0
    property int hari: 0 // panjang streak, menentukan warna
    readonly property string sprite: hari >= 150 ? "api_diamond" : hari >= 120 ? "api_hijau" : hari >= 90 ? "api_pink" : hari >= 60 ? "api_merah" : hari >= 30 ? "api_ungu" : "api"

    signal sulutSelesai

    implicitWidth: 32
    implicitHeight: 32

    Item {
        id: badan
        anchors.fill: parent
        clip: true
        transformOrigin: Item.Bottom

        Image {
            visible: root.menyala
            x: -root.frame * root.width
            width: root.width * 24
            height: root.height
            source: Qt.resolvedUrl("../../assets/sprite/" + root.sprite + ".png")
            mipmap: true
        }

        Image {
            visible: !root.menyala
            anchors.fill: parent
            source: Qt.resolvedUrl("../../assets/sprite/api_mati.png")
            mipmap: true
        }
    }

    Timer {
        interval: 70
        repeat: true
        running: root.menyala && root.gerak && root.visible
        onTriggered: root.frame = (root.frame + 1) % 24
    }

    NumberAnimation {
        target: badan
        property: "scale"
        from: 0.2
        to: 1
        duration: 800
        easing.type: Easing.OutBack
        easing.overshoot: 3
        running: root.sulut && root.gerak && root.visible
        onFinished: root.sulutSelesai()
    }
}
