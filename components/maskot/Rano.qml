import QtQuick

// Maskot Rano. Sprite dibuat oleh alat/buat_sprite.py: 4 frame berjajar.
Item {
    id: root

    property string keadaan: "diam" // diam, fokus, jeda, istirahat
    property bool rayakan: false
    property bool gerak: true
    property int frame: 0

    signal perayaanSelesai

    readonly property string pose: rayakan ? "selesai" : keadaan
    readonly property var tempo: ({
            // lama tiap frame (md); frame ke-3 "diam" dan "jeda" adalah kedipan
            "diam": [1100, 900, 160, 900],
            "fokus": [420, 420, 420, 420],
            "jeda": [1000, 800, 160, 800],
            "istirahat": [1300, 900, 1100, 1300],
            "selesai": [260, 180, 420, 260]
        })

    implicitWidth: 104
    implicitHeight: 104
    clip: true
    onPoseChanged: frame = 0

    Image {
        x: -root.frame * root.width
        width: root.width * 4
        height: root.height
        source: Qt.resolvedUrl("../../assets/sprite/" + root.pose + ".png")
        smooth: true
        mipmap: true
    }

    Timer {
        interval: root.tempo[root.pose][root.frame]
        repeat: true
        running: root.gerak && root.visible
        onTriggered: root.frame = (root.frame + 1) % 4
    }

    Timer {
        interval: 5000
        running: root.rayakan && root.visible
        onTriggered: root.perayaanSelesai()
    }
}
