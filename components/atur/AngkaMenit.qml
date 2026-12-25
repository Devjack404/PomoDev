import QtQuick
import qs.Common
import qs.DCommon.Widgets

Item {
    id: root

    property string nama: ""
    property int minimum: 1
    property int maksimum: 180
    property int langkah: 1
    property int tersimpan: 0
    property int nilai: 0
    signal diubah(int nilai)

    height: 36

    onTersimpanChanged: if (!tunda.running) pasang(tersimpan)

    function pasang(v) {
        nilai = v;
        kotak.text = String(v);
    }

    function pilih(v) {
        pasang(Math.max(minimum, Math.min(maksimum, v)));
        if (nilai !== tersimpan)
            tunda.restart();
        else
            tunda.stop();
    }

    // Klik beruntun disimpan sekali saja.
    Timer {
        id: tunda
        interval: 300
        onTriggered: root.diubah(root.nilai)
    }
    Component.onDestruction: if (tunda.running) root.diubah(nilai)

    StyledText {
        anchors.verticalCenter: parent.verticalCenter
        text: root.nama
        font.pixelSize: Theme.fontSizeMedium
        color: Theme.surfaceText
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingXS

        DActionButton {
            iconName: "remove"
            buttonSize: 32
            enabled: root.nilai > root.minimum
            onClicked: root.pilih(root.nilai - root.langkah)
        }

        Rectangle {
            width: 56
            height: 32
            radius: 8
            color: Theme.surfaceContainerHighest
            border.width: kotak.activeFocus ? 2 : 0
            border.color: Theme.primary

            TextInput {
                id: kotak
                anchors.fill: parent
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.surfaceText
                selectionColor: Theme.primary
                selectedTextColor: Theme.primaryText
                font.pixelSize: Theme.fontSizeMedium
                inputMethodHints: Qt.ImhDigitsOnly
                maximumLength: 3
                validator: RegularExpressionValidator { regularExpression: /[0-9]*/ }
                onActiveFocusChanged: if (activeFocus) selectAll()
                onEditingFinished: root.pilih(text === "" ? root.nilai : Number(text))
            }
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: "menit"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
        }

        DActionButton {
            iconName: "add"
            buttonSize: 32
            enabled: root.nilai < root.maksimum
            onClicked: root.pilih(root.nilai + root.langkah)
        }
    }
}
